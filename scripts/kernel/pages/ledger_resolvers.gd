# scripts/kernel/pages/ledger_resolvers.gd
class_name LedgerResolvers
extends RefCounted
## The LEDGER's readers: one
## per live link type of data/ledger/ledger_link_types.csv. Each reads the real
## systems and returns the TRUTH; Ledger turns it into belief through Intel.
## They never write state and never draw RNG.
##
## A reading (LedgerLink.Reading) runs between two node ids: "<type>:<id>" for an
## instance, "type:<type_id>" for a pool (gold, the goods), which has none. Its
## flow is whole units a month, or a count.
##
## `run` reads the links of one type that touch the instance `id`. The links
## are LedgerLinks', the flows LedgerFlows'; `run` dispatches a link type to them.

const __NAMES := ["works", "part_of", "yields_civil", "yields_strategic", "taxed", "trade_gold",
	"rations", "stands_on", "holds", "member", "sits", "based_in", "carries", "spies_on",
	"describes", "court_relations", "converts_in", "converts_out", "stocks", "dispatches", "sells_to", "supplies_out", "garrisons",
	"governs", "skims", "builds", "consumes", "trades", "routes", "dues", "static"]
const __INSTANCE_LISTS := ["peasants", "manors", "provinces", "regiments", "characters", "houses",
	"seats", "reports", "couriers", "workshops", "supply_lines", "artisans", "markets", "trade_routes", "static"]
const _REPORT_KINDS := {"describes_province": MapTarget.Kind.PROVINCE, "describes_manor": MapTarget.Kind.MANOR,
	"describes_regiment": MapTarget.Kind.REGIMENT, "describes_town": MapTarget.Kind.BURG}


# One picture's plans: Ledger._galaxy turns the
# memo on at its start and off at its end, so SupplyRoad.months,
# WorkshopSystem.plan, IndustrySystem.plan and MarketSystem.routes run at
# most once a picture and never outlive it.
static var _memo: Dictionary = {}
static var _memo_on := false


static func _begin_memo() -> void:
	_memo.clear()
	_memo_on = true


static func _end_memo() -> void:
	_memo.clear()
	_memo_on = false


static func _memo_active() -> bool:
	return _memo_on


## One named cache of the running memo (a Dictionary kept by reference, made
## on first ask); callers check `_memo_active()` first — outside a memo the
## bucket is thrown away at the next begin_memo.
static func _memo_bucket(bucket: String) -> Dictionary:
	if not _memo.has(bucket):
		_memo[bucket] = {}
	return _memo[bucket]


## Whether the running memo holds `key` (a value _memo_put stored).
static func _memo_has(key: String) -> bool:
	return _memo.has(key)


## The running memo's value under `key`, `default` when it holds none.
static func _memo_value(key: String, default: Variant = null) -> Variant:
	return _memo.get(key, default)


## Remembers `value` under `key` until the memo ends.
static func _memo_put(key: String, value: Variant) -> void:
	_memo[key] = value
static func _supply_plan(repo: DataRepository, state: GameState) -> Array[SupplyRoad.Month]:
	if not _memo_active():
		return SupplyRoad.months(repo, state)
	if not _memo_has("supply"):
		_memo_put("supply", SupplyRoad.months(repo, state))
	return _memo_value("supply")


static func _workshop_plan(repo: DataRepository, state: GameState) -> Array[WorkshopSystem.Works]:
	if not _memo_active():
		return WorkshopSystem.plan(repo, state)
	if not _memo_has("workshop"):
		_memo_put("workshop", WorkshopSystem.plan(repo, state))
	return _memo_value("workshop")


## A house's manors (MapManors.manors_of_house), from ONE index of every
## manor by its holder built per memo — the scan per house cost ~136 ms a
## galaxy. Outside a memo, the scan.
static func _manors_of_house(repo: DataRepository, state: GameState, family: String) -> Array:
	if not _memo_active():
		return MapManors.manors_of_house(repo, state, family)
	if not _memo_has("house_manors"):
		var idx := {}
		var ids: Array = repo.manors.keys()
		ids.sort()
		for cell: int in ids:
			var owner := String(MapManors.owner_of(repo, state, cell))
			if owner != "":
				(idx.get_or_add(owner, []) as Array).append(cell)
		_memo_put("house_manors", idx)
	return (_memo_value("house_manors") as Dictionary).get(family, [])


