extends GutTest
## Deeds: what the king did that his councillors can still speak of (COUNCIL_SYSTEM.md, "Deeds
## remembered"), read from the records that date it or noted as it happens, and only while it holds.

const SuiteData := preload("res://tests/suite_data.gd")
const ANSEL := "char_player_ansel_harrow"
const CASSIAN := "char_prophet_cassian"
const FIELD := "Rushy Ford"

var data: DataRepository
var s: GameState


func before_all() -> void:
	data = SuiteData.repo()


func before_each() -> void:
	s = SuiteData.campaign(data, 7)
	s.tick = 10


## The king has a report of a battle: who won it for whom, and the dead.
static func report(state: GameState, id: int, won: bool, own_dead: int, foes_dead := 0, winner := "") -> void:
	var told := KingReport.Told.new()
	told.battle_id = id
	told.end_day = Calendar.absolute_day(state.tick, 5)
	told.place = FIELD
	var unit := BattleRecord.Participant.new()
	unit.side = "def"
	told.participants.append(unit)
	told.outcome.winner = winner if winner != "" else "def" if won else "att"
	told.personnel.own.dead = own_dead
	told.personnel.enemy.dead.lo = foes_dead
	told.personnel.enemy.dead.hi = foes_dead * 2
	var sent := KingReport.new()
	sent.battle_id = id
	sent.details = told
	state.battle_reports.append(sent)


func __kinds() -> Array:
	return Deeds.standing(data, s).map(func(d: Deeds.Deed) -> String: return d.kind)


func __town(realm: String) -> String:
	for code: String in data.burgs:
		if data.burgs[code].kingdom_code == data.resolve_realm(realm):
			return code
	return ""


func __occupy(town: String, by: String, from: String) -> void:
	s.occupations[town] = Occupation.make(town, data.resolve_realm(by), data.resolve_realm(from), "", "", "", s.absolute_day(), {})


func test_a_battle_the_king_has_heard_of() -> void:
	report(s, 1, false, 410)
	report(s, 2, true, 30, 200)
	var deeds := Deeds.standing(data, s)
	assert_eq(__kinds(), [Deeds.BATTLE_LOST, Deeds.BATTLE_WON])
	assert_eq([deeds[0].tick, deeds[0].size, deeds[1].size], [10, 410, 230])
	assert_eq(deeds[0].params, {"place": FIELD, "dead": Msg.grouped(410)})


func test_a_skirmish_and_a_battle_nobody_won_are_no_deed() -> void:
	report(s, 1, false, int(data.bal("deed_least_dead")) - 1, 900)
	report(s, 2, false, 500, 0, "neither")
	assert_eq(__kinds(), [])


func test_a_battle_without_a_report_is_not_known() -> void:
	var record := BattleRecord.new()
	record.battle_id = 4
	record.end_day = s.absolute_day()
	record.outcome = BattleRecord.Outcome.new()
	record.outcome.winner = "att"
	record.personnel.def.dead = 400
	var unit := BattleRecord.Participant.new()
	unit.side = "def"
	unit.realm = data.resolve_realm("player_realm")
	record.participants.append(unit)
	s.battle_records.append(record)
	assert_eq(__kinds(), [])


func test_two_reports_of_a_battle_are_one_deed() -> void:
	report(s, 1, false, 410)
	report(s, 1, false, 410)
	assert_eq(__kinds(), [Deeds.BATTLE_LOST])


func test_a_town_lost_is_a_deed_until_it_is_won_back() -> void:
	var town := __town("player_realm")
	s.town_losses.append(TownTake.Loss.lost(town, "raid_main", s.absolute_day()))
	assert_eq(__kinds(), [], "nobody holds it any more")
	__occupy(town, "raider_realm", "player_realm")
	assert_eq(__kinds(), [Deeds.LAND_LOST])
	assert_eq(Deeds.standing(data, s)[0].params, {"place": data.burg_label(town)})
	s.occupations.erase(town)
	assert_eq(__kinds(), [])


