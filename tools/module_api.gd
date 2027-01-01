extends SceneTree
## Writes what each listed subject of the kernel gives the others into tests/kernel/api/, which tests/kernel/test_module_api.gd
## holds the code to (docs/architecture/KERNEL_INTERNALS.md §1).
## Run: Godot --headless --path . -s tools/module_api.gd


func _initialize() -> void:
	var api: GDScript = load("res://tests/kernel/module_api.gd")
	DirAccess.make_dir_recursive_absolute(api.DIR)
	for subject: String in api.LISTED:
		var file := FileAccess.open(api.path_of(subject), FileAccess.WRITE)
		file.store_string(api.text_of(subject))
		file.close()
		print("wrote ", api.path_of(subject))
	quit()
