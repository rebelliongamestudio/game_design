class_name MapCards
extends RefCounted
## The map's info cards: a town's, a province's and a manor's fields, stats,
## rates and the orders they offer, each a code or a message the panel words.
## Read only.

## Goods produced by these burgs, summed by good, the worthiest first (the order their carts read in).
static func _production_of(repo: DataRepository, burg_codes: Array) -> Array[FactCard.Output]:
	var units: Dictionary = {}
	var wanted: Dictionary = {}
	for b in burg_codes:
		wanted[String(b)] = true
	for row: TownOutput in repo.production.values():
		if not wanted.has(row.burg_code):
			continue
		var g := row.good_code
		units[g] = float(units.get(g, 0.0)) + row.units
	var out: Array[FactCard.Output] = []
	for g: String in units:
		var made := FactCard.Output.new()
		made.good = g
		made.label = GoodKind.label_of(repo, g)
		made.units = float(units[g])
		var ge := repo.goods_economy_of(g)
		made.pool = ge.pool
		made.gold = roundi(made.units * float(ge.price_gold))
		out.append(made)
	out.sort_custom(__most_first)
	return out

static func __most_first(a: FactCard.Output, b: FactCard.Output) -> bool:
	return a.gold > b.gold or (a.gold == b.gold and a.good < b.good)

## A field whose value is a list joins its items with this; the card writes
## each on its own line (data/screens/ui/fact_card_sections.csv `list`).
const LIST_SEP := ", "

## A town's card; null for a town the pack does not know.
static func _burg_card(repo: DataRepository, state: GameState, code: String) -> FactCard.OfLand:
	var b: Burg = repo.burgs.get(code)
	if b == null:
		return null
	var province := LandMap.land(repo, state).province_of_town(code)
	var owner := LandMap.land(repo, state).realm_of(province)
	var culture: Culture = repo.cultures.get(b.culture_code)
	var label := b.label
	var about := MapTargets.on_map(repo, MapTarget.burg(code))
	var card := FactCard.OfLand.new("burg", code, label, owner, label)
	card.subtitle = OccupationCard._under_the_name(repo, state, code, MapObjects._province_title(repo, province),
		MapObjects._realm_title(repo, owner))
	card.house = MapProvince.house_name_of(repo, province)
	card.center = b.at
	card.ask = Msg.make("card.ask.what_known", {"name": label})
	card.known = Intel.level(repo, state, about)
	if b.is_port:
		card.features.append("port")
	card.features.append_array(TownWalls.features_of(repo, state, code))
	card.say("group", __town_word("map.town_group.", b.group))
	card.say("type", __town_word("map.town_type.", b.type))
	card.say("culture", culture.label if culture != null else b.culture_code)
	if card.is_full():
		card.say("population", Msg.grouped(b.population))
		card.production = _production_of(repo, [code])
		card.wealth = b.product
		card.treasury = b.treasury
	else:
		# The population is said ONCE, by the estimate (which carries its
		# source), not also as a plain fact.
		card.estimates = __estimates(repo, state, about, [
			["town_people", Msg.make("card.field.people"), b.population],
			["wealth", Msg.make("card.field.wealth"), Intel.wealth_tier(repo, state, province)],
			["stance", Msg.make("card.field.stance"), ForeignCourts.stance_of(repo, state, owner)]], owner)
	if state != null and TownStores.is_realm_town(repo, state, code):
		__say_stores(card, repo, state)
	__say_siege(card, repo, state)
	__say_way_to_siege(card, repo, state)
	DevTruth._say_on(card, DevTruth._of_town(repo, state, code))
	# the house that holds the manor the town stands on, as that manor's card says
	var cell := int(MapEconomy.burg_cells(repo).get(code, -1))
	var holder := MapManors.owner_of(repo, state, cell) if MapManors.is_manor(repo, cell) \
		else MapManors.province_house(repo, state, province)
	card.say("held_by", _holder(holder), _house_page(repo, state, holder))
	OccupationCard._say(card, repo, state)
	var stand_in_it := OccupationCard._is_ours(repo, state, code)
	if card.is_full() and not OccupationCard._is_taken(repo, state, code):   # it is said of the province, not of the town
		var controller := MapManors.controller_of(repo, state, province)
		card.say("controlled_by", _holder(controller), _house_page(repo, state, controller))
	if state != null:
		__say_wall(card, repo, state)   # before the spy: the last order may stand under the card's fold
	__say_spy(card, repo, state, card.center)
	if not stand_in_it:
		card.actions.append(MapObjects._spy_send_action(repo, state, card.center))
	return card


## The siege of a town the crown sees: its own, or one it besieges. Who, how long, the ways closed, the
## walls and the ladders, as both sides see them; never the other side's stores or its mind.
static func __say_siege(card: FactCard.OfLand, repo: DataRepository, state: GameState) -> void:
	var id := Siege.of_town(state, card.code) if state != null else ""
	if id == "" or not SiegeSystem.record_active(repo, state, id):
		return
	var rec := Siege.by_id(state, id)
	if not repo.resolve_realm("player_realm") in [rec.attacker, rec.defender]:
		return
	card.say("besieged_by", SiegeSystem.side_label(repo, state, id))
	card.say("siege_days", Msg.make("card.siege.days", {"days": maxi(rec.days, 1)}))
	card.say("siege_ways", Msg.make("card.siege.ways", {"closed": rec.closed_ways(), "ways": rec.entries.size()}))
	card.say("siege_walls", SiegeTactics.walls_word(repo, state, rec))
	if rec.ladders > 0:
		card.say("siege_ladders", Msg.make("card.siege.ladders_ready") if SiegeTactics.ladders_ready(repo, state, rec) \
			else Msg.make("card.siege.ladders", {"percent": SiegeTactics.ladders_percent(repo, state, rec)}))


## What it takes to besiege an enemy's town that nobody of ours lies before: a spy's report first, then an
## army whose march ends there.
static func __say_way_to_siege(card: FactCard.OfLand, repo: DataRepository, state: GameState) -> void:
	var town := card.code
	if state == null or Siege.of_town(state, town) != "" \
			or not ArmySieges.can_besiege(repo, state, repo.resolve_realm("player_realm"), town):
		return
	var why := ArmySieges.unknown_refusal(repo, state, town)
	card.say("to_besiege", Msg.make("card.siege.march_there") if Msg.is_ok(why) \
		else Msg.make("card.siege.spy_rides") if Msg.key_of(why) == "order.refused.task_siege_spy_rides" else Msg.make("card.siege.spy_first"))


