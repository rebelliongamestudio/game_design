class_name WarRoomAnswers
extends KernelAnswers
## What the kernel answers about the WAR ROOM's table (docs/architecture/KERNEL_INTERFACE.md §6):
## `kernel.war_room`: the pieces that stand on it, their pennants and tags, and where the king has been told
## of foreign men. The rules are WarRoom's.
##
## Only the crown's own units are pieces here. By a foreign unit's code there is nothing to learn: it stands
## _NOWHERE, under no pennant and with no tag. What is known of foreign men is `hints`, from the letters
## that came in.

## Where a unit stands that is no piece of the table's: off every sheet.
const _NOWHERE := Vector2(-1, -1)

## A courier or a spy of the crown's on his way.
class Ride:
	var road := PackedVector2Array()   ## pack px: where he is, then what lies before him
	var is_spy := false

## A plague, a flood or the like that the king knows of.
class KnownHazard:
	var kind := ""               ## a row of hazard_kinds.csv
	var label: Variant = ""      ## a message
	var cells: Array[int] = []
	var months_left := -1        ## -1 for one with no end

## Every piece, by code. `drawn` (code -> pack px) is where the 3D map draws them; one it does not name stands
## where the kernel has it.
func pieces(drawn := {}) -> Array[WarRoom.Piece]:
	return WarRoom._pieces(_repo, _state(), drawn)


## The pieces on `sheet` and those off it: a sheet's index, or what several laid together make
## (WarSheets.union).
func split_by(sheet: Variant, drawn := {}) -> WarRoom.Split:
	return WarRoom._partition(_repo, _state(), sheet, drawn)


## The pieces on `sheet` alone.
func pieces_on(sheet: Variant, drawn := {}) -> Array[WarRoom.Piece]:
	return WarRoom._on_sheet(_repo, _state(), sheet, drawn)


## Where the crown's unit stands, `drawn` first.
func place_of(code: String, drawn := {}) -> Vector2:
	var unit := __ours(code)
	return WarRoom._believed_position(_repo, _state(), unit, drawn) if unit != null else _NOWHERE


## The pennant of the unit's march, null for none.
func pennant_of(code: String) -> WarRoom.Pennant:
	return WarRoom._pennant_of(_repo, _state(), code) if __ours(code) != null else null


## The slip beside the unit's piece: its men and its stores, a text or a message.
func tag_of(code: String) -> Variant:
	return WarRoom._tag_text(_repo, _state(), code) if __ours(code) != null else ""


## How many figures stand for the unit on its base: fewer as it loses men.
func figures_of(code: String) -> int:
	return WarFolio._figures(_repo, _state(), code) if __ours(code) != null else 0


## Every place a report told of foreign men, the newest report of each.
func hints() -> Array[WarRoom.Hint]:
	return WarRoom._intel_hints(_repo, _state())


## The hint `id`, null once no report stands for it.
func hint_of(id: String) -> WarRoom.Hint:
	for hint in hints():
		if hint.id == id:
			return hint
	return null




# --- Slips and pages, in lines ------------------------------------------------------

## What the ground at `at` (pack px) is, as the lines of a slip (WarGround._lines); with one of the crown's
## units, what it is to that unit.
func ground_lines(at: Vector2, code := "") -> Array[SlipLine]:
	return WarGround._lines(_repo, WarGround._reading(_repo, _state(), at, __mine(code)))


## The same for a piece the king supposes there: `heads` men of `arm` on `side`, against his own unit `code`.
func supposed_lines(arm: String, heads: int, side: String, at: Vector2, code := "") -> Array[SlipLine]:
	return WarGround._plan_lines(_repo, WarGround._plan_reading(_repo, _state(), arm, heads, side, at, __mine(code)))


## The sides a supposed piece may take: the realms in play but the crown, then WarPlans.UNKNOWN.
func sides() -> Array[String]:
	var out: Array[String] = []
	out.assign(WarGround._sides(_repo, _state()))
	return out


## The side a supposed piece at `at` most likely takes: who holds the land, else `last`.
func side_at(at: Vector2, last: String) -> String:
	return WarGround._side_at(_repo, _state(), at, last)


## The slip of a piece: the crown's unit and its figures where it stands, in lines (WarPieceSlip._lines).
func slip_of(code: String) -> Array[SlipLine]:
	return WarPieceSlip._lines(_repo, WarPieceSlip._reading(_repo, _state(), [code] if __ours(code) != null else []))


## The folio's first page of a unit (WarFolio._brief), and its sections (WarFolio._sections). Of
## one the king does not know in full they say no more than he was told.
func brief_of(code: String) -> WarFolio.Brief:
	return WarFolio._brief(_repo, _state(), code)


func sections_of(code: String) -> Array[WarFolio.Section]:
	return WarFolio._sections(_repo, _state(), code)


## The arms of the crown's unit with their men (WarFolio._arms_of).
func arms_of(code: String) -> Dictionary[String, int]:
	if __ours(code) == null:
		return {}
	return WarFolio._arms_of(_repo, _state(), code)


# --- What the king has been told, inked over the sheet ------------------------------

## Moves when anything the ink of the news shows has moved: a change key (KERNEL_INTERFACE.md §6.3).
func told_key() -> int:
	var state := _state()
	var riders := CourierSystem.riders(state).map(func(c: Courier) -> Array: return [c.id, c.at()])
	return hash([state.get_instance_id(), state.absolute_day(), riders, MissiveLog.last_id(state), StateRecord.revision_of(state.force.regiments),
		state.land.houses_revision, state.land.manors_revision, state.country.hazards_revision, state.country.hazards.size(), state.land.forage_revision,
		DevMode.on, StateRecord.revision_of(state.force.foes) if DevMode.on else 0])


## The crown's riders on the road, spies among them.
func rides() -> Array[Ride]:
	var out: Array[Ride] = []
	for courier in CourierSystem.riders(_state()):
		var ride := Ride.new()
		ride.road.append(MapCoords.metres_to_pack(_repo, courier.at()))
		for point: Array in courier.path:
			ride.road.append(MapCoords.metres_to_pack(_repo, Vector2i(int(point[0]), int(point[1]))))
		ride.is_spy = courier.is_spy()
		out.append(ride)
	return out


## The hazards that hold now and that he knows of, by id.
func hazards() -> Array[KnownHazard]:
	var state := _state()
	var out: Array[KnownHazard] = []
	for id: String in Hazards.active_ids(state):
		if not Hazards.shown(_repo, state, id):
			continue
		var hazard := KnownHazard.new()
		hazard.kind = state.country.hazards[id].kind
		hazard.label = state.country.hazards[id].label
		hazard.cells = state.country.hazards[id].cells.duplicate()
		hazard.months_left = state.country.hazards[id].months_left(state)
		out.append(hazard)
	return out


## In DEV MODE the armies that are not the crown's, where they are; none while it is off.
func armies_of_others() -> Array[DevTruth.Army]:
	return DevTruth._armies_of_others(_repo, _state())

## `code` when the unit is the crown's, else "".
func __mine(code: String) -> String:
	return code if code != "" and __ours(code) != null else ""


func __ours(code: String) -> Unit:
	var unit := Units.row(_repo, code, _state())
	return unit if unit != null and unit.kingdom_code == _repo.resolve_realm("player_realm") else null
