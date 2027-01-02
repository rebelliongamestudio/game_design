extends GutTest
const People := preload("res://tests/fixtures/military_people.gd")
const SuiteData := preload("res://tests/suite_data.gd")
## The fog on the cards.

var repo: DataRepository


func before_each() -> void:
	repo = SuiteData.repo()
	DevMode.on = false


## DEV MODE is a static — never let one test's switch outlive it,
## even when the test aborts before its own last line.
func after_each() -> void:
	DevMode.on = false


func _foreign_manor(s: GameState) -> int:
	var realm := repo.resolve_realm("player_realm")
	var ids := repo.manors.keys()
	ids.sort()
	for id: int in ids:
		if s.land.realm_of(s.land.province_of(id)) != realm \
				and RealmEconomy.line_of(repo, s, id).people >= 500:
			return id
	return -1


func _foreign_regiment() -> String:
	var realm := repo.resolve_realm("player_realm")
	var army := ArmySystem.roster(repo)
	var codes := army.keys()
	codes.sort()
	for code: String in codes:
		var r: Unit = army[code]
		if r.kingdom_code != realm and ArmySystem.headcount(repo, r) >= 100:
			return code
	return ""


## Everything a card says, in words: its head, its facts, its icons and their tooltips, what
## is known of land the crown does not see, and its goods and purses.
func _texts(s: GameState, card: FactCard) -> String:
	var said: Array = [card.title, card.subtitle, card.ask]
	var facts: Array = card.facts.duplicate()
	if card is FactCard.OfLand:
		var land: FactCard.OfLand = card
		facts.append_array(land.estimates)
		said.append_array([str(land.wealth), str(land.treasury)])
		said.append_array(land.production.map(func(g: FactCard.Output) -> String: return str(g.units)))
	if card is FactCard.OfManor:
		facts.append_array((card as FactCard.OfManor).stats)
		said.append_array((card as FactCard.OfManor).rates.map(func(g: FactCard.Output) -> String: return str(g.units)))
	if card is FactCard.Army:
		facts.append_array((card as FactCard.Army).stats)
	for f: FactCard.Fact in facts:
		said.append_array([f.label, f.text])
		if f is FactCard.Stat:
			said.append((f as FactCard.Stat).tooltip)
	return " ".join(said.map(func(v: Variant) -> String: return Words.text(NameAnswers._of(repo, s), v)))


## What is known of one thing on a fogged card, by the code of the fact.
func _known(card: FactCard.OfLand, code: String) -> FactCard.Estimate:
	for e in card.estimates:
		if e.code == code:
			return e
	return null


func _leaks(text: String, n: int) -> bool:
	return n >= 100 and (text.contains(str(n)) or text.contains(Msg.num(n)))


func test_a_foreign_manor_card_shows_no_true_figures() -> void:
	var s := SuiteData.campaign(repo, 7)
	var cell := _foreign_manor(s)
	var line := RealmEconomy.line_of(repo, s, cell)
	var card := MapCards._manor_card(repo, s, cell)
	assert_eq(card.known, "basic")
	assert_false(_leaks(_texts(s, card), line.people), "people")
	assert_false(card.estimates.is_empty())
	for e in card.estimates:
		assert_false(_leaks(Words.text(NameAnswers._of(repo, s), e.text), line.tax), "tax")


func test_a_foreign_burg_card_is_fogged() -> void:
	var s := SuiteData.campaign(repo, 7)
	var realm := repo.resolve_realm("player_realm")
	for code: String in repo.burgs:
		var b := repo.burgs[code]
		if s.land.realm_of(b.province_code) == realm:
			continue
		var card := MapCards._burg_card(repo, s, code)
		assert_ne(card.known, "full")
		assert_false(_leaks(_texts(s, card), b.population), "population of " + code)
		assert_eq(card.wealth, 0.0)
		assert_eq(card.treasury, 0.0)
		return


func test_a_foreign_regiments_army_card_carries_no_exact_headcount() -> void:
	var s := SuiteData.campaign(repo, 7)
	var code := _foreign_regiment()
	var r: Unit = Units.row(repo, code, s)
	var total := ArmySystem.headcount(repo, r)
	var card := MapRegiments._army_card(repo, code, s)
	assert_false(_leaks(_texts(s, card), total), "headcount")