## The spy on his road to the card's place.
static func __say_spy(card: FactCard, repo: DataRepository, state: GameState, at: Vector2) -> void:
	var spy := CourierSystem.spy_bound_for(repo, state, at) if state != null else null
	if spy != null:
		card.say("spy_rides", Msg.make("card.spy.days", {"days": maxi(CourierSystem.days_left(repo, state, spy), 1)}))


## What a siege left of the walls and when they are mended; else the wall the crown pays for: how far it is or since when it stands, and, in an open town of the
## realm's, what a wall needs to be held and the order for one with its price and its days.
static func __say_wall(card: FactCard.OfLand, repo: DataRepository, state: GameState) -> void:
	var town := card.code
	var wall := state.land.town(town).wall
	var damage := state.land.town(town).damage
	if damage != null and Siege.at_town(state, town) == null:
		card.say("wall", Msg.make("card.wall.breached" if damage.breach else "card.wall.damaged",
			{"days": WallMending.days_left(repo, damage), "open": WallMending.days_open(repo, damage)}))
	elif wall != null and not wall.stands():
		card.say("wall", Msg.make("card.wall.rests" if Siege.at_town(state, town) != null else "card.wall.in_building",
			{"days": wall.days_left()}))
	elif wall != null:
		card.say("wall", Msg.make("card.wall.stands", {"date": Calendar.date_of_day(wall.built)}))
	elif not TownWalls.is_fortified(repo, state, town) and MapOwnership.town_holder(repo, state, town) == repo.resolve_realm("player_realm"):
		card.say("wall", Msg.make("card.wall.none"))
		var words := {"gold": Msg.grouped(TownWalls.price(repo, state)), "days": TownWalls.days_of_work(repo, state)}
		var offer := OrderOffer.make("TOWN_WALL", {"town": town}, Msg.make("card.order.town_wall_whole", words))
		offer.short = Msg.make("card.order.town_wall", words)
		ActionSystem.check_offers([offer], repo, state)
		card.actions.append(offer)


## What the realm's town holds in its stores, what it buys at, the lines it
## feeds and how long the stores last them.
static func __say_stores(card: FactCard.OfLand, repo: DataRepository, state: GameState) -> void:
	var stock := TownStores.stock_of(state, card.code)
	var lines := SupplyLines.drawing_on(state, card.code)
	@warning_ignore("integer_division")
	var markup := int(repo.bal("supply_buy_markup_permille")) / 10
	# the whole, then only the purses that hold any (a "crown 0" says nothing)
	var owners: Array = []
	var parts: Array = []
	for p in TownStock.POOLS:
		if stock.held(p) > 0:
			owners.append(Msg.make("card.store." + p))
			parts.append(Msg.make("card.store.part", {"whose": Msg.make("card.store." + p), "amount": Msg.grouped(stock.held(p))}))
	var whole := Msg.grouped(stock.total())
	card.say("in_store", Msg.make("card.store.whole", {"amount": whole}) if owners.is_empty() \
		else (Msg.make("card.store.whole_one", {"amount": whole, "whose": owners[0]}) if owners.size() == 1
			else Msg.make("card.store.whole_parts", {"amount": whole, "items": parts})))
	card.say("buys_at", Msg.make("card.store.buys_at", {"pct": markup}))
	if not lines.is_empty():
		card.say("supply_lines", Msg.make("card.store.lines", {"count": lines.size()}))
	var draw := 0
	for month: SupplyRoad.Month in SupplyRoad.months(repo, state):
		if month.road.town == card.code:
			draw += month.need
	if draw > 0:
		card.say("stores_last", Msg.make("card.store.last", {"days": TownStores.days_of_stock(state, card.code, draw)}))

## The player's own province in full; foreign land only by what is commonly
## known (name, kingdom, house, seat). null for a province the pack does not know.
static func _province_card(repo: DataRepository, state: GameState, code: String) -> FactCard.OfLand:
	var prov: MapProvince = repo.provinces.get(code)
	if prov == null:
		return null
	var owner := LandMap.land(repo, state).realm_of(code)
	var label := prov.label
	var about := MapTargets.on_map(repo, MapTarget.province(code))
	var card := FactCard.OfLand.new("province", code, MapObjects._province_title(repo, code), owner, label)
	card.subtitle = MapObjects._realm_title(repo, owner)
	card.house = MapProvince.house_name_of(repo, code)
	card.center = prov.at
	card.ask = Msg.make("card.ask.what_known", {"name": label})
	card.known = Intel.level(repo, state, about)
	__say_spy(card, repo, state, card.center)
	card.actions.append(MapObjects._spy_send_action(repo, state, card.center))
	if state != null and owner == repo.resolve_realm("player_realm"):
		var works := RealmOrders.works(repo, state, code)
		ActionSystem.check_offers(works, repo, state)
		card.actions.append_array(works)
		if ScorchedLand.is_offered(repo, state):
			card.actions.append(__waste(repo, state, code))
	card.say("held_by", MapObjects._house_of(repo, code), _house_page(repo, state, MapManors.province_house(repo, state, code)))
	card.say("seat", repo.burg_label(LandMap.land(repo, state).seat_of(code)))
	card.say("weather", Weather.describe(repo, state, code))
	if state != null:
		__say_wasted(card, state)
	if state != null and owner == repo.resolve_realm("player_realm"):
		__say_road(card, repo, state)
		__say_market(card, repo, state)
	var urban: Variant = WorldFigures.value_of(repo, state, "economy.provinces.%s.urban_population" % code)
	var rural: Variant = WorldFigures.value_of(repo, state, "economy.provinces.%s.rural_population" % code)
	if not card.is_full():
		var true_people := (int(urban) + int(rural)) if (urban != null and rural != null) \
			else prov.population
		card.estimates = __estimates(repo, state, about, [
			["people", Msg.make("card.field.people"), true_people],
			["wealth", Msg.make("card.field.wealth"), Intel.wealth_tier(repo, state, code)],
			["stance", Msg.make("card.field.stance"), ForeignCourts.stance_of(repo, state, owner)]], owner)
		return card
	var towns: Array[Burg] = []
	for town in LandMap.land(repo, state).towns_of(code):
		towns.append(repo.burgs[town])
	var codes: Array = []
	for t in towns:
		card.towns.append(t.label)
		codes.append(t.code)
		card.wealth += t.product
		card.treasury += t.treasury
	# Who holds the province's manors (MANOR_SYSTEM.md §4) — the crown's
	# own land is known in this detail; abroad it is not.
	card.say("manors", __holdings_text(repo, state, code))
	var controller := MapManors.controller_of(repo, state, code)
	card.say("controlled_by", _holder(controller), _house_page(repo, state, controller))
	card.say("stance", Intel.stance_word(ForeignCourts.stance_of(repo, state, owner)), RealmCards._page_of(repo, state, owner))
	if urban != null and rural != null:
		card.say("population", Msg.make("card.population_towns", {"people": Msg.grouped(int(urban) + int(rural)), "in_towns": Msg.grouped(int(urban))}))
	else:
		card.say("population", str(prov.population))
	var scale := float(repo.map_info.get("distance_scale", "1"))
	card.say("area", "%s %s²" % [Msg.grouped(roundi(float(prov.area) * scale * scale)),
		String(repo.map_info.get("distance_unit", "px"))])
	var biome: Biome = repo.biomes.get(prov.biome_id)
	if biome != null:
		card.say("terrain", biome.named())
	var regs: Array[String] = []
	var army := ArmySystem.roster(repo, state)
	var army_codes := army.keys()
	army_codes.sort()
	for c: String in army_codes:
		if army[c].province_code == code:
			regs.append(army[c].label)
	if not regs.is_empty():
		card.say("regiments", LIST_SEP.join(regs))
	if state != null:
		__say_troubles(card, repo, state)
	card.production = _production_of(repo, codes)
	return card

