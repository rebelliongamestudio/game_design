class_name WorldLedger
extends RefCounted
## One addressable schema over everything the game can move: the player's
## metrics, the court's opinions and attributes, and the pack's domain
## tables. Paths read `metrics.<name>`, `opinion.<id>`,
## `attribute.<id>.<name>`, or `<domain>.<area>.<code>.<field>`; a code may be
## a realm slot. data/realm/world_schema.csv says what each field is, its range,
## which way is good for the crown, and how far the model may move it.
##
## The pack ships starting values; GameState.world holds only what has moved
## and an aliased row (the player's treasury)
## has no copy at all — it reads and writes the metric. Kernel-pure.

const __UNSAID := -1

## Move a numeric field by delta, clamped to the schema range. Refuses an
## unlisted path, an enum, or an empty reason: the change it returns then says
## why (Change.OfWorld.refused) and moved nothing. `by_king`: his own order or answer (Purses).
## `serving`: how many of the people at `path` are in the ranks or a captor's hands (MilitaryCohort.held_at). None of them
## is there to be lost, so whoever takes people away must say it.
static func apply(data: DataRepository, state: GameState, path: String, delta: float,
		reason: Variant, source: String, by_king := false, serving := __UNSAID) -> Change.OfWorld:
	var resolved := WorldField.resolve(data, path)
	var row := WorldField.schema_for(data, resolved)
	if row == null:
		return Change.OfWorld.refusal(Msg.make("world.refused.no_field", {"path": path}))
	if Msg.is_blank(reason):
		return Change.OfWorld.refusal(Msg.make("world.refused.no_reason", {"path": path}))
	var population := resolved.split(WorldField.SEP)
	if population.size() == 4 and population[0] == "economy" and population[1] == "kingdoms" and population[3] in WorldField.PEOPLE:
		return Change.OfWorld.refusal(Msg.make("world.refused.derived_population"))
	if row.type == "enum":
		return Change.OfWorld.refusal(Msg.make("world.refused.not_numeric", {"path": path}))
	var alias := row.alias_to
	if alias != "":
		var key := row.alias_scale_key
		var scale := data.bal(key) if key != "" else 1.0
		var out := apply(data, state, alias, delta * scale, reason, source, by_king, serving)
		if not out.moved():
			return out
		return __told(resolved, out.delta / scale, float(out.value) / scale, reason, source)
	if population[0] == "metrics" and not population[1] in RealmData.FIGURES:   # what a law stands for moves with the law
		return Change.OfWorld.refusal(Msg.make("world.refused.no_value", {"path": path}))
	var current: Variant = figure_of(data, state, resolved)
	if current == null:
		return Change.OfWorld.refusal(Msg.make("world.refused.no_value", {"path": path}))
	var target := clampf(float(current) + delta, row.lowest, row.highest)
	if row.type == "int":
		target = roundf(target)
	if population.size() == 4 and population[0] == "economy" and population[1] == "provinces" and population[3] in WorldField.PEOPLE and delta < 0.0:
		if serving == __UNSAID:
			push_error("WorldLedger: people are taken from %s, and nobody said how many of them serve" % resolved)
		if serving == __UNSAID or int(target) < serving:
			return Change.OfWorld.refusal(Msg.make("world.refused.reserved_personnel"))
	var applied := target - float(current)
	_write(state, resolved, target, applied, reason, by_king)
	__log(state, resolved, applied, "", reason, source)
	return __told(resolved, applied, target, reason, source)


## What the field at `path` stands at now, a person's opinion and attributes too; null for one with no value behind it.
static func figure_of(data: DataRepository, state: GameState, path: String) -> Variant:
	var p := WorldField.resolve(data, path).split(WorldField.SEP)
	if not p[0] in ["opinion", "attribute"]:
		return WorldFigures.value_of(data, state, path)
	if p.size() < 2 or not state.people.characters.has(p[1]):
		return null
	var person := state.people.characters[p[1]]
	if p[0] == "opinion":
		return person.opinion
	return person.attributes.get(p[2]) if p.size() > 2 else null


## `becomes`: the word an enum field holds now.
static func __log(state: GameState, path: String, delta: float, becomes: String, reason: Variant, source: String) -> void:
	var entry := Change.Entry.of(state.tick, path, "", reason).between("", becomes).by(delta)
	entry.source = source
	state.realm.log_world(entry)


static func __told(path: String, delta: float, value: Variant, reason: Variant, source: String) -> Change.OfWorld:
	var change := Change.OfWorld.new(path, delta, reason)
	change.value = value
	change.source = source
	return change