func test_a_foes_army_card_shows_words_not_figures() -> void:
	var s := SuiteData.campaign(repo, 7)
	var code := String(ArmySystem.host_units(repo, null, repo.raid_hosts[0])[0])
	var r: Unit = Units.row(repo, code, s)
	var total := ArmySystem.headcount(repo, r)
	assert_true(s.force.foes.has(code), "a spawned foe")
	assert_true(People.move(repo, s, code, "fit", "dead", 123, "fog_dead").is_ok())
	assert_true(People.move(repo, s, code, "fit", "wounded", 321, "fog_wounded").is_ok())
	var card := MapRegiments._army_card(repo, code, s)
	for st in card.stats:
		assert_false(st.code in ["army_morale", "army_supply", "army_training", "army_wounded"],
			"a foe's card holds no inner figure: " + st.code)
	assert_eq(Words.text(NameAnswers._of(repo, s), card.stat("army").text), Words.text(NameAnswers._of(repo, s), Intel.magnitude(repo, total)), "the army stat is the magnitude word")
	var text := _texts(s, card)
	assert_false(_leaks(text, total - 123), "no exact men under arms")
	assert_false(_leaks(text, total), "no exact headcount")
	assert_false(text.contains("321"), "no exact wounded")
	assert_false(text.contains("123"), "no exact dead")
	DevMode.on = true
	var seen := MapRegiments._army_card(repo, code, s)
	assert_eq(Words.text(NameAnswers._of(repo, s), seen.stat("army").text), "%s (321 wounded)" % Msg.grouped(total - 123), "dev mode still sees it all")


func test_a_report_shows_up_on_the_card_with_its_tag() -> void:
	var s := SuiteData.campaign(repo, 7)
	var cell := _foreign_manor(s)
	var at := MapCoords.cell_center(repo, repo.cells[cell])
	MissiveLog.add(repo, s, SpySystem._report(repo, s, at, 900, 0))
	var card := MapCards._manor_card(repo, s, cell)
	var people := _known(card, "people")
	assert_string_contains(Words.text(NameAnswers._of(repo, s), people.text), "≈")
	assert_string_contains(Words.text(NameAnswers._of(repo, s), people.tag), "spy")
	assert_eq(people.column, "credible")


func test_our_own_land_is_still_exact() -> void:
	var s := SuiteData.campaign(repo, 7)
	var home := MapManors.home_province(repo, s)
	var cell := int(LandMap.begins(repo).manors_of(home)[0])
	assert_eq(MapCards._manor_card(repo, s, cell).known, "full")
	assert_eq(MapCards._province_card(repo, s, home).known, "full")


func test_a_foreign_kingdoms_population_is_a_word() -> void:
	var s := SuiteData.campaign(repo, 7)
	var realm := repo.resolve_realm("player_realm")
	for k: String in repo.kingdoms:
		if k == realm:
			continue
		var lines := "\n".join(MapObjects._kingdom_lines(repo, repo.kingdoms[k], s))
		var pop := repo.kingdoms[k].population
		assert_false(_leaks(lines, pop), k)
		return


## Our own kingdom's exact population is grouped on the hovered country card,
## never a raw run of digits.
func test_our_own_kingdoms_population_is_grouped() -> void:
	var s := SuiteData.campaign(repo, 7)
	var realm := repo.resolve_realm("player_realm")
	var pop := repo.kingdoms[realm].population
	var lines: Array = Words.worded(NameAnswers._of(repo, s), MapObjects._kingdom_lines(repo, repo.kingdoms[realm], s))
	assert_has(lines, "Population: " + Msg.num(pop))


func test_dev_mode_lifts_the_fog() -> void:
	var s := SuiteData.campaign(repo, 7)
	DevMode.on = true
	assert_eq(MapCards._manor_card(repo, s, _foreign_manor(s)).known, "full")
	DevMode.on = false


