extends GutTest
## The king's letters as the post keeps them (PostData), and what it writes of as it happens (PostListener).

const SuiteData := preload("res://tests/suite_data.gd")

var repo: DataRepository
var s: GameState


func before_each() -> void:
	repo = SuiteData.repo()
	s = SuiteData.campaign(repo, 7)
	s.post = PostData.new()


func __letter(title := "a letter") -> Missive:
	return Missive.new("council", "truth", 1, MapTarget.point(Vector2.ZERO), title, [])


func test_a_letters_number_goes_to_no_other() -> void:
	assert_eq([s.post.file(__letter()), s.post.file(__letter())], [1, 2])
	s.post.drop_letter(s.post.missives[1])
	assert_eq(s.post.file(__letter()), 3)
	assert_eq(s.post.missives.map(func(m: Missive) -> int: return m.id), [1, 3])
	assert_null(s.post.letter_to_write(2))


func test_a_copy_reads_its_letters_for_itself() -> void:
	s.post.file(__letter())
	var copy := s.copy()
	copy.post.letter_to_write(1).opened = true
	copy.post.file(__letter())
	assert_false(s.post.missives[0].opened)
	assert_eq([s.post.missives.size(), copy.post.missives.size()], [1, 2])


## The save names the letters as it did when they stood on the state itself.
func test_the_save_has_them_under_their_own_keys() -> void:
	s.post.file(__letter())
	s.post.see_all()
	var saved := s.to_dict()
	assert_eq(saved["missives"].size(), 1)
	var back := SuiteData.reloaded(s)
	assert_eq([back.post.next_missive_id, back.post.missives_seen_id, back.post.missives[0].title], [1, 1, "a letter"])


func __told() -> Array[News]:
	var loan := CrownLoan.new()
	loan.to = "Harrow"
	loan.repay = 100
	loan.security = CrownLoan.Security.of_tariff(String(repo.burgs.keys()[0]))
	return [LoanComesDue._of(loan, 2), LoanDefaulted._of(loan, 40, loan.security), PlotFound._of(repo.resolve_realm("neighbor_realm"), "Harrow", 50)]


func test_what_happened_is_written_of_at_once() -> void:
	for news in __told():
		NewsBus.post(repo, s, news)
	assert_eq(s.post.missives.map(func(m: Missive) -> String: return m.kind), ["loan", "loan", "plot"])
	assert_true(s.news_box.rows.is_empty(), "and nothing waits")


## An order is tried on a copy: what it would bring about is told there, and the king gets no letter of it.
func test_what_is_only_tried_writes_to_nobody() -> void:
	var tried := StateTx.trial(s)
	var before := SaveLoad._state_hash(s)
	for news in __told():
		NewsBus.post(repo, tried, news)
	assert_eq(tried.post.missives.size(), 3)
	assert_true(s.post.missives.is_empty())
	assert_eq(SaveLoad._state_hash(s), before)