## Set an enum field to one of its listed values.
static func _set_enum(data: DataRepository, state: GameState, path: String, value: String,
		reason: Variant, source: String) -> Change.OfWorld:
	var resolved := WorldField.resolve(data, path)
	var row := WorldField.schema_for(data, resolved)
	if row == null:
		return Change.OfWorld.refusal(Msg.make("world.refused.no_field", {"path": path}))
	if row.type != "enum":
		return Change.OfWorld.refusal(Msg.make("world.refused.not_enum", {"path": path}))
	if Msg.is_blank(reason):
		return Change.OfWorld.refusal(Msg.make("world.refused.no_reason", {"path": path}))
	if not row.enum_values.is_empty() and not value in row.enum_values:
		return Change.OfWorld.refusal(Msg.make("world.refused.not_legal", {"value": value, "path": path}))
	state.world[resolved] = value
	__log(state, resolved, 0.0, value, reason, source)
	return __told(resolved, 0.0, value, reason, source)

## Whether a metric is counted in points, 0 to 100 (unrest, legitimacy), and is no pool of gold or goods.
static func in_points(data: DataRepository, metric: String) -> bool:
	var row := WorldField.schema_for(data, "metrics." + metric)
	return row != null and row.lowest == 0.0 and row.highest == 100.0


static func _write(state: GameState, resolved: String, target: float, applied: float,
		reason: Variant, by_king: bool) -> void:
	var p := resolved.split(WorldField.SEP)
	match p[0]:
		"metrics":
			Purses.put(state, p[1], target, reason, by_king)
		"opinion":
			Character.edit_of(state, p[1]).change_opinion(roundi(applied), reason, state.tick)
		"attribute":
			Character.edit_of(state, p[1]).change_attribute(p[2], roundi(applied), reason,
				state.tick)
		"economy" when p[1] == "provinces" and p[3] in WorldField.PEOPLE:
			state.land.set_people(p[2], p[3], int(target))
		_:
			state.world[resolved] = target

## Whether the field is the player's to move: metrics, opinions, and attributes
## always are; a kingdom row must be the player's realm; a province or burg row
## must lie in land the player holds NOW (MapOwnership).
static func belongs_to_player(data: DataRepository, state: GameState, path: String) -> bool:
	var p := WorldField.resolve(data, path).split(WorldField.SEP)
	if p[0] in ["metrics", "opinion", "attribute"]:
		return true
	if p.size() != 4:
		return false
	var mine := data.resolve_realm("player_realm")
	# The crown's economy is the provinces it CONTROLS
	# (the king starts with the capital's province and nothing more); the
	# host is the realm's, so military figures stay the kingdom's.
	match p[1]:
		"kingdoms":
			return p[2] == mine and p[0] == "military"
		"provinces":
			return MapManors.crown_controls(data, state, p[2])
		"burgs":
			return MapManors.crown_controls(data, state, state.land.province_of_town(p[2]))
	return false

## The model-writable fields for the order prompt: each with its current value
## and cap, wildcard kingdom rows expanded for the player's realm, plus the
## codes the model may put in a province or burg path.
static func offered_fields(data: DataRepository, state: GameState) -> WorldOffers:
	var out := WorldOffers.new()
	for row: WorldField in data.world_schema:
		var cap := row.llm_cap
		if cap <= 0.0:
			continue
		var pat := row.path
		var parts := pat.split(WorldField.SEP)
		if parts.size() == 4 and parts[1] == "kingdoms" and parts[2] == WorldField._WILDCARD:
			parts[2] = "player_realm"
			pat = WorldField.SEP.join(parts)
		if pat.contains(WorldField._WILDCARD):
			out.fields.append(WorldOffers.Field.new(pat.replace(WorldField._WILDCARD, "<code>"), null, cap))
			continue
		var v: Variant = WorldFigures.value_of(data, state, pat)
		if v == null:
			continue
		out.fields.append(WorldOffers.Field.new(pat, float(v), cap))
	var mine := data.resolve_realm("player_realm")
	# The crown's own provinces are the ones the model may write to; the
	# rest of the realm is named so the model does not think them foreign.
	out.own_provinces.assign(MapManors.controlled_provinces(data, state))
	out.other_provinces.assign(state.land.provinces_of(mine).filter(
		func(c: String) -> bool: return not MapManors.crown_controls(data, state, c)))
	var towns: Array[Burg] = []
	for b: Burg in data.burgs.values():
		if state.land.realm_of_town(b.code) == mine:
			towns.append(b)
	towns.sort_custom(func(a: Burg, b: Burg) -> bool: return a.population > b.population)
	for i in mini(towns.size(), int(data.bal("order_prompt_max_burgs"))):
		out.towns.append(towns[i].code)
	return out

