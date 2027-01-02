class_name WarGround
extends RefCounted
## What the ground under the WAR ROOM's pointer means: the place, the ground,
## the town and the weather; with a regiment chosen, its defend and attack
## against open plains, its height against where it stands, its pace and the
## days to get there. Read-only; never a foreign force or a foreign garrison.


## The ground at a point.
class Reading:
	extends RefCounted
	var place: Variant = ""
	var holder := ""           ## the realm whose land it is, "" for none
	var sea := false
	var terrain := ""
	var metres := 0
	var road := ""             ## "road", "trail" or "" for neither
	var town := ""
	var town_holder := ""
	var works := ""            ## the town's: "walls", "citadel" or ""
	var garrison: Array[String] = []   ## who holds the seat of a town of the crown's
	var camped := 0            ## the crown's units round that town besides
	var weather := ""
	var places: Array[WarMarks.Near] = []
	var hazards: Array[HazardHere] = []   ## those the king knows of
	var fodder: Fodder = null          ## null where a column finds none
	var trade := 0                     ## gold a month passing on the road
	var making: TownOutput.Works = null
	var making_live := -1              ## this month's, for a town of the realm
	var market: MarketHere = null
	var unit: UnitHere = null          ## the chosen regiment on this ground
	var supposed: Supposed = null      ## a piece the king supposes here
	var against: Against = null        ## that piece and the chosen regiment


class HazardHere:
	extends RefCounted
	var hazard: Hazard
	var months_left := 0   ## -1 for one with no end

	func _init(p_hazard: Hazard, state: GameState) -> void:
		hazard = p_hazard
		months_left = hazard.months_left(state)


class MarketHere:
	extends RefCounted
	var label := ""
	var holder := ""
	var food_permille := 0   ## its food price against the catalogue's


## What the land would feed a column.
class Fodder:
	extends RefCounted
	var kind := ""        ## Forage.land_kind; at home nothing more is told
	var province := ""
	var word := ""
	var day := 0          ## supplies it yields a day


## A regiment on the ground read.
class UnitHere:
	extends RefCounted
	var code := ""
	var ashore := false   ## a fleet on land: nothing more is told
	var afloat := false   ## a land regiment at sea: the same
	var defend := 0       ## its power here over open plains, per mille
	var attack := 0
	var delta_m := 0      ## how much higher this ground is than where it stands
	var height := 0       ## what that height is worth, per mille
	var ground := 0       ## its pace here, per mille
	var km_day := 0.0
	var days := 0         ## to get here
	var never: Variant = ""   ## why it would never
	var fed := -1         ## what the land would give it a day, -1 where none is to be had
	var eats := 0         ## what it eats a day


## A supposed piece's men on its ground.
class Supposed:
	extends RefCounted
	var arm := ""
	var heads := 0
	var side := ""
	var works := ""
	var defend_f := 0   ## per mille of what they are worth on open plains
	var attack_f := 0
	var defend := 0     ## men
	var attack := 0


## The supposed piece beside the crown's regiment, ours attacking and theirs defending: men, each scaled by the height
## between them.
class Against:
	extends RefCounted
	var code := ""
	var delta_m := 0
	var height := 0
	var ours := 0
	var theirs := 0
	var days := 0
	var never: Variant = ""


