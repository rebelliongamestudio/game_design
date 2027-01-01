extends GutTest
## What a province needs, what price its stock asks for, what is eaten at a price and how fast a price moves
## (MarketPrice, data/economy/balance.csv). Prices are per mille of the base price.

const SuiteData := preload("res://tests/suite_data.gd")

var repo: DataRepository


func before_each() -> void:
	repo = SuiteData.repo()


func test_what_a_province_needs() -> void:
	assert_eq(MarketPrice._need(repo, 42000, "civil"), 840)      # 42 carts
	assert_eq(MarketPrice._need(repo, 651218, "strategic"), 296)


func test_how_long_a_stock_lasts() -> void:
	assert_eq(MarketPrice._cover(repo, 2520, 840), 3000)   # three months
	assert_eq(MarketPrice._cover(repo, 100, 840), 119)
	assert_eq(MarketPrice._cover(repo, 0, 840), 0)


func test_the_price_a_cover_asks() -> void:
	for at: Array in [[0, 2000], [1500, 1500], [2000, 1333], [3000, 1000], [4000, 867], [4500, 800], [6000, 600], [20000, 600]]:
		assert_eq(MarketPrice._asked(repo, at[0]), at[1], "cover %d" % at[0])


func test_dear_bread_is_eaten_less_and_cheap_bread_more() -> void:
	assert_eq(MarketPrice._eaten(repo, 1000, 1000), 1000)
	assert_eq(MarketPrice._eaten(repo, 1000, 2000), 700)
	assert_eq(MarketPrice._eaten(repo, 1000, 600), 1120)
	assert_eq(MarketPrice._eaten(repo, 840, 1100), 814)   # 814.8: the rest is dropped


func test_a_filling_market_takes_less_of_what_is_over_its_need() -> void:
	# the cover as the month begins -> what is taken of 1000 units made against a need of 400
	for at: Array in [[0, 1000], [6000, 1000], [6001, 999], [7500, 700], [8999, 400], [9000, 400], [20000, 400]]:
		assert_eq(MarketPrice._taken(repo, 1000, 400, at[0]), at[1], "cover %d" % at[0])
	for made: int in [0, 399, 400]:
		assert_eq(MarketPrice._taken(repo, made, 400, 20000), made, "no more than is needed: all of it")


func test_a_price_goes_one_step_a_month() -> void:
	assert_eq(MarketPrice._next(repo, 1000, 2000), 1100)
	assert_eq(MarketPrice._next(repo, 1000, 600), 900)
	assert_eq(MarketPrice._next(repo, 1000, 970), 970)


func test_a_province_without_people_keeps_its_price() -> void:
	assert_eq(MarketPrice._cover(repo, 500, 0), 3000)
	assert_eq(MarketPrice._asked(repo, MarketPrice._cover(repo, 500, 0)), 1000)
