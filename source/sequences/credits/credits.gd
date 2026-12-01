extends Control

class_name Credits
const sequence_name := "Credits"

enum sequence_states {
	PRE,
	SCROLL,
	END
}

# sequencing
var sequence_state := 0
var sequence_init = {
	sequence_states.SCROLL : seq_scroll_init,
	sequence_states.END : seq_end_init,
}
var sequence_process = {
	sequence_states.SCROLL : seq_scroll_process,
}

var video_player : VideoStreamPlayer
var credits_start_timer : Timer

## The web build's late pack: the making-of video and the credits music (scripts/web/packs.gd).
const LATE_PACK := "ending"
const VIDEO := "res://assets/videos/credits_making_of.ogv"
const CREDITS_MUSIC := "res://assets/music/OUTRO.ogg"
var loading_label : Label

@export var slide_stack : Node


func _ready():
	Context.sequence_credits = self
	print('Initialize Credits')
	init_credits()
	start()
	size = Vector2i(3840,2160)

func _process(delta: float) -> void:
	if sequence_state in sequence_process.keys():
		sequence_process[sequence_state].call()
	
	if Context.menu_ui.pause_menu.visible:
		self.modulate = Color(1,1,1,.5)
	else:
		self.modulate = Color(1,1,1,1)

func advance_sequence():
	sequence_state += 1
	print("Advancing %s sequence: %d (%s)" % [sequence_name, sequence_state, sequence_states.keys()[sequence_state]])
	sequence_init[sequence_state].call()

func start():
	print('Starting Credits')
	if Context.debug.skip_credits:
		stop()
		return
	
	# On the web the video and the credits music arrive in a late pack: wait on the first
	# screen, while the outro filler clip plays on. Elsewhere there is no loader to wait for.
	var loader := PackLoader.pending(get_tree(), LATE_PACK)
	if loader != null:
		# Hide the main menu first, as below: its Credits button must not start a second credits
		# sequence while this one waits.
		Context.menu_ui.main_menu.hide()
		await wait_for_late_pack(loader)
	use_late_pack()
	
	get_tree().paused = true
	Context.background_elements_ui.making_of.show()
	video_player.play()
	
	Context.menu_ui.main_menu.hide()
	#show()
	hide()
	
	GameStatus.current_game_state = GameStatus.game_states.CREDITS
	advance_sequence()

func stop():
	print('Exiting Credits')
	
	get_tree().paused = false
	Context.menu_ui.main_menu.show()
	hide()
	
	GameStatus.current_game_state = GameStatus.game_states.MAIN_MENU
	
	InputController.mouse_vector = Vector2.ZERO
	GameStatus.call_deferred("reset_state")
	get_tree().call_deferred('reload_current_scene')
	
	video_player.queue_free()
	credits_start_timer.stop()
	self.queue_free()
	
func init_credits():
	
	# Create video player
	video_player = VideoStreamPlayer.new()
	video_player.name = "MakingOfVideo"
	Context.background_elements_ui.video_container.add_child(video_player)
	video_player.owner = owner
	
	# The stream is set in use_late_pack: on the web the video arrives in a late pack.
	video_player.expand = true
	
	credits_start_timer = Timer.new()
	credits_start_timer.name = "TextTimer"
	add_child(credits_start_timer)
	credits_start_timer.owner = owner
	credits_start_timer.wait_time = 5.0

## Shows the first screen with a loading line until the late pack is mounted. The tree is not
## paused here: the loader fetches the pack in the background.
func wait_for_late_pack(loader : PackLoader) -> void:
	print('Credits wait for the %s pack' % LATE_PACK)
	loading_label = Label.new()
	loading_label.name = "LoadingCredits"
	loading_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	loading_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	loading_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	loading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(loading_label)
	var title := get_node_or_null("TITLE") as Label
	if title:
		title.show()
	show()
	var update := func(_done : int, _total : int) -> void:
		loading_label.text = "Loading the credits… %d of %d MB" % [
			loader.fetched_bytes(LATE_PACK) / 1048576, loader.pack_bytes(LATE_PACK) / 1048576]
	update.call(0, 0)
	loader.progress.connect(update)
	await loader.wait_for(LATE_PACK)
	loader.progress.disconnect(update)
	loading_label.queue_free()
	loading_label = null
	if title:
		title.hide()
	hide()

## Puts the video on the player and, where the web build's copy swapped it for the filler,
## the credits music back on the music manager's `credits` clip.
func use_late_pack() -> void:
	video_player.stream = load(VIDEO)
	if Context.music_manager == null:
		return
	var music := Context.music_manager.stream as AudioStreamInteractive
	if music == null:
		return
	for i in music.clip_count:
		if music.get_clip_name(i) == &"credits":
			var current := music.get_clip_stream(i)
			if current == null or current.resource_path != CREDITS_MUSIC:
				music.set_clip_stream(i, load(CREDITS_MUSIC))

## sequence logic
	
func seq_scroll_init():
	video_player.play()
	credits_start_timer.start()
	credits_start_timer.timeout.connect(
		func():
			credits_start_timer.stop()
			slide_stack.play()
			show()
			slide_stack.slides_done.connect(advance_sequence)
	)

func seq_scroll_process():
	print("credits are scrolling")

func seq_end_init():
	slide_stack.slides_done.disconnect(advance_sequence)
	stop()