## Intel.level, cached per subject within one memo (Ledger._account calls
## this instead of Intel.level directly). A pure function of repo + state +
## subj while the memo's state stands still, so caching it is safe; `holds`'
## house index alone asks it once per manor a house owns anywhere, and
## `_account` asked it again for every believed link the galaxy read.
static func _intel_level(repo: DataRepository, state: GameState, subj: MapTarget) -> String:
	if not _memo_active():
		return Intel.level(repo, state, subj)
	var cache := _memo_bucket("intel_level")
	var key := subj.key()
	if not cache.has(key):
		cache[key] = Intel.level(repo, state, subj)
	return cache[key]


static func _industry_plan(repo: DataRepository, state: GameState) -> Array[IndustrySystem.Need]:
	if not _memo_active():
		return IndustrySystem.plan(repo, state)
	if not _memo_has("industry"):
		_memo_put("industry", IndustrySystem.plan(repo, state))
	return _memo_value("industry")


static func _routes(repo: DataRepository, state: GameState) -> Array:
	if not _memo_active():
		return MarketSystem.routes(repo, state)
	if not _memo_has("routes"):
		_memo_put("routes", MarketSystem.routes(repo, state))
	return _memo_value("routes")


## The month's ration (RealmEconomy.ration_of) shared among the provinces the
## crown controls by their people: province code -> gold.
static func _ration_parts(repo: DataRepository, state: GameState) -> Dictionary:
	if _memo_active() and _memo_has("ration_parts"):
		return _memo_value("ration_parts")
	var provinces := MapManors.controlled_provinces(repo, state)
	var people := PackedFloat64Array()
	for code: String in provinces:
		people.append(float(RealmEconomy.people_of(repo, state, code)))
	var parts := MapManors.apportion(provinces, people, RealmEconomy.ration_of(repo, state))
	if _memo_active():
		_memo_put("ration_parts", parts)
	return parts


## RealmEconomy.purses().houses, read once per memo: a galaxy asks once per house.
static func _house_months(repo: DataRepository, state: GameState) -> Dictionary[String, HouseContract.Month]:
	if not _memo_active():
		return RealmEconomy.purses(repo, state).houses
	if not _memo_has("house_months"):
		_memo_put("house_months", RealmEconomy.purses(repo, state).houses)
	return _memo_value("house_months")


static func _has(name: String) -> bool:
	return name in __NAMES


static func _has_instances(name: String) -> bool:
	return name in __INSTANCE_LISTS


