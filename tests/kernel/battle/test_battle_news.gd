extends GutTest
## BattleNews: every kind is saved with the keys it has always had, reads back as its class, and is copied
## whole. A hash of the whole state did not notice a field that a copy lost (#2057), so each field is looked at.

const KINDS: Array[String] = ["start", "error", "declined", "join", "merge", "break", "withdrawal", "round", "end",
	"pursuit", "duel", "envoys", "rite", "small_force", "battle_event"]

## A row of each kind as a save has it, every key the kind can have in it.
const FIELD := {"att": ["a1", "a2"], "def": ["d1"], "town": "oxbridge", "place_x_m": 12, "place_y_m": -3}
const LEFT := [{"code": "a1", "side": "att", "why": "rout", "broke": true}, {"code": "d1", "side": "def", "why": "withdrawn"}]
const TOLLS := {"a1": {"dead": 3, "wounded": 4, "morale": -5, "reason": {"key": "k", "params": {}}}, "d1": {"dead": 1, "wounded": 0, "morale": 0}}
const EFFECTS := [{"kind": "morale", "who": "a1", "delta": -2, "reason": {"key": "k", "params": {}}}]


static func rows() -> Dictionary[String, Dictionary]:
	var why := {"key": "why", "params": {"n": 1}}
	var out: Dictionary[String, Dictionary] = {
		"start": FIELD,
		"error": {"reason": why},
		"declined": FIELD.merged({"fighters": {"a1": {"label": "The First", "realm": "k"}}, "reason": why}),
		"join": {"code": "a1", "side": "att"},
		"merge": {"absorbed": 9, "reason": why},
		"break": FIELD.merged({"codes": ["a1", "a2"]}),
		"withdrawal": FIELD.merged({"day": 4, "left": LEFT}),
		"round": FIELD.merged({"round": 2, "tier": "costly", "results": TOLLS, "left": LEFT, "att_power": 10, "def_power": 11,
			"odds": 480, "roll": 7, "eff": -1, "contexts": {"att": {"kind": "attack", "loss_permille": 900, "reason": why}},
			"costs": [{"code": "a1", "supplies": 2, "reason": why}],
			"unit_actions": {"a1": {"kind": "attack", "reason": why, "task_id": "t"}},
			"pairs": [{"kind": "line", "file": 1, "att": "a1", "def": "d1", "att_flank": [], "def_flank": [], "att_shots": ["a2"],
				"def_shots": [], "outcome": {}}]}),
		"end": FIELD.merged({"why": "rout_defender", "winner": "att", "rounds": 3, "left": LEFT}),
		"pursuit": FIELD.merged({"day": 5, "results": TOLLS, "strikes": [{"by": "a1", "on": "d1"}]}),
		"duel": FIELD.merged({"token": "t", "crown_side": "att", "called_by": "def", "crown": "c", "enemy": "e", "crown_code": "a1",
			"enemy_code": "d1", "refused_by": "", "winner": "att", "fate": "slain", "passes": 2, "lapsed": true, "effects": EFFECTS}),
		"envoys": FIELD.merged({"token": "t", "crown_side": "def", "crown": "c", "enemy": "e", "opening": "defiance", "choice": "accept",
			"agreed": "truce", "gold": 40, "effects": EFFECTS}),
		"rite": FIELD.merged({"token": "t", "crown_side": "def", "rite": "banner", "man": "m", "effects": EFFECTS}),
		"small_force": FIELD.merged({"crown_side": "att", "choice": "raid", "won": true, "held": true, "effects": EFFECTS}),
		"battle_event": FIELD.merged({"token": "t", "event_id": "fog", "unit": "a1",
			"receipt": {"choice": "wait", "reason": why, "effects": [], "day": 6}}),
	}
	for kind in out:
		out[kind] = out[kind].merged({"kind": kind, "battle_id": 7, "substep_index": 0})
	return out


func test_there_is_a_row_for_every_kind() -> void:
	assert_eq(rows().keys(), KINDS)