## To lay the province waste, given on its own sheet (ScorchedLand.terms).
static func __waste(repo: DataRepository, state: GameState, code: String) -> OrderOffer:
	var offer := OrderOffer.make(ScorchedLand.ORDER, {"province": code}, Msg.make("card.order.waste"))
	offer.sheet = ScorchedLand.SHEET
	offer.hint = Msg.make("card.order.waste_hint")
	offer.error = ScorchedLand.refusal(repo, state, code)
	return offer


## The province's road: what it brings the king a month and since when, or what one would bring.
static func __say_road(card: FactCard.OfLand, repo: DataRepository, state: GameState) -> void:
	var gain := Msg.grouped(ProvinceRoads.gain_of(repo, state, card.code))
	if ProvinceRoads.stands(state, card.code):
		card.say("road", Msg.make("card.road.stands", {"gold": gain, "tick": state.land.province(card.code).road}))
	elif gain != "0":
		card.say("road", Msg.make("card.road.would_bring", {"gold": gain}))


## What the province's market has of bread and of arms: what a cart fetches and how far that moved in a month, what
## lies there and for how long, what a month takes, and for bread the chief cause of its price; nothing where the
## province has no market.
static func __say_market(card: FactCard.OfLand, repo: DataRepository, state: GameState) -> void:
	var market := ProvinceMarkets.market_of(state, card.code)
	if market == null:
		return
	for pool: String in GoodWorth.POOLS:
		var row := "market_bread" if pool == "civil" else "market_arms"
		var gold := MarketCauses.gold_a_cart(repo, state, card.code, pool)
		var by := gold - MarketCauses.gold_a_month_ago(repo, state, card.code, pool)
		var price := {"gold": Msg.grouped(gold)}
		var key := "economy.cart_price"
		if by != 0:
			price["by"] = Msg.grouped(absi(by))
			key = "card.market.price_up" if by > 0 else "card.market.price_down"
		card.say(row, Msg.make(key, price))
		card.say(row + "_stock", Msg.make("card.market.stock", {
			"stock": GoodsFigure.stored(pool, market.shelf(pool).stock),
			"months": "%.1f" % (ProvinceMarkets.cover_of(repo, state, card.code, pool) / 1000.0)}))
		card.say(row + "_need", GoodsFigure.cost(pool, ProvinceMarkets.need_of(repo, state, card.code, pool)))
		if pool == "civil":
			__say_chief_cause(card, repo, state, gold)


## Of what makes a cart of bread `gold`, the one cause that pulls hardest the way that stands from an ordinary year's
## price: the first line where bread is dear, the last where it is cheap, none at that price (MarketCauses.of).
static func __say_chief_cause(card: FactCard.OfLand, repo: DataRepository, state: GameState, gold: int) -> void:
	var base := GoodsFigure.units_a_cart("civil", repo)   # at the base price a unit is one gold's worth
	if gold == base:
		return
	var lines := MarketCauses.of(repo, state, card.code, "civil")
	if lines.is_empty():
		return
	var line := lines[0] if gold > base else lines[lines.size() - 1]
	card.say("market_bread_why", Msg.make("economy.cause",
		{"gold_signed": line.gold, "why": line.told(card.code, "civil")}))


## That the province was laid waste, and when it is whole again. Whoever passes sees it, so the card says it of any
## province, however little the crown knows of the rest.
static func __say_wasted(card: FactCard.OfLand, state: GameState) -> void:
	var left := ScorchedLand.months_left(state, card.code)
	if left > 0:
		card.say("wasted", Msg.make("card.wasted", {"n": left}))


## The hazards in play in the province that the crown knows, but for its laying waste (__say_wasted), and the last
## time the province changed hands.
static func __say_troubles(card: FactCard.OfLand, repo: DataRepository, state: GameState) -> void:
	for id: String in Hazards.active_ids(state):
		if id != ScorchedLand.hazard_of(card.code) and Hazards.shown(repo, state, id) and Hazards.touches_province(repo, state, id, card.code):
			var h := state.country.hazards[id]
			var left := h.months_left(state)
			var kind: HazardKind = repo.hazard_kinds.get(h.kind)
			card.say("hazard", Msg.make("card.hazard", {"hazard": h.label,
				"hazard_kind": kind.named() if kind != null else h.kind,
				"left": Msg.make("card.lasting") if left < 0 else Msg.make("card.months_left", {"n": left})}))
	var moved := ChangeLog.last(state.country.territory_log, card.code)
	if moved != null:
		card.say("changed_hands", Msg.make("card.changed_hands_province",
			{"kingdom_from": moved.from, "kingdom_to": moved.to, "tick": moved.tick, "reason": moved.reason}))

