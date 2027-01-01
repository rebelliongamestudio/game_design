extends GutTest
## The bus the subjects of the kernel tell each other on what has happened (NewsBus), its table (NewsTable) and its
## inboxes, with made-up subjects and a table of their own.
const SuiteData := preload("res://tests/suite_data.gd")


class TownLost:
	extends News
	var town := ""
	var to := ""

	static func of(p_town: String, p_to: String) -> TownLost:
		var out := TownLost.new()
		out.town = p_town
		out.to = p_to
		return out

	func kind() -> String:   # a class inside another has no name of its own
		return "TownLost"


class LineCut:
	extends News
	var regiment := ""

	func kind() -> String:
		return "LineCut"


class Unheard:
	extends News

	func kind() -> String:
		return "Unheard"


## A subject that writes down what wakes it, and posts what `answers` has for its name and that kind. It holds nothing
## itself, as the bus makes it anew each time.
class Told:
	extends NewsListener
	static var diary: Array[String] = []
	static var answers: Dictionary[String, Script] = {}   # "march TownLost" -> what is posted then

	func subject() -> String:
		return ""

	func wake(repo: DataRepository, state: GameState, news: News) -> void:
		diary.append("%s: %s" % [subject(), news.kind()])
		var answer: Script = answers.get("%s %s" % [subject(), news.kind()])
		if answer != null:
			NewsBus.post(repo, state, answer.new())
			diary.append("%s goes on" % subject())


class March:
	extends Told

	func subject() -> String:
		return "march"


class Enemy:
	extends Told

	func subject() -> String:
		return "enemy"


class Letters:
	extends Told

	func subject() -> String:
		return "letters"


class AnotherMarch:
	extends March


## Tries something on a copy of the state while it is woken, and posts there.
class Trying:
	extends Told
	static var tried: GameState = null

	func subject() -> String:
		return "trying"

	func wake(p_repo: DataRepository, state: GameState, news: News) -> void:
		if news is TownLost:
			tried = StateTx.begin(state).work   # its cache is the state's own
			NewsBus.post(p_repo, tried, LineCut.new())
			diary.append("tried")


## Writes a field that whoever posted knows nothing of.
class Owning:
	extends Told

	func subject() -> String:
		return "owning"

	func wake(_repo: DataRepository, state: GameState, news: News) -> void:
		state.world["somewhere"] = (news as TownLost).to


var repo: DataRepository
var state: GameState
var table: NewsTable
var games: NewsTable
var faults: Array[String] = []


func before_each() -> void:
	repo = SuiteData.repo()
	state = SuiteData.campaign(repo, 42)
	Told.diary = []
	Told.answers = {}
	faults = []
	# the rows name them in another order than the day has them
	table = NewsTable.new([March, Enemy, Letters], {
		TownLost: {Letters: NewsTable.ON_TURN, Enemy: NewsTable.WAKE, March: NewsTable.WAKE},
		LineCut: {Letters: NewsTable.ON_TURN, Enemy: NewsTable.WAKE},
	})
	games = NewsBus.table()
	NewsBus.on_fault = _hear_fault
	NewsBus.use(table)


func _hear_fault(what: String) -> void:
	faults.append(what)


func after_each() -> void:
	NewsBus.on_fault = Callable()
	NewsBus.use(games)


func _post(news: News) -> void:
	NewsBus.post(repo, state, news)


func after_all() -> void:
	Trying.tried = null
	Told.answers = {}


func _kinds(news: Array[News]) -> Array:
	return news.map(func(one: News) -> String: return one.kind())


func test_the_table_wakes_in_the_days_order_and_leaves_the_rest_in_the_inbox() -> void:
	_post(TownLost.of("ashford", "corwyn"))
	assert_eq(Told.diary, ["march: TownLost", "enemy: TownLost"], "not in the order of the row")
	var came := NewsBus.collect(state, "letters")
	assert_eq(_kinds(came), ["TownLost"])
	assert_eq([(came[0] as TownLost).town, came[0].day, came[0].step], ["ashford", state.absolute_day(), -1])
	assert_eq(NewsBus.collect(state, "letters"), [] as Array[News], "read once")
	assert_eq(NewsBus.collect(state, "march"), [] as Array[News], "who was woken finds nothing left")
	assert_eq(faults, [])


