extends SceneTree
# Cuts the world into zones and plans the packs of the web build, for scripts/build-web.sh.
# Runs ONLY in the throwaway copy (scripts/web/make-copy.sh), after its import: it rewrites
# world.tscn there. Arguments after `--`: the plan file to write.
#
# 1. Cuts world.tscn by the zone map (scripts/web/zones.json): one scene per zone that is not
#    the start zone, saved as res://web/zones/<zone>.tscn, and a small world.tscn that holds the
#    start zone's parts and an empty stub node per other zone. A part that sat inside a split
#    node (the SE-world model) is copied out of it, so the small world no longer needs the whole
#    model: the start zone's parts sit in plain nodes with the same names and transforms, and a
#    zone scene holds its parts with their transforms relative to the world.
# 2. Lists the files each pack needs, following dependencies (and the `res://` paths written
#    in scripts) from its roots:
#    boot: every game script and what it preloads, the autoloads, the files project settings
#    name, and the web boot scene (`application/run/main_scene.web`);
#    start: the game's main scene and the small world;
#    shared: what two or more zones need that boot and start do not hold;
#    one pack per zone: what is left of that zone's needs;
#    late packs (LATE): files only the end of the game needs, fetched after every other pack.
#    Writes {"order": [pack names], "late": [late pack names], "packs": {name: [res paths]},
#    "needs": {name: [packs it needs mounted first]}, "before_play": [pack names]} as JSON.
# 0. Before both, in the copy only, the music's `credits` clip gets the `outro` clip's stream
#    (the short filler), so the music manager no longer needs OUTRO.ogg at start. The credits
#    scene puts OUTRO.ogg back once its late pack is mounted (source/sequences/credits/credits.gd).
#    A file the plan does not name goes to the `rest` pack (scripts/web/split-pck.py).

const MAP_PATH := "res://scripts/web/zones.json"
const ZONE_DIR := "res://web/zones"
const STUB_PREFIX := "ZoneStub_"
const STUB_SCRIPT := preload("res://source/levels/zone_stub.gd")
## Late packs and their files: the making-of video and the credits music (#27).
const LATE := {
	"ending": ["res://assets/videos/credits_making_of.ogv", "res://assets/music/OUTRO.ogg"],
}
const MUSIC := "res://source/audio/music/music_manager_stream_player.tres"

var _late_files := {}

var _deps_cache := {}
# The scenes a split node was made from (the SE-world model). The cut copies their parts out,
# so when no pack needs them any more they are removed from the copy and not exported.
var _cut_away := {}


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		printerr("usage: godot --headless --path <copy> -s res://scripts/web/packs.gd -- <plan.json>")
		quit(2)
		return
	for name in LATE:
		for p in LATE[name]:
			_late_files[p] = true
	if not _swap_credits_music():
		quit(1)
		return
	var map: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(MAP_PATH))
	var zone_scenes := _cut(map)
	if zone_scenes.is_empty():
		quit(1)
		return
	var plan := _plan(map, zone_scenes)
	var planned := {}
	for name in plan["packs"]:
		for p in plan["packs"][name]:
			planned[p] = true
	for p in _cut_away:
		if planned.has(p):
			continue
		for file in [p, p + ".import"]:
			if FileAccess.file_exists(file):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
		print("packs: removed %s from the copy, no pack needs it after the cut" % p)
	var f := FileAccess.open(args[0], FileAccess.WRITE)
	f.store_string(JSON.stringify(plan, "  "))
	f.close()
	for name in plan["order"]:
		print("packs: plan %s, %d files" % [name, plan["packs"][name].size()])
	quit()


## In the copy: the `credits` clip plays the `outro` clip's stream, so OUTRO.ogg can be late.
func _swap_credits_music() -> bool:
	var music := load(MUSIC) as AudioStreamInteractive
	if music == null:
		printerr("packs: %s is not an AudioStreamInteractive" % MUSIC)
		return false
	var credits := -1
	var outro := -1
	for i in music.clip_count:
		match String(music.get_clip_name(i)):
			"credits":
				credits = i
			"outro":
				outro = i
	if credits < 0 or outro < 0:
		printerr("packs: %s has no `credits` or `outro` clip" % MUSIC)
		return false
	music.set_clip_stream(credits, music.get_clip_stream(outro))
	if ResourceSaver.save(music, MUSIC) != OK:
		printerr("packs: cannot save %s" % MUSIC)
		return false
	print("packs: the credits clip plays the outro clip's stream in the copy")
	return true