## The manor card (MANOR_SYSTEM.md §3): its facts, the same as icons with the
## whole in the tooltip (what the card shows), its slots, what it makes a
## month, and the orders the crown could give for it, each with ActionSystem's
## own reason when it cannot, so the column's buttons say why they are dim.
## Full inside the crown's realm, basic abroad. null for a cell that is no manor.
static func _manor_card(repo: DataRepository, state: GameState, cell: int) -> FactCard.OfManor:
	if not MapManors.is_manor(repo, cell):
		return null
	var province := LandMap.land(repo, state).province_of(cell)
	var owner := LandMap.land(repo, state).realm_of(province)
	var label := ManorPlace.label_of(repo, cell)
	var house := MapManors.owner_of(repo, state, cell)
	var crowns := MapManors.is_crowns(repo, state, cell)
	var burg := MapManors.burg_of(repo, cell)
	var about := MapTargets.on_map(repo, MapTarget.manor(cell))
	var card := FactCard.OfManor.new("manor", MapManors.code_of(repo, cell), label, owner, label)
	card.subtitle = MapObjects._province_title(repo, province)
	if repo.kingdoms.has(owner):
		card.subtitle = Msg.make("map.within", {"inner": card.subtitle, "outer": repo.realm_named(owner)})
	card.cell = cell
	card.house = house
	card.center = MapCoords.cell_center(repo, repo.cells.get(cell, {"vertex_ids": PackedInt32Array()}))
	card.ask = Msg.make("card.ask.what_known", {"name": label})
	card.known = Intel.level(repo, state, about)
	card.estate = __estate_key(repo, state, cell)
	card.say("held_by", _holder(house))
	card.say("province", repo.province_label(province))
	if burg != "":
		card.say("seat", repo.burg_label(burg))
	var wx := Weather.of(repo, state, province, state.absolute_day()) if state != null else Weather.CLEAR
	card.stats.append(FactCard.Stat.new("weather_" + wx, WeatherKind.label_of(repo, wx), Msg.make("card.tip.weather", {"what": Weather.describe_kind(repo, wx)})))
	var held := FactCard.Stat.new("manor_owner", house if house != "" else Msg.make("card.no_one"),
		Msg.make("card.tip.held_by", {"who": _holder(house)}))
	held.leads_to = _house_page(repo, state, house)
	card.stats.append(held)
	card.stats.append(FactCard.Stat.new("manor_province", repo.province_label(province), Msg.make("card.tip.province", {"what": card.subtitle})))
	if burg != "":
		card.stats.append(FactCard.Stat.new("manor_seat", repo.burg_label(burg), Msg.make("card.tip.seat", {"town": burg})))
	# One economy on the card: people, tax and yield are all
	# ManorEconomy's whole-number month, the same figures the tick settles
	# and the ECONOMY column sums.
	var line := ManorEconomy.line_of(repo, state, cell, state.tick)
	if not card.is_full():
		__fill_foreign_manor(card, repo, state, line, about)
		return card
	__fill_ground(card, repo, state, line)
	__fill_work(card, repo, state, line)
	__fill_slots(card, repo, state, province)
	card.say("value", Msg.make("card.gold", {"gold": roundi(ManorPrice.base_value_of(repo, state, cell))}))
	if crowns:
		card.say("sells_for", Msg.make("card.gold", {"gold": roundi(ManorPrice.sell_price_of(repo, state, cell))}))
	else:
		card.say("asking_price", Msg.make("card.gold", {"gold": roundi(ManorPrice.price_of(repo, state, cell))}))
	__fill_stats(card, repo, state, line)
	card.stats.append(__price_stat(repo, state, cell, crowns))
	# What it makes a month, good by good: the same line
	# the month's settlement reads.
	card.rates = _production_rates(repo, line)
	if state != null:
		var moved := ChangeLog.last(state.country.manor_log, str(cell), ChangeLog.OWNER)
		if moved != null:
			card.say("changed_hands", Msg.make("card.changed_hands_crown", {"tick": moved.tick, "reason": moved.reason}) if moved.to == MapManors.crown(state) \
				else Msg.make("card.changed_hands_house", {"family": moved.to, "tick": moved.tick, "reason": moved.reason}))
	if burg != "":
		card.production = _production_of(repo, [burg])
		card.wealth = repo.burgs[burg].product
		card.treasury = repo.burgs[burg].treasury
	card.actions = _manor_actions(repo, state, cell)
	__say_spy(card, repo, state, card.center)
	card.actions.append(MapObjects._spy_send_action(repo, state, card.center))
	return card

## The card of a manor the crown does not see in full: its price, what is
## known of it, and the orders it carries. A general manor — the crown's own
## house holds it, or another house's, either within a province the crown
## does not itself control — offers _manor_actions unconditionally, as a
## crown-controlled manor's card does, each action's own error saying when the
## purse, the border or (BUILD/FOCUS) the missing control refuses it. Truly
## foreign land (known "basic") only carries the one BUY order, and only when
## it touches the realm's border at all, so a distant foreign manor does not
## carry a button that can never fire.
static func __fill_foreign_manor(card: FactCard.OfManor, repo: DataRepository, state: GameState, line: ManorEconomy.Line, about: MapTarget) -> void:
	var crowns := MapManors.is_crowns(repo, state, card.cell)
	if state != null and (card.known == "general" or (not crowns \
			and ManorPrice.purchase_of(repo, state, card.cell).kind == "foreign")):
		card.actions = _manor_actions(repo, state, card.cell)
	card.stats.append(__price_stat(repo, state, card.cell, crowns))
	var output_total := 0
	for g: String in line.units:
		output_total += int(line.units[g])
	# the chief good's units, named, as a spy's report measures them
	var made := SpySystem.chief_output(repo, state, card.cell, line.people, output_total)
	var province := LandMap.land(repo, state).province_of(card.cell)
	var output_row: Array = ["output", made.label, made.units]
	if made.good != "":   # one good's figure: its own records tell it in carts
		output_row.append(GoodsFigure.of_good(repo, made.good, made.units))
	card.estimates = __estimates(repo, state, about, [
		["people", Msg.make("card.field.people"), line.people],
		["tax", Msg.make("card.field.tax"), line.tax],
		output_row,
		["wealth", Msg.make("card.field.wealth"), Intel.wealth_tier(repo, state, province)],
		["stance", Msg.make("card.field.stance"), ForeignCourts.stance_of(repo, state, card.kingdom_code)]], card.kingdom_code)
	__say_spy(card, repo, state, card.center)
	card.actions.append(MapObjects._spy_send_action(repo, state, card.center))

## The manor's ground, its people and its tax.
static func __fill_ground(card: FactCard.OfManor, repo: DataRepository, _state: GameState, line: ManorEconomy.Line) -> void:
	var ground: Variant = __ground_of(repo, card.cell)
	if not Msg.is_blank(ground):
		card.say("terrain", __terrain_of(repo, card.cell, ground))
	card.say("land", "%d%%" % roundi(MapManors.land_value_of(repo, card.cell) * 100.0))
	card.say("area", "%d %s²" % [__area_of(repo, card.cell), String(repo.map_info.get("distance_unit", "px"))])
	var people := line.people
	var town := MapManors.burg_of(repo, card.cell)
	card.say("people", Msg.make("card.people_town", {"people": people, "town": town}) if town != "" else str(people))
	card.say("tax", Msg.make("card.gold_month", {"gold": line.tax}))