## What a woken one posts waits until everybody has heard of what woke him, and is told before `post` returns.
func test_what_follows_waits_its_turn_and_is_done_when_post_returns() -> void:
	Told.answers = {"march TownLost": LineCut}
	_post(TownLost.of("ashford", "corwyn"))
	assert_eq(Told.diary, ["march: TownLost", "march goes on", "enemy: TownLost", "enemy: LineCut"])
	assert_eq(_kinds(NewsBus.collect(state, "letters")), ["TownLost", "LineCut"])


func test_a_circle_ends_in_an_error_that_says_how_it_came_about() -> void:
	Told.answers = {"march TownLost": LineCut, "enemy LineCut": TownLost}
	_post(TownLost.of("ashford", "corwyn"))
	assert_eq(faults.size(), 1)
	assert_string_contains(faults[0], "TownLost > LineCut > TownLost > LineCut")
	Told.diary.clear()
	Told.answers = {}
	_post(TownLost.of("ashford", "corwyn"))
	assert_eq(Told.diary, ["march: TownLost", "enemy: TownLost"], "and the bus goes on")
	assert_eq(faults.size(), 1)


## The inboxes go through the text of a save and come back as the same classes; an empty one leaves no word in it.
func test_the_inboxes_are_saved_with_the_reign() -> void:
	assert_does_not_have(state.to_dict(), "news_box")
	_post(TownLost.of("ashford", "corwyn"))
	var loaded := SuiteData.load_save(repo, JSON.parse_string(JSON.stringify(state.to_dict(), "", true, true)))
	assert_eq(SaveLoad._state_hash(loaded), SaveLoad._state_hash(state))
	var came := NewsBus.collect(loaded, "letters")
	assert_true(came[0] is TownLost)
	assert_eq(came[0].to_dict(), NewsBus.collect(state, "letters")[0].to_dict())
	assert_does_not_have(loaded.to_dict(), "news_box")


## An order that is only tried posts into the copy: the copy's inboxes and nobody else's.
func test_a_copy_has_inboxes_of_its_own() -> void:
	_post(TownLost.of("ashford", "corwyn"))
	var trial := StateTx.trial(state)
	NewsBus.post(repo, trial, LineCut.new())
	assert_eq(_kinds(NewsBus.collect(trial, "letters")), ["TownLost", "LineCut"])
	assert_eq(_kinds(NewsBus.collect(state, "letters")), ["TownLost"])


## What is tried on a copy in the middle of a telling is told there and then, and does not mix with it.
func test_a_trial_in_the_middle_is_told_apart() -> void:
	NewsBus.use(NewsTable.new([Trying, Enemy, Letters], {
		TownLost: {Trying: NewsTable.WAKE, Enemy: NewsTable.WAKE},
		LineCut: {Enemy: NewsTable.WAKE, Letters: NewsTable.ON_TURN}}))
	_post(TownLost.of("ashford", "corwyn"))
	assert_eq(Told.diary, ["enemy: LineCut", "tried", "enemy: TownLost"])
	assert_eq(_kinds(NewsBus.collect(Trying.tried, "letters")), ["LineCut"])
	assert_eq(NewsBus.collect(state, "letters"), [] as Array[News])


func test_news_nobody_can_hear_is_an_error_and_not_a_silence() -> void:
	_post(Unheard.new())
	assert_string_contains(faults[0], "Unheard is posted and is in no row")
	NewsBus.use(null)
	_post(LineCut.new())
	assert_string_contains(faults[1], "no table of news is in use")


