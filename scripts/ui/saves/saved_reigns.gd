class_name SavedReigns
extends RefCounted
## The player's saves on the disk (`Session.saves`): which there are, what the list shows of each, and where a new one
## goes. The save itself is the kernel's to write and read (`save_campaign`, `load_campaign`).
##
## A save is `reign_<n>.json` in the folder. Beside it lie what the player calls it and whose reign it is
## (`reign_<n>.cfg`) and a small picture (`reign_<n>.webp`). Both may be missing: the save is listed without them.

const PICTURE_SIZE := Vector2i(300, 168)   ## twice the row's, for a large screen
const PICTURE_QUALITY := 0.8

var folder: String
## The one save the game kept before there was a folder; listed with the others. "" for none.
var first: String


func _init(p_folder: String, p_first := "") -> void:
	folder = p_folder
	first = p_first


## Every save, the one written last on top.
func all() -> Array[SaveHead]:
	var saves := heads()
	for head in saves:
		__read_beside(head)
	return saves


## The same as their own first lines tell of them, without name, house or picture.
func heads() -> Array[SaveHead]:
	var saves: Array[SaveHead] = []
	for path in __paths():
		var peeked := SaveLoad.peek(path)
		var head := SaveHead.new()
		head.path = path
		head.tick = peeked.tick
		head.day = peeked.day
		head.saved_at = FileAccess.get_modified_time(path)
		match peeked.error:
			"outdated": head.refused = Msg.make("ui.saves.older")
			"newer": head.refused = Msg.make("ui.saves.newer")
			"corrupt": head.refused = Msg.make("ui.saves.damaged")
		saves.append(head)
	saves.sort_custom(func(a: SaveHead, b: SaveHead) -> bool:
		return a.path.naturalnocasecmp_to(b.path) > 0 if a.saved_at == b.saved_at else a.saved_at > b.saved_at)
	return saves


func is_empty() -> bool:
	return __paths().is_empty()


## Where a new save goes. Its folder is there from here on.
func new_path() -> String:
	DirAccess.make_dir_recursive_absolute(folder)
	var last := 0
	for path in __paths():
		last = maxi(last, path.get_file().trim_prefix("reign_").to_int())
	return folder.path_join("reign_%d.json" % (last + 1))


## Puts beside the save at `path` what the list shows of it. `picture`: null for none.
func describe(path: String, given_name: String, house: String, picture: Image) -> void:
	__write_words(path, given_name, house)
	__remove(__picture_of(path))
	if picture != null:
		picture.save_webp(__picture_of(path), true, PICTURE_QUALITY)


## `given_name`: "" takes the name away.
func rename(head: SaveHead, given_name: String) -> void:
	head.given_name = given_name
	__write_words(head.path, given_name, head.house)


func delete(head: SaveHead) -> void:
	for path: String in [head.path, __words_of(head.path), __picture_of(head.path)]:
		__remove(path)


func __paths() -> Array[String]:
	var paths: Array[String] = []
	if DirAccess.dir_exists_absolute(folder):
		for file in DirAccess.get_files_at(folder):
			if file.get_extension() == "json":
				paths.append(folder.path_join(file))
	if first != "" and FileAccess.file_exists(first):
		paths.append(first)
	return paths


func __read_beside(head: SaveHead) -> void:
	var words := ConfigFile.new()
	if words.load(__words_of(head.path)) == OK:
		head.given_name = str(words.get_value("save", "name", ""))
		head.house = str(words.get_value("save", "house", ""))
	if FileAccess.file_exists(__picture_of(head.path)):
		var picture := Image.new()
		if picture.load_webp_from_buffer(FileAccess.get_file_as_bytes(__picture_of(head.path))) == OK:
			head.picture = ImageTexture.create_from_image(picture)


func __write_words(path: String, given_name: String, house: String) -> void:
	var words := ConfigFile.new()
	words.set_value("save", "name", given_name)
	words.set_value("save", "house", house)
	words.save(__words_of(path))


func __words_of(path: String) -> String:
	return path.get_basename() + ".cfg"


func __picture_of(path: String) -> String:
	return path.get_basename() + ".webp"


func __remove(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
