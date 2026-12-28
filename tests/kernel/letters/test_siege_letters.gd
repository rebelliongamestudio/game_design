extends GutTest
const CrownSiege := preload("res://tests/crown_siege.gd")
## What the commander writes from the king's own siege (SiegeLetters): the days that make a letter, what
## it tells, how it reaches a king who is away, and the order it offers.

var siege: CrownSiege


func before_each() -> void:
	siege = CrownSiege.new("walls")
	siege.state.king_state.x_m -= 36000   # by the town, where the letters reach him at once
	siege.besiege([siege.near, siege.far])
	siege.until_open()


func _letters() -> Array:
	return siege.state.missives.filter(func(m: Missive) -> bool: return m.kind == SiegeLetters.KIND)


func _lines(m: Missive) -> Array:
	return m.facts.map(func(f: Missive.Fact) -> String: return Msg.key_of(f.told()))


func _event(kind: String, more := {}) -> Dictionary:
	return {"kind": "siege_ours_" + kind, "town": siege.town, "day": siege.state.absolute_day()}.merged(more)


func test_the_first_letter_says_how_it_stands_before_the_town() -> void:
	var letters := _letters()
	assert_eq(letters.size(), 1, "one letter, the king being there")
	assert_eq(letters[0].title, Msg.make("letter.title.siege_camp", {"town": siege.town}))
	assert_eq(_lines(letters[0]), ["letter.siege.begun", "letter.siege.strength", "letter.siege.ways", "siege.walls.whole",
		"letter.siege.camp_state",
		"letter.siege.odds"])
	assert_true(MissiveBoard.opens_itself(letters[0]))


func test_quiet_days_make_a_letter_a_week() -> void:
	var before := _letters().size()
	var first: int = siege.record().days
	for _i: int in 14:
		siege.day()
	var weeks := siege.record().days / 7 - first / 7
	assert_eq(_letters().size() - before, weeks)
	assert_false("letter.siege.begun" in _lines(_letters()[-1]))
	assert_false(MissiveBoard.opens_itself(_letters()[-1]))


func test_the_letter_offers_the_storm_while_there_is_a_way_in() -> void:
	var letter: Missive = _letters()[0]
	assert_eq(MissiveBoard.orders_of(siege.repo, siege.state, letter).size(), 0, "no ladders and no breach")
	Siege.edit_of(siege.state, Siege.of_town(siege.state, siege.town)).breach = true
	var offers := MissiveBoard.orders_of(siege.repo, siege.state, letter)
	assert_eq(offers.size(), 1)
	assert_eq(offers[0].request.action_code, "SIEGE_ASSAULT")
	assert_eq(offers[0].error, Msg.ok())
	SiegeLetters.route(siege.repo, siege.state, [_event("breached")])
	assert_eq(_lines(_letters()[-1]), ["letter.siege.breached", "letter.siege.strength", "letter.siege.ways",
		"siege.walls.breached", "letter.siege.camp_state", "letter.siege.odds", "letter.siege.awaits_order"])


## The worst of the besiegers is what the king has to know: who runs out of food first, whose heart fails first.
func test_it_says_how_the_besiegers_are_and_what_the_engines_cost() -> void:
	var entry := Regiment.edit_of(siege.state, siege.near)
	entry.supplies = 0
	entry.morale = 23
	Siege.edit_of(siege.state, Siege.of_town(siege.state, siege.town)).alloc = {"engines": 300}
	SiegeLetters.route(siege.repo, siege.state, [_event("begin")])
	var told: Array = _letters()[-1].facts.map(func(f: Missive.Fact) -> Variant: return f.told())
	assert_has(told, Msg.make("letter.siege.camp_state", {"days": 0, "morale": 23}))
	assert_has(told, Msg.make("letter.siege.engines_cost", {"gold": SiegeLetters.engines_a_day(siege.repo, 300)}))
	assert_eq(SiegeLetters.engines_a_day(siege.repo, 300), roundi(300.0 * siege.repo.bal("siege_engine_gold") / siege.repo.bal("siege_engine_man_days")))


## No engine harms a citadel, so none is built or paid for before one.
func test_no_engines_cost_is_told_before_a_citadel() -> void:
	siege = CrownSiege.new("citadel")
	siege.state.king_state.x_m -= 36000
	siege.besiege([siege.near, siege.far])
	siege.until_open()
	Siege.edit_of(siege.state, Siege.of_town(siege.state, siege.town)).alloc = {"engines": 300}
	var told := SiegeLetters.camp_lines(siege.repo, siege.state, siege.record()).map(
		func(m: Dictionary) -> String: return Msg.key_of(m))
	assert_has(told, "letter.siege.camp_state")
	assert_does_not_have(told, "letter.siege.engines_cost")


func test_a_hosts_change_of_mode_is_no_letter_of_ours() -> void:
	var before := _letters().size()
	SiegeLetters.route(siege.repo, siege.state, [{"type": "host_mode", "host": "main", "mode": HostMind.MODE_WITHDRAW, "why": "", "day": 1}])
	assert_eq(_letters().size(), before)