static func __ground_of(repo: DataRepository, cell: int) -> Variant:
	var row: Dictionary = repo.cells.get(cell, {})
	var biome: Biome = repo.biomes.get(int(row.get("biome_id", -1)))
	return biome.named() if biome != null else ""

## The ground's name, or its name on the coast where a neighbour is sea.
static func __terrain_of(repo: DataRepository, cell: int, ground: Variant) -> Variant:
	var row: Dictionary = repo.cells.get(cell, {})
	for n: int in (row.get("neighbor_ids", PackedInt32Array()) as PackedInt32Array):
		if MapTerrain.is_sea(repo.cells.get(n, {})):
			return Msg.make("card.terrain_coast", {"terrain": ground})
	return ground

static func __area_of(repo: DataRepository, cell: int) -> int:
	var scale := float(repo.map_info.get("distance_scale", "1"))
	return roundi(MapManors.area_of(repo, cell) * scale * scale)

## The chief good (what the manor works at, what it ships of that good in a
## month, how far a switch has settled in), its estate and its defence.
static func __fill_work(card: FactCard.OfManor, repo: DataRepository, state: GameState, line: ManorEconomy.Line) -> void:
	var focus_code := ManorFocus.focus_of(repo, state, card.cell)
	var focus: FocusRule = repo.manor_focus.get(focus_code)
	if focus != null:
		var good := focus.good_code
		var ramp := ManorFocus.focus_ramp(repo, state, card.cell)
		var settling: Variant = Msg.make("card.settling", {"pct": roundi(ramp * 100.0)}) if ramp < 1.0 else ""
		card.say("chief_good", Msg.make("card.chief_good", {"focus": focus_code,
			"carts": GoodsFigure.of_good(repo, good, int(line.units.get(good, 0))),
			"good": good, "settling": settling}))
	else:
		card.say("chief_good", Msg.make("card.chief_good_none"))
	var est := __estate_of(repo, state, card.cell, line.people)
	if est != null:
		# Its name says its size ("3 of 3" says nothing);
		# the fact keeps the industry and the rank for tools and tooltips.
		var named: Variant = est.named()
		var industry := est.focus_code
		card.say("estate", Msg.make("card.estate", {"focus": industry, "size": __estate_size(repo, est)}) if Msg.is_blank(named) \
			else Msg.make("card.estate_named", {"estate_lower": named, "focus": industry, "size": __estate_size(repo, est)}))
	card.say("defence", str(roundi(ManorFocus.defence_of(repo, state, card.cell))))

## The estate a manor outside a town shows, null for none.
static func __estate_of(repo: DataRepository, state: GameState, cell: int, people: int) -> ManorEstate:
	if MapManors.burg_of(repo, cell) != "":
		return null
	return MapObjects._estate_tier(repo, ManorFocus.focus_of(repo, state, cell), float(people))

static func __estate_size(repo: DataRepository, est: ManorEstate) -> Dictionary:
	return Msg.make("card.estate_size", {"tier": est.tier,
		"of": MapObjects._estate_rows(repo, est.focus_code).size()})

## The manor's slots, and the same as facts: a building that stands idle (its
## inputs went unpaid) says why; a work in progress says the days left and
## whether the province's artisans, under the master of works, hurry it along.
static func __fill_slots(card: FactCard.OfManor, repo: DataRepository, state: GameState, province: String) -> void:
	var names: Array = []   # a message each
	for b: String in ManorBuildings.buildings_of(state, card.cell):
		var slot := FactCard.Slot.new()
		slot.building = b
		if ManorBuildings.is_idle(state, card.cell, b):
			slot.idle = IndustrySystem.idle_text(repo, state, card.cell, b)
			names.append(Msg.make("card.building_idle", {"building": b, "why": slot.idle}))
		else:
			names.append(Msg.make("card.building", {"building": b}))
		card.slots.append(slot)
	var artisan_pct := roundi(float(Artisans.work_speed_permille(repo, state, province) - 1000) / 10.0)
	for w in ManorBuildings.works_of(state, card.cell):
		var slot := FactCard.Slot.new()
		slot.building = w.building
		slot.days_left = Artisans.work_days_left(repo, state, card.cell, w.building)
		slot.artisan_pct = artisan_pct
		names.append(Msg.make("card.work", {"building": w.building, "days": slot.days_left,
			"artisans": Msg.make("card.artisans", {"province": province, "pct": artisan_pct}) if artisan_pct > 0 else ""}))
		card.slots.append(slot)
	for offer in __pull_down_offers(repo, state, card.cell):
		card.slot(String(offer.request.params["building"])).pull_down = offer
	card.slot_count = ManorBuildings.slots_of(repo, card.cell)
	card.say("buildings", Msg.make("card.list", {"items": names}) if not names.is_empty() else Msg.make("card.none"))
	card.say("slots", Msg.make("card.slots_taken", {"used": ManorBuildings.slots_used(state, card.cell), "of": card.slot_count}))

