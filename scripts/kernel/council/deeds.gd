class_name Deeds
extends RefCounted
## What the king did that his councillors still speak of months later (COUNCIL_SYSTEM.md, "Deeds
## remembered"; Remarks says when and by whom). A battle, a town and a province are read from the
## records that date them: the reports he has, the towns lost and taken (TownTake), territory_log. An
## arrest, an exile and a fact of the story have no date of their own and are noted as they happen
## (CourtData.deeds).

const _BATTLE_LOST := "battle_lost"
const _BATTLE_WON := "battle_won"
const _LAND_LOST := "land_lost"
const _LAND_GAINED := "land_gained"
const IMPRISONED := "imprisoned"
const EXILED := "exiled"
## A row of templates.csv about a deed: `deed_<kind>_<who says it>`.
const _LINE := "deed_%s_"


## One thing done, and what its line may name.
class _Deed extends RefCounted:
	var id := ""       ## what tells it from every other
	var kind := ""     ## one of the above, or the story's flag
	var tick := 0      ## the month it was done
	var size := 0      ## what it weighs beside the others: the dead of a battle, else deed_size_*
	var seat := ""     ## the council seat the exiled left empty; "" for none
	var params := {}   ## the line's: `place`, `dead`, `character`

	func _init(p_id: String, p_kind: String, p_tick: int, p_size: int, p_params: Dictionary) -> void:
		id = p_id
		kind = p_kind
		tick = p_tick
		size = p_size
		params = p_params


## Writes down that `kind` was done to `about` this month; `seat` is the one it left empty.
static func note(state: GameState, kind: String, about: String, seat := "") -> void:
	state.court.note_deed(Change.Entry.of(state.tick, about, kind, "").between(seat, ""))


## A fact the story sets down is a deed when somebody has a line about it.
static func _note_flag(repo: DataRepository, state: GameState, flag: String) -> void:
	if not flag in state.court.event_state.flags \
			and repo.templates.any(func(row: TemplateLine) -> bool: return row.key.begins_with(_LINE % flag)):
		note(state, flag, flag)


## Every deed that still holds, the largest first, of two as large the newest: a town won back is
## lost no longer, and one let go sits in no cell.
static func _standing(repo: DataRepository, state: GameState) -> Array[_Deed]:
	var out := __battles(repo, state)
	out.append_array(__towns(repo, state))
	out.append_array(__provinces(repo, state))
	out.append_array(__noted(repo, state))
	out.sort_custom(func(a: _Deed, b: _Deed) -> bool:
		if a.size != b.size:
			return a.size > b.size
		return a.tick > b.tick if a.tick != b.tick else a.id < b.id)
	return out


## The battles the king has a report of, but for the small ones: a lost one weighs its own dead, a
## won one the foe's too, as few as he can be sure of.
static func __battles(repo: DataRepository, state: GameState) -> Array[_Deed]:
	var out: Array[_Deed] = []
	var heard := {}
	for report in BattleReports.received(state):
		var told := report.details
		if told == null or heard.has(told.battle_id) or told.participants.is_empty() or not told.outcome.winner in Battle.SIDES:
			continue
		heard[told.battle_id] = true
		var won := told.outcome.winner == told.participants[0].side
		var own := told.personnel.own.dead
		var dead := own + told.personnel.enemy.dead.lo if won else own
		if dead >= int(repo.bal("deed_least_dead")):
			out.append(_Deed.new("battle:%d" % told.battle_id, _BATTLE_WON if won else _BATTLE_LOST,
				Calendar.tick_of_day(told.end_day), dead, {"place": __field(repo, state, told), "dead": Msg.grouped(own)}))
	return out


## Where a battle was as people say it: the town, else the manor whose land it was.
static func _field_of(repo: DataRepository, record: BattleRecord) -> Variant:
	if record.town != "":
		return repo.burg_label(record.town)
	if record.place_x_m != null:
		var cell := MapEconomy.cell_at(repo, MapCoords.metres_to_pack(repo, Vector2i(record.place_x_m, record.place_y_m)))
		if MapManors.is_manor(repo, cell):
			return ManorPlace.label_of(repo, cell)
	return record.place


