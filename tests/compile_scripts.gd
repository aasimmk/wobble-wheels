extends SceneTree
## Loads every .gd script in the project with the autoloads and global classes
## registered, and fails if any of them does not compile.
##   godot --headless --path . --script res://tests/compile_scripts.gd
## Exits 1 when a script is broken; Godot prints the parse error above its
## "BROKEN" line. Loading runs no _ready() or _init().


func _initialize() -> void:
	var paths := _find("res://", "gd")
	var broken: int = 0
	for path in paths:
		var script := load(path) as Script
		if script == null or not (script.can_instantiate() or script.is_abstract()):
			broken += 1
			printerr("BROKEN ", path)
	print("Compiled %d scripts, %d broken" % [paths.size(), broken])
	quit(1 if broken > 0 else 0)


func _find(dir: String, ext: String) -> PackedStringArray:
	var found := PackedStringArray()
	if FileAccess.file_exists(dir.path_join(".gdignore")):
		return found
	for file in DirAccess.get_files_at(dir):
		if file.get_extension() == ext:
			found.append(dir.path_join(file))
	for sub in DirAccess.get_directories_at(dir):
		if not sub.begins_with("."):  # skips .godot/ and other hidden folders
			found.append_array(_find(dir.path_join(sub), ext))
	return found