## The full manor's facts as icons, a short value beside each.
static func __fill_stats(card: FactCard.OfManor, repo: DataRepository, state: GameState, line: ManorEconomy.Line) -> void:
	var cell := card.cell
	var ground: Variant = __ground_of(repo, cell)
	if not Msg.is_blank(ground):
		card.stats.append(FactCard.Stat.new("manor_terrain", ground, Msg.make("card.tip.terrain", {"what": card.fact("terrain").text})))
	var land_pct := roundi(MapManors.land_value_of(repo, cell) * 100.0)
	card.stats.append(FactCard.Stat.new("manor_land", "%d%%" % land_pct, Msg.make("card.tip.land", {"pct": land_pct})))
	var area := __area_of(repo, cell)
	var unit := String(repo.map_info.get("distance_unit", "px"))
	card.stats.append(FactCard.Stat.new("manor_area", "%d %s²" % [area, unit], Msg.make("card.tip.area", {"area": area, "unit": unit})))
	var people := line.people
	card.stats.append(FactCard.Stat.new("manor_people", _short_num(float(people)),
		Msg.make("card.tip.people_town" if MapManors.burg_of(repo, cell) != "" else "card.tip.people", {"people": people})))
	var tariff := line.tariff
	card.stats.append(FactCard.Stat.month("manor_tax", line.tax, Msg.make("card.tip.tax", {"gold": line.tax,
		"tariff": Msg.make("card.tip.tariff", {"gold": tariff}) if tariff > 0 else "",
		"road": Msg.make("card.tip.road", {"gold": line.road}) if line.road > 0 else ""})))
	card.stats.append(FactCard.Stat.month("manor_strategic", line.strategic, Msg.make("card.tip.strategic", {"gold": line.strategic}),
		"strategic"))
	card.stats.append(FactCard.Stat.month("manor_civil", line.civil, Msg.make("card.tip.civil", {"gold": line.civil}),
		"civil"))
	var focus := ManorFocus.focus_of(repo, state, cell)
	card.stats.append(FactCard.Stat.new("manor_focus", Msg.make("card.focus", {"focus": focus}) if repo.manor_focus.has(focus) else Msg.make("card.focus_none"),
		Msg.make("card.tip.chief_good", {"what": card.fact("chief_good").text})))
	var est := __estate_of(repo, state, cell, people)
	if est != null:
		var short: Variant = est.named()
		card.stats.append(FactCard.Stat.new("manor_estate", __estate_size(repo, est) if Msg.is_blank(short) else short,
			Msg.make("card.tip.estate", {"what": card.fact("estate").text})))
	card.stats.append(FactCard.Stat.new("manor_defence", str(roundi(ManorFocus.defence_of(repo, state, cell))), Msg.make("card.tip.defence")))
	card.stats.append(FactCard.Stat.new("manor_slots", "%d/%d" % [ManorBuildings.slots_used(state, cell), card.slot_count],
		Msg.make("card.tip.slots", {"slots": card.fact("slots").text, "buildings": card.fact("buildings").text})))
	card.stats.append(FactCard.Stat.new("manor_value", _short_num(ManorPrice.base_value_of(repo, state, cell)),
		Msg.make("card.tip.value", {"what": card.fact("value").text})))

## A town's kind from its pack code (map.town_group.<code>, map.town_type.<code>),
## a message; "" for a town the pack gives none.
static func __town_word(prefix: String, code: String) -> Variant:
	return Msg.make(prefix + code.to_lower()) if code != "" else ""

## The manor's price stat: what the crown could sell it
## for, or what its house is asking. Used by both the full card and the
## fogged one — the price is not one of the fogged figures (people/tax/
## wealth/treasury), and the BUY/SELL button's own label already states it
## exactly regardless of `known`, so the stat beside it always agrees.
static func __price_stat(repo: DataRepository, state: GameState, cell: int, crowns: bool) -> FactCard.Stat:
	if crowns:
		var sell := roundi(ManorPrice.sell_price_of(repo, state, cell))
		return FactCard.Stat.new("manor_price", _short_num(sell), Msg.make("card.tip.sells_for", {"gold": sell}))
	var ask := roundi(ManorPrice.price_of(repo, state, cell))
	return FactCard.Stat.new("manor_price", _short_num(ask), Msg.make("card.tip.asking", {"gold": ask}))

## What a card the crown does not see in full shows: each of `facts`
## ([code, label, true value]) through Intel, tagged with where it came from.
## Its stance leads to the page of the realm that holds the land.
static func __estimates(repo: DataRepository, state: GameState, about: MapTarget, facts: Array, realm: String) -> Array[FactCard.Estimate]:
	var out: Array[FactCard.Estimate] = []
	for f: Array in facts:
		var got := Intel.fact(repo, state, about, String(f[0]), f[2])
		var known := FactCard.Estimate.new(String(f[0]), got.text)
		known.label = f[1]
		known.column = got.column
		if f.size() > 3 and known.column == "truth":
			known.text = f[3]
		# a report's tag: where it came from and when; the crown's own records
		# (the "truth" column) and common knowledge ("") carry none
		if not known.column in ["", "truth"]:
			known.tag = Msg.make("intel.tag", {"source": got.source, "date": Calendar.date_of_day(got.day)})
		if known.code == "stance":
			known.leads_to = RealmCards._page_of(repo, state, realm)
		out.append(known)
	return out

## 1234 -> "1,234", 45678 -> "45.7k", 1234567 -> "1.2M": a value that fits
## beside an icon; the tooltip carries the exact figure.
static func _short_num(v: float) -> String:
	if absf(v) >= 1000000.0:
		return "%.1fM" % (v / 1000000.0)
	if absf(v) >= 10000.0:
		return "%.1fk" % (v / 1000.0)
	# Grouped by thousands like every other whole figure.
	var n := roundi(v)
	var digits := str(absi(n))
	if digits.length() > 3:
		digits = digits.substr(0, digits.length() - 3) + "," + digits.substr(digits.length() - 3)
	return ("-" if n < 0 else "") + digits

## A manor's estate as "<focus>_<tier>": the manor_estates.csv row its
## industry and people choose, "" when there are no rows. The card carries it;
## CardArt (scripts/ui/) finds the painting (library B-).
static func __estate_key(repo: DataRepository, state: GameState, cell: int) -> String:
	var estate := MapObjects._estate_tier(repo, ManorFocus.focus_of(repo, state, cell),
		float(MapManors.people_of(repo, state, cell)))
	return estate.key() if estate != null else ""

## A manor's output a month, good by good, from its ManorEconomy line: the
## worthiest first, ties by code — every good its chief work, its buildings and its
## town make.
static func _production_rates(repo: DataRepository, line: ManorEconomy.Line) -> Array[FactCard.Output]:
	var out: Array[FactCard.Output] = []
	var units: Dictionary = line.units
	for good: String in units:
		var n := int(units[good])
		if n <= 0:
			continue
		var ge := repo.goods_economy_of(good)
		var made := FactCard.Output.new()
		made.good = good
		made.label = GoodKind.label_of(repo, good)
		made.units = float(n)
		made.gold = ge.worth_of(n)
		made.pool = ge.pool
		out.append(made)
	out.sort_custom(__most_first)
	return out

## One DEMOLISH order per building standing or begun on a crown manor,
## checked: the slot row's cross buttons.
static func __pull_down_offers(repo: DataRepository, state: GameState, cell: int) -> Array[OrderOffer]:
	if state == null or not MapManors.is_crowns(repo, state, cell):
		return []
	var code := MapManors.code_of(repo, cell)
	var specs: Array[OrderOffer] = []
	var all: Array = ManorBuildings.buildings_of(state, cell)
	for w in ManorBuildings.works_of(state, cell):
		all.append(w.building)
	for b: String in all:
		var paid := repo.manor_buildings[b].civil_cost if repo.manor_buildings.has(b) else 0
		var refund := roundf(float(paid) * repo.bal("manor_demolish_refund"))
		specs.append(OrderOffer.make("MANOR_DEMOLISH", {"manor": code, "building": b},
			Msg.make("card.order.demolish", {"building": b, "civil_as_civil_carts": int(refund)})))
	ActionSystem.check_offers(specs, repo, state)
	return specs

