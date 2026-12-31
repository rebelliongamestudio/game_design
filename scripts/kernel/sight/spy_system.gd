class_name SpySystem
extends RefCounted
## Spies: a
## spy courier's arrival becomes a report. One quality roll per mission from
## GameState.rng, shifted by the place (data/intel/spy_difficulty.csv), decides the
## column — highly credible or rumour — and how wide and how biased every
## estimate is. Two spies to one place draw different rolls: their reports differ.

## The keys of what stands near a point (_troops_near, _foes_near).
const _OWN := "troops_own"
const _FOREIGN := "troops_foreign"
const _COLUMNS := "foe_columns"
const _FOE_TROOPS := "foe_troops"


## Whether the point lies in a province the crown CONTROLS right now
## (MapManors.controlled_provinces): its facts are exact, so no spy rides there.
## ONE predicate for ActionSystem.validate and quality().
static func is_controlled(repo: DataRepository, state: GameState, at: Vector2) -> bool:
	var cell := MapEconomy.cell_at(repo, at)
	return cell >= 0 and province_controlled(repo, state, state.land.province_of(cell))


## Whether the crown has a spy's reach over all of `province`.
static func province_controlled(repo: DataRepository, state: GameState, province: String) -> bool:
	return province != "" and province in MapManors.controlled_provinces(repo, state)


static func _quality(repo: DataRepository, state: GameState, at: Vector2, roll: int) -> int:
	var q := roll
	var cell := MapEconomy.cell_at(repo, at)
	if is_controlled(repo, state, at):
		q += int(repo.spy_difficulty.get("home", 0))
	else:
		q += int(repo.spy_difficulty.get("foreign", 0))
	if cell >= 0 and __walled(repo, state, cell):
		q += int(repo.spy_difficulty.get("walled", 0))
	q += int(repo.spy_difficulty.get("weather_" + Weather.at(repo, state, at, state.absolute_day()), 0))
	return clampi(q, 0, 999)


## Whether walls or a citadel stand in this cell, by MapEconomy.burg_cells
## (burg_code -> cell_id, so the cell is found by scanning for the burg whose
## cell matches, not looked up by cell).
static func __walled(repo: DataRepository, state: GameState, cell: int) -> bool:
	var cells := MapEconomy.burg_cells(repo)
	for code: String in cells:
		if int(cells[code]) == cell and TownWalls.is_fortified(repo, state, code):
			return true
	return false


## The town standing in this cell (MapEconomy.burg_cells, the same map a
## town card's query resolves through), the first by code; "" for none.
static func _town_at(repo: DataRepository, cell: int) -> String:
	var cells := MapEconomy.burg_cells(repo)
	var codes := cells.keys()
	codes.sort()
	for code: String in codes:
		if int(cells[code]) == cell:
			return code
	return ""


## [lo, hi] around the true value v: half-width by quality, centre moved by
## bias (per mille of v), rounded OUT to round_to, lo never below zero.
static func _estimate(repo: DataRepository, v: int, q: int, bias: int, round_to: int) -> Array:
	var best := int(repo.bal("spy_width_best"))
	var worst := int(repo.bal("spy_width_worst"))
	@warning_ignore("integer_division")  # whole per mille
	var width := best + (worst - best) * (1000 - clampi(q, 0, 1000)) / 1000
	@warning_ignore("integer_division")  # whole heads / gold
	var half := v * width / 1000
	@warning_ignore("integer_division")
	var centre := v + v * bias / 1000
	var r := maxi(1, round_to)
	var lo := maxi(0, int(floor(float(centre - half) / float(r))) * r)
	var hi := int(ceil(float(centre + half) / float(r))) * r
	return [lo, maxi(lo, hi)]


## A fact's row; one the table lacks is a blank one, told to the last unit.
static func _fact_of(repo: DataRepository, key: String) -> IntelFact:
	var known: IntelFact = repo.intel_facts.get(key)
	return known if known != null else IntelFact.new()


static func __round_to(repo: DataRepository, key: String) -> int:
	return _fact_of(repo, key).round_to


## A fact's name: its mirrored cell (a message), the key for one the table lacks.
static func __label(repo: DataRepository, key: String) -> Variant:
	var known: IntelFact = repo.intel_facts.get(key)
	return known.named() if known != null else key


class Output:
	var label: Variant = ""  ## what is counted, a message
	var units := 0
	var good := ""  ## "" where all that the land makes is counted

	func _init(p_label: Variant, p_units: int, p_good := "") -> void:
		label = p_label
		units = p_units
		good = p_good


