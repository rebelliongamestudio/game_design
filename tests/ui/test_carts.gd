extends GutTest
## Amounts of goods are read in carts (Carts; data/economy/balance.csv cart_*_units).

const SuiteData := preload("res://tests/suite_data.gd")

var repo: DataRepository


func before_all() -> void:
	repo = SuiteData.repo()


func test_a_store_is_rounded_down_and_a_cost_up() -> void:
	assert_eq(Carts.stored(1089, "strategic", repo), "13.6")
	assert_eq(Carts.stored(39600, "civil", repo), "1,980")
	assert_eq(Carts.stored(3497, "civil", repo), "174")
	assert_eq(Carts.cost(20, "strategic", repo), "0.3")
	assert_eq(Carts.cost(75, "civil", repo), "3.8")
	assert_eq(Carts.cost(200, "civil", repo), "10")


func test_a_little_is_not_nothing() -> void:
	assert_eq(Carts.stored(4, "strategic", repo), "<0.1")
	assert_eq(Carts.stored(0, "strategic", repo), "0")


func test_a_change_carries_its_sign() -> void:
	assert_eq(Carts.signed(-6000, "civil", repo), "−300")
	assert_eq(Carts.signed(2397, "civil", repo), "+119")


## A price reads the same when it is offered and once it is paid: the size of a loss is rounded up.
func test_a_loss_reads_as_the_cost_did() -> void:
	for spent: Array in [[20, "strategic"], [75, "civil"], [125, "civil"]]:
		assert_eq(Carts.signed(-int(spent[0]), spent[1], repo), "−" + Carts.cost(spent[0], spent[1], repo), str(spent))


func test_a_change_at_its_edges() -> void:
	assert_eq(Carts.signed(1999, "civil", repo), "+99.9")
	assert_eq(Carts.signed(2000, "civil", repo), "+100")
	assert_eq(Carts.signed(-1999, "civil", repo), "−100")
	assert_eq(Carts.signed(-2000, "civil", repo), "−100")
	assert_eq(Carts.signed(-2001, "civil", repo), "−101")
	assert_eq(Carts.signed(0, "civil", repo), "+0")
	assert_eq(Carts.stored(-125, "civil", repo), "−6.2")
	assert_eq(Carts.signed(4, "strategic", repo), "+<0.1")
	assert_eq(Carts.signed(-4, "strategic", repo), "−0.1")


func test_a_line_tells_a_goods_param_in_carts() -> void:
	var names := NameAnswers._of(repo, SuiteData.campaign(repo, 7))
	assert_eq(Words.text(names, GoodsFigure.stored("grain", 20)), "1 cart")
	assert_eq(Words.text(names, GoodsFigure.stored("strategic", 1089)), "13.6 carts")
	assert_eq(Words.text(names, GoodsFigure.change("lord_civil", -20)), "−1 cart")
	assert_eq(Words.text(names, GoodsFigure.cost("lord_strategic", 20)), "0.3 carts")
	assert_eq(Words.text(names, GoodsFigure.stored("treasury", 1980)), "1,980")


## A forge's 3 iron are 12 units, 0.15 of a cart: what it eats is rounded up.
func test_what_a_building_eats_is_rounded_up() -> void:
	var names := NameAnswers._of(repo, SuiteData.campaign(repo, 7))
	assert_eq(Array(Words.each(names, CardSlots.brings(repo, "smithy"))).filter(
		func(line: String) -> bool: return line.begins_with("uses up")), ["uses up 0.2 carts of iron a month"])


## A spy's range of goods says the word once.
func test_a_range_of_goods_says_carts_once() -> void:
	var names := NameAnswers._of(repo, SuiteData.campaign(repo, 7))
	var report := Missive.Span.new("output", "", 50, 60)
	report.of_good("civil", 1)
	assert_eq(Words.text(names, report.told()), "≈ 2.5–3 carts")
	TranslationServer.set_locale("zh")
	assert_eq(Words.text(names, report.told()), "≈ 2.5–3 车")
	TranslationServer.set_locale("en")

