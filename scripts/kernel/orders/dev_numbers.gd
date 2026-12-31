class_name DevNumbers
extends RefCounted
## The numbers DEV MODE may set (`dev_set`, DevOrders): of the realms, the provinces, the houses, the
## regiments, the people and the laws. A number is set to what it is to be, never moved by so much, and
## goes through the writer that owns it, with that writer's limits, log and reason. One the kernel works
## out (the tax income, the army's quality) is not among them.
##
## A number is named by a path. Those of data/realm/world_schema.csv keep its paths (WorldLedger); the
## others are `development.<realm>.<axis>`, `house.<family>.purse|memory`,
## `regiment.<code>.morale|training|supplies|men`, `law.<code>` and, for a province that has a market,
## `market.<province>.civil_stock|strategic_stock|civil_price|strategic_price|hands`: a stock in units, a price per
## mille of the base price, the hands per mille of those at rest.

const REALM := "realm"
const PROVINCE := "province"
const HOUSE := "house"
const REGIMENT := "regiment"
const PERSON := "person"
const LAW := "law"
## In the order the panel offers them.
const KINDS: Array[String] = [REALM, PROVINCE, HOUSE, REGIMENT, PERSON, LAW]

const __DEVELOPMENT := "development"
const __MARKET := "market"
## The player's realm's own; another realm has its treasury alone.
const __METRICS: Array[String] = ["treasury", "grain", "strategic", "lord_gold", "lord_civil", "lord_strategic",
	"unrest", "legitimacy", "church_opinion", "peasant_contentment"]
const __ATTRIBUTES: Array[String] = ["health", "wealth", "prestige", "influence"]
const __PURSE_MOST := 100000000
const __STOCK_MONTHS_MOST := 100   ## a market's stock, in months of the province's need


## One number as it stands, and between what it may be set.
class Figure:
	extends RefCounted

	var path := ""
	var label: Variant = ""   ## a message, or a name
	var now := 0.0
	var least := 0.0
	var most := 0.0
	var is_whole := true
	var law := ""                    ## the law whose value it is, or ""
	var choices: Array[String] = []  ## a law's values, in order; none for a number
	var chosen := ""                 ## the law's value today


	static func of(p_path: String, p_label: Variant, p_now: float, p_least: float, p_most: float, whole := true) -> Figure:
		var out := Figure.new()
		out.path = p_path
		out.label = p_label
		out.now = p_now
		out.least = p_least
		out.most = p_most
		out.is_whole = whole
		return out


## The codes of everything of one kind that has numbers to set, sorted; the player's realm stands first.
static func subjects(repo: DataRepository, state: GameState, kind: String) -> Array[String]:
	var out: Array[String] = []
	match kind:
		REALM:
			out.assign(ArmySystem.realms_in_play(repo, state))
		PROVINCE:
			out.assign(repo.provinces.keys())
		HOUSE:
			out.assign(state.realm.houses.keys())
		REGIMENT:
			out.assign(state.force.regiments.keys() + state.force.foes.keys())
		PERSON:
			for id: String in state.people.characters:
				if not MilitaryIndex.is_dead(state, id):
					out.append(id)
		LAW:
			out.assign(repo.laws.keys())
			return out   # as the table has them
	out.sort()
	if kind == REALM:
		var mine := repo.resolve_realm("player_realm")
		out.erase(mine)
		out.push_front(mine)
	return out


## The numbers of one of them; none for a code that is not among `subjects`.
static func figures(repo: DataRepository, state: GameState, kind: String, code: String) -> Array[Figure]:
	match kind:
		REALM:
			return __of_realm(repo, state, code)
		PROVINCE:
			var out := __in_schema(repo, state, [WorldField.people_path(code, "urban_population"), WorldField.people_path(code, "rural_population")])
			out.append_array(__of_market(repo, state, code))
			return out
		HOUSE:
			return __of_house(state, code)
		REGIMENT:
			return __of_regiment(repo, state, code)
		PERSON:
			return __of_person(repo, state, code)
		LAW:
			return __of_law(repo, state, code)
	return []