static func _reading(repo: DataRepository, state: GameState, at: Vector2, code: String) -> Reading:
	var cell := MapEconomy.cell_at(repo, at)
	var sea := cell < 0 or MapTerrain.is_water(repo.cells[cell])
	var prov := LandMap.land(repo, state).province_of(cell) if cell >= 0 else ""
	var town := "" if sea else ArmyTerrain.town_at(repo, at)
	var town_holder := ""
	var works := ""
	# the garrison is the unit on the seat; the rest of the camp round the town
	# a count — our own towns only
	var garrison: Array[String] = []
	var camped := 0
	if town != "":
		town_holder = MapOwnership.town_holder(repo, state, town)
		works = TownWalls.works_of(repo, state, town)
		if town_holder == repo.resolve_realm("player_realm"):
			var seat := ArmySeats.seat_of(repo, state, town)
			if seat != "" and ArmySeats.seated_in(repo, state, seat) == town:
				garrison.append(Units.label_of(repo, seat, state, seat))
			for r: Unit in Units.regiments_of(repo, town_holder, state):
				var c := r.regiment_code
				if c != seat and ArmySeats.camped_by(repo, state, c) == town:
					camped += 1
	var out := Reading.new()
	out.place = MapManors.place_label(repo, state, at)
	out.holder = LandMap.land(repo, state).realm_of(prov) if prov != "" else ""
	out.sea = sea
	out.terrain = "sea" if sea else ArmyTerrain.terrain_at(repo, at)
	out.metres = Elevation.metres_of_cell(repo, cell)
	out.road = "" if sea else ArmyTerrain.road_at(repo, at)
	out.town = town
	out.works = works
	out.town_holder = town_holder
	out.garrison = garrison
	out.camped = camped
	out.weather = Weather.at(repo, state, at, state.absolute_day()) if state != null else Weather.CLEAR
	out.places = _places_near(repo, at)
	if state != null:
		for id: String in Hazards.at_point(repo, state, at):
			if Hazards.shown(repo, state, id):
				out.hazards.append(HazardHere.new(state.country.hazards[id], state))
	if state != null and not sea and prov != "":
		var kind := Forage.land_kind(repo, state, prov)
		if kind != Forage.NONE:
			out.fodder = Fodder.new()
			out.fodder.kind = kind
			if kind != Forage.HOME:
				out.fodder.province = prov
				out.fodder.word = Forage.word_of(repo, state, prov)
				out.fodder.day = Forage.day_capacity(repo, state, prov, state.day)
	# the war economy at the point: public,
	# save a home works' live month
	out.trade = 0 if sea or out.road == "" else WarEconomy._trade_at(repo, at)
	out.making = TownOutput.works(repo).get(town) if town != "" else null
	if out.making != null and state != null and TownStores.is_realm_town(repo, state, town):
		var town_cell := int(MapEconomy.burg_cells(repo).get(town, -1))
		if town_cell >= 0:
			out.making_live = ManorEconomy.line_of(repo, state, town_cell, state.tick).strategic
	var market := WarEconomy.market_of_town(repo, town) if town != "" else ""
	if market != "":
		out.market = MarketHere.new()
		out.market.label = repo.burgs[town].label
		out.market.holder = MarketSystem.kingdom_of_party(repo, state, "market", market) if state != null else ""
		out.market.food_permille = WarEconomy._food_price_permille(repo, state, market)
	if code != "":
		out.unit = __unit_here(repo, state, at, code, out)
	return out


static func __unit_here(repo: DataRepository, state: GameState, at: Vector2, code: String, g: Reading) -> UnitHere:
	var reg := Units.row(repo, code, state)
	var out := UnitHere.new()
	out.code = code
	out.ashore = reg.is_naval and not g.sea
	out.afloat = not reg.is_naval and g.sea   # ARMY_MARCH refuses the sea: no pace, no days
	if out.ashore or out.afloat:
		return out
	# the town's works are the seat's alone: the unit on it, or one
	# that would take it empty on arrival; a camp fights on the field
	var works := ""
	if g.town != "" and g.town_holder == reg.kingdom_code:
		var seat := ArmySeats.seat_of(repo, state, g.town)
		if seat == "" or seat == code:
			works = g.works
	out.defend = _factor(repo, state, code, "defend", g.terrain, works)
	out.attack = _factor(repo, state, code, "attack", g.terrain, "")
	out.delta_m = g.metres - ArmyTerrain.elevation_of(repo, reg, state)
	out.height = ArmyTerrain.height_factor(repo, out.delta_m)
	out.ground = ArmyTerrain.ground_permille(repo, reg, at, state)
	var step := ArmyRoute.day_march_at(repo, state, code, at)
	out.km_day = float(maxi(step, 0)) / 1000.0
	out.days = MarchForecast.march_days_between(repo, state, code, Units.position_of(repo, state, reg), at) if step > 0 else 0
	out.never = MarchForecast.never_word(state, [code])
	if g.fodder != null and g.fodder.province != "":
		out.fed = int(Forage.shares(repo, state, g.fodder.province, [code], state.day).get(code, 0))
		@warning_ignore("integer_division")  # whole supplies a day
		out.eats = ArmyStores.supply_use(repo, reg, state) / Calendar.DAYS_PER_TICK
	return out