static func _run(row: LedgerLinkType, repo: DataRepository, state: GameState, id: String) -> Array[LedgerLink.Reading]:
	var to_t := row.to_type
	match row.resolver:
		"works":
			return LedgerLinks._works(repo, state, id)
		"part_of":
			return LedgerLinks._part_of(repo, state, id)
		"yields_civil":
			return LedgerLinks._yields(repo, state, id, "civil", to_t)
		"yields_strategic":
			return LedgerLinks._yields(repo, state, id, "strategic", to_t)
		"taxed":
			return LedgerLinks._yields(repo, state, id, "tax", to_t)
		"trade_gold":
			return []   # from pool to pool: no instance has it (Ledger._galaxy)
		"rations":
			return LedgerFlows._rations(repo, state, id)
		"stands_on":
			return LedgerLinks._stands_on(repo, state, id)
		"holds":
			return LedgerLinks._holds(repo, state, id)
		"member":
			return LedgerLinks._member(state, id)
		"sits":
			return LedgerLinks._sits(state, id)
		"based_in":
			return LedgerLinks._based_in(repo, state, id)
		"carries":
			return LedgerLinks._couriers(repo, state, id, false)
		"spies_on":
			return LedgerLinks._couriers(repo, state, id, true)
		"describes":
			return LedgerLinks._describes(state, id, row.link_id)
		"court_relations":
			return LedgerLinks._relations(state, id, row.link_id)
		"converts_in":
			return LedgerFlows._workshops(repo, state, id, true)
		"converts_out":
			return LedgerFlows._workshops(repo, state, id, false)
		"stocks":
			return LedgerFlows._stocks(repo, state, id)
		"dispatches":
			return LedgerFlows._dispatches(repo, state, id)
		"sells_to":
			return LedgerFlows._sells_to(repo, state, id)
		"supplies_out":
			return LedgerFlows._supply(repo, state, id)
		"garrisons":
			return LedgerFlows._garrisons(repo, state, id)
		"governs":
			return LedgerFlows._governs(repo, state, id, to_t)
		"skims":
			return LedgerFlows._skims(repo, state, id, to_t)
		"builds":
			return LedgerFlows._builds(repo, state, id)
		"consumes":
			return LedgerFlows._consumes(repo, state, id, to_t)
		"trades":
			return LedgerFlows._trades(repo, state, id, to_t)
		"routes":
			return LedgerFlows._routes_to_gold(repo, state, id)
		"dues":
			return LedgerFlows._dues(repo, state, id)
		"static":
			return LedgerLinks._static_links(row.link_id, repo, id)
	return []


# --- properties ---

## The gauges a sphere carries.
## A regiment the crown knows in full (its own; any in DEV MODE) carries its
## supply score (ArmySystem.bars_of, per mille) and its morale (0..100); the
## civil and strategic goods TYPE spheres carry the crown's and the lord's
## stock against ledger_gauge_stock_months of the month's intake. Anything
## else carries none.
static func _gauges_of(repo: DataRepository, state: GameState, id: String) -> Array[LedgerPicture.Gauge]:
	match id:
		"type:civil_goods":
			return [_stock(repo, state, "civil", ["grain", "lord_civil"])]
		"type:strategic_goods":
			return [_stock(repo, state, "strategic", ["strategic", "lord_strategic"])]
	if not id.begins_with("regiment:"):
		return []
	var code := LedgerLinks._rest(id)
	var reg := Units.row(repo, code, state)
	if reg == null:
		return []
	if Intel.level(repo, state, MapTarget.regiment(code)) != "full":
		return []
	var st := Units.record_or_start(repo, state, code)
	if st == null:
		st = ArmySystem.starting_state(repo, reg)  # a foreign regiment, read as it would start
	return [LedgerPicture.Gauge.new("supplies", Msg.make("ledger.gauge.supplies"), ArmySystem.bars_of(repo, state, code).y, 1000),
		LedgerPicture.Gauge.new("morale", Msg.make("ledger.gauge.morale"), clampi(st.morale, 0, 100), 100)]


static func _stock(repo: DataRepository, state: GameState, pool: String, metrics: Array) -> LedgerPicture.Gauge:
	var n := 0
	for m: String in metrics:
		n += maxi(int(state.realm.figure(m)), 0)
	var cap := maxi(LedgerLinks._intake(repo, state).of(pool) * int(repo.bal("ledger_gauge_stock_months")), 1)
	var out := LedgerPicture.Gauge.new("stock", Msg.make("ledger.gauge.stock"), n, cap)
	out.figure = GoodsFigure.stored(pool, n)
	return out


# --- instances and names ---------------------------------------------------

## One of the things a type of the ledger stands for.
class _Instance:
	extends RefCounted
	var id := ""
	var strain := 0           ## the greatest first in the list
	var label: Variant = ""   ## its name, a text or a message

	func _init(p_id: String, p_strain: int) -> void:
		id = p_id
		strain = p_strain