## The number at `path`; null for one that DEV MODE does not set.
static func figure_at(repo: DataRepository, state: GameState, path: String) -> Figure:
	var parts := path.split(WorldField.SEP)
	if parts.size() < 2:
		return null
	var asked: Array[Figure] = []
	match parts[0]:
		"metrics":
			asked = __of_realm(repo, state, repo.resolve_realm("player_realm"))
		"opinion", "attribute":
			asked = __of_person(repo, state, parts[1])
		"economy":
			if parts.size() == 4:
				asked = figures(repo, state, PROVINCE if parts[1] == "provinces" else REALM, parts[2])
		__DEVELOPMENT:
			asked = __of_realm(repo, state, parts[1])
		__MARKET:
			asked = __of_market(repo, state, parts[1])
		HOUSE, REGIMENT, LAW:
			asked = figures(repo, state, parts[0], path.get_slice(WorldField.SEP, 1))
	for figure in asked:
		if figure.path == path:
			return figure
	return null


## Sets the number at `path` to `value`, a law to one of its values. Msg.ok(), or why not: nothing is changed then.
static func set_to(repo: DataRepository, state: GameState, path: String, value: Variant) -> Dictionary:
	var figure := figure_at(repo, state, path)
	if figure == null:
		return Msg.make("dev.refused.no_number", {"code": path})
	if figure.law != "":
		var imposed := LawDecrees.impose(repo, state, figure.law, str(value))
		return Msg.ok() if imposed.is_ok() else Msg.make("dev.refused.no_number", {"code": "%s: %s" % [path, value]})
	if not (value is int or value is float) or not is_finite(value) or value < figure.least or value > figure.most:
		return Msg.make("dev.refused.out_of_range", {"least": Msg.grouped(int(figure.least)), "most": Msg.grouped(int(figure.most))})
	var to := roundf(value) if figure.is_whole else float(value)
	if to == figure.now:
		return Msg.ok()
	var why := Msg.make("dev.reason.gold")
	var parts := path.split(WorldField.SEP)
	match parts[0]:
		__DEVELOPMENT:
			DevelopmentSystem.move(repo, state, parts[1], parts[2], int(to - figure.now), why)
		HOUSE:
			__set_house(repo, state, parts[1], parts[2], int(to - figure.now), why)
		REGIMENT:
			return __set_regiment(repo, state, parts[1], parts[2], int(to), why)
		__MARKET:
			__set_market(state, parts[1], parts[2], int(to))
		_:
			return WorldLedger.apply(repo, state, path, to - figure.now, why, "dev", false, MilitaryCohort.held_at(repo, state, path)).refused
	return Msg.ok()


static func __of_realm(repo: DataRepository, state: GameState, code: String) -> Array[Figure]:
	var paths: Array[String] = []
	if code == repo.resolve_realm("player_realm"):
		for name in __METRICS:
			paths.append("metrics." + name)
	else:
		paths.append("economy.kingdoms.%s.treasury" % code)
	var out := __in_schema(repo, state, paths)
	if code in DevelopmentSystem.realms(repo, state):
		for axis: String in DevelopmentTier.AXES:
			out.append(Figure.of("%s.%s.%s" % [__DEVELOPMENT, code, axis], Msg.make("dev.number.axis", {"dev_axis": axis}),
				DevelopmentSystem.score(state, code, axis), 0, DevelopmentTier.SCORE_MAX))
	return out


