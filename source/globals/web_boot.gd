extends Control
## The web build's first scene (`application/run/main_scene.web` in project.godot). It shows
## at once with a progress line, fetches the packs listed in packs.json with a PackLoader, and
## opens the game when the packs needed before play are mounted. The loader stays under the
## tree's root and fetches the other packs while the player plays. Anywhere but the web it
## opens the game at once.

const GAME := "res://game.tscn"
const MANIFEST := "packs.json"

@onready var status: Label = %Status

var _loader: PackLoader


func _ready() -> void:
	if not OS.has_feature("web"):
		get_tree().change_scene_to_file.call_deferred(GAME)
		return
	# The game state starts as GAMEPLAY, and in that state SaveManager saves every 5 s: it
	# would write an empty save while the packs arrive, and the menu would offer Continue.
	GameStatus.current_game_state = GameStatus.game_states.LOADING
	var base := String(JavaScriptBridge.eval("new URL('.', window.location.href).href", true))
	_fetch_manifest(base)


func _fetch_manifest(base: String) -> void:
	status.text = "Loading..."
	var http := HTTPRequest.new()
	http.use_threads = false
	add_child(http)
	while true:
		if http.request(base + MANIFEST) == OK:
			var res: Array = await http.request_completed
			if res[0] == HTTPRequest.RESULT_SUCCESS and res[1] == 200:
				var manifest = JSON.parse_string((res[3] as PackedByteArray).get_string_from_utf8())
				if manifest is Array:
					http.queue_free()
					_start(manifest, base)
					return
		status.text = "Cannot fetch the game; trying again..."
		await get_tree().create_timer(5.0).timeout


func _start(manifest: Array, base: String) -> void:
	var before := PackedStringArray()
	var needs := {}
	for entry in manifest:
		needs[entry["name"]] = entry.get("needs", [])
	# The packs the game needs before it starts (`before_play` in packs.json), and what they need.
	var todo: Array = []
	for entry in manifest:
		if entry.get("before_play", false):
			todo.append(entry["name"])
	while not todo.is_empty():
		var n: String = todo.pop_back()
		if before.has(n) or not needs.has(n):
			continue
		before.append(n)
		todo.append_array(needs[n])
	_loader = PackLoader.new()
	_loader.name = PackLoader.NODE_NAME
	get_tree().root.add_child(_loader)
	_loader.progress.connect(_on_progress)
	_loader.ready_to_play.connect(_on_ready_to_play, CONNECT_ONE_SHOT)
	# The page loaded the boot pack with the engine.
	_loader.start(manifest, base, PackedStringArray(["boot"]), before)


func _on_progress(done: int, total: int) -> void:
	status.text = "Loading %d of %d MB" % [done / 1048576, total / 1048576]


func _on_ready_to_play() -> void:
	status.text = "Starting..."
	get_tree().change_scene_to_file.call_deferred(GAME)
