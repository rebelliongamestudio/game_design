extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")
const Fixtures := preload("res://tests/fixtures/battle_scenario.gd")
## The march confirm's rows: one per carried load — the arrival day at its pace,
## the supplies a train of it holds, the days they last, and how many days short
## the column would fall.

var repo: DataRepository


func before_each() -> void:
	repo = SuiteData.repo()


func _marcher() -> Unit:
	for r: Unit in Units.regiments_of(repo, repo.resolve_realm("player_realm")):
		if ArmyRoute.base_pace_km(repo, r) > 0 and not r.is_naval:
			return r
	return null


func _far(s: GameState, r: Unit) -> Vector2:
	var home: Vector2 = Units.position_of(repo, s, r)
	for i in range(80, 3, -1):
		var p := home + Vector2(float(i), 0.0)
		if MapEconomy.cell_at(repo, p) >= 0:
			return p
	return home + Vector2(4, 0)


func test_one_row_a_load_in_the_tables_order() -> void:
	var s := SuiteData.campaign(repo, 7)
	var r := _marcher()
	var code := r.regiment_code
	var rows := MarchLoad.of(repo, s, code, _far(s, r), [])
	assert_eq(rows.size(), repo.army_carry_loads.size())
	for i in rows.size():
		assert_eq(rows[i].days, repo.army_carry_loads[i].days)
		assert_eq(Words.text(NameAnswers._of(repo, s), rows[i].label), repo.army_carry_loads[i].label)


## A train of N days holds ceil(use × N / 30) supplies (the in-town top-up's
## own target) and they last days_in_hand of that.
func test_a_loads_supplies_and_their_days_are_the_refills_own_sums() -> void:
	var s := SuiteData.campaign(repo, 7)
	var r := _marcher()
	var code := r.regiment_code
	var use := ArmyStores.supply_use(repo, r, s)
	for row: MarchLoad in MarchLoad.of(repo, s, code, _far(s, r), []):
		var n := row.days
		@warning_ignore("integer_division")
		var units := (use * n + 29) / 30
		assert_eq(row.units, units, "%d days" % n)
		assert_eq(row.lasts, ArmyStores.days_in_hand(units, use))


func test_the_arrival_is_the_ride_and_the_march_at_the_loads_pace() -> void:
	var s := SuiteData.campaign(repo, 7)
	var r := _marcher()
	var code := r.regiment_code
	var to := _far(s, r)
	var rows := MarchLoad.of(repo, s, code, to, [])
	for row: MarchLoad in rows:
		assert_eq(row.arrive, MarchForecast.arrival_days(repo, s, code, to, Vector2(-1, -1), -1, [],
			row.days))
		assert_eq(row.arrive - row.march, CourierSystem.eta_days(repo, s, CourierKind.ORDINARY, code),
			"the ride, then the march")
	assert_gte((rows.back() as MarchLoad).march, rows[0].march, "the heaviest train is never the quicker")


func test_the_rows_of_a_unit_in_a_battle_add_no_courier_day() -> void:
	var s := SuiteData.campaign(repo, 8)
	var r := _marcher()
	var code := r.regiment_code
	Play.in_battle(s, [code])
	var to := _far(s, r)
	for row: MarchLoad in MarchLoad.of(repo, s, code, to, []):
		assert_eq(row.arrive, MarchForecast.arrival_days(repo, s, code, to,
			Vector2(-1, -1), 0, [], row.days))


## In the field the column sets out with what it holds: with nothing it falls
## short by every day of the march. In a town of the realm it is topped up to
## the load first.
func test_short_counts_the_days_the_stores_will_not_cover() -> void:
	var s := SuiteData.campaign(repo, 7)
	var r := _marcher()
	var code := r.regiment_code
	Regiment.edit_of(s, code).supplies = 0
	var to := _far(s, r)
	var in_town := SupplyLines.home_town(repo, s, code) != ""
	for row: MarchLoad in MarchLoad.of(repo, s, code, to, []):
		if in_town:
			assert_eq(row.set_out, row.lasts, "a town tops it up to the load")
		else:
			assert_eq(row.set_out, 0)
		assert_eq(row.short, maxi(0, row.march - row.set_out))


func test_a_march_of_several_reads_the_last_arrival_the_trains_together_and_the_worst_shortfall() -> void:
	var a: Array[MarchLoad] = [_load(10, 9, 7, 100, 10, 0), _load(20, 11, 9, 200, 20, 0)]
	var b: Array[MarchLoad] = [_load(10, 12, 10, 50, 6, 4), _load(20, 14, 12, 100, 6, 6)]
	var g := MarchLoad.together({"r2": b, "r1": a})
	assert_eq(g.size(), 2)
	assert_eq([g[0].days, g[0].arrive, g[0].units, g[0].short], [10, 12, 150, 4])
	assert_eq([g[1].arrive, g[1].units, g[1].short, g[1].set_out], [14, 300, 6, 6])
	assert_eq(a[0].arrive, 9, "the regiments' own rows are left alone")


func _load(days: int, arrive: int, march: int, units: int, set_out: int, short: int) -> MarchLoad:
	var out := MarchLoad.new()
	out.days = days
	out.arrive = arrive
	out.march = march
	out.units = units
	out.lasts = days
	out.set_out = set_out
	out.short = short
	return out


## A regiment its battle holds has no day of arrival, neither on the loads nor counted with a courier's ride, and
## is told what helps; ordered off, it has one again. With a limit the count stays under it.
func test_a_regiment_held_in_battle_has_no_day_of_arrival() -> void:
	var fight := Fixtures.formed()
	var s: GameState = fight["state"]
	repo = fight["repo"]
	var code: String = (fight["battle"] as Battle).def.units[0]
	var r := Units.row(repo, code, s)
	var to := _far(s, r)
	assert_eq(MarchForecast.arrival_days(repo, s, code, to), MarchForecast.NEVER)
	assert_eq(MarchForecast.march_days_between(repo, s, code, Units.position_of(repo, s, r), to, -1, [], -1, 5), 5)
	assert_eq(Msg.key_of(MarchForecast.never_why(s, [code])), "army.march.held_why")
	for row in MarchLoad.of(repo, s, code, to, []):
		assert_eq([row.arrive, row.short, Msg.key_of(row.never)], [MarchForecast.NEVER, 0, "army.march.held"])
	Regiment.edit_of(s, code).tie.battle_retreat = true
	assert_gt(MarchForecast.arrival_days(repo, s, code, to), 0)


## A march longer than a forecast walks is told as one that does not get there; so is one of several with it.
func test_a_march_without_end_is_no_number_of_days() -> void:
	var s := SuiteData.campaign(repo, 7)
	var r := _marcher()
	var code := r.regiment_code
	var ends := MarchLoad.of(repo, s, code, _far(s, r), [])
	repo.balance["army_march_days_cap"] = 1.0
	var endless := MarchLoad.of(repo, s, code, _far(s, r), [])
	assert_eq([endless[0].arrive, Msg.key_of(endless[0].never)], [MarchForecast.NEVER, "army.march.never"])
	assert_gt(ends[0].arrive, 0)
	assert_eq(ends[0].with(endless[0]).arrive, MarchForecast.NEVER)
	assert_eq(endless[0].with(ends[0]).arrive, MarchForecast.NEVER)
