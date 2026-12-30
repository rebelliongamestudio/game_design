class_name SaveLoad
extends RefCounted

## Why the last load_game returned null: "missing", "corrupt" (the file is there and cannot be
## read as a save), "outdated" (of a version before GameState.SAVE_VERSION,
## or saved in the middle of a day of a kind no longer played, DayResolution.is_outdated) or "newer" (newer than
## GameState.SAVE_VERSION); "" after a good load. A load never writes the file.
static var last_error := ""

## Every table is written in the order its keys were added, and read back in it: a loop that follows
## that order goes on after a load as it would have (KERNEL_INTERNALS.md §8).
static func save_game(state: GameState, path: String) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_error("SaveLoad: cannot write " + path)
		return false
	f.store_string(JSON.stringify(state.to_dict(), "\t", false, true))
	return true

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
	var version := int(parsed.get("version", 1))
	if version < GameState.MIN_SAVE_VERSION:
		last_error = "outdated"
		return null
	if version > GameState.SAVE_VERSION:
		last_error = "newer"
		return null
	var state := GameState.from_dict(parsed)
	last_error = "outdated" if state.day_resolution != null and state.day_resolution.is_outdated() else ""
	return state if last_error == "" else null

static func state_hash(state: GameState) -> String:
	var canonical := JSON.stringify(state.to_dict(), "", true, true)
	return canonical.sha256_text()