## What there is of the list `name` (__INSTANCE_LISTS), the most strained first.
static func _instances(name: String, repo: DataRepository, state: GameState, type_id: String = "") -> Array[_Instance]:
	var out: Array[_Instance] = []
	var realm := repo.resolve_realm("player_realm")
	match name:
		"peasants":
			for code: String in MapManors.controlled_provinces(repo, state):
				out.append(_Instance.new("peasants:" + code, 0))
		"manors":
			for cell: int in LedgerLinks._controlled_manors(repo, state):
				out.append(_Instance.new("manor:%d" % cell, RealmEconomy.line_of(repo, state, cell).people))
		"provinces":
			for code: String in state.land.provinces_of(realm):
				out.append(_Instance.new("province:" + code, 2 - Intel.wealth_tier(repo, state, code)))
		"regiments":
			for reg: Unit in Units.regiments_of(repo, realm, state):
				var code := reg.regiment_code
				out.append(_Instance.new("regiment:" + code, 1000 - ArmySystem.bars_of(repo, state, code).x))
		"characters":
			for cid: String in state.people.characters:
				out.append(_Instance.new("character:" + cid, -(state.people.characters[cid] as Character).opinion))
		"houses":
			var seen := {}
			for code: String in state.land.provinces_of(realm):
				var fam := MapProvince.house_name_of(repo, code)
				if fam != "" and not seen.has(fam):
					seen[fam] = true
					out.append(_Instance.new("house:" + fam, 0))
		"seats":
			for seat: String in repo.seats:
				out.append(_Instance.new("seat:" + seat, 0 if state.people.council.has(seat) else 1))
		"reports":
			for m in MissiveLog.letters(state):
				out.append(_Instance.new("report:%d" % m.id, m.day))
		"couriers":
			for c in CourierSystem.riders(state):
				out.append(_Instance.new("courier:%d" % c.id, c.days))
		"workshops":
			for c: int in WorkshopSystem.cells(repo, state):
				out.append(_Instance.new("workshop:%d" % c, 1000 - WorkshopSystem.rate_of(state, c)))
		"supply_lines":
			for month: SupplyRoad.Month in _supply_plan(repo, state):
				out.append(_Instance.new("supply_line:" + month.code, month.road.loss_permille))
		"artisans":
			for code: String in MapManors.controlled_provinces(repo, state):
				out.append(_Instance.new("artisans:" + code, Artisans.work_speed_permille(repo, state, code) - 1000))
		"markets":
			for m: String in MarketSystem.realm_markets(repo, state):
				out.append(_Instance.new("market:" + m, MarketSystem.market_value(repo, m, "civil")
					+ MarketSystem.market_value(repo, m, "strategic")))
		"trade_routes":
			for r: Dictionary in _routes(repo, state):
				out.append(_Instance.new("trade_route:" + String(r["kingdom"]), int(r["value"])))
		"static":
			for n in repo.ledger_static_nodes:
				if n.type_id == type_id:
					out.append(_Instance.new(n.node_id, 0))
	for one in out:
		one.label = _label_of(repo, state, one.id)
	out.sort_custom(func(a: _Instance, b: _Instance) -> bool:
		if a.strain != b.strain:
			return a.strain > b.strain
		# a data label and a person sort by name; a composed one (a message) by its id
		return _sort_name(state, a) < _sort_name(state, b))
	return out


static func _sort_name(state: GameState, one: _Instance) -> String:
	if one.label is String:
		return one.label
	var who := one.id.trim_prefix("character:")
	return (state.people.characters[who] as Character).display_name if state.people.characters.has(who) else one.id


## A node's name, or "" when what it names no longer exists, cached per id
## within one memo (the galaxy's worklist checks a new end's label once to
## tell whether it still exists, then `_node` asks for the
## same label again to build it — a manor's or a building's label rebuilds
## ManorPlace.label_of's lookups each time, doubling the cost of every newly
## discovered node and pushing the galaxy over its ms budget).
static func _label_of(repo: DataRepository, state: GameState, id: String) -> Variant:
	if not _memo_active():
		return _label_of_raw(repo, state, id)
	var cache: Dictionary = _memo_value("label_of", {})
	if not cache.has(id):
		cache[id] = _label_of_raw(repo, state, id)
		_memo_put("label_of", cache)
	return cache[id]


