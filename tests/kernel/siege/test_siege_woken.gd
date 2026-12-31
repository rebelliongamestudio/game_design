extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")
## A foreign town's standing roster units
## wake as its defenders when a siege opens and go back with their losses once out of sight; the
## enemy weighs the militia an empty town would raise, and besieges an empty
## town instead of raiding it (RAID only for a plain manor).

var repo: DataRepository


func before_each() -> void:
	repo = SuiteData.repo()


## --- helpers ----------------------------------------------------------------

## Kingdom `k`'s land roster units with no state, on `town`'s seat or camped by
## it, in code order (the town's standing roster units).
func _standing(s: GameState, town: String, k: String) -> Array:
	var out: Array = []
	for c: String in s.force.army_roster:
		var r: Unit = s.force.army_roster[c]
		if r.kingdom_code != k or s.force.foes.has(c) or s.force.regiments.has(c) or r.is_naval:
			continue
		if s.land.town(town).seat == c or r.camp_town == town:
			out.append(c)
	out.sort()
	return out


## A crown unit opens a siege of a raider town with standing units on its
## seat: {s, town, id, unit, standing (before), seat}.
func _woken() -> Dictionary:
	var s := SuiteData.campaign(repo, 7)
	repo = SuiteData.no_clearance(repo)
	var raider := repo.resolve_realm("raider_realm")
	var towns: Array = s.land.seated.keys()
	towns.sort()
	var town := ""
	for t: String in towns:
		if MapOwnership.town_holder(repo, s, t) == raider and not _standing(s, t, raider).is_empty():
			town = t
			break
	assert_ne(town, "", "a raider town with a standing garrison")
	var standing := _standing(s, town, raider)
	var unit := String(Play.land_regiments(repo)[0])
	Play.place(repo, s, unit, Play.town_m(repo, town), ArmySystem.ORDER_GARRISON)
	var seat := ArmySeats.seat_of(repo, s, town)
	var id := SiegeOpening.open_units(repo, s, town, repo.resolve_realm("player_realm"), [unit], "task_test")
	return {"s": s, "town": town, "id": id, "unit": unit, "standing": standing, "seat": seat}


## A crown town held by no unit, not the capital.
func _empty_crown_town(s: GameState) -> String:
	var player := repo.resolve_realm("player_realm")
	var towns: Array = repo.burgs.keys()
	towns.sort()
	for t: String in towns:
		if MapOwnership.town_holder(repo, s, t) == player and ArmySeats.seat_of(repo, s, t) == "" \
				and not repo.burgs[t].is_capital \
				and ArmyGround.defenders_of(repo, s, t).is_empty() \
				and EnemyTargets._defenders_of(repo, s, "town", t, s.force.regiments.keys()).is_empty():
			return t
	return ""


## The main host in ADVANCE, every column at `at`, aiming for kind/id.
func _arrive(s: GameState, kind: String, id: String, at: Vector2i) -> String:
	var main := Play.host(repo, "main")
	for c: String in EnemyHost.regiments_of(s, main):
		Play.place(repo, s, c, at, ArmySystem.ORDER_STANDBY)
	var record: EnemyHost = s.force.hosts[main]
	HostIntent.turn(repo, s, main, EnemyHost.MODE_ADVANCE, "test")
	record.target_kind = kind
	record.target_id = id
	return main


## --- woken garrisons ----------------------------------------------------------

func test_standing_units_wake_as_the_towns_defenders() -> void:
	var f := _woken()
	var s: GameState = f.s
	var rec: Siege = s.siege.sieges[f.id]
	assert_eq(rec.woken, f.standing, "every standing unit at the town, in code order")
	assert_eq(TownMilitia._standing_at(repo, s, f.town, repo.resolve_realm("raider_realm")), [], "none left standing")
	for c: String in f.standing:
		assert_true(s.force.foes.has(c), "%s is a foe now" % c)
		assert_eq(String(s.force.foes[c].host), "", "in no host")
		assert_eq(String(s.force.foes[c].garrison_of), f.town)
	assert_eq(ArmyGround.defenders_of(repo, s, f.town), f.standing, "they defend the town")
	assert_eq(rec.militia, [], "a garrison raises no militia")
	assert_eq(ArmySeats.seat_of(repo, s, f.town), f.seat, "the seat holder keeps its seat")
	assert_ne(ArmyTerrain.works_of(repo, Units.row(repo, f.seat, s), s), "", "and fights from the works")
	assert_eq(MilitaryBootstrap.integrity_error(repo, s), "", "the personnel model holds")