func test_the_table_says_what_is_wrong_with_it() -> void:
	assert_eq(table.faults([TownLost, LineCut]), [] as Array[String])
	var bad := NewsTable.new([March, AnotherMarch], {TownLost: {Trying: NewsTable.WAKE}, LineCut: {}})
	assert_eq(bad.faults([TownLost, LineCut, Unheard]), ["two listeners are called march",
		"trying hears of TownLost and has no place in the order", "nobody hears of LineCut", "Unheard is in no row"] as Array[String])


## What a woken subject writes in a copy comes with the commit, though whoever commits does not know of it: found by
## looking, and through a transaction within another too. Where nothing was posted only the named fields come.
func test_a_commit_brings_what_the_woken_wrote() -> void:
	NewsBus.use(NewsTable.new([Owning, Letters], {TownLost: {Owning: NewsTable.WAKE, Letters: NewsTable.ON_TURN}}))
	for posted: bool in [false, true]:
		state.world.erase("somewhere")
		var tx := StateTx.begin(state)
		assert_eq(tx._changed_fields(), [] as Array[String])
		tx.work.family_name = "Nobody"
		var inner := StateTx.begin(tx.work)
		if posted:
			NewsBus.post(repo, inner.work, TownLost.of("ashford", "corwyn"))
		else:
			inner.work.world["somewhere"] = "corwyn"
		assert_true("world" in inner._changed_fields())
		inner.commit([], [] if posted else ["world"])
		tx.commit(["family_name"])
		assert_eq(state.family_name, "Nobody")
		assert_eq(state.world.has("somewhere"), posted)
		assert_eq(NewsBus.collect(state, "letters").size(), int(posted))
	var heard: Array[String] = []
	var suite := StateRecord.on_shared_write
	StateRecord.on_shared_write = func(what: String) -> void: heard.append(what)
	var both := StateTx.begin(state)
	NewsBus.post(repo, both.work, TownLost.of("ashford", "corwyn"))
	both.commit([], ["world"])
	StateRecord.on_shared_write = suite
	assert_eq(heard.size(), 1, "who carries a field by hand and has news posted must say who brings it")
	var tx := StateTx.begin(state)
	Character.edit_of(tx.work, tx.work.people.characters.keys()[0]).opinion += 1
	tx.work.day += 1
	assert_eq(tx._changed_fields(), ["day"] as Array[String], "people are records: none of the fields looked into")
	var id := String(tx.work.people.characters.keys()[0])
	tx.commit(["day"])
	assert_same(state.people.characters[id], tx.work.people.characters[id], "and the commit brings the one written")


## An inbox is empty once it is read, so a subject of the game's says when it was given news it has no use for.
func test_the_games_subjects_report_a_kind_they_were_never_taught() -> void:
	NewsBus.use(NewsTable.new([EnemyListener, CouncilListener, LettersListener, OutsideListener], {LineCut: {EnemyListener: NewsTable.ON_TURN,
		CouncilListener: NewsTable.ON_TURN, LettersListener: NewsTable.ON_TURN, OutsideListener: NewsTable.ON_TURN}}))
	_post(LineCut.new())
	EnemyListener._units_left(state)
	CouncilListener._of_battles(state)
	LettersListener._of_the_day(state)
	OutsideListener._of_the_day(state)
	assert_eq(faults, ["enemy", "council", "letters", "outside"].map(func(who: String) -> String:
		return "%s is given LineCut and does nothing with it" % who))


## The game's own table: every class of news there is stands in a row, and each row has somebody who hears it.
func test_the_games_table_is_sound() -> void:
	var all: Array[Script] = []
	for c: Dictionary in ProjectSettings.get_global_class_list():
		var script: Script = load(c["path"]) if String(c["path"]).begins_with("res://scripts/kernel/") else null
		if script != null and not script.is_abstract() and _is_news(script):
			all.append(script)
	assert_eq(NewsRegister._table().faults(all), [] as Array[String])


func _is_news(script: Script) -> bool:
	while script != null and script != News:
		script = script.get_base_script()
	return script != null
