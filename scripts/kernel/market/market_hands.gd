class_name MarketHands
extends RefCounted
## The working hands of a province (data/economy/balance.csv market_hands_*): how many stand at strategic goods,
## per mille of those at rest (ProvinceMarket.hands). The dearer strategic goods are than civil ones, the more the
## two prices ask; the hands step towards that month by month, and turn what of each pool comes on the market: more
## of the strategic for fewer of the civil, market_hands_weight units lost for each gained, never more than
## market_hands_reach of the civil goods at rest. The rent itself does not move.


## The hands that the two prices ask.
static func _asked(repo: DataRepository, civil_price: int, strategic_price: int) -> int:
	var more := int(repo.bal("market_hands_answer")) * (strategic_price - civil_price)   # millionths
	@warning_ignore("integer_division")  # whole per mille
	return clampi(1000 + more / 1000, int(repo.bal("market_hands_least")), int(repo.bal("market_hands_most")))


## A month after standing at `now`, the hands that are asked to be `wanted`: one step nearer, or there.
static func _next(repo: DataRepository, now: int, wanted: int) -> int:
	var step := int(repo.bal("market_hands_step"))
	return now + clampi(wanted - now, -step, step)


## What comes on the market with `hands` where `rest_civil` and `rest_strategic` units come with the hands at
## rest: civil, strategic. The strategic are a whole number, the nearest, and the civil go by the units of them
## gained or lost, so that none is lost to rounding where there are few.
static func _shifted(repo: DataRepository, rest_civil: int, rest_strategic: int, hands: int) -> Vector2i:
	@warning_ignore("integer_division")  # to the nearest unit, a half up
	var strategic := (rest_strategic * hands + 500) / 1000
	var civil := rest_civil - int(repo.bal("market_hands_weight")) * (strategic - rest_strategic)
	@warning_ignore("integer_division")  # whole units
	var reach := rest_civil * int(repo.bal("market_hands_reach")) / 1000
	return Vector2i(maxi(clampi(civil, rest_civil - reach, rest_civil + reach), 0), strategic)