## A market's two stocks, each up to what lies there if that is more, its two prices, within what a market asks, and
## its hands, within the fewest and the most.
static func __of_market(repo: DataRepository, state: GameState, code: String) -> Array[Figure]:
	var market: ProvinceMarket = state.market.provinces.get(code)
	if market == null:
		return []
	var out: Array[Figure] = []
	var path := "%s.%s." % [__MARKET, code]
	for pool: String in GoodWorth.POOLS:
		var stock := market.shelf(pool).stock
		var label := Msg.make("dev.number.market_stock", {"pool": pool, "cart": GoodsFigure.units_a_cart(pool, repo)})
		out.append(Figure.of(path + pool + "_stock", label, stock, 0,
			maxi(__STOCK_MONTHS_MOST * ProvinceMarkets.need_of(repo, state, code, pool), stock)))
	for pool: String in GoodWorth.POOLS:
		out.append(Figure.of(path + pool + "_price", Msg.make("dev.number.market_price", {"pool": pool}), market.shelf(pool).price,
			repo.bal("market_price_floor"), repo.bal("market_price_ceiling")))
	out.append(Figure.of(path + "hands", Msg.make("dev.number.market_hands"), market.hands,
		repo.bal("market_hands_least"), repo.bal("market_hands_most")))
	return out


static func __of_house(state: GameState, family: String) -> Array[Figure]:
	if not state.realm.houses.has(family):
		return []
	var book := HouseBook.of(state, family)
	return [
		Figure.of("house.%s.purse" % family, Msg.make("dev.number.purse"), book.purse, 0, __PURSE_MOST),
		Figure.of("house.%s.memory" % family, Msg.make("dev.number.memory"), book.memory, -100, 100),
	]


static func __of_regiment(repo: DataRepository, state: GameState, code: String) -> Array[Figure]:
	if not state.force.regiments.has(code) and not state.force.foes.has(code):
		return []
	var unit := Units.row(repo, code, state)
	var entry := Units.record(state, code)
	if unit == null or entry == null:
		return []
	var path := "regiment.%s." % code
	var carries := ArmyStores.max_units(repo, ArmyStores.supply_use(repo, unit, state))
	var fit := MilitaryRoster.fit(state, code)
	return [
		Figure.of(path + "men", Msg.make("dev.number.men"), fit, mini(fit, maxi(1, __officers(state, code))), fit + __room(repo, state, code, unit)),
		Figure.of(path + "morale", Msg.make("dev.number.morale"), entry.morale, 0, 100),
		Figure.of(path + "training", Msg.make("dev.number.training"), entry.training, 0, 100),
		Figure.of(path + "supplies", Msg.make("dev.number.supplies"), entry.supplies, 0, maxi(carries, entry.supplies)),
	]


static func __of_person(repo: DataRepository, state: GameState, id: String) -> Array[Figure]:
	if not state.people.characters.has(id) or MilitaryIndex.is_dead(state, id):
		return []
	var paths: Array[String] = ["opinion." + id]
	for name in __ATTRIBUTES:
		if (state.people.characters[id] as Character).attributes.has(name):
			paths.append("attribute.%s.%s" % [id, name])
	var out := __in_schema(repo, state, paths)
	for figure in out:
		if figure.path == "attribute.%s.health" % id:
			figure.least = 1   # a death is an event's to tell
	return out


static func __of_law(repo: DataRepository, state: GameState, law: String) -> Array[Figure]:
	var rule := LawRule.def(repo, law)
	if rule == null:
		return []
	var out := Figure.new()
	out.path = "law." + law
	out.label = Msg.make("dev.number.law")
	out.law = law
	out.choices = rule.values()
	out.chosen = LawSystem.decreed(repo, state, law)
	return [out]


## The numbers of these paths of the world's schema, but for one with no value behind it.
static func __in_schema(repo: DataRepository, state: GameState, paths: Array[String]) -> Array[Figure]:
	var out: Array[Figure] = []
	for path in paths:
		var row := WorldField.schema_for(repo, path)
		var now: Variant = WorldLedger.figure_of(repo, state, path)
		if row != null and now != null:
			out.append(Figure.of(path, row.named(), float(now), row.lowest, row.highest, row.type == "int"))
	return out


static func __set_house(repo: DataRepository, state: GameState, family: String, name: String, delta: int, why: Dictionary) -> void:
	if name == "memory":
		HouseContract.remember(repo, state, family, delta, why)
		return
	HouseBook.edit_of(state, family).purse += delta
	HouseContract.log_line(repo, state, family, HouseBook.AID, delta, why)