## The orders the crown could give for a manor, each checked. Buy or seize what another house holds; sell or
## build on the crown's own. Seizing appears only while manor_seize_enabled.
static func _manor_actions(repo: DataRepository, state: GameState, cell: int) -> Array[OrderOffer]:
	if state == null:
		return []
	var code := MapManors.code_of(repo, cell)
	var specs: Array[OrderOffer] = []
	if MapManors.is_crowns(repo, state, cell):
		specs.append(OrderOffer.make("MANOR_SELL", {"manor": code},
			Msg.make("card.order.sell", {"gold": roundi(ManorPrice.sell_price_of(repo, state, cell))})))
		# The chief goods the land allows, less the one it works,
		# ahead of the buildings: the choice the economy turns on.
		specs.append_array(ManorWorkOffers._of(repo, state, cell))
		# Tier by tier, and only what the manor's ground takes:
		# a quay is not offered inland. What still needs another building is
		# offered with the reason as its error.
		var codes: Array = repo.manor_buildings.keys()
		codes.sort_custom(func(a: String, b2: String) -> bool:
			var ta := repo.manor_buildings[a].tier
			var tb := repo.manor_buildings[b2].tier
			return a < b2 if ta == tb else ta < tb)
		for b: String in codes:
			if ManorBuildings.has_building(state, cell, b) or ManorBuildings.is_building(state, cell, b):
				continue
			if not ManorBuildings.building_land_ok(repo, state, cell, b):
				continue
			var rule := repo.manor_buildings[b]
			# A building is paid for in CIVIL GOODS, not gold, so the
			# button says so; gold only hurries it (HURRY below).
			specs.append(OrderOffer.make("MANOR_BUILD", {"manor": code, "building": b},
				Msg.make("card.order.build", {"building_upper": b,
					"civil_as_civil_cost": rule.civil_cost, "days": Artisans.days_to_build(repo, state, cell, b)})))
		# One HURRY per work in progress: gold off the days still to run.
		var per_click := int(repo.bal("manor_rush_days_per_click"))
		var rush_gold := per_click * int(repo.bal("build_rush_gold_per_day"))
		for w in ManorBuildings.works_of(state, cell):
			var b_w := w.building
			specs.append(OrderOffer.make("MANOR_RUSH",
				{"manor": code, "building": b_w, "days": per_click},
				Msg.make("card.order.hurry", {"building_upper": b_w, "gold": rush_gold})))
	else:
		# The button says which purse pays: your own for
		# the realm, the crown's treasury across the border.
		var how := ManorPrice.purchase_of(repo, state, cell)
		var key := "card.order.buy_treasury" if how.kind == "foreign" else "card.order.buy_purse"
		var price := roundi(ManorPrice.price_of(repo, state, cell))
		var buy := OrderOffer.make("MANOR_BUY", {"manor": code}, Msg.make(key, {"gold": price}))
		buy.short = Msg.make("card.order.buy_short", {"gold": price})
		specs.append(buy)
		if repo.bal("manor_seize_enabled") > 0.0:
			specs.append(OrderOffer.make("MANOR_SEIZE", {"manor": code},
				Msg.make("card.order.seize")))
	ActionSystem.check_offers(specs, repo, state)
	return specs

## "12 — the crown 7, House Weighhouse 5": a province's manors by holder.
static func __holdings_text(repo: DataRepository, state: GameState, province_code: String) -> Dictionary:
	var counts := MapManors.holdings_of_province(repo, state, province_code)
	var total := 0
	var parts: Array = []
	var houses: Array = counts.keys()
	houses.sort_custom(func(a: String, b: String) -> bool: return int(counts[a]) > int(counts[b]))
	for h: String in houses:
		total += int(counts[h])
		parts.append(Msg.make("card.holding", {"who": _holder(h), "count": int(counts[h])}))
	if total == 0:
		return Msg.make("card.none")
	if parts.size() == 1:   # "12 — the crown 12" would say the number twice
		return Msg.make("card.holdings_one", {"count": total, "who": _holder(String(houses[0]))})
	return Msg.make("card.holdings", {"count": total, "items": parts})


## A holder of land as words: a house, the king's by its name like any other (his land is his house's and
## fills his own purse, not the crown's), or no one.
static func _holder(h: String) -> Dictionary:
	return Msg.make("card.house", {"house": h}) if h != "" else Msg.make("card.no_one")


## Why a line stands in a house's log: a plot nobody has found out names no reason, but in DEV MODE.
static func __reason_of(entry: Change.Entry) -> Variant:
	if entry.kind != HouseBook.PLOT:
		return entry.reason
	return Msg.make("dev.unknown_to_the_king", {"said": entry.reason}) if DevMode.on else Msg.make("house.reason.unknown")


## What the player knows of a house's purse: the newest Steward's letter that
## states it; with none, null, and he has only its band (purse_band).
static func _purse_known(state: GameState, family: String) -> Missive.Found:
	return MissiveLog.newest_with(state, "purse@" + family)


