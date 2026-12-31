class_name BattleLines
extends RefCounted
## Who holds which cell of a battle: a front of up to three files opposite the foe's, and a second
## line that shoots or waits to relieve it. Saved as `battle.ground.cells`: code -> its Battle.Cell. A unit of
## the battle with no cell waits off the field. Where a cell lies is BattleCells.


## Whether a unit's place is the second line: bows, crossbows and guns, by share of its people.
static func is_shooter(repo: DataRepository, state: GameState, code: String) -> bool:
	return BattleRanged._share(repo, state, code) >= int(repo.bal("battle_context_arm_threshold_permille"))


## Gives `side`'s empty cells to its units. `able` are those that may hold one, nearest the front
## first; a holder not among them loses its cell, every other holder keeps his. `files` are the front
## files the ground leaves open; the second line always has all three. Foot and horse take the front
## and relieve it, from the second line before off the field; shooters only when there is no other.
static func _fill(battle: Battle, side: String, files: Array[int], able: Array[String],
		shooters: Array[String]) -> void:
	var cells := battle.ground.cells
	var foes := battle.side("def" if side == "att" else "att").units
	for code: String in cells.keys():
		if not code in able and not code in foes:
			cells.erase(code)
	var foot: Array[String] = able.filter(func(code: String) -> bool: return not code in shooters)
	for file: int in files:
		if holder(battle, side, BattleCells.FRONT, file) == "":
			var next := __relief(battle, foot if not foot.is_empty() else able, file)
			if next != "":
				cells[next] = Battle.Cell.new(BattleCells.FRONT, file)
	for file: int in BattleCells._FILES:
		if holder(battle, side, BattleCells.SECOND, file) == "":
			var next := __unplaced(battle, able)
			if next != "":
				cells[next] = Battle.Cell.new(BattleCells.SECOND, file)


## The units of `side` still on their way to a line take the files that line gave them in the order in
## which they come, so nobody crosses a friend: `across` tells how far each stands along the front, the
## way the files run. Two at the same place keep their files, and so does a unit that stands in its cell.
static func _in_order(battle: Battle, side: String, across: Dictionary) -> void:
	for line: int in [BattleCells.FRONT, BattleCells.SECOND]:
		var coming: Array = []
		var files: Array[int] = []
		for code: String in battle.side(side).units:
			var cell := cell_of(battle, code)
			if cell != null and cell.line == line and not battle.ground.formed_day.has(code):
				coming.append([across[code], cell.file, code])
				files.append(cell.file)
		coming.sort()
		files.sort()
		for i: int in coming.size():
			battle.ground.cells[coming[i][2]] = Battle.Cell.new(line, files[i])


## The unit that steps up into the front of `file`: the second line's nearest by file (ties: the
## lower file), else the first with no cell; "" when there is none.
static func __relief(battle: Battle, units: Array[String], file: int) -> String:
	var best := ""
	var best_key: Array = []
	for code: String in units:
		var cell := cell_of(battle, code)
		if cell == null or cell.line != BattleCells.SECOND:
			continue
		var key := [absi(cell.file - file), cell.file]
		if best == "" or key < best_key:
			best = code
			best_key = key
	return best if best != "" else __unplaced(battle, units)


static func __unplaced(battle: Battle, units: Array[String]) -> String:
	for code: String in units:
		if cell_of(battle, code) == null:
			return code
	return ""


## The cell `code` holds; null when it waits off the field.
static func cell_of(battle: Battle, code: String) -> Battle.Cell:
	return battle.ground.cells.get(code) if battle != null else null


## Whether `code` holds a cell of the front.
static func _in_front(battle: Battle, code: String) -> bool:
	var cell := cell_of(battle, code)
	return cell != null and cell.line == BattleCells.FRONT


## The unit of `side` holding a cell, "" when it is empty.
static func holder(battle: Battle, side: String, line: int, file: int) -> String:
	for code: String in battle.side(side).units:
		var cell := cell_of(battle, code)
		if cell != null and cell.line == line and cell.file == file:
			return code
	return ""


## The foe face to face with a front unit; "" for one in the second line or with nobody opposite.
static func opposite(battle: Battle, code: String) -> String:
	if not _in_front(battle, code):
		return ""
	var other := "def" if code in battle.att.units else "att"
	return holder(battle, other, BattleCells.FRONT, cell_of(battle, code).file)


## Whether a front unit can be struck on the flank: it stands at an end of its line or beside an
## empty cell.
static func _open_side(battle: Battle, code: String) -> bool:
	if not _in_front(battle, code):
		return false
	var file := cell_of(battle, code).file
	var side := "att" if code in battle.att.units else "def"
	return [-1, 1].any(func(beside: int) -> bool:
		return holder(battle, side, BattleCells.FRONT, file + beside) == "")


static func _release(battle: Battle, code: String) -> void:
	battle.ground.cells.erase(code)
