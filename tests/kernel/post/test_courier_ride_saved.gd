extends GutTest
## CourierRide: a day's rides are read back from a save each in its own class.


func test_each_ride_is_read_back_in_its_class() -> void:
	var rides: Array[CourierRide] = [CourierRide.new()]
	var orders := CourierRide.Orders.new()
	orders.what = CourierRide.LAPSED
	orders.why = Msg.make("letter.receipt.gone")
	var decree := CourierRide.Decree.new()
	decree.law = "tax_rate"
	decree.reach = CourierRide.Reach.new()
	decree.reach.total = 4
	var summons := CourierRide.Summons.new()
	summons.house = "h"
	var waste := CourierRide.Waste.new()
	waste.province = "p"
	var report := CourierRide.Report.new()
	report.battle_place = "the ford"
	var spy := CourierRide.Spy.new()
	spy.missive = 3
	rides.append_array([CourierRide.Orders.new(), orders, decree, summons, waste, report, spy])
	for ride in rides:
		var back := CourierTold.new()
		back.read(JSON.parse_string(JSON.stringify(CourierTold._of(ride).to_dict())))
		assert_eq(back.ride.get_script(), ride.get_script())
		assert_eq(back.ride.to_dict(), ride.to_dict())
		assert_true(back.ride.extra.is_empty())


func test_a_ride_at_rest_saves_no_turn_it_has_not() -> void:
	var row := CourierRide.Orders.new().to_dict()
	assert_eq(row.keys(), ["what", "courier", "regiment", "town"])
