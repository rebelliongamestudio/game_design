extends GutTest
## `kernel.war_room` (WarRoomAnswers, docs/architecture/KERNEL_INTERFACE.md §6): what the table asks is what
## the kernel's rules hold of the crown's units, in the same order, and nothing of anybody else's.

const SuiteData := preload("res://tests/suite_data.gd")

var k: Kernel
var ours: Array[String] = []


func before_each() -> void:
	k = Kernel.new(SuiteData.repo())
	__run(&"adopt_state", [SuiteData.campaign(k.data, 42)])
	ours = []
	for unit in k.units.of_realm(k.data.resolve_realm("player_realm")):
		ours.append(unit.regiment_code)


func __run(kind: StringName, args: Array = []) -> void:
	k.post(kind, args)
	k.step()


static func __rows(pieces: Array[WarRoomAnswers.Piece]) -> Array:
	return pieces.map(func(p: WarRoomAnswers.Piece) -> Dictionary:
		return {"code": p.code, "at": p.at, "naval": p.naval, "sheet": p.sheet})


## Every sheet, where the kernel has the units and where the map draws one of them further on.
func test_the_pieces_are_the_rules_own_in_their_order() -> void:
	var moved := {ours[0]: k.units.position_of(ours[0]) + Vector2(6.0, 2.0)}
	for drawn: Dictionary in [{}, moved]:
		var all := k.war_room.pieces(drawn)
		assert_eq(__rows(all), WarRoom.pieces(k.data, k.state, drawn))
		assert_eq(all.size(), ours.size(), "every unit of the crown's, and no other")
		for sheet: Dictionary in WarSheets.series(k.data):
			var index := int(sheet["index"])
			var parts := WarRoom.partition(k.data, k.state, index, drawn)
			var split := k.war_room.split_by(index, drawn)
			assert_eq([__rows(split.on), __rows(split.off)], [parts["on"], parts["off"]], "sheet %d" % index)
			assert_eq(__rows(k.war_room.pieces_on(index, drawn)), parts["on"], "sheet %d" % index)
		for code in ours:
			assert_eq(k.war_room.place_of(code, drawn), drawn.get(code, k.units.position_of(code)), code)


func test_what_stands_by_a_piece() -> void:
	for code in ours:
		assert_eq(k.war_room.tag_of(code), WarRoom.tag_text(k.data, k.state, code), code)
		assert_eq(k.war_room.figures_of(code), WarFolio.figures(k.data, k.state, code), code)
		assert_null(k.war_room.pennant_of(code), code)


## A march rides, is countermanded, and is received: the pennant says each.
func test_the_pennant_of_a_march() -> void:
	var code := ""
	for each in ours:
		var to := k.units.position_of(each) + Vector2(20.0, 0.0)
		k.post(&"try_execute", [ActionRequest.make("ARMY_MARCH", {"regiment": each, "x": to.x, "y": to.y})])
		k.step()
		if k.couriers.riding_march(each) != null:
			code = each
			break
	assert_ne(code, "", "a march rides")
	__same_pennant(code, "riding")
	__run(&"try_execute", [ActionRequest.make("ARMY_GARRISON", {"regiment": code})])
	__same_pennant(code, "countermanded")
	__run(&"fixture", [func(s: GameState) -> void:
		s.post.couriers.clear()
		ArmyRoute.set_march(k.data, s, code, Units.place_of(k.data, s, code) + Vector2(20.0, 0.0))])
	__same_pennant(code, "received")


func __same_pennant(code: String, status: String) -> void:
	var pennant := k.war_room.pennant_of(code)
	assert_not_null(pennant, status)
	assert_eq({"at": pennant.at, "status": pennant.status, "issued": pennant.issued},
		WarRoom.pennant_of(k.data, k.state, code))
	assert_eq(pennant.status, status)


## A foe on the march, with a record of its own: its place, its way and its strength stay hidden.
func test_a_foreign_unit_is_no_piece() -> void:
	var foe := ""
	for unit: Unit in ArmySystem.roster(k.data, k.state).values():
		if not unit.is_naval and unit.regiment_code not in ours:
			foe = unit.regiment_code
			break
	__run(&"fixture", [func(s: GameState) -> void:
		ArmyRoute.set_march(k.data, s, foe, Units.place_of(k.data, s, foe) + Vector2(20.0, 0.0))])
	for code: String in [foe, "nobody"]:
		assert_eq(k.war_room.place_of(code), WarRoomAnswers.NOWHERE, code)
		assert_null(k.war_room.pennant_of(code), code)
		assert_eq(k.war_room.tag_of(code), "", code)
		assert_eq(k.war_room.figures_of(code), 0, code)
	assert_false(k.war_room.pieces().any(func(p: WarRoomAnswers.Piece) -> bool: return p.code == foe))