## "Send a spy" from a town card must change that card. A
## spy is sent to a foreign town through the real order, rides, files his
## report — which carries the TOWN's own people as its own estimate — and
## the town card reads that, never the manor's people.
func test_a_spy_sent_to_a_town_answers_its_card() -> void:
	var s := SuiteData.campaign(repo, 7)
	var actions := ActionSystem.new(repo)
	var realm := repo.resolve_realm("player_realm")
	var cells := MapEconomy.burg_cells(repo)
	var codes := repo.burgs.keys()
	codes.sort()
	for code: String in codes:
		var b := repo.burgs[code]
		if s.land.realm_of(b.province_code) == realm or not cells.has(code):
			continue
		var at := b.at
		var req := ActionRequest.make("SPY_SEND", {"x": at.x, "y": at.y})
		if not Msg.is_ok(actions.validate(req, s)):
			continue
		var before := MapCards._burg_card(repo, s, code)
		assert_eq(_known(before, "town_people").tag, "", "no report yet: common knowledge only")
		actions.execute(req, s)
		var got: Array = []
		for day in int(repo.bal("courier_max_days")):
			got.append_array(CourierArrivals.ride_day(repo, s))
			if s.post.couriers.is_empty():
				break
		var reports := got.filter(func(e: CourierRide) -> bool: return e.what == "spy_report")
		assert_eq(reports.size(), 1, "the spy reached %s and reported" % code)
		if reports.is_empty():
			return
		var m := MissiveLog.find(s, reports[0].missive)
		var town_people := m.fact("town_people")
		assert_not_null(town_people, "a report from a town's cell carries the town's people")
		var card := MapCards._burg_card(repo, s, code)
		var row := _known(card, "town_people")
		assert_eq(Words.text(NameAnswers._of(repo, s), row.text), Words.text(NameAnswers._of(repo, s), town_people.told()), "the card reads the town's own estimate")
		assert_string_contains(Words.text(NameAnswers._of(repo, s), row.tag), "spy")
		assert_false(_leaks(_texts(s, card), b.population), "still no true figure")
		return
	fail_test("no foreign town a spy can reach on this pack")


## A fogged town card says its population once — the intel row,
## which carries its source — not also as a plain field.
func test_a_fogged_town_card_shows_its_population_once() -> void:
	var s := SuiteData.campaign(repo, 7)
	var realm := repo.resolve_realm("player_realm")
	var codes := repo.burgs.keys()
	codes.sort()
	for code: String in codes:
		if s.land.realm_of(repo.burgs[code].province_code) == realm:
			continue
		var card := MapCards._burg_card(repo, s, code)
		var n := 0
		for f: FactCard.Fact in (card.facts as Array) + card.estimates:
			if f.code in ["population", "people", "town_people"]:
				n += 1
		assert_eq(n, 1, "population once on " + code)
		return


## A manor of the realm the crown does not control (Intel "general") whose
## month makes a SECOND good beside its chief one, preferring one whose chief
## good and all its goods read as different magnitudes; -1 if none.
func _two_goods_manor(s: GameState) -> int:
	var realm := repo.resolve_realm("player_realm")
	var ids := repo.manors.keys()
	ids.sort()
	var fallback := -1
	for id: int in ids:
		var prov := s.land.province_of(id)
		if s.land.realm_of(prov) != realm or prov in MapManors.controlled_provinces(repo, s):
			continue
		var line := ManorEconomy.line_of(repo, s, id, s.tick)
		var units: Dictionary = line.units
		if units.size() < 2:
			continue
		var total := 0
		for g: String in units:
			total += int(units[g])
		var chief := ManorEconomy.focus_units(repo, s, id, line.people, s.tick).units
		if chief <= 0 or chief == total:
			continue
		if Words.text(NameAnswers._of(repo, s), Intel.magnitude(repo, chief)) != Words.text(NameAnswers._of(repo, s), Intel.magnitude(repo, total)):
			return id
		if fallback < 0:
			fallback = id
	return fallback


## The fogged card's output row measures what the spy's report
## measures — the CHIEF good's units a month, named — so a report's estimate
## and the card's own words are about one number.
func test_the_cards_output_is_the_chief_good_the_spy_reports() -> void:
	var s := SuiteData.campaign(repo, 7)
	var cell := _two_goods_manor(s)
	assert_gt(cell, -1, "the pack has a realm manor making two goods")
	if cell < 0:
		return
	var line := ManorEconomy.line_of(repo, s, cell, s.tick)
	var chief := ManorEconomy.focus_units(repo, s, cell, line.people, s.tick)
	var label := "%s a month" % repo.goods[chief.good].label
	var card := MapCards._manor_card(repo, s, cell)
	assert_eq(card.known, "general")
	var output := _known(card, "output")
	assert_eq(Words.text(NameAnswers._of(repo, s), output.label), label, "the row is named for the chief good")
	assert_eq(Words.text(NameAnswers._of(repo, s), output.text), Words.text(NameAnswers._of(repo, s), Intel.magnitude(repo, chief.units)),
		"in words, the chief good's own units")
	var at := MapCoords.cell_center(repo, repo.cells[cell])
	var m := SpySystem._report(repo, s, at, 1000, 0)
	MissiveLog.add(repo, s, m)
	var said := m.fact("output") as Missive.Span
	assert_eq(Words.text(NameAnswers._of(repo, s), said.label), label, "the report names the same good")
	assert_true(said.lo <= chief.units and chief.units <= said.hi,
		"the estimate brackets the chief good's units")
	output = _known(MapCards._manor_card(repo, s, cell), "output")
	assert_eq(Words.text(NameAnswers._of(repo, s), output.label), label)
	assert_eq(Words.text(NameAnswers._of(repo, s), output.text), Words.text(NameAnswers._of(repo, s), said.told()), "the card shows the report's estimate")