## What a reign opens with before the pack's own (seed_metrics): balance.csv's start values, and 0 for the rest.
static func open_figures(data: DataRepository, state: GameState) -> void:
	for name in RealmData.FIGURES:
		state.realm.set_figure(name, 0.0)
	state.realm.set_figure("treasury", data.bal("start_treasury"))
	state.realm.set_figure("admin_capacity", data.bal("admin_base"))
	for name: String in ["legitimacy", "church_opinion", "peasant_contentment"]:
		state.realm.set_figure(name, data.bal("start_metric_default"))


## One truth: the player's realm starts with the
## pack's own town treasuries and tax rates, converted by balance factors. A pack
## without an economy row leaves balance.csv's start values in place.
static func seed_metrics(data: DataRepository, state: GameState) -> void:
	var kingdom: Kingdom = data.kingdoms.get(data.resolve_realm("player_realm"))
	if kingdom == null or kingdom.purse == null:
		return
	# Two purses, scaled by pack_treasury_scale: the LORD's holds what the towns of the
	# player's own provinces hold; the CROWN's treasury its share of the rest
	# of the realm's towns (crown_share_permille, the rate of the houses' dues).
	var scale := data.bal("pack_treasury_scale")
	state.realm.set_figure("lord_gold", roundf(_crown_town_treasury(data, state) * scale * data.bal("start_lord_gold_scale")))
	state.realm.set_figure("treasury", roundf(_realm_share_town_treasury(data, state) * scale))
	# The pools start with months of their own month: the lord's of his
	# provinces' goods, the crown's of its share of the realm's.
	var p := RealmEconomy.purses(data, state)
	var st_months := int(data.bal("start_strategic_months"))
	var cv_months := int(data.bal("start_civil_months"))
	state.realm.set_figure("lord_strategic", float(p.lord.strategic * st_months))
	state.realm.set_figure("lord_civil", float(p.lord.civil * cv_months))
	state.realm.set_figure("strategic", float(p.crown.strategic * st_months))
	# The crown's granary opens short (PROLOGUE_ACTS.md §3.4): its own months, a fraction allowed.
	state.realm.set_figure("grain", roundf(float(p.crown.civil) * data.bal("start_crown_civil_months")))

## The tax and the tariff a reign opens with, as laws (LawSystem.begin): the pack's own, else balance.csv's.
static func opening_rates(data: DataRepository) -> Dictionary[String, String]:
	var kingdom: Kingdom = data.kingdoms.get(data.resolve_realm("player_realm"))
	if kingdom == null or kingdom.purse == null:
		return {"tax_rate": str(int(data.bal("start_tax_rate"))), "tariff_rate": str(int(data.bal("start_tariff_rate")))}
	return {
		"tax_rate": str(int(clampf(roundf(kingdom.purse.poll_tax * data.bal("tax_rate_per_poll_tax")), 1.0, 10.0))),
		"tariff_rate": str(int(clampf(roundf(kingdom.purse.sales_tax * data.bal("tariff_rate_per_sales_tax")), 0.0, 10.0))),
	}

## The pack's treasuries of every town in a province the crown controls.
static func _crown_town_treasury(data: DataRepository, state: GameState) -> float:
	return _town_treasury(data, state, MapManors.controlled_provinces(data, state))

## The pack's treasuries of every town in the given provinces.
static func _town_treasury(data: DataRepository, state: GameState, provinces: Array) -> float:
	var total := 0.0
	for code: String in data.burgs:
		if state.land.province_of_town(code) in provinces:
			total += data.burgs[code].treasury
	return total

## The crown's share (crown_share_permille) of what the towns of the realm's
## OTHER provinces hold — the treasury's starting chest.
static func _realm_share_town_treasury(data: DataRepository, state: GameState) -> float:
	var total := 0.0
	var mine := MapManors.controlled_provinces(data, state)
	var realm := data.resolve_realm("player_realm")
	for code: String in data.burgs:
		var prov := state.land.province_of_town(code)
		if prov in mine or state.land.realm_of(prov) != realm:
			continue
		total += data.burgs[code].treasury
	return total * data.bal("crown_share_permille") / 1000.0