func test_a_town_taken() -> void:
	var town := __town("raider_realm")
	__occupy(town, "player_realm", "raider_realm")
	s.town_takes.append(TownTake.make(town, s.absolute_day()))
	assert_eq(__kinds(), [Deeds.LAND_GAINED])


func test_a_province_gone_over_is_a_deed_until_it_comes_home() -> void:
	var ours := data.resolve_realm("player_realm")
	var province := MapOwnership.provinces_of(data, s, ours)[0]
	MapOwnership.set_owner(data, s, province, data.resolve_realm("rebel_realm"), "a test")
	assert_eq(__kinds(), [Deeds.LAND_LOST])
	assert_eq(Deeds.standing(data, s)[0].params["place"], Msg.make("words.province", {"province": province}))
	MapOwnership.set_owner(data, s, province, ours, "a test")
	assert_eq(__kinds(), [])


func test_one_put_in_a_cell_until_he_is_let_go() -> void:
	CrownOrders.of(data, s, ActionRequest.make(Punishments.ORDER, {"mode": Punishments.IMPRISON}, ANSEL)).carry_out()
	assert_eq(__kinds(), [Deeds.IMPRISONED])
	assert_eq(Deeds.standing(data, s)[0].params, {"character": ANSEL})
	CrownOrders.of(data, s, ActionRequest.make(Punishments.FREE, {}, ANSEL)).carry_out()
	assert_eq(__kinds(), [])


func test_one_the_story_puts_in_a_cell() -> void:
	EventEffects.apply("leave_court:%s:gone; hold:%s:held" % [CASSIAN, CASSIAN], s, data)
	assert_eq(__kinds(), [Deeds.IMPRISONED])


## Held at court under the king's eye is no cell.
func test_a_hostage_at_court_is_no_deed() -> void:
	EventEffects.apply("hold:char_aymer:held", s, data)
	assert_eq(__kinds(), [])


func test_an_exile_leaves_an_empty_seat() -> void:
	(s.characters[ANSEL] as Character).seat = "chaplain"
	CrownOrders.of(data, s, ActionRequest.make(Punishments.ORDER, {"mode": Punishments.EXILE}, ANSEL)).carry_out()
	assert_eq(__kinds(), [Deeds.EXILED])
	assert_eq(Deeds.standing(data, s)[0].seat, "chaplain")
	var dead := s.copy()
	EventEffects.apply("die:%s:a fever" % ANSEL, dead, data)
	assert_eq(Deeds.standing(data, dead).size(), 0, "the dead write no letters")
	EventEffects.apply("return_court:%s:called home" % ANSEL, s, data)
	assert_eq(__kinds(), [])


## Only a fact somebody has a line about, and only the first time it is set down.
func test_the_wax_money_stopped() -> void:
	EventEffects.apply("flag:wax_stopped; flag:nora_west", s, data)
	s.tick += 1
	EventEffects.apply("flag:wax_stopped", s, data)
	assert_eq(__kinds(), ["wax_stopped"])
	assert_eq(Deeds.standing(data, s)[0].tick, 10)


func test_the_largest_first_and_of_two_the_newest() -> void:
	report(s, 1, false, 300)
	s.tick += 1
	report(s, 2, false, 300)
	report(s, 3, false, 410)
	assert_eq(Deeds.standing(data, s).map(func(d: Deeds.Deed) -> String: return d.id), ["battle:3", "battle:2", "battle:1"])


## Both logs come back as they were, and a save with nothing in them has no key for them.
func test_the_save() -> void:
	assert_false(s.to_dict().has("deeds") or s.to_dict().has("remarks"))
	Deeds.note(s, Deeds.EXILED, ANSEL, "chaplain")
	var said := Change.Entry.of(10, "battle:1", Deeds.BATTLE_LOST, Msg.make("words.person", {"character": ANSEL}))
	said.source = "char_marshal"
	ChangeLog.add(s.remarks, said)
	var back := GameState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	assert_eq(StateRecord.save_list(back.deeds), StateRecord.save_list(s.deeds))
	assert_eq(StateRecord.save_list(back.remarks), StateRecord.save_list(s.remarks))
	assert_eq(back.to_dict(), s.to_dict())