## The parts of a zone as nodes of `world`, by their paths in the map.
func _parts(zone: Dictionary, world: Node) -> Array[Node]:
	var out: Array[Node] = []
	for p in zone["parts"]:
		var n := world.get_node_or_null(NodePath(p))
		if n == null:
			printerr("packs: part %s is not in the world" % p)
			continue
		out.append(n)
	return out


## The transform of `node` relative to `world`, built by hand: the world is not in the tree.
func _to_world(node: Node, world: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	var n := node
	while n != world and n != null:
		if n is Node3D:
			t = (n as Node3D).transform * t
		n = n.get_parent()
	return t


## Makes `root` the owner of every node under `node`, down to (not into) instanced scenes.
func _own(node: Node, root: Node) -> void:
	for c in node.get_children():
		c.owner = root
		if c.scene_file_path.is_empty():
			_own(c, root)


func _copy_part(part: Node, root: Node, parent: Node, xform: Variant) -> void:
	var dup := part.duplicate()
	if xform != null and dup is Node3D:
		(dup as Node3D).transform = xform
	parent.add_child(dup)
	dup.owner = root
	if dup.scene_file_path.is_empty():
		_own(dup, root)


func _save(root: Node, path: String) -> bool:
	var scene := PackedScene.new()
	var err := scene.pack(root)
	if err == OK:
		err = ResourceSaver.save(scene, path)
	if err != OK:
		printerr("packs: cannot save %s (%d)" % [path, err])
		return false
	return true


## Cuts the world; returns {zone name: scene path} for every zone but the start zone.
func _cut(map: Dictionary) -> Dictionary:
	var world_path: String = map["scene"]
	var packed := load(world_path) as PackedScene
	var start: String = map["start"]
	var split: Dictionary = map.get("split", {})
	var out := {}
	DirAccess.make_dir_recursive_absolute(ZONE_DIR)

	# One scene per other zone, from a fresh copy of the world each time.
	for zone in map["zones"]:
		if zone["name"] == start:
			continue
		var world := packed.instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
		var root := Node3D.new()
		root.name = "Zone_%s" % zone["name"]
		for part in _parts(zone, world):
			_copy_part(part, root, root, _to_world(part, world))
		var path := "%s/%s.tscn" % [ZONE_DIR, zone["name"]]
		var ok := _save(root, path)
		root.free()
		world.free()
		if not ok:
			return {}
		out[zone["name"]] = path

	# The small world: the start zone's parts, and a stub per other zone.
	var world := packed.instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
	var keep := {}
	for zone in map["zones"]:
		if zone["name"] == start:
			for p in zone["parts"]:
				keep[p] = true
	for top_name in split:
		# Rebuild the split node and the path down to its parts as plain nodes.
		var old_top := world.get_node(NodePath(top_name))
		var inner_path: String = split[top_name]
		var old_inner := world.get_node(NodePath(inner_path))
		for n in [old_top, old_inner]:
			if not n.scene_file_path.is_empty():
				_cut_away[n.scene_file_path] = true
		var new_top := Node3D.new()
		new_top.name = old_top.name
		if old_top is Node3D:
			new_top.transform = (old_top as Node3D).transform
		var parent: Node = new_top
		var rel := inner_path.substr(top_name.length() + 1) if inner_path != top_name else ""
		var chain := world.get_node(NodePath(top_name))
		for step in rel.split("/", false):
			chain = chain.get_node(NodePath(step))
			var n := Node3D.new()
			n.name = chain.name
			if chain is Node3D:
				n.transform = (chain as Node3D).transform
			parent.add_child(n)
			parent = n
		for g in old_inner.get_children():
			if keep.has("%s/%s" % [inner_path, g.name]):
				_copy_part(g, world, parent, null)
		var index := old_top.get_index()
		world.remove_child(old_top)
		old_top.free()
		world.add_child(new_top)
		world.move_child(new_top, index)
		new_top.owner = world
		_own_plain(new_top, world)
	for c in world.get_children():
		if not split.has(String(c.name)) and not keep.has(String(c.name)):
			world.remove_child(c)
			c.free()
	for zone in map["zones"]:
		if zone["name"] != start:
			var stub := Node3D.new()
			stub.name = STUB_PREFIX + zone["name"]
			# Fills the zone in when its pack is mounted (source/levels/zone_stub.gd). No fence
			# for now (bounds left empty): the zones overlap the start area until #37 cuts
			# them by position (the owner's choice on #26).
			stub.set_script(STUB_SCRIPT)
			stub.set("zone", zone["name"])
			stub.set("scene_path", "%s/%s.tscn" % [ZONE_DIR, zone["name"]])
			world.add_child(stub)
			stub.owner = world
	var ok := _save(world, world_path)
	world.free()
	return out if ok else {}


## Like _own, for the rebuilt plain nodes: the copied parts under them are owned already.
func _own_plain(node: Node, root: Node) -> void:
	for c in node.get_children():
		if c.owner == null:
			c.owner = root
			_own_plain(c, root)


## The files `path` needs, itself included, following dependencies.
func _closure(path: String, stop: Dictionary) -> Dictionary:
	var seen := {}
	var todo := [path]
	while not todo.is_empty():
		var p: String = todo.pop_back()
		if seen.has(p) or stop.has(p):
			continue
		seen[p] = true
		for d in _deps(p):
			if not seen.has(d):
				todo.append(d)
	return seen


func _deps(path: String) -> PackedStringArray:
	if _deps_cache.has(path):
		return _deps_cache[path]
	var out := PackedStringArray()
	for d in ResourceLoader.get_dependencies(path):
		var p: String = d.get_slice("::", d.get_slice_count("::") - 1)
		if p.begins_with("uid://"):
			var id := ResourceUID.text_to_id(p)
			p = ResourceUID.get_id_path(id) if ResourceUID.has_id(id) else ""
		if _late_files.has(p):
			continue  # a late pack's file (LATE)
		if p.begins_with("res://") and FileAccess.file_exists(p):
			out.append(p)
	if path.ends_with(".gd"):
		# A script can load a file by its path at run time; dependencies do not list that.
		# A preload by uid (`preload("uid://...")`) is in the text too.
		var re := RegEx.create_from_string("\"((?:res|uid)://[^\"]+)\"")
		for m in re.search_all(FileAccess.get_file_as_string(path)):
			var p := m.get_string(1)
			if p.begins_with("uid://"):
				var id := ResourceUID.text_to_id(p)
				p = ResourceUID.get_id_path(id) if ResourceUID.has_id(id) else ""
			if p.begins_with("res://") and not _late_files.has(p) and (FileAccess.file_exists(p) or FileAccess.file_exists(p + ".import")):
				out.append(p)
	if path.ends_with(".gdshader") or path.ends_with(".gdshaderinc"):
		# Dependencies do not list a shader's `#include`; without it the shader fails to compile.
		var inc := RegEx.create_from_string("#include\\s+\"([^\"]+)\"")
		for m in inc.search_all(FileAccess.get_file_as_string(path)):
			var p := m.get_string(1)
			if not p.begins_with("res://"):
				p = path.get_base_dir().path_join(p).simplify_path()
			if FileAccess.file_exists(p):
				out.append(p)
	_deps_cache[path] = out
	return out


## Every game script and shader under `dir`. Not the tests, the tools, the build scripts or
## the import plugin: the game never runs them. Shaders are small text files, and a script can
## build a shader's path at run time (the line addon does), which no dependency shows.
func _scripts(dir: String, out: Array[String]) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	for sub in d.get_directories():
		var path := dir.path_join(sub)
		if sub.begins_with(".") or path in ["res://tests", "res://tools", "res://scripts", "res://addons/blender_studio_gltf_import"]:
			continue
		_scripts(path, out)
	for f in d.get_files():
		if f.ends_with(".gd") or f.ends_with(".gdshader") or f.ends_with(".gdshaderinc"):
			out.append(dir.path_join(f))


func _plan(map: Dictionary, zone_scenes: Dictionary) -> Dictionary:
	var world_path: String = map["scene"]
	var main_scene := String(ProjectSettings.get_setting("application/run/main_scene"))
	if main_scene.begins_with("uid://"):
		main_scene = ResourceUID.get_id_path(ResourceUID.text_to_id(main_scene))
	# Every script and what it preloads: the autoloads name the game's classes, so all of
	# them compile before the first scene (the web boot scene) shows (#25). Every shader too.
	var boot_roots: Array[String] = []
	_scripts("res://", boot_roots)
	for prop in ProjectSettings.get_property_list():
		var key: String = prop["name"]
		var value = ProjectSettings.get_setting(key)
		if key.begins_with("autoload/"):
			boot_roots.append(String(value).trim_prefix("*"))
		elif value is String and (value.begins_with("res://") or value.begins_with("uid://")):
			# A file a project setting names (the mouse cursor, the boot splash) is read at start.
			var p: String = value
			if p.begins_with("uid://") and ResourceUID.has_id(ResourceUID.text_to_id(p)):
				p = ResourceUID.get_id_path(ResourceUID.text_to_id(p))
			if p != main_scene and p.begins_with("res://") and (FileAccess.file_exists(p) or FileAccess.file_exists(p + ".import")):
				boot_roots.append(p)

	var stop := {world_path: true, main_scene: true}
	var boot := {}
	for r in boot_roots:
		boot.merge(_closure(r, stop))
	# The game's own main scene and the small world: what the game needs before it starts.
	var start := {}
	for r in [main_scene, world_path]:
		for p in _closure(r, boot):
			start[p] = true
	var closures := {}
	var count := {}
	for z in zone_scenes:
		var c := {}
		for p in _closure(zone_scenes[z], {}):
			if not boot.has(p) and not start.has(p):
				c[p] = true
				count[p] = count.get(p, 0) + 1
		closures[z] = c
	var shared := {}
	for p in count:
		if count[p] > 1:
			shared[p] = true

	var order: Array[String] = ["boot", "start", "shared"]
	var packs := {"boot": boot.keys(), "start": start.keys(), "shared": shared.keys()}
	var needs := {"boot": boot_roots, "start": [main_scene, world_path], "shared": []}
	# The zones needed before play come first, so the loader fetches nothing else before them;
	# the other zones follow in the map's order.
	var first: Array = map.get("before_play", [])
	var zones: Array = []
	for zone in map["zones"]:
		if first.has(zone["name"]):
			zones.append(zone)
	for zone in map["zones"]:
		if not first.has(zone["name"]):
			zones.append(zone)
	for zone in zones:
		var z: String = zone["name"]
		if not zone_scenes.has(z):
			continue
		var own := []
		for p in closures[z]:
			if not shared.has(p):
				own.append(p)
		order.append(z)
		packs[z] = own
		needs[z] = [zone_scenes[z]]
	needs["shared"] = packs["shared"]

	# Which other packs each pack needs mounted first: those holding a file its roots need.
	var pack_of := {}
	for name in packs:
		for p in packs[name]:
			pack_of[p] = name
	var needs_packs := {}
	for name in order:
		var want := {}
		for r in needs[name]:
			for p in _closure(r, {}):
				var other: String = pack_of.get(p, name)
				if other != name:
					want[other] = true
		var list := []
		for other in order:
			if want.has(other):
				list.append(other)
		needs_packs[name] = list
	# The late packs: their files only, fetched last. What they need is already mounted.
	var late: Array[String] = []
	for name in LATE:
		var files := []
		for p in LATE[name]:
			if FileAccess.file_exists(p) or FileAccess.file_exists(p + ".import"):
				files.append(p)
		late.append(name)
		packs[name] = files
		needs_packs[name] = ["boot"]
	for name in packs:
		packs[name].sort()
	# The packs the game needs before it starts: start, shared and the zones the map names
	# in `before_play` (the zones that hold ground the dogs walk on, #26).
	var before_play: Array[String] = ["start", "shared"]
	for z in map.get("before_play", []):
		if packs.has(z):
			before_play.append(z)
	return {"order": order, "late": late, "packs": packs, "needs": needs_packs, "before_play": before_play}
