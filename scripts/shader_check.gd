extends SceneTree
# Compiles every shader of the project, for scripts/shader-check.sh: each `.gdshader` file and
# each shader held inside a `.tres` or `.tscn` file. Godot compiles a shader only when the
# renderer is first asked about it, so this asks for its uniform list. A wrong shader prints
# "SHADER ERROR" for the renderer Godot runs with; the shell script reads those lines.
# Prints "checking <path>" before each file, on stderr like the errors, so an error is tied to
# its file; and "shader-check: done, <n> files, <m> shaders" at the end.

var _seen := {}
var _shaders := 0


func _init() -> void:
	var files: Array[String] = []
	_collect("res://", files)
	files.sort()
	for path in files:
		printerr("checking ", path)
		var res := load(path)
		if res == null:
			printerr("LOAD FAILED: ", path)
			continue
		_compile(res)
	printerr("shader-check: done, ", files.size(), " files, ", _shaders, " shaders")
	quit()


# Compiles `value` when it is a shader, and every shader it holds when it is another resource.
func _compile(value: Variant) -> void:
	if value is Array:
		for item in value:
			_compile(item)
		return
	if value is Dictionary:
		for item in value.values():
			_compile(item)
		return
	if not value is Resource or _seen.has(value):
		return
	_seen[value] = true
	if value is Shader:
		_shaders += 1
		value.get_shader_uniform_list()
		return
	if value is PackedScene:
		var state: SceneState = value.get_state()
		for node in state.get_node_count():
			for prop in state.get_node_property_count(node):
				_compile(state.get_node_property_value(node, prop))
		return
	for prop in value.get_property_list():
		if prop.usage & PROPERTY_USAGE_STORAGE:
			_compile(value.get(prop.name))


func _collect(dir_path: String, files: Array[String]) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	for sub in dir.get_directories():
		if sub.begins_with("."):
			continue
		_collect(dir_path.path_join(sub), files)
	for file in dir.get_files():
		var path := dir_path.path_join(file)
		if file.ends_with(".gdshader"):
			files.append(path)
		elif file.ends_with(".tres") or file.ends_with(".tscn"):
			if FileAccess.get_file_as_string(path).contains("[sub_resource type=\"Shader\""):
				files.append(path)
