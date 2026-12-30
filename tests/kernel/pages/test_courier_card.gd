extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
## The courier's card (invariant 10), and the
## weather now on the province and manor cards.

var repo: DataRepository


## The pack's road graph is cached by map id and every test's repository
## carries the same routes and road speeds, so it is built once per script
## (and forgotten around it, so no other script's graph is read).
func before_each() -> void:
	repo = SuiteData.repo()


func _code() -> String:
	for r: Unit in Units.regiments_of(repo, repo.resolve_realm("player_realm")):
		if not r.is_naval:
			return r.regiment_code
	return ""


func _field(card: FactCard, code: String) -> String:
	return Words.text(NameAnswers.of_the_tables(repo), card.fact(code).text)


func test_the_card_says_what_he_carries_and_when() -> void:
	var s := SuiteData.campaign(repo, 7)
	var code := _code()
	var c := CourierSystem.dispatch(repo, s, "ordinary", code, CourierOrder.new("ARMY_GARRISON"))
	var card := CourierCard.card(repo, s, c.id)
	var label := Units.label_of(repo, code)
	assert_eq(Words.text(NameAnswers.of(repo, s), card.title), "Courier to " + label)
	assert_eq(card.kind, "courier")
	assert_eq(_field(card, "carrying"), "Orders to stand", "short: the title names the regiment")
	assert_string_contains(_field(card, "arrives"), "day")
	assert_ne(_field(card, "weather"), "")
	assert_ne(_field(card, "ground"), "")
	assert_eq(_field(card, "ordered"), Words.text(NameAnswers.of(repo, s), Calendar.date(s.tick, s.day)))


## Every courier's card names whom he rides to and what he bears: a battle
## report to the king, a prisoner letter to a court, a summons to a house.
func test_a_courier_to_no_regiment_is_named_on_his_card() -> void:
	var s := SuiteData.campaign(repo, 7)
	var of := func(kind: String, target: String, order: CourierOrder) -> Array:
		var c := Courier.new(1, kind, target)
		c.orders = [order]
		s.post.couriers = [c]
		return [Words.text(NameAnswers.of(repo, s), CourierCard.title(repo, s, c.id)), Words.text(NameAnswers.of(repo, s), CourierCard.carrying_words(repo, s, c))]
	var foe := String(repo.kingdoms.keys().filter(func(k: String) -> bool: return k != repo.resolve_realm("player_realm"))[0])
	var town := String(repo.burgs.keys()[0])
	assert_eq(of.call(CourierKind.KING_REPORT, "", CourierOrder.Report.new(
			Missive.new("siege", "credible", 1, MapTargets.on_map(repo, MapTarget.burg(town)), "A letter", []))),
		["Courier to the king", "A letter from the camp before %s" % repo.burg_label(town)])
	assert_eq(of.call("ordinary", Courier.TO_REALM + foe, CourierOrder.Letter.new("", "offer")),
		["Courier to %s's court" % MarketSystem.label_of(repo, foe), "A letter about prisoners"])
	assert_eq(of.call("ordinary", "", CourierOrder.Summons.new("Harrow")),
		["Courier to House Harrow", "The summons"])


## A warrant's courier says what it commands, never "Orders to stand".
func test_a_warrants_courier_says_what_it_commands() -> void:
	var s := SuiteData.campaign(repo, 7)
	s.battle_orders.append(BattleOrder.new(BattleOrder.Request.new("w1", 1, "att", "attack")))
	var raid := ArmyTask.new("t1")
	for recall: bool in [false, true]:
		var given := ArmyTask.Revision.new()
		given.kind = "raid"
		given.cancel = recall
		raid.revisions.append(given)
	s.army.add_task(raid)
	var said := func(o: CourierOrder) -> String:
		var c := Courier.new(1, "ordinary", _code())
		c.orders = [o]
		return Words.text(NameAnswers.of(repo, s), CourierCard.carrying_words(repo, s, c))
	assert_eq(said.call(CourierOrder.BattleWarrant.new("w1")), "Battlefield warrant: all-out attack")
	assert_eq(said.call(CourierOrder.AreaWarrant.new("t1", 1)), "Area task: raid")
	assert_eq(said.call(CourierOrder.AreaWarrant.new("t1", 2)), "Recall of the area task")


## The card's values stay short in the fixed left column ("Rain (march and
## couriers ×0.85)" would wrap to five lines).
func test_the_weather_reads_short_on_his_card() -> void:
	for key in repo.weather_odds:
		repo.weather_odds[key] = {"clear": 0, "rain": 1, "mud": 0, "snow": 0, "blizzard": 0}
	var s := SuiteData.campaign(repo, 7)
	var c := CourierSystem.dispatch(repo, s, "ordinary", _code(), CourierOrder.March.new(Vector2i(0, 0)))
	var card := CourierCard.card(repo, s, c.id)
	assert_eq(_field(card, "weather"), "Rain ×0.85")
	assert_eq(_field(card, "carrying"), "Orders to march")
	assert_eq(Words.text(NameAnswers.of_the_tables(repo), CourierCard.weather_short(repo, "clear")), "Clear")
	assert_eq(Words.text(NameAnswers.of_the_tables(repo), CourierCard.weather_short(repo, "blizzard")), "Blizzard ×0.40")


func test_a_gone_courier_has_no_card() -> void:
	var s := SuiteData.campaign(repo, 7)
	assert_null(CourierCard.card(repo, s, 99))


func test_province_and_manor_cards_carry_the_weather() -> void:
	var s := SuiteData.campaign(repo, 7)
	var codes := repo.provinces.keys()
	codes.sort()
	var p := String(codes[0])
	assert_not_null(MapCards.province_card(repo, s, p).fact("weather"), "even a foreign province: the sky is no secret")
	var cell := int(LandMap.of(repo).begins.manors_of(p)[0])
	assert_not_null(MapCards.manor_card(repo, s, cell).stat("weather_" + Weather.of(repo, s, p, s.absolute_day())))


func test_every_weather_icon_has_a_row() -> void:
	for kind: String in repo.weather_kinds:
		assert_true(LookTables.all().resource_icons.has(repo.weather_kinds[kind].icon), kind)


func test_the_weather_is_foul_at_or_under_the_line() -> void:
	assert_false(CourierCard.foul_weather(repo, "clear"))
	assert_false(CourierCard.foul_weather(repo, "rain"), "850 is above the line")
	assert_true(CourierCard.foul_weather(repo, "mud"), "700 is at the line")
	assert_true(CourierCard.foul_weather(repo, "blizzard"))
	assert_false(CourierCard.foul_weather(repo, "no_such_weather"))


## Every kind of courier, and the foul-weather and delivered scenes, wears a
## painting (courier_paintings.tres, picked in the inspector).
func test_every_courier_painting_is_installed() -> void:
	var t := GameArt.table(GameArt.COURIER_PAINTINGS)
	var riders: Array = LookTables.all().courier_art.keys()
	riders.erase("cart")  # a town's cart carries no order, so no card shows it
	for key: String in (riders + ["foul", "delivered"]):
		assert_true(t.of(key) is Texture2D, key)