## A house's page (docs/design/ECONOMY_SYSTEM.md §9): who speaks for it, its
## regard of the crown and what makes it up, its purse as far as it is known
## (`_purse_known`), its dues a month and what it owes, both exact;
## its men, exact (__say_men); what the crown owes it on its loans and,
## while one stands, the oldest one's term; then the newest entries of its log
## (__told), each a row named by its reason; its orders press, forgive, summon,
## send home, borrow and, while a loan stands, repay the oldest, each validated;
## for each of its people whom the king knows (in DEV MODE: who is) to stand in a faction, a row that says
## so and leads to the faction's page, and the order to buy them
## away where he can deal with it; the name of each of them at court, which leads to their
## own page.
## null for a family with no record. With no report of the purse, no figure of
## it or of its change is on the card.
static func _house_card(repo: DataRepository, state: GameState, family: String) -> FactCard:
	if not __has_record(repo, state, family):
		return null
	var book := HouseBook.of(state, family)
	var voice := HouseVoices.house_voice(repo, state, family)
	var month := RealmEconomy.purses(repo, state).houses[family]
	var known := _purse_known(state, family)
	var title := Msg.make("card.house", {"house": family})
	var card := FactCard.new("house", family, title, repo.resolve_realm("player_realm"), family)
	card.house = family
	card.ask = Msg.make("card.ask.what_known", {"name": title})
	card.say("voice", Msg.person(voice) if voice != "" else Msg.make("card.no_voice"))
	card.say("regard", Msg.signed(HouseContract.regard(repo, state, family)))
	card.say("opinion", Msg.signed(HouseVoices.house_opinion(repo, state, family)))
	card.say("memory", Msg.signed(book.memory))
	if HouseContract.standing_with_all(repo, state) != 0:
		card.say("learned", Msg.signed(HouseContract.standing_with_all(repo, state)))
	card.say("purse", Msg.make(String(__PURSE_BANDS[HouseContract.purse_band(repo, state, family)])) if known == null \
		else Msg.make("card.purse.report", {"figure": known.fact.told(),
			"change_signed": month.change, "date": Calendar.date_of_day(known.letter.day),
			"column": known.letter.column}))
	card.say("dues_month", Msg.make("card.gold", {"gold": Msg.grouped(month.dues)}))
	card.say("owes_you", Msg.make("card.gold", {"gold": Msg.grouped(book.unpaid)}))
	card.say("you_owe", Msg.make("card.gold", {"gold": Msg.grouped(CrownLoans.owed_to(state, family))}))
	var loan := RealmCards._oldest_loan(state, family)
	if loan != null:
		card.say("due", Msg.make("card.loan_due", {"date": Calendar.date(loan.due_tick)}))
	for who: String in __people_of(state, family):
		for faction: String in FactionCards._shown_of(repo, state, who):
			card.say("party", Msg.make("card.house.party", {"character": who,
				"faction": repo.factions[faction].named()}), MapTarget.faction(faction))
		if FactionSystem.at_kings_court(repo, state, who):
			card.say("at_court", Msg.person(who), MapTarget.person(who))
		elif FactionSystem.in_a_cell(state, who):
			card.say("in_cells", Msg.person(who), MapTarget.person(who))
	__say_men(card, repo, state, family)
	DevTruth._say_on(card, DevTruth._of_house(state, family))
	for entry in __told(repo, book.log):
		card.tell(__reason_of(entry),
			Msg.make(String(_LOG_WORDS.get(entry.kind, "card.log.regard")), {
				"change_signed": int(entry.delta), "season": Calendar.season_name(entry.tick),
				"month": Calendar.MONTH_ORDINALS[Calendar.month_ordinal_in_season(entry.tick) - 1], "year": Calendar.year_of(entry.tick)}))
	card.actions = [
		OrderOffer.make("DUES_PRESS", {"house": family}, Msg.make("card.order.dues_press", {"gold": int(OrderCost.gold_of(repo, "DUES_PRESS"))})),
		OrderOffer.make("DUES_FORGIVE", {"house": family}, Msg.make("card.order.dues_forgive", {"gold": int(OrderCost.gold_of(repo, "DUES_FORGIVE"))})),
		OrderOffer.make("HOUSE_SUMMON", {"house": family}, Msg.make("card.order.summon")),
		OrderOffer.make("HOUSE_SEND_HOME", {"house": family}, Msg.make("card.order.send_home")),
		RealmCards._borrow_action(repo, state, family)]
	if loan != null:
		card.actions.append(RealmCards._repay_action(loan))
	for stands: Array in FactionOrders.of_house(repo, state, family):
		card.actions.append(FactionOrders.split_offer(repo, state, stands[0], stands[1]))
	ActionSystem.check_offers(card.actions, repo, state)
	return card


static func __people_of(state: GameState, family: String) -> Array:
	var ids: Array = state.people.characters.keys().filter(func(who: String) -> bool:
		return (state.people.characters[who] as Character).family_name == family)
	ids.sort()
	return ids


## The kinds of log entry a month's settlement writes by itself, month after month.
const __MONTHLY_KINDS := [HouseBook.PAY, HouseBook.DUES]


## The entries of a house's log its page lists: the newest house_card_max_log,
## newest first, a kind that comes every month (__MONTHLY_KINDS) only by its
## newest, so routine never pushes out what the king did.
static func __told(repo: DataRepository, log: Array[Change.Entry]) -> Array[Change.Entry]:
	var out: Array[Change.Entry] = []
	var monthly := {}
	var most := int(repo.bal("house_card_max_log"))
	for i in range(log.size() - 1, -1, -1):
		if out.size() >= most:
			break
		var kind := log[i].kind
		if monthly.has(kind):
			continue
		if kind in __MONTHLY_KINDS:
			monthly[kind] = true
		out.append(log[i])
	return out


## The words of a log entry's change, by its kind (HouseContract.log_line).
const _LOG_WORDS := {HouseBook.MEMORY: "card.log.regard", HouseBook.DUES: "card.log.dues", HouseBook.PAY: "card.log.pay",
	HouseBook.LOAN: "card.log.loan", HouseBook.AID: "card.log.aid", HouseBook.PLOT: "card.log.plot_unknown",
	HouseBook.PLOT_FOUND: "card.log.plot"}


## A house's men on its page: its living land regiments and their men
## (HouseMen.regiments_of), how many of them serve the king (summoned
## included), and the fewest free days any of them has left this year.
static func __say_men(card: FactCard, repo: DataRepository, state: GameState, family: String) -> void:
	var own := HouseMen.regiments_of(repo, state, family)
	var men := 0
	var free := -1
	for code: String in own:
		men += ArmySystem.living_count(repo, state, code)
		var service := state.force.regiments[code].house_service
		var left := service.free_days if service.free_days >= 0 else int(repo.bal("house_free_days"))
		free = left if free < 0 else mini(free, left)
	card.say("men", Msg.make("card.men", {"men": Msg.grouped(men), "n": own.size()}))
	card.say("serving", Msg.make("card.serving", {"n": HouseLevies.serving(repo, state, family).size()}))
	card.say("free_days", Msg.make("card.free_days", {"n": free}) if free >= 0 else Msg.make("card.none"))


## The words for a purse nobody has reported (HouseContract.purse_band).
const __PURSE_BANDS := {"poor": "card.purse.poor", "sound": "card.purse.sound", "rich": "card.purse.rich"}


## Whether a family has a page: a house of the realm with a record.
static func __has_record(repo: DataRepository, state: GameState, family: String) -> bool:
	return state != null and state.realm.houses.has(family) and family in HouseContract.houses(repo, state)


## The page of a family, for the value that names it; null for one without a page.
static func _house_page(repo: DataRepository, state: GameState, family: String) -> MapTarget:
	return MapTarget.house(family) if __has_record(repo, state, family) else null