## What a manor's "output" fact measures — the one measure the spy's report
## and the fogged manor card share: its CHIEF good, named, and that good's
## units a month; land that works nothing keeps the plain output label over
## `all_units`, every unit it makes.
static func chief_output(repo: DataRepository, state: GameState, cell: int, people: int,
		all_units: int) -> Output:
	var chief := ManorEconomy.focus_units(repo, state, cell, people, state.tick)
	if not repo.goods.has(String(chief["good"])):
		return Output.new(__label(repo, "output"), all_units)
	return Output.new(Msg.make("letter.label.good_a_month", {"good": String(chief["good"])}), int(chief["units"]), String(chief["good"]))


## The report a spy at `at` files for quality q and bias (per mille). Pure. What the whole country knows
## of a place (its holder, the stance, its wealth in a word: Intel.fact, and the works round its town)
## is told whatever his quality; only the figures are his estimate.
static func _report(repo: DataRepository, state: GameState, at: Vector2, q: int, bias: int) -> Missive:
	var credible := q >= int(repo.bal("spy_credible_threshold"))
	var facts: Array[Missive.Fact] = []
	var cell := MapEconomy.cell_at(repo, at)
	var about := MapTarget.point(at)
	var seat := _town_at(repo, cell) if cell >= 0 else ""
	if seat != "":   # first: a siege is planned on it
		facts.append(Missive.Said.new("works", __label(repo, "works"), TownWalls.word(TownWalls.works_of(repo, state, seat))))
	if cell >= 0 and MapManors.is_manor(repo, cell):
		about = MapTarget.manor(cell, MapManors.code_of(repo, cell)).placed(at)
		var line := RealmEconomy.line_of(repo, state, cell)
		for key in ["people", "tax"]:
			var lh := _estimate(repo, int(line[key]), q, bias, __round_to(repo, key))
			facts.append(Missive.Span.new(key, __label(repo, key), int(lh[0]), int(lh[1])))
			# A town in the cell: its own people too, under their own key
			# — the town card reads this, never the manor's.
			var town := seat if key == "people" else ""
			if town != "":
				var tp := _estimate(repo, repo.burgs[town].population,
					q, bias, __round_to(repo, "town_people"))
				facts.append(Missive.Span.new("town_people", __label(repo, "town_people"), int(tp[0]), int(tp[1])))
		# Its worth a month, tax and goods in gold — the MANORS bars read it
		# for land the crown does not hold.
		var wl := _estimate(repo, ManorBars._worth_of(line), q, bias, __round_to(repo, "worth"))
		facts.append(Missive.Span.new("worth", __label(repo, "worth"), int(wl[0]), int(wl[1])))
		# The chief good by name and ITS units a month.
		var made := chief_output(repo, state, cell, int(line["people"]), int(line.get("units", 0)))
		var units := _estimate(repo, made.units, q, bias, __round_to(repo, "output"))
		var output := Missive.Span.new("output", made.label, int(units[0]), int(units[1]))
		if made.good != "":
			var ge := repo.goods_economy_of(made.good)
			output.of_good(ge.pool, ge.price_gold)
		facts.append(output)
		var prov := state.land.province_of(cell)
		var holder := MapManors.owner_of(repo, state, cell)
		# The purse of the house of the realm whose manor it is, an estimate.
		if holder in HouseContract.houses(repo, state):
			var pl := _estimate(repo, HouseContract.purse_of(state, holder), q, bias, __round_to(repo, "purse"))
			facts.append(Missive.Span.new("purse@" + holder, Msg.make("letter.label.house_purse", {"house": holder}), int(pl[0]), int(pl[1])))
		facts.append(Missive.Said.new("holder", __label(repo, "holder"),
			Msg.make("letter.house", {"house": holder}) if holder != "" else Intel._unclear()))
		facts.append(Missive.Said.new("stance", __label(repo, "stance"),
			Intel.stance_word(ForeignCourts.stance_of(repo, state, state.land.realm_of(prov)))))
		facts.append(Missive.Said.new("wealth", __label(repo, "wealth"),
			Intel.wealth_word(repo, Intel.wealth_tier(repo, state, prov))))
	var troops := _troops_near(repo, state, at)
	for key in troops:
		var tl := _estimate(repo, troops[key], q, bias, __round_to(repo, key))
		facts.append(Missive.Span.new(key, __label(repo, key), int(tl[0]), int(tl[1])))
	# The enemy hosts' columns he can count ("how many, about how many men"),
	# only when there is one in reach.
	var foes := _foes_near(repo, state, at)
	if foes[_COLUMNS] > 0:
		for key in foes:
			var fl := _estimate(repo, foes[key], q, bias, __round_to(repo, key))
			facts.append(Missive.Span.new(key, __label(repo, key), int(fl[0]), int(fl[1])))
	facts.append_array(EnemyFood._depot_facts(repo, state, at, q, bias))
	return Missive.new("spy", "credible" if credible else "rumour", state.absolute_day(), about,
		Msg.make("letter.title.spy", {"place": MapManors.place_label(repo, state, at)}), facts)