## Power on this ground over power on open plains with no works, per mille;
## 0 for a regiment with no power.
static func _factor(repo: DataRepository, state: GameState, code: String, stance: String, terrain: String, works: String) -> int:
	var base := ArmyPower.power_on(repo, state, code, stance, "plains", "")
	if base <= 0:
		return 0
	@warning_ignore("integer_division")  # whole per mille
	return ArmyPower.power_on(repo, state, code, stance, terrain, works) * 1000 / base


## The slip's lines, in order. `raking`: the arrow's reading already carries
## the days, so they are left out.
static func _lines(repo: DataRepository, r: Reading, raking := false) -> Array[SlipLine]:
	var out: Array[SlipLine] = []
	out.append(SlipLine.new(r.place, "title"))
	if r.sea:
		_add(out, Msg.make("war.ground.weather", {"weather": Weather.describe_kind(repo, r.weather)}))
		_hazard_lines(repo, r, out)
		_place_lines(repo, r, out)
		_regiment_lines(repo, r, raking, out)
		return out
	if r.holder != "":
		out.append(SlipLine.new(repo.realm_named(r.holder), "sub"))
	_add(out, Msg.make("war.ground.terrain", {"terrain": ArmyTerrain.word(r.terrain), "metres": Msg.num(r.metres)}))
	match r.road:
		"road":
			_add(out, Msg.make("war.ground.road"))
		"trail":
			_add(out, Msg.make("war.ground.trail"))
		_:
			_add(out, Msg.make("war.ground.open", {"km": String.num(repo.bal("army_road_reach_m") / 1000.0, 1)}))
	if r.town != "":
		var text := __works_words(r.works, r.town)
		if r.town_holder != "" and r.town_holder != repo.resolve_realm("player_realm"):
			text = Msg.make("war.ground.held_by", {"place": text, "kingdom_label": repo.realm_named(r.town_holder)})
		_add(out, text)
		var camp := r.camped
		if not r.garrison.is_empty():
			_add(out, Msg.make("war.ground.garrison_camped", {"items": r.garrison, "camped": camp}) if camp > 0 \
				else Msg.make("war.ground.garrison", {"items": r.garrison}))
		elif camp > 0:
			_add(out, Msg.make("war.ground.no_garrison_camped", {"camped": camp}))
	_economy_lines(repo, r, out)
	_forage_lines(repo, r, out)
	_add(out, Msg.make("war.ground.weather", {"weather": Weather.describe_kind(repo, r.weather)}))
	_hazard_lines(repo, r, out)
	_place_lines(repo, r, out)
	_regiment_lines(repo, r, raking, out)
	return out


## Foraging at the point (each line a
## message, conduct.slip_*): in enemy or grey land the word and the day's yield,
## at home that it is not foraged. With a unit chosen, what it would be fed.
static func _forage_lines(repo: DataRepository, r: Reading, out: Array[SlipLine]) -> void:
	if r.fodder == null:
		return
	if r.fodder.kind == Forage.HOME:
		_add(out, Msg.make("conduct.slip_home"))
		return
	_add(out, Msg.make("conduct.slip_forage", {"word": r.fodder.word, "day": r.fodder.day}))
	if r.unit != null and r.unit.fed >= 0:
		_add(out, Msg.make("conduct.slip_feeds", {"got": r.unit.fed, "use": r.unit.eats}))


## A town's works in words: "In the citadel of …", "Behind the walls of …", "In …".
static func __works_words(works: String, town: String) -> Dictionary:
	match works:
		"citadel":
			return Msg.make("war.ground.in_citadel", {"town": town})
		"walls":
			return Msg.make("war.ground.behind_walls", {"town": town})
	return Msg.make("war.ground.in_town", {"town": town})


## A known hazard at the point: its name, months left and what it does. Its
## label is nested as the hazard holds it.
static func _hazard_lines(repo: DataRepository, r: Reading, out: Array[SlipLine]) -> void:
	for h in r.hazards:
		var left := h.months_left
		if left < 0:
			_add(out, Msg.make("war.ground.hazard", {"hazard": h.hazard.label, "what": _hazard_words(repo, h.hazard.kind)}))
		else:
			_add(out, Msg.make("war.ground.hazard_left", {"hazard": h.hazard.label, "n": left, "what": _hazard_words(repo, h.hazard.kind)}))


