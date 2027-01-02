class_name ArmyConduct
extends RefCounted
## How the crown's columns conduct themselves on the land: when a unit starts
## and stops living off it, the unlawful start's incident (once a unit a
## month; the crown's name pays once a month, for the men it commands), the
## grey land's hazard and grievance, and Havoc. Integers only, no RNG, code
## order; every number a balance key, every legitimacy move carries a reason.

const __LAW := "law"
const __DESPERATE := "desperate"
const __HAZARD_KIND := "Raided"
const _HAZARD_PREFIX := "forage_"


## The grievance points that the crown's foraging has stored in `kingdom`.
static func grievance_of(state: GameState, kingdom: String) -> int:
	return state.army.grievance.get(kingdom, 0)


## Below either of these a regiment forages: days of food in hand, morale.
class __Lines:
	extends RefCounted
	var days := 0
	var morale := 0


## The lines `code` is held to: the `_obey` set under obey_command.
static func _lines(repo: DataRepository, state: GameState, code: String) -> __Lines:
	var sfx := "_obey" if CampLaws.value(repo, state, "obey_command", code) == "on" else ""
	var out := __Lines.new()
	out.days = int(repo.bal("forage_start_days" + sfx))
	out.morale = int(repo.bal("forage_start_morale" + sfx))
	return out


static func _days_of(repo: DataRepository, state: GameState, code: String) -> int:
	var reg := Units.row(repo, code, state)
	var entry: Regiment = state.force.regiments.get(code)
	return ArmyStores.days_in_hand(entry.supplies if entry != null else 0, ArmyStores.supply_use(repo, reg, state))


## The unit's new `forage` value from its current one on land of `kind`.
static func _wants(repo: DataRepository, state: GameState, code: String, kind: String) -> String:
	if kind != Forage.ENEMY and kind != Forage.GREY:
		return ""
	var entry: Regiment = state.force.regiments.get(code)
	if entry == null:
		entry = Regiment.new()
	var cur := entry.provisions.forage
	var plunder := CampLaws.value(repo, state, "plunder", code)
	if kind == Forage.ENEMY and plunder == "allow":
		return __LAW
	if cur == __LAW:
		cur = ""   # the licence is gone (or the land is not an enemy's): judged as off
	var days := _days_of(repo, state, code)
	var morale := entry.morale
	if cur == __DESPERATE:
		if days >= int(repo.bal("forage_stop_days")) and morale >= int(repo.bal("forage_stop_morale")):
			return ""
		return __DESPERATE
	if kind == Forage.GREY:
		return __DESPERATE if days <= 0 else ""
	var l := _lines(repo, state, code)
	if days < l.days or morale < l.morale:
		return __DESPERATE
	return ""


## True the first time `key` is seen this month, false after.
static func _mark_once(_repo: DataRepository, state: GameState, key: String) -> bool:
	if state.army.is_marked(key, state.tick):
		return false
	state.army.mark(key, state.tick)
	return true


## The "Raided" hazard on a province's manors, once while it stands; an ended
## record (Hazards keeps them) is laid anew.
static func lay_hazard(repo: DataRepository, state: GameState, province: String) -> void:
	var id := _HAZARD_PREFIX + province
	if Hazards.is_active(state, id):
		return
	# a kernel-made hazard's label is a message (hazard.label.*); a map pack's is data
	Hazards.add(state, id, __HAZARD_KIND, Msg.make("hazard.label.foraging", {"province": province}),
		state.land.manors_of(province), state.tick,
		HazardKind.find(repo, __HAZARD_KIND).end_from(state.tick), "forage")


static func _label(repo: DataRepository, state: GameState, code: String) -> String:
	return Units.label_of(repo, code, state, code)


