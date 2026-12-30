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


func test_a_line_tells_a_goods_param_in_carts() -> void:
	var names := NameAnswers.of(repo, SuiteData.campaign(repo, 7))
	assert_eq(Words.text(names, GoodsFigure.stored("grain", 20)), "1 cart")
	assert_eq(Words.text(names, GoodsFigure.stored("strategic", 1089)), "13.6 carts")
	assert_eq(Words.text(names, GoodsFigure.change("lord_civil", -20)), "−1 cart")
	assert_eq(Words.text(names, GoodsFigure.cost("lord_strategic", 20)), "0.3 carts")
	assert_eq(Words.text(names, GoodsFigure.stored("treasury", 1980)), "1,980")