## The war economy at the point: the trade
## passing on the road, a works' goods (at home with this month's gold), a
## market and its food price against the catalogue.
static func _economy_lines(repo: DataRepository, r: Reading, out: Array[SlipLine]) -> void:
	if r.trade > 0:
		_add(out, Msg.make("war.ground.trade", {"gold": Msg.num(r.trade)}))
	var mk := r.making
	if mk != null:
		var parts: Array = []
		for g: TownOutput.Made in mk.goods.slice(0, 3):
			parts.append(GoodKind.label_of(repo, g.good))   # the pack's units mean nothing to a reader: the gold below says how much
		var words := {"items_lower": parts, "gold": Msg.num(mk.gold), "live_as_strategic_carts": r.making_live}
		_add(out, Msg.make("war.ground.works_live", words) if r.making_live >= 0 \
			else Msg.make("war.ground.works", words))
	var m := r.market
	if m != null:
		var whose: Variant = Msg.make("war.ground.ours") if m.holder == repo.resolve_realm("player_realm") \
			else repo.realm_named(m.holder)
		_add(out, Msg.make("war.ground.market", {"place": m.label, "whose": whose,
			"times": String.num(float(m.food_permille) / 1000.0, 2)}))

## A kind's effects in words (data/army/hazard_kinds.csv): a message.
static func _hazard_words(repo: DataRepository, kind: String) -> Dictionary:
	var k := HazardKind.find(repo, kind)
	var parts: Array = []
	if k.wounds_permille > 0:
		parts.append(Msg.make("war.ground.effect.wounds", {"pct": String.num(float(k.wounds_permille) / 10.0, 1)}))
	if k.morale < 0:
		parts.append(Msg.make("war.ground.effect.morale", {"points": -k.morale}))
	if k.supply_loss_permille > 0:
		@warning_ignore("integer_division")
		parts.append(Msg.make("war.ground.effect.supply", {"pct": k.supply_loss_permille / 10}))
	if k.pace_permille < 1000:
		parts.append(Msg.make("war.ground.effect.pace", {"times": "%.2f" % (float(k.pace_permille) / 1000.0)}))
	return Msg.make("words.clauses", {"clauses": parts}) if not parts.is_empty() else Msg.make("war.ground.effect.none")


## The marks the slip names: within war_mark_hover_km, or within a hazard's
## own reach (a pointer inside a brigands' dotted ring names them), nearest
## first, at most war_mark_hover_max.
static func _places_near(repo: DataRepository, at: Vector2) -> Array[WarMarks.Near]:
	var hover := repo.bal("war_mark_hover_km")
	var widest := hover
	for t: String in repo.war_mark_hazards:
		widest = maxf(widest, repo.war_mark_hazards[t].reach_km)
	var out: Array[WarMarks.Near] = []
	for p in WarMarks.near(repo, at, widest, 1 << 20):
		var hz: MarkHazard = repo.war_mark_hazards.get(p.mark.type)
		var reach := hz.reach_km if hz != null else hover
		if p.km <= maxf(hover, reach):
			out.append(p)
	return out.slice(0, int(repo.bal("war_mark_hover_max")))


## The marks near the pointer: one line
## each, nearest first, and a hazard's toll on supply.
static func _place_lines(repo: DataRepository, r: Reading, out: Array[SlipLine]) -> void:
	for p in r.places:
		var hz: MarkHazard = repo.war_mark_hazards.get(p.mark.type)
		# a hazard's toll is a line of its own; figures and units never broken apart
		var words := {"place": p.mark.label, "km": roundi(p.km), "note": p.mark.note}
		_add(out, Msg.make("war.ground.mark_note", words))
		if hz != null:
			@warning_ignore("integer_division")
			_add(out, Msg.make("war.ground.mark_toll", {"km": int(hz.reach_km), "pct": hz.supply_loss_permille / 10}))