const MARKET_ROWS: Array[String] = ["market_bread", "market_bread_stock", "market_bread_need", "market_bread_why",
	"market_arms", "market_arms_stock", "market_arms_need"]


## A fact of the card as the player reads it, "" for one the card does not have.
func _said(s: GameState, card: FactCard, code: String) -> String:
	var fact := card.fact(code)
	return "" if fact == null else Words.text(NameAnswers._of(repo, s), fact.text)


## Sets the bread and the arms on the market of `code` to `price` per mille of the base, `before` a month ago.
func _price(s: GameState, code: String, price: int, before: int) -> void:
	for pool: String in GoodWorth.POOLS:
		var shelf := s.market.market_to_write(code).shelf(pool)
		shelf.price = price
		shelf.before = before


func test_a_province_of_the_realm_says_what_its_market_holds() -> void:
	var s := SuiteData.campaign(repo, 7)
	var home := MapManors.home_province(repo, s)
	_price(s, home, 1500, 1400)
	var card := MapCards._province_card(repo, s, home)
	var names := NameAnswers._of(repo, s)
	for pool: String in GoodWorth.POOLS:
		var row := "market_bread" if pool == "civil" else "market_arms"
		var gold := MarketCauses.gold_a_cart(repo, s, home, pool)
		var by := gold - MarketCauses.gold_a_month_ago(repo, s, home, pool)
		assert_gt(by, 0, "premise: dearer than a month ago")
		assert_eq(_said(s, card, row), "%s gold a cart, up %d" % [Msg.grouped(gold), by])
		assert_eq(_said(s, card, row + "_stock"), "%s, for %.1f months" % [
			Words.text(names, GoodsFigure.stored(pool, ProvinceMarkets.market_of(s, home).shelf(pool).stock)),
			ProvinceMarkets.cover_of(repo, s, home, pool) / 1000.0])
		assert_eq(_said(s, card, row + "_need"), Words.text(names, GoodsFigure.cost(pool, ProvinceMarkets.need_of(repo, s, home, pool))))
	_price(s, home, 700, 900)
	assert_string_contains(_said(s, MapCards._province_card(repo, s, home), "market_bread"), ", down ")
	_price(s, home, 700, 700)
	assert_eq(_said(s, MapCards._province_card(repo, s, home), "market_bread"),
		"%d gold a cart" % MarketCauses.gold_a_cart(repo, s, home, "civil"), "nothing after a price that stands")


## The chief cause of a price pulls the way the price stands from an ordinary year's; at that price there is none.
func test_the_chief_cause_of_bread_pulls_the_way_the_price_stands() -> void:
	var s := SuiteData.campaign(repo, 7)
	var home := MapManors.home_province(repo, s)
	var names := NameAnswers._of(repo, s)
	for price: int in [1500, 600]:
		_price(s, home, price, price)
		var lines := MarketCauses.of(repo, s, home, "civil")
		var line: MarketCauses.Line = lines[0] if price > 1000 else lines[lines.size() - 1]
		assert_eq(line.gold > 0, price > 1000, "premise: it pulls that way")
		assert_eq(_said(s, MapCards._province_card(repo, s, home), "market_bread_why"),
			"%s: %s" % [Words.text(names, Msg.signed(line.gold)), Words.text(names, line.told(home, "civil"))])
	_price(s, home, 1000, 1000)
	var card := MapCards._province_card(repo, s, home)
	assert_not_null(card.fact("market_bread"), "premise: the market is on the card")
	assert_null(card.fact("market_bread_why"), "no cause at an ordinary year's price")


func test_a_foreign_province_and_a_town_say_nothing_of_a_market() -> void:
	var s := SuiteData.campaign(repo, 7)
	var realm := repo.resolve_realm("player_realm")
	var foreign := ""
	for code: String in repo.provinces:
		if s.land.realm_of(code) != realm:
			foreign = code
			break
	var town := repo.kingdoms[realm].capital_burg
	for row in MARKET_ROWS:
		assert_null(MapCards._province_card(repo, s, foreign).fact(row), "abroad: " + row)
		assert_null(MapCards._burg_card(repo, s, town).fact(row), "a town: " + row)