## Men under arms within spy_radius_km of a point (PACK px), each regiment at
## its live place (Units.position_of: a foe where its host has marched
## it): ours and foreign — ArmySystem.living_count, the fit and the wounded,
## so beside an enemy host troops_foreign and foe_troops count the same men.
static func _troops_near(repo: DataRepository, state: GameState, at: Vector2) -> Dictionary[String, int]:
	var reach := repo.bal("spy_radius_km") * 1000.0 / float(MapCoords.metres_per_pack_px(repo))
	var realm := repo.resolve_realm("player_realm")
	var out: Dictionary[String, int] = {_OWN: 0, _FOREIGN: 0}
	var all := ArmySystem.roster(repo, state)
	var codes := all.keys()
	codes.sort()
	for code: String in codes:
		var reg: Unit = all[code]
		if Units.position_of(repo, state, reg).distance_to(at) > reach:
			continue
		out[_OWN if reg.kingdom_code == realm else _FOREIGN] += ArmySystem.living_count(repo, state, code)
	return out


## The enemy hosts' columns (ForceData.foes) within spy_radius_km of a point
## (PACK px), by their live place in whole metres: how many, and their men
## under arms (ArmySystem.living_count).
static func _foes_near(repo: DataRepository, state: GameState, at: Vector2) -> Dictionary[String, int]:
	var out: Dictionary[String, int] = {_COLUMNS: 0, _FOE_TROOPS: 0}
	for c: String in _foe_codes_near(repo, state, at):
		out[_COLUMNS] += 1
		out[_FOE_TROOPS] += ArmySystem.living_count(repo, state, c)
	return out


## The foe columns foes_near counts — within spy_radius_km of a point (PACK
## px) by their live place in whole metres, with men under arms — in code
## order. A spy's ghosts are these (Sight._on_spy).
static func _foe_codes_near(repo: DataRepository, state: GameState, at: Vector2) -> Array:
	var here := MapCoords.pack_to_metres(repo, at)
	var reach := int(round(repo.bal("spy_radius_km") * 1000.0))
	var out: Array = []
	var codes: Array = state.force.foes.keys()
	codes.sort()
	for c: Variant in codes:
		var e: Regiment = state.force.foes[c]
		var dx := e.x_m - here.x
		var dy := e.y_m - here.y
		if dx * dx + dy * dy > reach * reach:
			continue
		if ArmySystem.living_count(repo, state, String(c)) <= 0:
			continue
		out.append(String(c))
	return out


## Whether a spy of the crown has written, no longer ago than the crown keeps an enemy's last known
## place, of ground from which he would have counted the columns at `at`, in whole metres.
static func reported_near(repo: DataRepository, state: GameState, at: Vector2i) -> bool:
	var reach := int(round(repo.bal("spy_radius_km") * 1000.0))
	return MissiveLog.letters(state).any(func(letter: Missive) -> bool:
		return letter.kind == "spy" and state.absolute_day() - letter.day <= int(repo.bal("ghost_keep_days")) \
			and MapCoords.within_m(at, MapCoords.pack_to_metres(repo, Vector2(letter.subject.at)), reach))


## A spy has arrived: draw his rolls (quality, then — for a rumour — the
## bias), file the report, and say so for the news bar and GameRoot.
static func observe(repo: DataRepository, state: GameState, c: Courier) -> CourierRide:
	var at := MapCoords.metres_to_pack(repo, c.at())
	var q := _quality(repo, state, at, state.rng.randi_range(0, 999))
	var bias := 0
	if q < int(repo.bal("spy_credible_threshold")):
		var most := int(repo.bal("spy_bias_max"))
		bias = state.rng.randi_range(-most, most)
	var id := MissiveLog.add(repo, state, _report(repo, state, at, q, bias))
	# what he saw of the enemy's columns stays on the map as their ghosts
	# His own estimate, no new roll
	Sight._on_spy(repo, state, at, q, bias)
	var ride: CourierRide.Spy = CourierSystem.event_of(CourierRide.SPY_REPORT, c)
	ride.place = MapManors.place_label(repo, state, at)
	ride.missive = id
	EnemyFood._on_spy(repo, state, at)
	return ride
