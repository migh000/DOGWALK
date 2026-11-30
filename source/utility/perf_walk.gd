extends Node
## Frame-rate probe for the web build (scripts/web-perf.sh).
##
## Runs only in a web build opened with `?perf=1` in the page's URL; anywhere else it
## frees itself in `_ready` and none of the code below runs. When on, it starts a new
## game with the intro skipped, walks Chocomel along a fixed path of stick directions,
## records the time of every frame of the walk, and publishes the result to the page as
## `window.dogwalkPerf` (JSON) for the script to read.

## The walk: stick direction and seconds, in order. Fixed, so every run walks the same way.
const PATH := [
	[Vector2(0, -1), 6.0],
	[Vector2(1, 0), 4.0],
	[Vector2(0, 1), 4.0],
	[Vector2(-1, 0), 6.0],
	[Vector2(0, -1), 4.0],
	[Vector2(1, -1), 4.0],
]
## Seconds of walking before frames are recorded, so loading hitches are not counted.
const WARM_UP := 2.0
const MOVE_ACTIONS := ["Move Left", "Move Right", "Move Up", "Move Down"]

enum steps {WAIT_MENU, WAIT_GAMEPLAY, WALK, DONE}
var step := steps.WAIT_MENU
var leg := 0
var leg_time := 0.0
var walked := 0.0
var last_usec := 0
var frames_ms: PackedFloat64Array = []


func _ready() -> void:
	if not OS.has_feature("web") or not _flag_on():
		queue_free()
		return
	print("perf: on")


func _flag_on() -> bool:
	var query = JavaScriptBridge.eval("window.location.search", true)
	if typeof(query) != TYPE_STRING:
		return false
	return "perf=1" in (query as String).trim_prefix("?").split("&")


func _process(delta: float) -> void:
	match step:
		steps.WAIT_MENU:
			if not (Context.debug and Context.menu_ui):
				return
			# The launch logos end by calling enter_main_menu, which would stop a walk that
			# started under them: skip them, and press New Game only once they are gone.
			Context.debug.skip_launch_logos = true
			Context.debug.skip_intro = true
			# The skipped intro and the autosave timer would write save slot 0 and replace the
			# player's progress. Off for this session only: auto_save is not stored here.
			Settings.auto_save = false
			if get_tree().current_scene.find_child("LaunchLogos", true, false) != null:
				return
			if GameStatus.current_game_state == GameStatus.game_states.MAIN_MENU:
				Context.menu_ui.main_menu._on_new_game_button_pressed()
				step = steps.WAIT_GAMEPLAY
		steps.WAIT_GAMEPLAY:
			# Not the menu's visibility: in a headless page the pointer-lock request of
			# main_menu.start_gameplay fails, so the menu may never hide. The warm-up covers
			# the menu's fade-out.
			if GameStatus.current_game_state == GameStatus.game_states.GAMEPLAY:
				step = steps.WALK
				last_usec = Time.get_ticks_usec()
		steps.WALK:
			if GameStatus.current_game_state != GameStatus.game_states.GAMEPLAY:
				_fail("the game left GAMEPLAY during the walk (%s)" % GameStatus.game_states.keys()[GameStatus.current_game_state])
				return
			_walk(delta)


func _walk(_delta: float) -> void:
	# Wall-clock time, not delta: the engine caps delta on a very slow frame, and the
	# walk must take the same real time however slow the drawing is.
	var now := Time.get_ticks_usec()
	var frame_ms := (now - last_usec) / 1000.0
	if walked >= WARM_UP:
		frames_ms.append(frame_ms)
	last_usec = now
	walked += frame_ms / 1000.0
	leg_time += frame_ms / 1000.0
	if leg_time >= PATH[leg][1]:
		leg += 1
		leg_time = 0.0
		print("perf: leg %d of %d done, %d frames" % [leg, PATH.size(), frames_ms.size()])
		if leg >= PATH.size():
			_finish()
			return
	_press(PATH[leg][0])


func _press(dir: Vector2) -> void:
	# The stick vector is read only in controller mode (InputController.process_gameplay_input).
	InputController.current_input_mode = InputController.input_modes.CONTROLLER
	var d := dir.normalized()
	var strengths := [maxf(-d.x, 0), maxf(d.x, 0), maxf(-d.y, 0), maxf(d.y, 0)]
	for i in MOVE_ACTIONS.size():
		if strengths[i] > 0:
			Input.action_press(MOVE_ACTIONS[i], strengths[i])
		else:
			Input.action_release(MOVE_ACTIONS[i])


func _finish() -> void:
	for a in MOVE_ACTIONS:
		Input.action_release(a)
	step = steps.DONE
	var result := stats(frames_ms)
	result["path_seconds"] = walked
	result["renderer"] = RenderingServer.get_current_rendering_method()
	result["adapter"] = RenderingServer.get_video_adapter_name()
	var text := JSON.stringify(result)
	print("perf: ", text)
	JavaScriptBridge.eval("window.dogwalkPerf = %s;" % text, true)


## Ends the run without a result the script could take for a measurement.
func _fail(why: String) -> void:
	for a in MOVE_ACTIONS:
		Input.action_release(a)
	step = steps.DONE
	var text := JSON.stringify({"error": why, "frames": frames_ms.size()})
	print("perf: FAIL ", text)
	JavaScriptBridge.eval("window.dogwalkPerf = %s;" % text, true)


## Average fps, p50, p95 and p99 frame time and the longest frame, from frame times in ms.
static func stats(frames: PackedFloat64Array) -> Dictionary:
	var n := frames.size()
	if n == 0:
		return {"frames": 0}
	var sorted := frames.duplicate()
	sorted.sort()
	var total := 0.0
	for f in frames:
		total += f
	return {
		"frames": n,
		"avg_fps": 1000.0 * n / total,
		"p50_ms": _pct(sorted, 50.0),
		"p95_ms": _pct(sorted, 95.0),
		"p99_ms": _pct(sorted, 99.0),
		"max_ms": sorted[n - 1],
	}


static func _pct(sorted: PackedFloat64Array, p: float) -> float:
	# Nearest rank: the smallest frame time that p percent of frames do not exceed.
	var rank := int(ceil(p / 100.0 * sorted.size()))
	return sorted[clampi(rank - 1, 0, sorted.size() - 1)]
