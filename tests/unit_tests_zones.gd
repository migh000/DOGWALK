extends Node
## Keeps the zone map (scripts/web/zones.json) true to world.tscn: every part of the
## world is in exactly one zone, and every node other areas find by name is in the
## start zone. A part is a top-level node of the world, except a node the map splits
## (`split`), whose children are the parts instead.

const MAP_PATH := "res://scripts/web/zones.json"

var map: Dictionary
var world: Node


func _ready() -> void:
	map = JSON.parse_string(FileAccess.get_file_as_string(MAP_PATH))
	# Not added to the tree: no _ready of the level runs, only its structure is read.
	world = (load(map["scene"]) as PackedScene).instantiate()

	unit_tests_map()
	unit_tests_no_zone()
	unit_tests_two_zones()
	unit_tests_named_outside_start()

	world.free()


## The committed map holds.
func unit_tests_map() -> void:
	print("Starting tests of unit_tests_map():")
	var errors := validate(map, world)
	assert(errors.is_empty(), "zone map: %s" % "; ".join(errors))
	assert(map["zones"][0]["name"] == map["start"], "the start zone is fetched first")
	print("All unit_tests_map() tests successful!")


## A part left out of every zone is reported.
func unit_tests_no_zone() -> void:
	print("Starting tests of unit_tests_no_zone():")
	var m: Dictionary = map.duplicate(true)
	var zone: Dictionary = m["zones"][1]
	var part: String = zone["parts"].pop_back()
	var errors := validate(m, world)
	assert(errors.has("%s is in no zone" % part), "missing part not reported: %s" % "; ".join(errors))
	print("All unit_tests_no_zone() tests successful!")


## A part in two zones is reported.
func unit_tests_two_zones() -> void:
	print("Starting tests of unit_tests_two_zones():")
	var m: Dictionary = map.duplicate(true)
	var part: String = m["zones"][1]["parts"][0]
	m["zones"][2]["parts"].append(part)
	var errors := validate(m, world)
	assert(errors.has("%s is in 2 zones" % part), "doubled part not reported: %s" % "; ".join(errors))
	print("All unit_tests_two_zones() tests successful!")


## A node other areas find by name, moved out of the start zone, is reported.
func unit_tests_named_outside_start() -> void:
	print("Starting tests of unit_tests_named_outside_start():")
	var m: Dictionary = map.duplicate(true)
	var start: Dictionary = m["zones"][0]
	start["parts"].erase("MagnetZones")
	m["zones"][1]["parts"].append("MagnetZones")
	var errors := validate(m, world)
	assert(errors.has("CameraMagnetZone_branch is outside the start zone"),
		"named node outside start not reported: %s" % "; ".join(errors))
	print("All unit_tests_named_outside_start() tests successful!")


## The parts of the world, as paths from its root.
static func parts_of(m: Dictionary, w: Node) -> PackedStringArray:
	var out := PackedStringArray()
	var split: Dictionary = m.get("split", {})
	for c in w.get_children():
		var name := String(c.name)
		if split.has(name):
			for g in w.get_node(String(split[name])).get_children():
				out.append("%s/%s" % [split[name], g.name])
		else:
			out.append(name)
	return out


## Every way the map does not match the world, one line each; empty when it holds.
static func validate(m: Dictionary, w: Node) -> PackedStringArray:
	var errors := PackedStringArray()
	var count := {}
	var zone_of := {}
	var names := {}
	for z in m["zones"]:
		if names.has(z["name"]):
			errors.append("zone %s is listed twice" % z["name"])
		names[z["name"]] = true
		for p in z["parts"]:
			count[p] = count.get(p, 0) + 1
			zone_of[p] = z["name"]
	if not names.has(m["start"]):
		errors.append("the start zone %s is not a zone" % m["start"])
	var parts := parts_of(m, w)
	for p in parts:
		var n: int = count.get(p, 0)
		if n == 0:
			errors.append("%s is in no zone" % p)
		elif n > 1:
			errors.append("%s is in %d zones" % [p, n])
	for p in count:
		if not parts.has(p):
			errors.append("%s is not a part of the world" % p)
	for node_name in m["named"]:
		var node := w.find_child(node_name, true, false)
		if node == null:
			errors.append("%s is not in the world" % node_name)
			continue
		# The world is not in the tree, so the path is built by hand.
		var path := String(node.name)
		var up := node.get_parent()
		while up != w and up != null:
			path = "%s/%s" % [up.name, path]
			up = up.get_parent()
		var part := ""
		for p in parts:
			if path == p or path.begins_with(p + "/"):
				part = p
		if zone_of.get(part, "") != m["start"]:
			errors.append("%s is outside the start zone" % node_name)
	return errors
