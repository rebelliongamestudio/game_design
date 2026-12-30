extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
## SiegeNews and WarNews: every kind is saved with the keys it has always had, reads back as its class and is
## copied whole, and the sieges' day keeps what stands in it in its order, whoever's news it is.

const EveryValue := preload("res://tests/fixtures/every_value.gd")
const OPINION := [{"character_id": "c", "delta": -4, "reason": {"key": "k", "params": {}}}]
const DAY := {"attack": 5, "defend": 6, "starving": true, "ways": 4, "closed": 2, "open_share": 700, "stores": 9}


## What each kind has beside its town, its day and, but for the last three, its host.
static func rows() -> Dictionary[String, Dictionary]:
	var why := {"key": "why", "params": {"n": 1}}
	var terms := {"garrison": "armed", "days": 3, "reason": why}
	var out: Dictionary[String, Dictionary] = {
		"siege_begin": DAY, "siege_ours_day": DAY,
		"siege_breached": {"mined": true},
		"siege_ladders": {}, "siege_starving": {}, "siege_mining": {}, "siege_mine_fell": {},
		"siege_ours_repulsed": {"ladders": true},
		"siege_ours_storm_off": {"fought": true},
		"siege_ours_tunnel": {"reason": why}, "siege_ours_guns_left": {"reason": why},
		"siege_terms_agreed": terms, "siege_terms_refused": terms, "siege_ours_terms_off": terms,
		"siege_fallen": {"days": 8, "reason": why, "garrison_out": 2, "opinion": OPINION, "sack": 30, "terms": "armed"},
		"siege_ours_taken": {"days": 8, "reason": why, "garrison_out": 0, "opinion": [], "sack": 30, "yielded": 1},
		"siege_lifted": {"why": "hungry"}, "siege_ours_liberated": {"why": "no unit left"},
		SiegeNews.COST: {"gold": 100, "morale": 5, "opinion": OPINION, "event_id": "ev"},
		SiegeNews.MILITIA_HOME: {"unit": "u", "released": 40, "ours": true, "prisoners": 3, "to": "v"},
		SiegeNews.NEAR: {"from": "a"},
		SiegeNews.PASSED: {"from": "a", "to": "b", "province": "p", "into": "q", "whole": true, "manors": 6},
	}
	for kind in out:
		out[kind] = out[kind].merged({"kind": kind, "town": "t", "day": 12})
		if not kind in [SiegeNews.MILITIA_HOME, SiegeNews.NEAR, SiegeNews.PASSED]:
			out[kind]["host"] = "h"
	return out


func test_a_row_reads_back_as_it_was_saved() -> void:
	for kind in rows():
		var news := SiegeNews.of_rows([rows()[kind]])[0]
		assert_eq(JSON.stringify(news.to_dict(), "", true), JSON.stringify(rows()[kind], "", true), kind)
		assert_eq(news.extra, {}, "%s: a key no class declares" % kind)


## Each value of each row is changed in turn: it must show in the save, in the fingerprint and in a copy.
func test_every_value_shows_in_the_save_the_copy_and_the_fingerprint() -> void:
	var seen := 0
	for kind in rows():
		var news := SiegeNews.of_rows([rows()[kind]])[0]
		for way in EveryValue.ways(rows()[kind]):
			if way == ["kind"]:
				continue
			var row := rows()[kind].duplicate(true)
			EveryValue.spoil(row, way)
			var other := SiegeNews.of_rows([row])[0]
			var said := "%s: %s" % [kind, "/".join(way.map(func(step: Variant) -> String: return str(step)))]
			assert_ne(other.to_dict(), news.to_dict(), said + " in the save")
			assert_ne(other.fingerprint(), news.fingerprint(), said + " in the fingerprint")
			assert_eq((other.clone() as SiegeNews).to_dict(), other.to_dict(), said + " in the copy")
			seen += 1
	assert_gt(seen, 90, "values changed")


## A day of the sieges as a save has it: what a host did, the battle the fall called off (in an older save), the fall
## and its cost.
func test_the_sieges_day_keeps_its_news_in_order() -> void:
	var saved: Array = [{"type": "host_mode", "host": "h", "mode": "HOLD", "why": "took t", "day": 12},
		{"kind": "end", "battle_id": 7, "why": "called_off", "winner": "att", "rounds": 2, "left": [], "att": ["a"], "def": [],
			"town": "t", "place_x_m": 1, "place_y_m": 2}, rows()["siege_fallen"], rows()[SiegeNews.COST]]
	var journal := DayJournal.new()
	journal.read({"sieges": saved})
	assert_eq(journal.to_dict()["sieges"], saved)
	assert_true(journal.sieges[0] is HostNews.Turn)
	assert_true(journal.sieges[1] is BattleNews.Over)
	assert_true(journal.sieges[2] is SiegeNews.Fall)
	assert_true(journal.sieges[3] is SiegeNews.Cost)
	assert_eq(LettersOfTheDay.told_in(SuiteData.repo(), journal.sieges, LettersOfTheDay.Teller.BATTLE).size(), 2, "the fall and its cost make the letter")
	assert_eq(StateRecord.save_list(HostNews.among(journal.sieges)), [saved[0]])
	var before := journal.fingerprint()
	var copy := journal.clone() as DayJournal
	assert_eq(copy.to_dict(), journal.to_dict())
	(copy.sieges[0] as HostNews.Turn).mode = "SIEGE"
	(copy.sieges[2] as SiegeNews.Fall).opinion[0]["delta"] = 0
	assert_eq(journal.to_dict()["sieges"], saved, "its copy's are its own")
	assert_eq(journal.fingerprint(), before)
	assert_ne(copy.fingerprint(), before)