## `name` is `<pool>_stock`, `<pool>_price` or `hands`.
static func __set_market(state: GameState, code: String, name: String, to: int) -> void:
	var market := state.market.market_to_write(code)
	if name == "hands":
		market.hands = to
		return
	var shelf := market.shelf(name.get_slice("_", 0))
	if name.ends_with("_stock"):
		shelf.stock = to
	else:
		shelf.price = to


static func __set_regiment(repo: DataRepository, state: GameState, code: String, name: String, to: int, why: Dictionary) -> Dictionary:
	if name == "men":
		return __set_men(repo, state, code, to, why)
	var entry := Regiment.edit_of(state, code)
	match name:
		"morale":
			ArmyStores.set_morale(entry, to)
		"training":
			ArmyTraining.set_to(state, code, to)
		"supplies":
			ArmyStores.set_supplies(entry, to)
	return Msg.ok()


## Men go home, or come from where the regiment's own came from. Not while it fights: a battle has counted them.
static func __set_men(repo: DataRepository, state: GameState, code: String, to: int, why: Dictionary) -> Dictionary:
	if HouseLevies.engaged(repo, state, code):
		return Msg.make("dev.refused.fighting")
	var change := to - MilitaryRoster.fit(state, code)
	if change < 0:
		return MilitaryRoster.transition(repo, state, __event_id(state, code), __leaving(state, code, -change), why).error
	var like := __like(state, code)
	var id := __event_id(state, code)
	var recruits: Array[MilitaryCohort] = [MilitaryCohort.of(id, code, like.source_province, like.source_population_field, "commoner", change)]
	return MilitaryRoster.mobilize(repo, state, id, recruits, why).error


## An id no cohort and no change of the men has had: what is asked twice in a day is done twice.
static func __event_id(state: GameState, code: String) -> String:
	var nth := 1
	while true:
		var id := "dev:%s:%d:%d" % [code, state.absolute_day(), nth]
		if not state.force.military_events.has(id) and not state.force.military_cohorts.has(id):
			return id
		nth += 1
	return ""


## `count` fit men, named officers left where they are.
static func __leaving(state: GameState, code: String, count: int) -> Array[MenMove.OfCohort]:
	var out: Array[MenMove.OfCohort] = []
	var left := count
	for cohort in __ranks(state, code):
		var going := mini(left, cohort.fit)
		if going > 0:
			out.append(MenMove.OfCohort.new(cohort.id, "fit", "released", going))
			left -= going
	return out


## The regiment's cohorts of the ranks, the largest first.
static func __ranks(state: GameState, code: String) -> Array[MilitaryCohort]:
	var out: Array[MilitaryCohort] = []
	for id: String in UnitRoster.cohort_ids_of(state, code):
		var cohort: MilitaryCohort = state.force.military_cohorts[id]
		if cohort.stage == "active" and not cohort.has_person():
			out.append(cohort)
	out.sort_custom(func(a: MilitaryCohort, b: MilitaryCohort) -> bool:
		return a.id < b.id if a.initial == b.initial else a.initial > b.initial)
	return out


## Where its new men come from: the origin of its largest cohort; null for a regiment with officers alone.
static func __like(state: GameState, code: String) -> MilitaryCohort:
	var ranks := __ranks(state, code)
	return ranks[0] if not ranks.is_empty() else null


static func __officers(state: GameState, code: String) -> int:
	var ranks := 0
	for cohort in __ranks(state, code):
		ranks += cohort.fit
	return MilitaryRoster.fit(state, code) - ranks


## How many more men it has arms for, and its people can give.
static func __room(repo: DataRepository, state: GameState, code: String, unit: Unit) -> int:
	var like := __like(state, code)
	if like == null:
		return 0
	var most := mini(int(repo.bal("army_living_cap_men")), MilitaryRoster.unit_capacity(repo, unit))
	return clampi(most - MilitaryRoster.assigned_living(state, code), 0,
		MilitaryPopulation.available(repo, state, like.source_province, like.source_population_field))
