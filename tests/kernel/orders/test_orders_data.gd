extends GutTest
## What the orders leave behind them (OrdersData).

var orders: OrdersData


func before_each() -> void:
	orders = OrdersData.new()


func __line(metric: String) -> Change.OfMetric:
	return Change.OfMetric.new(metric, 1.0, "x")


func test_a_month_has_one_outcome_of_a_kind_of_lines() -> void:
	orders.file(OrderOutcome.new("TAX_SET"))
	orders.file_lines("LAWS", Msg.make("a"), [__line("grain")] as Array[Change.OfMetric])
	orders.file(OrderOutcome.new("TAX_SET"))
	orders.file_lines("LAWS", Msg.make("a"), [__line("unrest"), __line("grain")] as Array[Change.OfMetric])
	assert_eq(orders.recent_outcomes.map(func(o: OrderOutcome) -> String: return o.action_code), ["TAX_SET", "LAWS", "TAX_SET"])
	assert_eq(orders.recent_outcomes[1].effects.size(), 3)
	var month := orders.take_outcomes()
	assert_eq(month.size(), 3)
	assert_true(orders.recent_outcomes.is_empty(), "the next month begins with none")


func test_what_rests_may_be_ordered_again_in_its_month() -> void:
	orders.rest("LEVY_RAISE", 5)
	assert_true(orders.is_resting("LEVY_RAISE", 4))
	assert_false(orders.is_resting("LEVY_RAISE", 5))
	assert_false(orders.is_resting("TAX_SET", 0))


## A copy strikes and writes its own drafts and plans.
func test_a_copy_has_its_own_paper() -> void:
	orders.pencil("r1", WarDraft.halt())
	var c := orders.copy() as OrdersData
	c.draft_to_write("r1").carry(3)
	assert_eq([c.war_drafts["r1"].carry_days, orders.war_drafts["r1"].carry_days], [3, WarDraft.halt().carry_days])
	assert_true(c.strike_draft("r1"))
	assert_false(c.strike_draft("r1"), "there is none any more")
	assert_true(orders.war_drafts.has("r1"))
	c.plans_to_write().next_id = 7
	assert_eq(orders.war_plans.next_id, 0)