static func _label_of_raw(repo: DataRepository, state: GameState, id: String) -> Variant:
	var written := LedgerLinks._static_node(repo, id)
	if written != null:
		return written.label
	var kind := id.get_slice(":", 0)
	var rest := LedgerLinks._rest(id)
	match kind:
		"type":
			var type := LedgerType.find(repo, rest)
			return type.named() if type != null else ""
		"manor":
			return ManorPlace.label_of(repo, int(rest)) if repo.manors.has(int(rest)) else ""
		"province":
			return repo.province_label(rest) if repo.provinces.has(rest) else ""
		"peasants":
			var p := repo.province_label(rest) if repo.provinces.has(rest) else ""
			return "" if p == "" else Msg.make("ledger.label.peasants", {"province": rest})
		"town":
			return repo.burg_label(rest) if repo.burgs.has(rest) else ""
		"building":
			var cell := int(rest.get_slice(":", 0))
			# a building that no longer stands (demolished) names nothing; one
			# still in work is named as a work (the artisans raise it)
			if not repo.manor_buildings.has(rest.get_slice(":", 1)) or not repo.manors.has(cell):
				return ""
			if ManorBuildings.has_building(state, cell, rest.get_slice(":", 1)):
				return Msg.make("ledger.label.building", {"building": rest.get_slice(":", 1), "manor": cell})
			if ManorBuildings.is_building(state, cell, rest.get_slice(":", 1)):
				return Msg.make("ledger.label.building_in_work", {"building": rest.get_slice(":", 1), "manor": cell})
			return ""
		"artisans":
			# The artisans are the LEDGER's own (work_speed_permille gives the
			# plain 1000‰ outside a controlled province) — one not
			# controlled names nothing, and the focus falls back to whatever
			# reads it next.
			if not MapManors.controlled_provinces(repo, state).has(rest):
				return ""
			var p := repo.province_label(rest) if repo.provinces.has(rest) else ""
			return "" if p == "" else Msg.make("ledger.label.artisans", {"province": rest})
		"market":
			# A market not the crown's own kingdom's names nothing: a foreign market is not the LEDGER's to show.
			if not MarketSystem.is_realm_market(repo, state, rest):
				return ""
			var town := String(repo.market_towns.get(rest, ""))
			return "" if town == "" else Msg.make("ledger.label.market", {"town": town})
		"trade_route":
			for r: Dictionary in _routes(repo, state):
				if String(r["kingdom"]) == rest:
					return Msg.make("ledger.label.trade_route", {"kingdom": rest})
			return ""
		"character":
			return Msg.person(rest) if state.people.characters.has(rest) else ""
		"house":
			return "" if rest == "" else Msg.make("ledger.label.house", {"house": rest})
		"seat":
			return Msg.make("ledger.label.seat", {"seat": rest}) if repo.seats.has(rest) else ""
		"regiment":
			return Units.label_of(repo, rest, state)
		"workshop":
			return Msg.make("ledger.label.workshop", {"manor": int(rest)}) \
				if rest.is_valid_int() and int(rest) in WorkshopSystem.cells(repo, state) else ""
		"supply_line":
			var reg := Units.row(repo, rest, state)
			# one per ordered line: a land regiment of the crown's with a supply point
			if reg == null or SupplyLines.line(state, rest) == null \
					or reg.is_naval:
				return ""
			var from := SupplyLines.town_of(state, rest)
			return Msg.make("ledger.label.supply_line", {"town": from, "regiment": rest})
		"courier":
			for c in CourierSystem.riders(state):
				if str(c.id) == rest:
					return Msg.make("ledger.label.spy", {"id": rest}) if c.is_spy() \
						else Msg.make("ledger.label.courier", {"id": rest})
			return ""
		"report":
			var letter := MissiveLog.find(state, int(rest))
			return letter.title if letter != null else ""
	return ""
