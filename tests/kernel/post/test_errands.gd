extends GutTest
## Every order that rides with a courier has a class of its own (Errand), and its words stand in the translation tables.

const SuiteData := preload("res://tests/suite_data.gd")

var repo: DataRepository
var state: GameState


func before_each() -> void:
	repo = SuiteData.repo()
	state = SuiteData.campaign(repo, 7)


## One order of each kind and of each way it is worded.
func __orders() -> Array[CourierOrder]:
	var town: String = repo.burgs.keys()[0]
	var foe: String = Units.regiments_of(repo, repo.resolve_realm("raider_realm"))[0].regiment_code
	return [CourierOrder.March.new(), CourierOrder.March.new(Vector2i.ZERO, foe), CourierOrder.March.new(Vector2i.ZERO, "", [], foe),
		CourierOrder.new("ARMY_GARRISON"), CourierOrder.new("ARMY_SEAT"), CourierOrder.new(CampOrders.PITCH), CourierOrder.new(CampOrders.STRIKE),
		CourierOrder.Stance.new(), CourierOrder.Stance.new("", 90), CourierOrder.Stance.new("", 90, true),
		CourierOrder.Supply.new("SUPPLY_POINT_SET", town, 1000), CourierOrder.Supply.new("SUPPLY_POINT_CLEAR", town), CourierOrder.Carry.new(9),
		CourierOrder.AreaWarrant.new("none", 1), CourierOrder.BattleWarrant.new("none"), CourierOrder.UnitWarrant.new("none"),
		CourierOrder.SiegePlan.new(town), CourierOrder.Assault.new(town), CourierOrder.Terms.new(town),
		CourierOrder.Decree.new("none", "none", 1, "none"), CourierOrder.new(CourierOrder.WASTE), CourierOrder.Summons.new("Harrow"),
		CourierOrder.Report.new(Missive.new("siege", "credible", 1, MapTargets.on_map(repo, MapTarget.burg(town)), "", [])),
		CourierOrder.Letter.new("", "offer"), CourierOrder.Letter.new("", "fulfill"), CourierOrder.new("SPY_SEND")]


func test_each_is_worded_on_the_card_and_in_the_receipt() -> void:
	var c := Courier.new(1, CourierKind.ORDINARY, Units.regiments_of(repo, repo.resolve_realm("player_realm"))[0].regiment_code)
	for order in __orders():
		c.orders = [order]
		var errand := Errands.of(repo, state, c, order)
		var of_the_receipt := [errand.said()].filter(func(line: Dictionary) -> bool: return not Msg.is_ok(line))
		for message: Dictionary in [errand.title(), errand.carried()] + of_the_receipt:
			var key := Msg.key_of(message)
			assert_ne(Words.text(NameAnswers._of(repo, state), message), key, "%s: no line %s" % [order.action_code, key])


## A regiment answers by receipt what it is to do itself, but for a battle's orders; what is done as the courier comes
## (`close`) is no order of its.
func test_which_have_a_line_in_the_receipt() -> void:
	var c := Courier.new(1, CourierKind.ORDINARY, "")
	var without := {}
	for order in __orders():
		if Msg.is_ok(Errands.of(repo, state, c, order).said()):
			without[order.action_code] = true
	assert_eq(without.keys(), ["BATTLE_ORDER", "BATTLE_TASK", CourierOrder.Decree.ACTION, CourierOrder.WASTE, CourierOrder.Summons.ACTION,
		"KING_REPORT", CourierOrder.Letter.ACTION, "SPY_SEND"])


func test_only_an_order_of_no_kind_has_the_common_class() -> void:
	var c := Courier.new(1, CourierKind.ORDINARY, "")
	for order in __orders():
		assert_ne(Errands.of(repo, state, c, order).get_script(), ColumnErrand, order.action_code)
	assert_eq(Errands.of(repo, state, c, CourierOrder.new("NO_SUCH")).get_script(), ColumnErrand)