## Broken, a garrison stays by the next town, which can lie inside the wide ring of a host's camps.
func test_a_garrison_away_from_its_post_defends_the_town_no_more() -> void:
	var f := _woken()
	var s: GameState = f["s"]
	var town: String = f["town"]
	var code: String = f["standing"][0]
	repo.balance["army_clearance_on"] = 1.0   # the ring counts only with it
	var camp := MapCoords.pack_to_metres(repo, s.force.army_roster[code].at_px())
	for at: Vector2i in [Play.town_m(repo, town), camp, camp + Vector2i(4000, 0)]:
		Play.place(repo, s, code, at, ArmySystem.ORDER_GARRISON)
		assert_true(code in ArmyGround.defenders_of(repo, s, town), "at its post, %s from the town" % (at - Play.town_m(repo, town)))
	Play.place(repo, s, code, Play.town_m(repo, town) + Vector2i(-13000, 0), ArmySystem.ORDER_GARRISON)
	assert_true(SiegeGround.at_town(repo, s, code, town), "within the ring of a host's camps")
	assert_false(code in ArmyGround.defenders_of(repo, s, town), "but away from its post")


func test_the_woken_unit_returns_with_its_losses() -> void:
	var f := _woken()
	var s: GameState = f.s
	var code := String(f.seat)
	var living := MilitaryRoster.living(s, code)
	var died := MilitaryRoster.transfer_units(repo, s, "test:deaths",
		[MenMove.OfUnit.new(code, "fit", "dead", 10)], "test: ten fall on the walls")
	assert_true(died.is_ok(), str(died.error))
	assert_eq(TownMilitia.send_back(repo, s, s.sight.sightings), [], "not while its siege runs")
	s.siege.end(f.id)
	for c: String in f.standing:
		Sighting._record(s, c, Sighting.unit_entry(s, c, Sighting.SEEN, 100))
	assert_eq(TownMilitia.send_back(repo, s, s.sight.sightings), [], "nor while the crown sees or remembers them")
	s.sight.sightings.clear()
	var events := TownMilitia.send_back(repo, s, s.sight.sightings)
	assert_eq(events.size(), (f.standing as Array).size(), "every woken unit goes back")
	assert_eq(String(events[0]["kind"]), "garrison_returned")
	for c: String in f.standing:
		assert_false(s.force.foes.has(c), "%s is a roster unit again" % c)
		assert_true(s.force.army_roster.has(c), "its row kept")
	assert_eq(MilitaryRoster.living(s, code), living - 10, "the roster row's men less the dead")
	assert_eq(ArmySeats.seat_of(repo, s, f.town), code, "back on its seat")
	assert_eq(TownMilitia._standing_at(repo, s, f.town, repo.resolve_realm("raider_realm")), f.standing,
		"standing again, woken by the next siege")
	assert_eq(TownMilitia.send_back(repo, s, s.sight.sightings), [], "once")


func test_a_woken_unit_in_battle_waits() -> void:
	var f := _woken()
	var s: GameState = f.s
	s.battle.add_battle(Battle.from_dict({"id": 999, "att": {"units": [f.unit]}, "def": {"units": [f.seat]}, "town": f.town}))
	s.siege.end(f.id)
	TownMilitia.send_back(repo, s, s.sight.sightings)
	assert_true(s.force.foes.has(f.seat), "not while it fights")
	Battle.take_off(s, Battle.ids(s))
	TownMilitia.send_back(repo, s, s.sight.sightings)
	assert_false(s.force.foes.has(f.seat), "once the battle is over")


func test_a_town_lost_leaves_its_woken_units_foes() -> void:
	var f := _woken()
	var s: GameState = f.s
	s.land.occupy(Occupation.from_dict({"town": f.town, "occupier": repo.resolve_realm("player_realm"),
		"from": repo.resolve_realm("raider_realm"), "house": "", "host": "", "by": "test", "day": 1, "cells": {}}))
	s.siege.end(f.id)
	assert_eq(TownMilitia.send_back(repo, s, s.sight.sightings), [], "no town of theirs to go back to")
	for c: String in f.standing:
		assert_true(s.force.foes.has(c), "%s stays an ordinary foe" % c)
		assert_false(s.force.foes[c].holds("garrison_of"), "its mark dropped")


func test_woken_units_round_trip_the_save() -> void:
	var f := _woken()
	var s2 := SuiteData.reloaded(f.s)
	assert_eq(s2.siege.sieges[f.id].woken, f.standing)
	assert_eq(String(s2.force.foes[f.seat].garrison_of), f.town)


