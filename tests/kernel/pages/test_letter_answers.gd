extends GutTest
## `kernel.letters` (LetterAnswers, docs/architecture/KERNEL_INTERFACE.md §6): the kernel answers about the
## crown's letters with the letters it keeps.

const SuiteData := preload("res://tests/suite_data.gd")

var repo: DataRepository
var state: GameState
var letters: LetterAnswers


func before_each() -> void:
	repo = SuiteData.repo()
	state = SuiteData.campaign(repo, 7)
	state.missives = []
	letters = LetterAnswers.new(repo, func() -> GameState: return state)


## Files a letter of `kind` about the point `at`; its id.
func _file(kind: String, column: String, at := Vector2.ZERO, men := -1) -> int:
	var facts: Array[Missive.Fact] = []
	if men >= 0:
		facts.append(Missive.Span.new("troops_foreign", "Troops", men, men))
	return MissiveLog.add(repo, state, Missive.new(kind, column, 1, MapTarget.point(at), "A letter", facts))


func _ids(of: Array[Missive]) -> Array:
	return of.map(func(m: Missive) -> int: return m.id)


func test_a_letter_by_its_id_and_the_counts() -> void:
	var first := _file("spy", "credible")
	var last := _file("monthly", "truth")
	assert_eq(letters.letter(first), MissiveLog.find(state, first))
	assert_null(letters.letter(9999))
	assert_eq(letters.first_unread().id, last)
	assert_eq(letters.unseen(), 2)
	MissiveLog.mark_seen(state)
	assert_eq(letters.unseen(), 0)


## The page of a bond that stands hangs first; the others come newest first, each column by itself.
func test_a_bond_hangs_first_on_the_board() -> void:
	var bond := _file("bond", "truth")
	Missive.edit_of(state, bond).bond = Missive.Terms.new()
	var old := _file("monthly", "truth")
	var newest := _file("monthly", "truth")
	_file("spy", "rumour")
	assert_eq(_ids(letters.on_board("truth")), [bond, newest, old])
	assert_eq(_ids(letters.on_board("consult")), [])


func test_the_newest_report_stands_for_its_place() -> void:
	_file("spy", "credible", Vector2(10, 20))
	var other := _file("spy", "rumour", Vector2(30, 20))
	var newest := _file("spy", "credible", Vector2(10, 20))
	_file("monthly", "truth", Vector2(50, 20))
	assert_eq(_ids(letters.spy_reports()), [newest, other])


## A spy's count belongs to the realm that holds the land now, and other letters that count troops tell nothing.
func test_a_sighting_lies_in_the_land_a_realm_holds_now() -> void:
	var mine := repo.resolve_realm("player_realm")
	var province := MapOwnership.provinces_of(repo, state, mine)[0]
	var at := repo.provinces[province].at
	assert_null(letters.sighting_in(mine))
	var seen := _file("spy", "credible", at, 300)
	_file("scout", "credible", at, 900)
	var found := letters.sighting_in(mine)
	assert_eq(found.letter.id, seen)
	assert_eq((found.fact as Missive.Span).hi, 300)
	var other: String = repo.kingdoms[mine].neighbor_codes[0]
	assert_null(letters.sighting_in(other))
	state.province_owner[province] = other
	assert_eq(letters.sighting_in(other).letter.id, seen, "the land has changed hands")
	assert_null(letters.sighting_in(mine))


func test_without_a_reign_there_are_no_letters() -> void:
	var none := LetterAnswers.new(repo, func() -> GameState: return null)
	assert_null(none.letter(1))
	assert_null(none.first_unread())
	assert_null(none.sighting_in(repo.resolve_realm("player_realm")))
	assert_eq(none.unseen(), 0)
	assert_eq(_ids(none.on_board("truth")) + _ids(none.spy_reports()), [])


## A day's lines in the order they are said: works, columns, couriers, sieges.
func test_the_headlines_of_a_day() -> void:
	assert_eq(letters.headlines_of(DayReply.new()).size(), 0, "a quiet day")
	var code := ""
	for unit: Unit in Units.regiments_of(repo, repo.resolve_realm("player_realm"), state):
		if not Msg.is_blank(ArmyMarch.arrival_headline(repo, state, unit.regiment_code)):
			code = unit.regiment_code
			break
	CourierSystem.dispatch_spy(repo, state, repo.burgs.values()[0].at)
	var day := DayReply.new()
	day.arrived = [code]
	day.couriers = CourierSystem.setting_out(repo, state, 0)
	day.finished = [{"building": "granary", "cell": repo.manors.keys()[0]}]
	var said := letters.headlines_of(day)
	assert_eq(said, DayNews.lines(repo, state, day))
	assert_eq(said[0]["key"], "news.manor.built")
	assert_eq(said[1], ArmyMarch.arrival_headline(repo, state, code))
	assert_eq(said.size(), 3, "and the spy who leaves")


func test_the_letters_that_came_after_one() -> void:
	state.next_missive_id = 7
	assert_eq(letters.ids_after(4), [5, 6, 7] as Array[int])
	assert_eq(letters.ids_after(7), [] as Array[int])