func test_it_says_how_many_days_the_ladders_want() -> void:
	var id := Siege.of_town(siege.state, siege.town)
	var need := TownMilitia.works_rule(siege.repo, siege.state, siege.town).ladder_man_days
	var rec := Siege.edit_of(siege.state, id)
	rec.alloc = {"ladders": 100}
	rec.set_ladders(need - 250)
	SiegeLetters.route(siege.repo, siege.state, [_event("begin")])
	var told: Array = _letters()[-1].facts.map(func(f: Missive.Fact) -> Variant: return f.told())
	assert_true(told.any(func(line: Variant) -> bool:
		return Msg.key_of(line) == "letter.siege.ladders_days" and line["params"]["days"] == 3), str(told))


func test_a_storm_thrown_back_says_what_it_cost() -> void:
	var record := BattleRecord.new()
	record.battle_id = 7
	record.town = siege.town
	record.end_day = siege.state.absolute_day()
	record.personnel.att.dead = 120
	record.personnel.att.wounded = 80
	record.personnel.att.captured = 9
	siege.state.battle_records.append(record)
	SiegeLetters.route(siege.repo, siege.state, [_event("repulsed", {"ladders": false})])
	assert_eq(_lines(_letters()[-1]).slice(0, 2), ["letter.siege.repulsed", "letter.siege.storm_cost"])
	assert_eq((_letters()[-1].facts[1] as Missive.Fact).told()["params"], {"dead": 120, "wounded": 80, "captured": 9})
	SiegeLetters.route(siege.repo, siege.state, [_event("storm_off", {"fought": true})])
	assert_eq(_lines(_letters()[-1]).slice(0, 2), ["letter.siege.storm_broken_off", "letter.siege.storm_cost"])
	SiegeLetters.route(siege.repo, siege.state, [_event("storm_off", {"fought": false})])
	assert_eq(_lines(_letters()[-1]).slice(0, 2), ["letter.siege.storm_off", "letter.siege.strength"])


func test_each_end_has_its_own_words() -> void:
	siege.state.sieges.clear()
	for case: Array in [
			[_event("taken", {"days": 12, "sack": 0}), "siege_taken", ["letter.siege.taken"]],
			[_event("taken", {"days": 12, "sack": 40}), "siege_taken", ["letter.siege.taken", "letter.siege.sacked"]],
			[_event("taken", {"days": 12, "sack": 0, "terms": "unarmed"}), "siege_taken", ["letter.siege.taken_terms_unarmed"]],
			[_event("terms_agreed", {"days": 10, "garrison": "armed", "reason": ""}), "siege_camp", ["letter.siege.terms_agreed"]],
			[_event("terms_refused", {"days": 0, "garrison": "armed", "reason": Msg.make("siege.terms.no.walls")}), "siege_camp", ["letter.siege.terms_refused"]],
			[_event("taken", {"days": 12, "sack": 0, "yielded": 1}), "siege_taken", ["letter.siege.yielded"]],
			[_event("lifted", {"why": "recalled"}), "siege_lifted", ["letter.siege.lifted_recalled"]],
			[_event("lifted", {"why": "lost"}), "siege_lifted", ["letter.siege.lifted_over"]],
			[_event("lifted", {"why": "no unit left"}), "siege_lifted", ["letter.siege.lifted_no_one"]],
			[_event("liberated", {"why": "no unit left in the town"}), "siege_lost_again", ["letter.siege.lost_again"]]]:
		SiegeLetters.route(siege.repo, siege.state, [case[0]])
		var letter: Missive = _letters()[-1]
		assert_eq(letter.title["key"], "letter.title." + case[1])
		assert_eq(_lines(letter), case[2])
		assert_eq(MissiveBoard.opens_itself(letter), case[1] == "siege_taken", "the king is stopped for a town he has won")


func test_it_rides_to_a_king_who_is_away() -> void:
	siege.state.king_state.x_m += 60000
	siege.repo.balance["courier_base_km_per_day"] = 20.0
	var before := _letters().size()
	SiegeLetters.route(siege.repo, siege.state, [_event("repulsed", {"ladders": true})])
	assert_eq(_letters().size(), before, "not yet with him")
	var rider: Courier = siege.state.couriers.back()
	assert_eq(CourierCard.carrying_words(siege.repo, siege.state, rider),
		Msg.make("courier.carrying", {"orders": [Msg.make("courier.order.siege_letter", {"town": siege.town})]}))
	var saved := GameState.from_dict(JSON.parse_string(JSON.stringify(siege.state.to_dict())))
	assert_eq(saved.to_dict(), siege.state.to_dict(), "a save keeps the letter on the road")
	for _i: int in 8:
		if not siege.state.couriers.any(func(c: Courier) -> bool: return c.id == rider.id):
			break
		siege.day()
	var told := _letters().filter(func(m: Missive) -> bool: return "letter.siege.repulsed_ladders" in _lines(m))
	assert_eq(told.size(), 1)
	assert_gt(told[0].day, rider.issued, "dated the day it came; its first line says the day it was written")


## A war won gives the land back to the crown: nobody has lost the town he stood in.
func test_a_town_that_is_the_crowns_again_is_not_told_as_lost() -> void:
	var before := _letters().size()
	SiegeLetters.route(siege.repo, siege.state, [_event("liberated", {"why": SiegeSystem.LAND_IS_OURS})])
	assert_eq(_letters().size(), before)