## Apply `wants` to a unit on land of `kind` in `province`. Returns the news
## of it: RegimentNews.Plunder, and HAVOC.
## `converted`, when given, collects the codes Havoc turned desperate.
static func _switch(repo: DataRepository, state: GameState, code: String, province: String,
		kind: String, converted: Array = []) -> Array[RegimentNews]:
	var out: Array[RegimentNews] = []
	var entry: Regiment = state.force.regiments.get(code)
	if entry == null:
		return out
	var before := entry.provisions.forage
	var after := _wants(repo, state, code, kind)
	Regiment.edit_of(state, code).provisions.forage = after
	if after != __DESPERATE or before == __DESPERATE:
		return out
	var kingdom := state.land.realm_of(province)
	if _mark_once(repo, state, "incident:" + code):
		var plain := repo.province_label(province)
		# the crown answers for the men it commands, once a month however many plunder
		var fell := 0
		if HouseMen.is_kings(repo, state, code) and _mark_once(repo, state, "crown_answers"):
			var paid := WorldLedger.apply(repo, state, "metrics.legitimacy", -float(repo.bal("forage_incident_legitimacy")),
				Msg.make("world.reason.plundered_unlawfully", {"regiment": code, "province": province}), "conduct")
			fell = -roundi(paid.delta)
		var news: RegimentNews.Plunder = RegimentNews._of_conduct(
			RegimentNews.UNLAWFUL if kind == Forage.ENEMY else RegimentNews.INCIDENT, code, province)
		news.kingdom = kingdom
		news.legitimacy = fell
		out.append(news)
	if kind == Forage.GREY:
		lay_hazard(repo, state, province)
		if _mark_once(repo, state, "grievance:" + kingdom):
			var key := "forage_grievance_month_protected" \
				if CampLaws.value(repo, state, "protect_women", code) == "on" else "forage_grievance_month"
			state.army.add_grievance(kingdom, int(repo.bal(key)))
	if CampLaws.value(repo, state, "no_havoc", code) != "on":
		var spread := _havoc(repo, state, code, province, converted)
		if spread > 0 and _mark_once(repo, state, "havoc:%s:%d" % [province, state.day]):
			out.append(RegimentNews._of_conduct(RegimentNews.HAVOC, code, province))
	return out


## Every other crown land unit in `province` that is off goes desperate; returns how many.
static func _havoc(repo: DataRepository, state: GameState, starter: String, province: String,
		converted: Array = []) -> int:
	var codes: Array = state.force.regiments.keys()
	codes.sort()
	var n := 0
	for c: String in codes:
		if c == starter or state.force.foes.has(c):
			continue
		if state.force.regiments[c].provisions.forage != "":
			continue
		var reg := Units.row(repo, c, state)
		if reg.is_naval:
			continue
		if ArmyTerrain.province_of(repo, state, reg) != province:
			continue
		Regiment.edit_of(state, c).provisions.forage = __DESPERATE
		converted.append(c)
		n += 1
	return n


## One day's foraging in `province` by `codes` (the units living off it today):
## the day's shares go into their supplies (never past what they may hold), the
## land is stripped by what was taken, and a crossing is acted on. Returns the
## news of it: BARE, of the last taker in code order, when the stripping passes
## forage_bare_permille. Standing at or past forage_hazard_strip_permille (the _protected
## line when any taker keeps protect_church) lays (once) the "Raided" hazard.
static func _take_day(repo: DataRepository, state: GameState, province: String, codes: Array) -> Array[RegimentNews]:
	var out: Array[RegimentNews] = []
	if codes.is_empty():
		return out
	var sorted: Array = codes.duplicate()
	sorted.sort()
	var before := Forage.stripped(state, province)
	var shares := Forage.shares(repo, state, province, sorted, state.day)
	var protected := false
	for c: String in sorted:
		if not state.force.regiments.has(c):
			continue
		var reg := Units.row(repo, c, state)
		var cap := ArmyStores.max_units(repo, ArmyStores.supply_use(repo, reg, state))
		var entry := Regiment.edit_of(state, c)
		var got := maxi(0, mini(int(shares.get(c, 0)), cap - entry.supplies))
		ArmyStores.add_supplies(entry, got)
		if got > 0:   # a day that took nothing is no day of foraging
			entry.provisions.forage_days += 1
		Forage.strip(repo, state, province, got)   # per taker, floored each
		if CampLaws.value(repo, state, "protect_church", c) == "on":
			protected = true
	var after := Forage.stripped(state, province)
	var line := int(repo.bal("forage_hazard_strip_permille_protected" if protected else "forage_hazard_strip_permille"))
	if after >= line:
		lay_hazard(repo, state, province)
	var bare := int(repo.bal("forage_bare_permille"))
	if before < bare and bare <= after:
		out.append(RegimentNews._of_conduct(RegimentNews.BARE, sorted.back(), province))
	return out


