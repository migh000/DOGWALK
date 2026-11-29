extends Node
## Unit tests for the V-Sync setting in the Settings autoload (issue #12).


func _ready() -> void:
	unit_tests_vsync()


## V-Sync is a Graphics setting, on by default, kept in settings.cfg only when off.
func unit_tests_vsync() -> void:
	print("Starting tests of unit_tests_vsync():")

	assert("vsync" in Settings.settings_dict["Graphics"])
	assert(Settings.settings_defaults["Graphics"]["vsync"] == true)
	assert(Settings.vsync == Settings.config.get_value("Graphics", "vsync", true))

	# Keep the player's own choice: the store calls below write user://settings.cfg.
	var stored = Settings.config.get_value("Graphics", "vsync", true)

	Settings.apply("vsync", false, true)
	assert(Settings.vsync == false)
	assert(Settings.config.get_value("Graphics", "vsync", true) == false)

	Settings.apply("vsync", true, true)
	assert(Settings.vsync == true)
	assert(not Settings.config.has_section_key("Graphics", "vsync"))

	Settings.apply("vsync", stored, true)

	print("All unit_tests_vsync() tests successful!")