func test_an_old_saves_siege_wakes_none() -> void:
	var s := SuiteData.campaign(repo, 7)
	var raider := repo.resolve_realm("raider_realm")
	var town := ""
	for t: String in s.land.seated:
		if MapOwnership.town_holder(repo, s, t) == raider:
			town = t
	var before := _standing(s, town, raider)
	var id := SiegeOpening._open(repo, s, town, repo.resolve_realm("player_realm"), false)
	assert_eq(s.siege.sieges[id].woken, [], "no woken units for a siege already running")
	assert_eq(_standing(s, town, raider), before)


## --- the enemy's sight of a militia ------------------------------------------

func test_defend_power_is_the_militias_power() -> void:
	var s := SuiteData.campaign(repo, 7)
	var town := _empty_crown_town(s)
	assert_ne(town, "", "an empty crown town")
	var arms := TownMilitia._size(repo, s, town)
	var elements := {}
	var men := 0
	for arm: String in arms:
		@warning_ignore("integer_division")
		elements[arm] = int(arms[arm]) / repo.arms[arm].crew
		men += int(arms[arm])
	var b := repo.burgs[town]
	var want := ArmyPower.power_of_arms(repo, elements, men, int(repo.bal("army_start_training")),
		int(repo.bal("army_start_morale")), "defend", ArmyTerrain.terrain_at(repo, b.at),
		TownWalls.works_of(repo, s, town))
	assert_gt(want, 0)
	assert_eq(TownMilitia.defend_power(repo, s, town), want)
	repo.town_militia.clear()
	assert_eq(TownMilitia.defend_power(repo, s, town), 0, "no militia, no defence")


func test_the_enemy_weighs_an_empty_towns_militia() -> void:
	var s := SuiteData.campaign(repo, 7)
	repo = SuiteData.no_clearance(repo)
	var town := _empty_crown_town(s)
	var main := _arrive(s, EnemyHost.KIND_TOWN, town, Play.town_m(repo, town))
	var found := (EnemyTargets._gather(repo, s, main) as Array).filter(func(c: Dictionary) -> bool:
		return String(c["kind"]) == EnemyHost.KIND_TOWN and String(c["id"]) == town)
	assert_eq(found.size(), 1, "the town is a candidate")
	assert_eq(int(found[0]["defence"]), TownMilitia.defend_power(repo, s, town), "its would-be militia")


## --- the arrival --------------------------------------------------------------

func test_an_empty_town_is_besieged_not_raided() -> void:
	var s := SuiteData.campaign(repo, 7)
	repo = SuiteData.no_clearance(repo)
	var town := _empty_crown_town(s)
	assert_ne(town, "", "an empty crown town")
	var main := _arrive(s, EnemyHost.KIND_TOWN, town, Play.town_m(repo, town))
	assert_eq(EnemyAi._arrival_mode(repo, s, main), EnemyHost.MODE_DEPLOYING, "besieged")
	EnemyAi.step_day(repo, s)
	assert_eq(String(s.force.hosts[main].mode) in [EnemyHost.MODE_DEPLOYING, EnemyHost.MODE_SIEGE], true)
	var rec := Siege.of_host(s, main)
	assert_not_null(rec, "the morning's arrival opens the record")
	var militia: Array = rec.militia
	assert_eq(militia.size(), 1, "the town's militia rises")
	assert_true(s.force.regiments.has(String(militia[0])), "the crown's")
	assert_eq(ArmySeats.seat_of(repo, s, town), String(militia[0]), "on the seat before any column walks in")
	assert_eq(ArmyGround.garrison_of(repo, s, town), militia, "the town's garrison")


func test_a_plain_manor_is_still_raided() -> void:
	var s := SuiteData.campaign(repo, 7)
	repo = SuiteData.no_clearance(repo)
	var player := repo.resolve_realm("player_realm")
	var cell := -1
	for prov: String in s.land.provinces_of(player):
		for c: int in s.land.manors_of(prov):
			if MapManors.burg_of(repo, c) == "" and SiegeSystem.target_held(repo, s, EnemyHost.KIND_MANOR, str(c)) \
					and EnemyTargets._defenders_of(repo, s, EnemyHost.KIND_MANOR, str(c), s.force.regiments.keys()).is_empty():
				cell = c
				break
		if cell >= 0:
			break
	assert_gt(cell, -1, "an open crown manor")
	var main := _arrive(s, EnemyHost.KIND_MANOR, str(cell), MapManors.target_point_m(repo, EnemyHost.KIND_MANOR, str(cell)))
	assert_eq(EnemyAi._arrival_mode(repo, s, main), EnemyHost.MODE_RAID)
