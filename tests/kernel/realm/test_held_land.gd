extends GutTest
## What land taken by arms pays (HeldLand): its holder's share by the months he has held the town, nothing to
## the realm that lost it, and the same figures in the purses, the towns, the letters, the card and the ledger.

const SuiteData := preload("res://tests/suite_data.gd")
const CrownSiege := preload("res://tests/crown_siege.gd")

var repo: DataRepository
var ours: String
var raider: String


func before_each() -> void:
	repo = SuiteData.repo()
	ours = repo.resolve_realm("player_realm")
	raider = repo.resolve_realm("raider_realm")


## `town` in the hands of `occupier` for `days` days, taken by hand: its manors his house's.
func __taken(s: GameState, town: String, occupier: String, days := 0) -> void:
	var house := MapManors.crown(s) if occupier == ours else MapProvince.house_name_of(repo, repo.capital_of(raider).province_code)
	var from := MapOwnership.town_holder(repo, s, town)
	var cells := {}
	for cell: int in SiegeSystem._taken_cells(repo, s, town):
		cells[str(cell)] = MapManors.owner_of(repo, s, cell)
		MapManors.set_owner(repo, s, cell, house, "test")
	s.land.occupy(Occupation.make(town, occupier, from, house, "", "a test", s.absolute_day() - days, cells))


## A town of `realm` whose land makes tax, civil and strategic goods; the capital, or the first by code.
func __town_of(s: GameState, realm: String) -> String:
	var codes := repo.burgs.keys()
	codes.sort()
	for code: String in codes:
		if s.land.realm_of(repo.province_of_burg(code)) != realm or code == repo.capital_of(realm).code:
			continue
		var month := __all_of(s, code)
		if month.tax > 9 and month.civil > 9 and month.strategic > 9:
			return code
	return ""


func __all_of(s: GameState, town: String) -> MonthYield:
	return __part_of(s, town, 1000)


func __part_of(s: GameState, town: String, permille: int) -> MonthYield:
	var out := MonthYield.new()
	for cell: int in SiegeSystem._taken_cells(repo, s, town):
		var line := RealmEconomy.line_of(repo, s, cell)
		@warning_ignore("integer_division")
		out.add(MonthYield.new(int(line["tax"]) * permille / 1000, int(line["strategic"]) * permille / 1000, int(line["civil"]) * permille / 1000))
	return out


func __campaign() -> GameState:
	var s := SuiteData.campaign(repo, 7)
	s.tick = 9
	return s


func test_the_share_grows_with_the_months_held() -> void:
	var s := __campaign()
	var town := __town_of(s, ours)
	__taken(s, town, raider)
	var fell := s.absolute_day()
	var got: Array[int] = []
	for month in 8:
		s.land.occupation_to_write(town).day = fell - month * Calendar.DAYS_PER_TICK
		got.append(HeldLand.share_of(repo, s, town))
	assert_eq(got, [300, 300, 600, 600, 800, 800, 1000, 1000] as Array[int])
	assert_null(HeldLand.next_share(repo, s, town), "nothing comes after the whole")
	s.land.occupation_to_write(town).day = fell - 59
	assert_eq(HeldLand.share_of(repo, s, town), 300, "the sixtieth day is still the second month")
	var next := HeldLand.next_share(repo, s, town)
	assert_eq([next.share_permille, HeldLand.day_of(s, town, next)], [600, fell + 1])


func test_what_a_foe_holds_pays_his_realm_and_not_ours() -> void:
	var s := __campaign()
	var town := __town_of(s, ours)
	var all := __all_of(s, town)
	var before := RealmEconomy.realm(repo, s).whole
	__taken(s, town, raider)
	var now := RealmEconomy.realm(repo, s).whole
	assert_eq([before.tax - now.tax, before.strategic - now.strategic, before.civil - now.civil], [all.tax, all.strategic, all.civil])
	var share := __part_of(s, town, 300)
	assert_true(HeldLand.month_of(repo, s, town).same_as(share))
	assert_eq(TownStores.month_of_occupied(repo, s, town), share.strategic * TownStores.units_per_gold(repo))
	var path := "economy.kingdoms.%s.treasury" % raider
	var had := float(WorldFigures.value_of(repo, s, path))
	HeldLand.pay_foes(repo, s)
	assert_almost_eq(float(WorldFigures.value_of(repo, s, path)) - had, float(share.tax + share.civil), 0.01)


## The purses read what is cached under the day: the share of the next stage counts on its day, not later.
func test_the_purses_turn_with_the_stage() -> void:
	var s := __campaign()
	var town := __town_of(s, raider)
	var before := RealmEconomy.purses(repo, s).lord
	__taken(s, town, ours, 59)
	for permille: int in [300, 600]:
		var share := __part_of(s, town, permille)
		var now := RealmEconomy.purses(repo, s).lord
		assert_eq([now.tax - before.tax, now.strategic - before.strategic, now.civil - before.civil],
			[share.tax, share.strategic, share.civil], "at %d" % permille)
		s.day += 1


