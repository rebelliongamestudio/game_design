extends GutTest
## A Battle reads the row a battle is saved as and gives it back unchanged: a new battle, one
## with its parts filled, one that absorbed another, and one that contact begins.

const Scenario := preload("res://tests/fixtures/battle_scenario.gd")
const SuiteData := preload("res://tests/suite_data.gd")

const ROW := {"id": 4, "att": {"units": ["a"], "order": {"kind": "attack", "reason": ""}, "brought": []},
	"def": {"units": ["d", "e"]}, "start_day": 30, "rounds": 0, "town": "",
	"place_x_m": 0, "place_y_m": 1200, "joined_day": 0, "deployment_axis_deg": 0,
	"tactics": {}, "routed_side": "def", "cells_version": 1, "cells": {}, "kept_by_nobody": 1}


func test_a_row_comes_back_as_it_was_saved() -> void:
	var b := Battle.from_dict(ROW)
	assert_eq(b.to_dict(), ROW)
	assert_eq(b.clone().to_dict(), ROW)
	assert_eq(b.spot.at(), Vector2i(0, 1200))
	assert_eq(b.ground.joined_day, 0, "day 0 is a day")
	assert_eq(b.conduct.tactics, {}, "offered, with nothing chosen")
	assert_eq(b.extra, {"kept_by_nobody": 1})
	assert_eq(b.att.brought, [], "counted, and nobody: not the same as not counted")
	assert_null(b.def.brought)
	assert_null(b.def.order)


func test_a_new_battle_saves_only_what_every_battle_has() -> void:
	var b := Battle.new()
	assert_eq(b.to_dict(), {"id": 0, "att": {"units": []}, "def": {"units": []}, "start_day": 0,
		"rounds": 0, "town": ""})
	assert_null(b.spot)
	assert_null(b.conduct.tactics)
	assert_eq(b.ground.joined_day, -1)


func test_a_battle_keeps_the_ones_it_absorbed() -> void:
	var row := {"id": 1, "att": {"units": []}, "def": {"units": []}, "start_day": 1, "rounds": 2, "town": "",
		"sources": {"3": {"start_day": 2, "place_x_m": 5, "place_y_m": 6,
			"att": {"units": [], "order": {"kind": "hold", "reason": ""}}, "def": {"units": []},
			"parley": {"kind": "duel"}, "routed_side": "att"}}}
	var b := Battle.from_dict(row)
	assert_eq(b.to_dict(), row)
	assert_eq(b.sources["3"].spot.at(), Vector2i(5, 6))
	assert_eq(b.sources["3"].extra, {}, "every kept key is a field")


## A battle that begins as two units meet has each on its side, and is saved as it is read.
func test_a_battle_that_contact_begins_has_its_sides() -> void:
	var repo := SuiteData.repo()
	var state := Scenario.contact(repo, 10)
	assert_false(BattleContacts.discover_contacts(repo, state).is_empty())
	var b := state.battle.battles[-1]
	assert_eq([b.att.units.size(), b.def.units.size()], [1, 1])
	assert_ne(b.att.units, b.def.units)
	var saved: Dictionary = SavedValues.encode_values(b.to_dict())
	assert_eq(Battle.from_dict(SavedValues.decode_values(JSON.parse_string(JSON.stringify(saved)))).to_dict(), b.to_dict())