static func _regiment_lines(_repo: DataRepository, r: Reading, raking: bool, out: Array[SlipLine]) -> void:
	var g := r.unit
	if g == null:
		return
	out.append(SlipLine.rule())
	out.append(SlipLine.new(Msg.make("war.ground.here", {"regiment": g.code}), "rubric"))
	if g.ashore:
		_add(out, Msg.make("war.ground.ashore"))
		return
	if g.afloat:
		_add(out, Msg.make("war.ground.afloat"))
		return
	_add(out, Msg.make("war.ground.factors", {"defend": "%.2f" % (float(g.defend) / 1000.0), "attack": "%.2f" % (float(g.attack) / 1000.0)}))
	var d := g.delta_m
	var words := {"metres": absi(d), "times": "%.2f" % (float(g.height) / 1000.0)}
	if d == 0:
		_add(out, Msg.make("war.ground.level"))
	else:
		_add(out, Msg.make("war.ground.above", words) if d > 0 else Msg.make("war.ground.below", words))
	if g.km_day <= 0.0:
		_add(out, Msg.make("war.ground.cannot_march"))
		return
	var pace_words := {"times": "%.2f" % (float(g.ground) / 1000.0), "km": roundi(g.km_day), "n": g.days}
	if g.days == MarchForecast.NEVER:
		_add(out, Msg.make("words.list", {"parts": [Msg.make("war.ground.pace", pace_words), g.never]}))
	else:
		_add(out, Msg.make("war.ground.pace", pace_words) if raking else Msg.make("war.ground.pace_days", pace_words))


# --- a supposed piece

## What the slip says of a supposed piece (WarPlans): the ground under it (as
## `reading`), and in `supposed` its men on this ground — heads × its power here
## over its power on open plains with no works, at the ASSUMED training and
## morale (war_plan_training / war_plan_morale, no hidden float); works only in
## a town its side holds. With a crown regiment chosen (`code`), `against`
## sets them side by side: ours attacking on its ground, theirs defending,
## each scaled by the height between them — figures, never an odds (the
## battle formula is open). `at` in pack px: a piece not placed yet is read
## where it would stand. Read-only.
static func _plan_reading(repo: DataRepository, state: GameState, arm: String, heads: int, side: String, at: Vector2,
		code: String) -> Reading:
	var out := _reading(repo, state, at, "")
	var works := out.works if out.town != "" and side != WarPlans.UNKNOWN \
		and out.town_holder == side else ""
	var terrain := out.terrain
	var defend_f := _plan_factor(repo, arm, heads, "defend", terrain, works)
	var attack_f := _plan_factor(repo, arm, heads, "attack", terrain, "")
	@warning_ignore("integer_division")  # whole men
	var defend := heads * defend_f / 1000
	@warning_ignore("integer_division")  # whole men
	var attack := heads * attack_f / 1000
	out.supposed = Supposed.new()
	out.supposed.arm = arm
	out.supposed.heads = heads
	out.supposed.side = side
	out.supposed.works = works
	out.supposed.defend_f = defend_f
	out.supposed.attack_f = attack_f
	out.supposed.defend = defend
	out.supposed.attack = attack
	if code == "" or out.sea:
		return out
	var reg := Units.row(repo, code, state)
	if reg == null or reg.is_naval:
		return out
	var delta := ArmyTerrain.elevation_of(repo, reg, state) - out.metres
	var fit := ArmySystem.fit_count(repo, state, code)
	@warning_ignore("integer_division")  # whole men, per-mille factors
	var ours := fit * _factor(repo, state, code, "attack", terrain, "") / 1000 * ArmyTerrain.height_factor(repo, delta) / 1000
	@warning_ignore("integer_division")  # whole men, per-mille height
	var theirs := defend * ArmyTerrain.height_factor(repo, -delta) / 1000
	var step := ArmyRoute.day_march_at(repo, state, code, at)
	out.against = Against.new()
	out.against.code = code
	out.against.delta_m = delta
	out.against.height = ArmyTerrain.height_factor(repo, delta)
	out.against.ours = ours
	out.against.theirs = theirs
	out.against.days = MarchForecast.march_days_between(repo, state, code, Units.position_of(repo, state, reg), at) if step > 0 else 0
	out.against.never = MarchForecast.never_word(state, [code])
	return out


## A supposed host's power on a ground over its power on open plains with no
## works, per mille; 0 for none.
static func _plan_factor(repo: DataRepository, arm: String, heads: int, stance: String, terrain: String, works: String) -> int:
	var t := int(repo.bal("war_plan_training"))
	var m := int(repo.bal("war_plan_morale"))
	var base := ArmyPower.power_of_personnel(repo, {arm: heads}, heads, t, m, stance, "plains", "")
	if base <= 0:
		return 0
	@warning_ignore("integer_division")  # whole per mille
	return ArmyPower.power_of_personnel(repo, {arm: heads}, heads, t, m, stance, terrain, works) * 1000 / base


