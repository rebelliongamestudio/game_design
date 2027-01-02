class_name GoodsFigure
extends RefCounted
## Which of the realm's figures count goods, and of which pool, and how a message hands such a figure to a
## screen: in the pool's units, under a param whose ending Words reads as carts (docs/design/I18N.md §5).
## A line written for one pool names that ending itself; a line any figure can stand in takes the figure as a
## message made here. Everything is in units: nothing here changes a figure.

## A metric's pool, or a pool's own code.
const __POOL_OF := {"grain": "civil", "lord_civil": "civil", "civil": "civil",
	"strategic": "strategic", "lord_strategic": "strategic"}


## "civil" or "strategic" for a figure of goods, "" for any other (gold, people, a score).
static func pool_of(metric: String) -> String:
	return __POOL_OF.get(metric, "")


## The pool a world field's path counts, by its last part ("metrics.civil"), or "".
static func pool_of_path(path: String) -> String:
	return pool_of(path.get_slice(".", path.get_slice_count(".") - 1))


## The param `name` of a line about `metric`: with its pool's cart ending, or as it stands for a figure
## that is no goods. `kind` is "carts" (a store or an income), "cost" (rounded up) or "carts_signed".
static func param(metric: String, name: String, kind := "carts") -> String:
	var pool := pool_of(metric)
	if pool == "":
		return name
	return "%s_as_%s_%s" % [name, pool, kind]


## A store or an income of `metric` as a value for a param: carts for goods, the grouped figure otherwise.
static func stored(metric: String, units: int) -> Variant:
	match pool_of(metric):
		"civil":
			return Msg.make("goods.figure.civil_stored", {"units_as_civil_carts": units})
		"strategic":
			return Msg.make("goods.figure.strategic_stored", {"units_as_strategic_carts": units})
	return Msg.num(units)


## What something takes of `metric`, rounded up, as stored().
static func cost(metric: String, units: int) -> Variant:
	match pool_of(metric):
		"civil":
			return Msg.make("goods.figure.civil_cost", {"units_as_civil_cost": units})
		"strategic":
			return Msg.make("goods.figure.strategic_cost", {"units_as_strategic_cost": units})
	return Msg.num(units)


## A change of a figure of goods with its sign; null for one that is no goods, which its line writes itself.
static func change(metric: String, units: int) -> Variant:
	match pool_of(metric):
		"civil":
			return Msg.make("goods.figure.civil_change", {"units_as_civil_carts_signed": units})
		"strategic":
			return Msg.make("goods.figure.strategic_change", {"units_as_strategic_carts_signed": units})
	return null


## What `units` of one good put into its pool, or take out of it, as a value for a param: in carts.
static func of_good(repo: DataRepository, good: String, units: int) -> Variant:
	var ge := repo.goods_economy_of(good)
	return stored(ge.pool, ge.worth_of(units))


## What taking `units` of one good takes of its pool, rounded up, as of_good().
static func cost_of_good(repo: DataRepository, good: String, units: int) -> Variant:
	var ge := repo.goods_economy_of(good)
	return cost(ge.pool, ge.worth_of(units))


## Goods' worth, which is named as gold and never counted in carts.
static func _worth(gold: int) -> Dictionary:
	return Msg.make("card.gold", {"gold": Msg.grouped(gold)})


## A range of goods of `pool`, which says "carts" once.
static func _span(pool: String, low: int, high: int) -> Dictionary:
	if pool == "strategic":
		return Msg.make("goods.figure.strategic_span", {"low_as_strategic_figure": low, "high_as_strategic_carts": high})
	return Msg.make("goods.figure.civil_span", {"low_as_civil_figure": low, "high_as_civil_carts": high})


## How long a stock lasts in months to one decimal, from its cover in per mille of a month
## (ProvinceMarkets.cover_of), as a value for a param.
static func months_of_cover(cover: int) -> String:
	return "%.1f" % (cover / 1000.0)


## The units of `pool` in one cart (data/economy/balance.csv).
static func units_a_cart(pool: String, data: DataRepository) -> int:
	return int(data.bal("cart_%s_units" % pool))