## The field of a battle the king has a report of (_field_of).
static func __field(repo: DataRepository, state: GameState, told: KingReport.Told) -> Variant:
	if told.outcome.town != "":
		return repo.burg_label(told.outcome.town)
	var record := BattleRecord.find(state, told.battle_id)
	return _field_of(repo, record) if record != null else told.place


static func __towns(repo: DataRepository, state: GameState) -> Array[_Deed]:
	var ours := repo.resolve_realm("player_realm")
	var out: Array[_Deed] = []
	for town in __towns_that_moved(repo, state):
		var taken := MapOwnership.town_holder(repo, state, town) == ours
		var log: Array = TownTake.takes(state) if taken else TownTake.losses(state)
		var day := -1
		for once: TownTake in log:
			if once.town == town:
				day = maxi(day, once.day)
		if day >= 0:
			out.append(__land(repo, _LAND_GAINED if taken else _LAND_LOST, town, day, repo.burg_label(town)))
	return out


## The towns held by arms, and those that have changed realm for it (TownPasses): the king's by conquest, or lost to him
## with their country. One that went with its whole province is told as the province.
static func __towns_that_moved(repo: DataRepository, state: GameState) -> Array[String]:
	var ours := repo.resolve_realm("player_realm")
	var out: Array[String] = []
	out.assign(state.land.occupied_towns())
	for once: TownTake in TownTake.takes(state):
		if not once.town in out and state.land.realm_of_town(once.town) == ours and LandMap.begins(repo).realm_of_town(once.town) != ours:
			out.append(once.town)
	for once: TownTake.Loss in TownTake.losses(state):
		if not once.town in out and state.land.realm_of_town(once.town) != ours \
				and state.land.province_of_town(once.town) != repo.province_of_burg(once.town):
			out.append(once.town)
	return out


## The provinces gone over to somebody else that have not come home.
static func __provinces(repo: DataRepository, state: GameState) -> Array[_Deed]:
	var ours := repo.resolve_realm("player_realm")
	var out: Array[_Deed] = []
	for province in state.land.provinces_moved():
		var moved := ChangeLog.last(state.country.territory_log, province)
		if moved != null and moved.from == ours and moved.to != ours:
			out.append(__land(repo, _LAND_LOST, province, Calendar.absolute_day(moved.tick),
				Msg.make("words.province", {"province": province})))
	return out


static func __land(repo: DataRepository, kind: String, code: String, day: int, place: Variant) -> _Deed:
	return _Deed.new("%s:%s:%d" % [kind, code, day], kind, Calendar.tick_of_day(day), int(repo.bal("deed_size_land")), {"place": place})


## Those noted in CourtData.deeds, the last time each was done.
static func __noted(repo: DataRepository, state: GameState) -> Array[_Deed]:
	var out: Array[_Deed] = []
	for entry in state.court.deeds:
		if entry != ChangeLog.last(state.court.deeds, entry.about) or not __holds(state, entry):
			continue
		var of_person := entry.kind in [IMPRISONED, EXILED]
		var deed := _Deed.new("%s:%s:%d" % [entry.kind, entry.about, entry.tick], entry.kind, entry.tick,
			int(repo.bal("deed_size_person" if of_person else "deed_size_story")), {"character": entry.about} if of_person else {})
		deed.seat = entry.from
		out.append(deed)
	return out


static func __holds(state: GameState, entry: Change.Entry) -> bool:
	match entry.kind:
		IMPRISONED:
			return FactionSystem.in_a_cell(state, entry.about)
		EXILED:
			return not FactionSystem.at_court(state, entry.about) and not MilitaryIndex.is_dead(state, entry.about)
	return entry.kind in state.court.event_state.flags
