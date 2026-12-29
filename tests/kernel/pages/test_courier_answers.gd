extends GutTest
## `kernel.couriers` (CourierAnswers, docs/architecture/KERNEL_INTERFACE.md §6): what a view asks about the
## couriers and the decrees they carry is what the kernel's rules hold of them.

const SuiteData := preload("res://tests/suite_data.gd")
const LAW := "tax_rate"

var k: Kernel
var code: String


func before_each() -> void:
	k = Kernel.new(SuiteData.repo())
	k.campaign_maker = SuiteData.campaign
	k.post(&"start_campaign", [42])
	k.step()
	for unit in k.units.of_realm(k.data.resolve_realm("player_realm")):
		code = unit.regiment_code
		if Msg.is_ok(k.engine.actions.validate(__marching(), k.state)):   # not a house's, nor a fleet
			break
	k.post(&"fixture", [func(state: GameState) -> void: state.metrics["treasury"] = 10000.0])
	k.step()


func __order(request: ActionRequest) -> void:
	k.post(&"try_execute", [request])
	k.step()


func __marching() -> ActionRequest:
	var to := k.units.position_of(code) + Vector2(20.0, 0.0)
	return ActionRequest.make("ARMY_MARCH", {"regiment": code, "x": to.x, "y": to.y})


func test_how_long_a_courier_rides() -> void:
	var town: Burg = k.data.burgs.values()[0]
	assert_gt(k.couriers.days_to_unit(code), 0)
	assert_eq(k.couriers.days_to_unit("nobody"), 0)
	for unit in k.units.of_realm(k.data.resolve_realm("player_realm")):
		assert_eq(k.couriers.days_to_unit(unit.regiment_code),
			CourierSystem.eta_days(k.data, k.state, CourierKind.ORDINARY, unit.regiment_code), unit.regiment_code)
	assert_eq(k.couriers.days_to(town.at), CourierSystem.eta_days_to(k.data, k.state, CourierKind.ORDINARY, town.at))
	assert_eq(k.couriers.spy_days_to(town.at), CourierSystem.spy_eta_days(k.data, k.state, town.at))


func test_the_march_that_rides_and_the_fee_of_the_next_order() -> void:
	assert_null(k.couriers.riding_march(code))
	assert_gt(k.couriers.fee_of(code), 0)
	__order(__marching())
	var march := k.couriers.riding_march(code)
	assert_not_null(march)
	assert_eq(march.dest(), CourierSystem.riding_march(k.state, code).dest())
	assert_eq(k.couriers.fee_of(code), 0, "the next order rides with him")
	march.dest_x_m += 1000
	assert_ne(k.couriers.riding_march(code).dest(), march.dest(), "who asks holds a copy")


func test_who_sets_out_and_where_the_day_takes_him() -> void:
	__order(__marching())
	var leaving := k.couriers.setting_out(0)
	assert_eq(leaving, CourierSystem.setting_out(k.data, k.state, 0))
	assert_eq(leaving.size(), 1)
	assert_eq(k.couriers.setting_out(int(leaving[0]["courier"])), [] as Array[Dictionary], "said once")
	var rider := k.state.couriers[0]
	var ahead := k.couriers.ride_ahead(rider)
	var by_rule := CourierArrivals.ride_ahead(k.data, k.state, rider)
	assert_eq([ahead.points, ahead.share, ahead.ends], [by_rule.points, by_rule.share, by_rule.ends])
	assert_gt(ahead.points.size(), 0)


## Before a decree, as its couriers ride and a day on: the price, the places reached and those not, in order.
func test_a_decree_before_it_is_given_and_on_its_way() -> void:
	var value := str(int(LawSystem.decreed(k.data, k.state, LAW)) + 1)
	__same_of_the_decree(value, "before")
	assert_true(k.couriers.decree_quote(LAW, value).is_ok())
	__order(ActionRequest.make("LAW_SET", {"law": LAW, "value": value}))
	assert_gt(k.couriers.decree_reach(LAW).riding.size(), 0)
	assert_gt(k.couriers.decree_untold(LAW).size(), 0)
	__same_of_the_decree(value, "given")
	k.post(&"advance_day")
	k.step()
	__same_of_the_decree(value, "a day on")


func __same_of_the_decree(value: String, when: String) -> void:
	var quote := k.couriers.decree_quote(LAW, value)
	var priced := LawDecrees.preview(k.data, k.state, LAW, value)
	assert_eq([quote.key, quote.gold, quote.fee, quote.couriers, quote.max_days],
		[priced.key, priced.gold, priced.fee, priced.couriers, priced.max_days], when)
	var reach := k.couriers.decree_reach(LAW)
	var told := LawDecrees.delivery(k.data, k.state, LAW)
	assert_eq([reach.reached, reach.total, reach.riding, reach.missing, reach.last_days, reach.kinds],
		[told.reached, told.total, told.riding, told.missing, told.last_days, told.kinds], when)
	var row := func(place: LawDecrees.Untold) -> Array: return [place.scope_key, place.label, place.days, place.lost, place.sent]
	assert_eq(k.couriers.decree_untold(LAW).map(row), LawDecrees.untold(k.data, k.state, LAW).map(row), when)


func test_how_many_have_set_out() -> void:
	var before := k.couriers.sent()
	k.post(&"try_execute", [__marching()])
	k.step()
	assert_gt(k.couriers.sent(), before)
	assert_eq(k.couriers.sent(), k.state.next_courier_id)
