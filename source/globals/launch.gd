extends Node

## The web build starts in a boot scene that fetches the game's packs (web_boot.tscn). The
## logos go on the game's scene, once the boot scene has opened it.
const WEB_BOOT := "res://source/globals/web_boot.tscn"


func _ready() -> void:
	while get_tree().current_scene == null or get_tree().current_scene.scene_file_path == WEB_BOOT:
		await get_tree().process_frame
	get_tree().current_scene.add_child(preload("res://source/user_interface/launch_logos.tscn").instantiate())