## The month's end for the columns that lived off the land, once a month in
## TickEngine.advance right AFTER ArmySystem.settle_month (the morale drift
## and the wound recovery come first, so they do not undo it): morale up,
## training down (never below forage_training_floor) and the wounded by the
## days they foraged (d/30 of the month's figure, whole), whether or not
## they are still on that land; forage_days reset.
@warning_ignore("integer_division")
static func settle_units(repo: DataRepository, state: GameState) -> void:
	var codes: Array = state.force.regiments.keys()
	codes.sort()
	for c: String in codes:
		var marker := "forage_month:" + c
		if not state.force.military_rosters.has(c) or state.army.is_marked(marker, state.tick):
			continue
		var d := state.force.regiments[c].provisions.forage_days
		var fit := ArmySystem.fit_count(repo, state, c)
		@warning_ignore("integer_division")  # whole people; transfer preserves source cohorts
		var hurt := mini(fit, fit * int(repo.bal("forage_harass_permille")) * d / (Calendar.DAYS_PER_TICK * 1000))
		if hurt > 0:
			var result := MilitaryRoster.transfer_units(repo, state, "forage:%d:%s" % [state.tick, c],
				[MenMove.OfUnit.new(c, "fit", "wounded", hurt)], Msg.make("army.personnel.forage_harassment", {"regiment": c}))
			if not result.is_ok():
				continue
		state.army.mark(marker, state.tick)
		if d <= 0:
			continue
		@warning_ignore("integer_division")
		var entry := Regiment.edit_of(state, c)
		ArmyStores.move_morale(entry, int(repo.bal("forage_morale_month")) * d / Calendar.DAYS_PER_TICK)
		var training := entry.training
		# A unit already below the training floor keeps its existing training.
		@warning_ignore("integer_division")
		entry.training = maxi(training - int(repo.bal("forage_training_month")) * d / Calendar.DAYS_PER_TICK,
			mini(training, int(repo.bal("forage_training_floor"))))
		entry.provisions.forage_days = 0


## The month's last day (day 30, in day_step): the stripped lands recover and
## the old month's once-marks go.
static func _settle_provinces(repo: DataRepository, state: GameState) -> void:
	if state.day != Calendar.DAYS_PER_TICK:
		return
	for province in state.land.stripped_provinces():
		state.land.strip_to(province, maxi(Forage.stripped(state, province) - int(repo.bal("forage_recover_permille")), 0))
	state.army.forget_marks(state.tick)
	ArmySystem.forget_marks(state)


## One day of the crown's columns on the land: pass 1 per land unit in code
## order (home land: stop living off it and desert; other land: switch), pass
## 2 the day's take per province (provinces and codes sorted), pass 3 the
## provinces' month (day 30 only; the units' month is settle_units, from
## TickEngine.advance). Fleets, foes and units that eat nothing are skipped.
## Returns the events in the order made; mutates nothing but `state`. `today` says who was fed.
static func day_step(repo: DataRepository, state: GameState, today := SupplyToday.new()) -> Array[RegimentNews]:
	var out: Array[RegimentNews] = []
	var codes: Array = state.force.regiments.keys()
	codes.sort()
	var places: Dictionary = {}   # code -> province, for the units on land that is not home
	var converted: Array = []     # the codes Havoc turned desperate today: they keep it today
	for c: String in codes:
		if state.force.foes.has(c):
			continue
		var reg := Units.row(repo, c, state)
		if reg == null or reg.is_naval:
			continue
		if ArmySystem.fit_count(repo, state, c) <= 0:
			continue
		var province := ArmyTerrain.province_of(repo, state, reg)
		var kind := Forage.land_kind(repo, state, province)
		if kind == Forage.HOME:
			Regiment.edit_of(state, c).provisions.forage = ""
			var lost := Desertion.daily_loss(repo, state, c, today.brought_ration(state, c), ArmyStores.use_today(repo, state, reg, today))
			if lost > 0 and _mark_once(repo, state, "desert_news:" + c):
				var news: RegimentNews.Deserted = RegimentNews._of(RegimentNews.DESERTING, c)
				news.lost = lost
				out.append(news)
			if lost > 0:
				var total := Desertion.total(state, c)
				var line := int(repo.bal("desert_news_cumulative_permille")) * ArmySystem.personnel_capacity(repo, reg)
				if (total - lost) * 1000 <= line and line < total * 1000:
					out.append(RegimentNews._of(RegimentNews.DESERTING_BIG, c))
			continue
		places[c] = province
		if c in converted:
			continue
		out.append_array(_switch(repo, state, c, province, kind, converted))
	var foragers: Dictionary = {}   # province -> [codes]
	for c: String in codes:
		if places.has(c) and state.force.regiments[c].provisions.forage != "":
			var p := String(places[c])
			if not foragers.has(p):
				foragers[p] = []
			(foragers[p] as Array).append(c)
	var provs: Array = foragers.keys()
	provs.sort()
	for p: String in provs:
		out.append_array(_take_day(repo, state, p, foragers[p]))
	_settle_provinces(repo, state)
	today.men_moved()   # those who deserted
	MarshalNews.tell(repo, state, out)
	return out
