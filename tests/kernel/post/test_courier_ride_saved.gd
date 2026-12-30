extends GutTest
## CourierRide: a day's rides are read back from a save each in its own class.


func test_each_ride_is_read_back_in_its_class() -> void:
	var rides: Array[CourierRide] = [CourierRide.new()]
	var orders := CourierRide.Orders.new()
	orders.what = CourierRide.LAPSED
	orders.why = Msg.make("letter.receipt.gone")
	orders.supply = [RegimentNews.of_supply(RegimentNews.ORDER_VOID, "a", "t")]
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
	spy.host_food = HostNews.of_rows([{"type": HostNews.FOOD, "host": "H", "day": 4, "news": EnemyFood.FOUND, "by": ""}])
	rides.append_array([CourierRide.Orders.new(), orders, decree, summons, waste, report, spy])
	var journal := DayJournal.new()
	journal.couriers = rides
	var saved: Dictionary = JSON.parse_string(JSON.stringify(journal.to_dict()))
	var back := DayJournal.new()
	back.read(saved)
	assert_eq(back.couriers.map(func(ride: CourierRide) -> Script: return ride.get_script()),
		rides.map(func(ride: CourierRide) -> Script: return ride.get_script()))
	assert_eq(StateRecord.save_list(back.couriers), StateRecord.save_list(rides))
	assert_true(back.couriers.all(func(ride: CourierRide) -> bool: return ride.extra.is_empty()))


func test_a_ride_at_rest_saves_no_turn_it_has_not() -> void:
	var row := CourierRide.Orders.new().to_dict()
	assert_eq(row.keys(), ["what", "courier", "regiment", "town"])