## Foreign men are where a report told of them, and nowhere before it.
func test_the_hints_are_what_the_reports_told() -> void:
	assert_eq(k.war_room.hints().size(), 0, "no report")
	assert_null(k.war_room.hint_of("h400_300"))
	__run(&"fixture", [func(s: GameState) -> void: __report(s, Vector2(400, 300))])
	var hints := k.war_room.hints()
	assert_eq(hints.map(func(h: WarRoomAnswers.Hint) -> Array: return [h.id, h.at]),
		WarRoom.intel_hints(k.data, k.state).map(func(h: Dictionary) -> Array: return [h["id"], h["at"]]))
	assert_eq(hints.size(), 1)
	assert_eq(k.war_room.hint_of(hints[0].id).at, Vector2(400, 300))


## The riders as they are, and what moves on the sheet moves the key.
func test_what_the_king_was_told_is_inked() -> void:
	var before := k.war_room.told_key()
	var town: Burg = k.data.burgs.values()[0]
	__run(&"fixture", [func(s: GameState) -> void:
		CourierSystem.dispatch_spy(k.data, s, town.at)
		__report(s, Vector2(400, 300))])
	assert_ne(k.war_room.told_key(), before)
	var rides := k.war_room.rides()
	assert_eq(rides.size(), k.state.post.couriers.size())
	assert_true(rides[0].is_spy)
	assert_eq(rides[0].road.size(), k.state.post.couriers[0].path.size() + 1)
	assert_eq(rides[0].road[0], MapCoords.metres_to_pack(k.data, k.state.post.couriers[0].at()))
	assert_eq(k.war_room.armies_of_others().size(), 0, "not outside DEV MODE")


func test_the_hazards_he_knows_of() -> void:
	var shown: Array = Hazards.active_ids(k.state).filter(func(id: String) -> bool: return Hazards.shown(k.data, k.state, id))
	var hazards := k.war_room.hazards()
	assert_gt(shown.size(), 0)
	assert_eq(hazards.map(func(h: WarRoomAnswers.KnownHazard) -> Array: return [h.kind, h.label, h.cells, h.months_left]),
		shown.map(func(id: String) -> Array:
			var h := k.state.country.hazards[id]
			return [h.kind, h.label, h.cells, h.months_left(k.state)]))


## The slips and the folio say of the crown's units what the rules say, and by a foreign unit's code only what
## the ground is, or what he was told.
func test_the_slips_and_the_folio() -> void:
	var foe := ""
	for unit: Unit in ArmySystem.roster(k.data, k.state).values():
		if not unit.is_naval and unit.regiment_code not in ours:
			foe = unit.regiment_code
			break
	for town: Burg in k.data.burgs.values().slice(0, 5):
		var plain := WarGround.lines(k.data, WarGround.reading(k.data, k.state, town.at, ""))
		assert_eq(k.war_room.ground_lines(town.at), plain)
		assert_eq(k.war_room.ground_lines(town.at, foe), plain, "nothing of the foreign unit")
		assert_eq(k.war_room.ground_lines(town.at, ours[0]),
			WarGround.lines(k.data, WarGround.reading(k.data, k.state, town.at, ours[0])))
		assert_eq(k.war_room.supposed_lines("infantry", 800, WarPlans.UNKNOWN, town.at, ours[0]),
			WarGround.plan_lines(k.data, WarGround.plan_reading(k.data, k.state, "infantry", 800, WarPlans.UNKNOWN, town.at, ours[0])))
		assert_eq(k.war_room.side_at(town.at, WarPlans.UNKNOWN), WarGround.side_at(k.data, k.state, town.at, WarPlans.UNKNOWN))
	assert_eq(k.war_room.sides(), WarGround.sides(k.data, k.state))
	for code in ours.slice(0, 6):
		assert_eq(k.war_room.slip_of(code), WarPieceSlip.lines(k.data, WarPieceSlip.reading(k.data, k.state, [code])), code)
		assert_gt(k.war_room.slip_of(code).size(), 0, code)
		assert_eq(k.war_room.brief_of(code), WarFolio.brief(k.data, k.state, code), code)
		assert_eq(WarFolioPage.of(k.war_room.sections_of(code)), WarFolioPage.of(WarFolio.sections(k.data, k.state, code)), code)
		assert_eq(k.war_room.arms_of(code), WarFolio.arms_of(k.data, k.state, code), code)
	assert_eq(k.war_room.slip_of(foe), WarPieceSlip.lines(k.data, []))
	assert_eq(k.war_room.arms_of(foe), [])
	assert_eq(k.war_room.brief_of(foe)["rows"].size(), 1, "his strength in a word")


func __report(s: GameState, at: Vector2) -> void:
	var facts: Array[Missive.Fact] = [Missive.Span.new("troops_foreign", "Foreign men", 800, 1200)]
	MissiveLog.add(k.data, s, Missive.new("spy", "credible", 50, MapTarget.point(at), "Spy report", facts))