## The settlement credits the towns with what it credits the purse; the goods of land abroad land at home.
func test_what_the_king_holds_abroad_lands_in_a_town_of_his() -> void:
	var s := __campaign()
	var town := __town_of(s, raider)
	__taken(s, town, ours)
	var lord := 0
	var inflow := TownStores.month_inflow(repo, s)
	for t: String in inflow:
		assert_true(TownStores.is_realm_town(repo, s, t))
		lord += inflow[t].lord
	assert_eq(lord, RealmEconomy.purses(repo, s).lord.strategic)
	HeldLand.pay_foes(repo, s)
	assert_eq(s.land.occupation_of(town).stores, 0)


func test_the_realm_that_lost_land_has_the_less_income() -> void:
	var s := __campaign()
	var before := ForeignCourts.month_income(repo, s, raider)
	__taken(s, __town_of(s, raider), ours)
	assert_lt(ForeignCourts.month_income(repo, s, raider), before)


func test_the_steward_the_card_and_the_ledger_say_what_the_purses_got() -> void:
	var s := __campaign()
	var home := MapManors.home_province(repo, s)
	var lost: String = repo.provinces[home].capital_burg
	var won := __town_of(s, raider)
	__taken(s, lost, raider)
	__taken(s, won, ours)
	assert_true(home in MapManors.controlled_provinces(repo, s), "the crown still controls it")
	var share := __part_of(s, won, 300)
	var letter := MonthLetters.steward(repo, s, s.tick)
	var params: Dictionary = letter.fact("province@" + home).text["params"]
	var realm := RealmEconomy.realm_province(repo, s, home)
	assert_eq([params["tax"], params["strategic_as_strategic_carts"], params["civil_as_civil_carts"]], [Msg.num(realm.tax), realm.strategic, realm.civil])
	params = letter.fact("held@" + won).text["params"]
	assert_eq([params["tax"], params["strategic_as_strategic_carts"], params["civil_as_civil_carts"], params["share"]],
		[Msg.num(share.tax), share.strategic, share.civil, 30])
	params = MapCards.burg_card(repo, s, won).fact("taken_brings").text["params"]
	assert_eq([params["tax"], params["strategic_as_strategic_carts"], params["civil_as_civil_carts"], params["share"]],
		[Msg.num(share.tax), share.strategic, share.civil, 30])
	for pool: String in ["tax", "strategic", "civil"]:
		var told := 0
		for cell: int in HeldLand.cells_of(repo, s, won):
			told += int(LedgerLinks.yields(repo, s, "manor:%d" % cell, pool, "gold")[0].flow)
		assert_eq(told, share.of(pool), pool)
	for cell: int in HeldLand.cells_of(repo, s, lost):
		assert_eq(LedgerLinks.yields(repo, s, "manor:%d" % cell, "civil", "gold"), [] as Array[LedgerLink.Reading])


func test_a_town_whose_land_is_the_realms_again_pays_in_full() -> void:
	var s := __campaign()
	var town := __town_of(s, raider)
	__taken(s, town, ours)
	MapOwnership.set_owner(repo, s, repo.province_of_burg(town), ours, "a test")
	assert_eq(HeldLand.cells_of(repo, s, town), [] as Array[int])
	assert_true(RealmEconomy.realm(repo, s).taken.same_as(MonthYield.new()))


func test_the_letter_of_the_fall_says_what_the_land_pays() -> void:
	var s := __campaign()
	var lost := __town_of(s, ours)
	__taken(s, lost, raider)
	var said := MonthLetters.held_land(repo, s, lost)
	assert_eq(Msg.key_of(said), "letter.held.theirs")
	assert_eq([said["params"]["tax"], said["params"]["share"], said["params"]["last"], said["params"]["months"]],
		[Msg.num(__all_of(s, lost).tax), 30, 100, 6])
	var won := __town_of(s, raider)
	__taken(s, won, ours)
	assert_eq(Msg.key_of(MonthLetters.held_land(repo, s, won)), "letter.held.ours")
	for town in [lost, won]:
		assert_ne(Words.text(NameAnswers.of(repo, s), MonthLetters.held_land(repo, s, town)), "")
	var day := s.absolute_day()
	var letter := MissiveWriter.battle_report(repo, s, [], SiegeNews.of_rows([
		{"kind": "siege_fallen", "town": lost, "host": "main", "days": 4, "day": day, "garrison_out": 1},
		{"kind": "defeat_town_lost", "town": lost, "host": "main", "day": day, "gold": 8, "morale": 8}]))
	assert_eq(Msg.key_of(letter.fact("held@" + lost).text), "letter.held.theirs")
	SiegeLetters.route(repo, s, SiegeNews.of_rows([{"kind": "siege_ours_taken", "town": won, "days": 4, "sack": 0, "day": day}]))
	var sent := (s.post.couriers.back().orders[0] as CourierOrder.Report).letter
	assert_true(sent.facts.any(func(f: Missive.Fact) -> bool: return Msg.key_of(f.told()) == "letter.held.ours"))