func test_a_row_reads_back_as_it_was_saved() -> void:
	for kind in rows():
		var row := rows()[kind]
		var news := BattleNews.of_row(row)
		if kind == "round":   # a pair's outcome is null when it is empty
			row["pairs"][0]["outcome"] = news.to_dict()["pairs"][0]["outcome"]
		assert_eq(JSON.stringify(news.to_dict(), "", true), JSON.stringify(row, "", true), kind)
		assert_eq(news.extra, {}, "%s: a key no class declares" % kind)


func test_a_copy_has_every_field_and_shares_none() -> void:
	for kind in rows():
		var news := BattleNews.of_row(rows()[kind])
		var copy := news.clone() as BattleNews
		assert_eq(copy.get_script(), news.get_script(), kind)
		assert_eq(copy.to_dict(), news.to_dict(), kind)
		assert_eq(copy.fingerprint(), news.fingerprint(), kind)
		assert_true(copy.says_the_same(news), kind)


## Each value of each row is changed in turn: it must show in the save, in the fingerprint and in a copy.
func test_every_value_shows_in_the_save_the_copy_and_the_fingerprint() -> void:
	var seen := 0
	for kind in rows():
		var news := BattleNews.of_row(rows()[kind])
		for way in __ways(rows()[kind]):
			if way == ["kind"] or way.has("outcome"):
				continue
			var row := rows()[kind].duplicate(true)
			__spoil(row, way)
			var other := BattleNews.of_row(row)
			var said := "%s: %s" % [kind, "/".join(way.map(func(step: Variant) -> String: return str(step)))]
			assert_ne(other.to_dict(), news.to_dict(), said + " in the save")
			assert_ne(other.fingerprint(), news.fingerprint(), said + " in the fingerprint")
			assert_eq((other.clone() as BattleNews).to_dict(), other.to_dict(), said + " in the copy")
			assert_false(other.says_the_same(news), said)
			seen += 1
	assert_gt(seen, 150, "values changed")


## A kind that names no sides and no place saves none, and says so.
func test_a_join_has_no_field() -> void:
	var news := BattleNews.of_row(rows()["join"])
	assert_null(news.field)
	assert_eq(news.units_of("att"), [] as Array[String])
	assert_false(news.to_dict().has("town"))


## Days made one for a letter say from which day, and no longer how each was drawn.
func test_days_made_one_are_saved_without_a_draw() -> void:
	var day := BattleNews.of_row(rows()["round"]) as BattleNews.Round
	var next := day.clone() as BattleNews.Round
	next.round = 3
	next.field.att.append("a3")
	var told := BattleLetters.fold([day, BattleNews.of_row(rows()["join"]), next] as Array[BattleNews])
	assert_eq(told.map(func(news: BattleNews) -> String: return news.kind), ["join", "round"])
	var sum := told[1] as BattleNews.Round
	assert_eq([sum.from_round, sum.round, sum.results["a1"].dead, sum.results["a1"].morale, sum.left.size()], [2, 3, 6, -10, 4])
	assert_eq(sum.units_of("att"), ["a1", "a2", "a3"] as Array[String])
	assert_eq([day.round, day.results["a1"].dead, day.left.size()], [2, 3, 2], "the days themselves are not written")
	assert_false(sum.to_dict().has("odds"))
	assert_eq(BattleNews.of_row(sum.to_dict()).to_dict(), sum.to_dict())


