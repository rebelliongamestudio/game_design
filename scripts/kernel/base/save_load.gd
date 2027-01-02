class_name SaveLoad
extends RefCounted

## Why the last load_game returned null: "missing", "corrupt" (the file is there and cannot be
## read as a save), "outdated" (of a version before GameState._SAVE_VERSION) or "newer" (newer
## than GameState._SAVE_VERSION); "" after a good load. A load never writes the file.
static var last_error := ""


## What the head of a save tells of it, and that its end is there (`peek`).
class Peeked:
	var error := ""   ## as last_error; "" for a save that this game can read as far as its head tells
	var tick := -1    ## -1 where the head does not tell
	var day := 1


const __HEAD_BYTES := 512

## Every table is written in the order its keys were added, and read back in it: a loop that follows
## that order goes on after a load as it would have (KERNEL_INTERNALS.md §8).
## It is written beside `path` and takes its place once it is whole, so a write that fails leaves the save that was there.
static func save_game(state: GameState, path: String) -> bool:
	var part := path + ".part"
	var f := FileAccess.open(part, FileAccess.WRITE)
	if f == null:
		push_error("SaveLoad: cannot write " + path)
		return false
	var bytes := JSON.stringify(state.to_dict(), "\t", false, true).to_utf8_buffer()
	f.store_buffer(bytes)
	f.close()
	# the last of it is written as the file closes, which tells nobody that it failed: the length does
	var whole := FileAccess.get_size(part) == bytes.size()
	if whole and DirAccess.rename_absolute(part, path) == OK:
		return true
	push_error("SaveLoad: cannot write " + path)
	if not whole or FileAccess.file_exists(path):   # else the old save is gone, and this is all there is
		DirAccess.remove_absolute(part)
	return false

## The version and the date of the save at `path`, from its first lines (GameState.to_dict writes them first): for a
## list of saves, which reads none of them whole.
static func peek(path: String) -> Peeked:
	var peeked := Peeked.new()
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		peeked.error = "corrupt" if FileAccess.file_exists(path) else "missing"
		return peeked
	var head := f.get_buffer(__HEAD_BYTES).get_string_from_ascii()
	var version := __number_in(head, "version")
	if version >= 0:
		f.seek_end(-1)
	if version < 0 or f.get_8() != "}".unicode_at(0):   # not a save, or one that breaks off
		peeked.error = "corrupt"
		return peeked
	peeked.error = __version_error(version)
	peeked.tick = __number_in(head, "tick")
	peeked.day = maxi(__number_in(head, "day"), 1)
	return peeked

static func load_game(path: String) -> GameState:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		last_error = "corrupt" if FileAccess.file_exists(path) else "missing"
		push_warning("SaveLoad: cannot read " + path)
		return null
	var json := JSON.new()   # JSON.parse_string would print an engine error of its own
	if json.parse(f.get_as_text()) != OK or not json.data is Dictionary:
		last_error = "corrupt"
		push_warning("SaveLoad: corrupt save " + path)
		return null
	var parsed: Dictionary = json.data
	last_error = __version_error(int(parsed.get("version", 1)))
	return GameState._from_dict(parsed) if last_error == "" else null

static func __version_error(version: int) -> String:
	if version < GameState._MIN_SAVE_VERSION:
		return "outdated"
	return "newer" if version > GameState._SAVE_VERSION else ""

## The whole number that stands under `key` in the first lines of a save, plain or as SavedValues.encode_values writes
## one ("i12"); -1 where none does.
static func __number_in(head: String, key: String) -> int:
	var found := RegEx.create_from_string("\"%s\":\\s*(?:\"i)?(\\d+)" % key).search(head)
	return found.get_string(1).to_int() if found != null else -1

static func _state_hash(state: GameState) -> String:
	var canonical := JSON.stringify(state.to_dict(), "", true, true)
	return canonical.sha256_text()