## The sides a supposed host may take: every realm in play but the crown's, by code, then Unknown.
static func _sides(repo: DataRepository, state: GameState) -> Array:
	var mine := repo.resolve_realm("player_realm")
	var out: Array = ArmySystem.realms_in_play(repo, state).filter(func(k: String) -> bool: return k != mine)
	out.sort()
	out.append(WarPlans.UNKNOWN)
	return out


## The side's name: its kingdom's label, or a message for "Unknown".
static func side_label(repo: DataRepository, side: String) -> Variant:
	if side == WarPlans.UNKNOWN:
		return Msg.make("war.plan.unknown_side")
	return repo.realm_named(side)


## The slip's lines for a supposed piece.
static func _plan_lines(repo: DataRepository, r: Reading) -> Array[SlipLine]:
	var p := r.supposed
	var out: Array[SlipLine] = []
	out.append(SlipLine.new(Msg.make("war.plan.supposed", {"arm": p.arm}), "title"))
	out.append(SlipLine.new(side_label(repo, p.side), "sub"))
	var arm_label := repo.arms[p.arm].label.to_lower()
	var grade: Variant = ArmySystem.training_grade(repo, int(repo.bal("war_plan_training")))
	_add(out, Msg.make("war.plan.heads", {"heads": Msg.num(p.heads), "arm_label": arm_label, "grade_lower": grade}))
	var words := {"terrain": ArmyTerrain.word(r.terrain), "metres": Msg.num(r.metres)}
	match r.road:
		"road":
			_add(out, Msg.make("war.plan.ground_road", words))
		"trail":
			_add(out, Msg.make("war.plan.ground_trail", words))
		_:
			_add(out, Msg.make("war.ground.terrain", words))
	if p.works != "":
		_add(out, Msg.make("war.plan.theirs", {"place": __works_words(p.works, r.town)}))
	_add(out, Msg.make("war.plan.defends", {"men": Msg.num(p.defend), "times": "%.2f" % (float(p.defend_f) / 1000.0), "terrain_lower": ArmyTerrain.word(r.terrain)}))
	_add(out, Msg.make("war.plan.attacks", {"men": Msg.num(p.attack), "times": "%.2f" % (float(p.attack_f) / 1000.0)}))
	_add(out, Msg.make("war.ground.weather", {"weather": Weather.describe_kind(repo, r.weather)}))
	var g := r.against
	if g == null:
		return out
	out.append(SlipLine.rule())
	out.append(SlipLine.new(Msg.make("war.plan.against", {"regiment": g.code}), "rubric"))
	var d := g.delta_m
	var height_words := {"metres": absi(d), "times": "%.2f" % (float(g.height) / 1000.0)}
	if d == 0:
		_add(out, Msg.make("war.plan.level"))
	else:
		_add(out, Msg.make("war.plan.from_above", height_words) if d > 0 else Msg.make("war.plan.from_below", height_words))
	_add(out, Msg.make("war.plan.theirs_ours", {"theirs": Msg.num(g.theirs), "ours": Msg.num(g.ours)}))
	if g.days == MarchForecast.NEVER:
		_add(out, g.never)
	elif g.days > 0:
		_add(out, Msg.make("war.plan.march_days", {"n": g.days}))
	return out


## A slip line: a String, or a message (Msg) the slip words.
static func _add(out: Array[SlipLine], text: Variant) -> void:
	out.append(SlipLine.new(text))


## The side the Place form offers first: the ground's holder when foreign,
## else the side chosen last, else Unknown.
static func _side_at(repo: DataRepository, state: GameState, pos: Vector2, last: String) -> String:
	var cell := MapEconomy.cell_at(repo, pos)
	var prov := state.land.province_of(cell) if cell >= 0 else ""
	var holder := state.land.realm_of(prov) if prov != "" else ""
	if holder != "" and holder != repo.resolve_realm("player_realm") and repo.kingdoms.has(holder):
		return holder
	return last if last in _sides(repo, state) else WarPlans.UNKNOWN


## Whether a supposed piece can stand at `pos`: the ground there is no water.
static func on_land(repo: DataRepository, pos: Vector2) -> bool:
	var cell := MapEconomy.cell_at(repo, pos)
	return cell >= 0 and not MapTerrain.is_water(repo.cells[cell])