## Each list of the state that holds news gives every row back as its class, saves the rows it was given, and
## lends none of them to its copy.
func test_every_list_reads_saves_and_copies_its_news() -> void:
	var saved := rows().values()
	for i in saved.size():   # as the classes save them: an empty outcome of a pair is null
		saved[i] = BattleNews.of_row(saved[i]).to_dict()
	var book := Battle.Book.new()
	book.read({"report_events": saved})
	var journal := DayJournal.new()
	journal.read({"battles": saved})
	var record := BattleRecord.from_dict({"battle_id": 3, "events": saved})
	var untold := BattleNews.Untold.new(BattleNews.of_rows(saved))
	for held: Array in [[book, "report_events", "report_events"], [journal, "battles", "battles"], [record, "news", "events"],
			[untold, "news", "news"]]:
		var owner_: StateRecord = held[0]
		var list: Array[BattleNews] = owner_.get(held[1])
		for i in KINDS.size():
			assert_eq(list[i].get_script(), BattleNews.of_kind(KINDS[i]).get_script(), "%s: %s" % [held[2], KINDS[i]])
		assert_eq(owner_.to_dict()[held[2]], saved, held[2])
		var before := owner_.fingerprint()
		var copy := owner_.clone()
		assert_eq(copy.to_dict(), owner_.to_dict(), held[2])
		var theirs: Array[BattleNews] = copy.get(held[1])
		(theirs[7] as BattleNews.Round).results["a1"].dead += 1
		assert_eq(owner_.to_dict()[held[2]], saved, "%s: its copy's are its own" % held[2])
		assert_eq(owner_.fingerprint(), before)
		assert_ne(copy.fingerprint(), before, "%s: a change deep in one shows" % held[2])


## A record's save has its news and its choices in one list; each comes back to its own.
func test_a_record_tells_its_news_from_its_choices() -> void:
	var choice := BattleEvent.from_dict({"token": "t", "kind": "battle_event", "battle_id": 3, "day": 4, "event_id": "ev", "selected": "",
		"received_day": -1})
	var record := BattleRecord.from_dict({"battle_id": 3, "events": [rows()["battle_event"], choice.to_dict()]})
	assert_eq([record.news.size(), record.choices.size()], [1, 1])
	assert_true(record.news[0] is BattleNews.Decision)
	assert_eq(record.choices[0].to_dict(), choice.to_dict())
	assert_eq((record.to_dict()["events"] as Array).size(), 2)
	assert_eq(BattleRecord.from_dict(record.to_dict()).fingerprint(), record.fingerprint())


## The news no letter has told is saved under its battle as the bare list it always was.
func test_the_untold_news_is_saved_as_a_list() -> void:
	var state := GameState.new()
	state.battle_untold["7"] = BattleNews.Untold.new(BattleNews.of_rows([rows()["start"], rows()["join"]]))
	var saved := BattleNews.Untold.save_all(state.battle_untold)
	assert_eq((saved["7"] as Array).map(func(row: Dictionary) -> String: return row["kind"]), ["start", "join"])
	var back: Dictionary[String, BattleNews.Untold] = {}
	BattleNews.Untold.load_all(saved, back)
	assert_eq(BattleNews.Untold.save_all(back), saved)


## A battle's book has each news once, whoever says it again, and keeps a copy of its own.
func test_the_book_notes_the_same_news_once() -> void:
	var battle := Battle.new()
	var news := BattleNews.of_row(rows()["round"])
	battle.id = news.battle_id
	var again := BattleNews.of_row(rows()["round"])
	BattleReport.note(battle, [news] as Array[BattleNews])
	BattleReport.note(battle, [again] as Array[BattleNews])
	assert_eq(battle.book.report_events.size(), 1)
	news.substep_index = 5   # as the day files it
	assert_eq(battle.book.report_events[0].substep_index, 0)
	(again as BattleNews.Round).round += 1
	BattleReport.note(battle, [again] as Array[BattleNews])
	assert_eq(battle.book.report_events.size(), 2)


## The way to every single value of a row.
static func __ways(at: Variant, way: Array = []) -> Array[Array]:
	var out: Array[Array] = []
	if at is Dictionary and not at.is_empty():
		for key: Variant in at:
			out.append_array(__ways(at[key], way + [key]))
	elif at is Array and not at.is_empty():
		for i in at.size():
			out.append_array(__ways(at[i], way + [i]))
	elif not (at is Dictionary or at is Array):
		out.append(way)
	return out


static func __spoil(row: Dictionary, way: Array) -> void:
	var at: Variant = row
	for step: Variant in way.slice(0, -1):
		at = at[step]
	var was: Variant = at[way[-1]]
	at[way[-1]] = not was if was is bool else was + "x" if was is String else was + 1
