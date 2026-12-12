extends SceneTree
## Compiles every .gdshader in the project (from the godot-shaders skill, Pattern 4).
##   godot --headless --path . --script res://tests/compile_shaders.gd > shaders.log 2>&1
##   grep -nE "SHADER ERROR|Shader compilation failed" shaders.log   # no output = pass
## Headless compiles with Godot's shader compiler but does not run the GPU driver.


func _initialize() -> void:
	var paths := _find("res://", "gdshader")
	for path in paths:
		print("compiling ", path)  # a SHADER ERROR prints right after this
		var shader := load(path) as Shader
		shader.get_shader_uniform_list()  # forces the compile; load() alone is lazy
	print("Compiled %d shaders" % paths.size())
	quit(0)


func _find(dir: String, ext: String) -> PackedStringArray:
	var found := PackedStringArray()
	for file in DirAccess.get_files_at(dir):
		if file.get_extension() == ext:
			found.append(dir.path_join(file))
	for sub in DirAccess.get_directories_at(dir):
		if not sub.begins_with("."):  # skips .godot/ and other hidden folders
			found.append_array(_find(dir.path_join(sub), ext))
	return found
