class_name ForeignCourts
extends RefCounted
## Each foreign realm's standing toward the crown (docs/design/ECONOMY_SYSTEM.md
## §7): how it moves, what gifts and tribute do to it, and what a realm does by it.
## RealmData.realms holds a ForeignRealm for each kingdom but the player's.

## The own realm's stance code (no diplomacy row names it).
const OUR_REALM := "ours"


## Seeds each foreign kingdom of the pack that has no record: a pack stance
## that is a band seeds that band's `seed`; any other (a treaty) keeps the
## stance as its band, at standing 0. The rebels are no foreign court, whatever land they hold:
## they have no record, so nothing that asks for one (a gift, a tribute, a loan, the realm's page)
## is open to them.
static func ensure(repo: DataRepository, state: GameState) -> void:
	var realm := repo.resolve_realm("player_realm")
	var rebels := repo.resolve_realm("rebel_realm")
	for kingdom: String in repo.kingdoms:
		if kingdom == realm or kingdom == rebels or state.realm.realms.has(kingdom):
			continue
		var stance := stance_of(repo, null, kingdom)
		var row := __band_row(repo, stance)
		var record := ForeignRealm.new()
		record.standing = row.opening_standing if row != null else 0
		record.band = stance
		state.realm.keep_realm(kingdom, record)

## The realm's standing, -100..100; 0 for a kingdom without a record.
static func standing(state: GameState, kingdom: String) -> int:
	return ForeignRealm.of(state, kingdom).standing

## The band the realm shows, as stored; "" for a kingdom without a record.
static func band(state: GameState, kingdom: String) -> String:
	return ForeignRealm.of(state, kingdom).band

## Moves the realm's standing by delta, within ±100, and logs it with its
## reason; while the realm is locked a rise applies nothing, and a move that
## applies nothing logs nothing. Then the band follows (__reband). Returns the
## delta that applied: 0 for a kingdom without a record.
static func move(repo: DataRepository, state: GameState, kingdom: String, delta: int,
		reason: Dictionary) -> int:
	if not state.realm.realms.has(kingdom):
		return 0
	if delta > 0 and locked(repo, state, kingdom):
		return 0
	var was := standing(state, kingdom)
	var applied := clampi(was + delta, -100, 100) - was
	if applied == 0:
		return 0
	var r := ForeignRealm.edit_of(state, kingdom)
	r.standing += applied
	ChangeLog.add(r.log, Change.Entry.new(state.tick, applied, reason, true), maxi(int(repo.bal("house_log_keep")), 1))
	__reband(repo, r)
	return applied

## Whether nothing raises the realm's standing: standing_lock_days have not passed since a day it was at arms with
## the crown (step_day), or its host stands in the realm.
static func locked(repo: DataRepository, state: GameState, kingdom: String) -> bool:
	var host_day := ForeignRealm.of(state, kingdom).host_day
	if host_day < 0:
		return false
	return state.absolute_day() < host_day + int(repo.bal("standing_lock_days")) \
		or __host_in_realm(repo, state, kingdom)

## The day's war (§7): a foreign realm at arms with the crown (its host stands in the player's realm, or the crown
## lies before a town it defends: `besieged`, realm -> town) falls to
## standing_host_cross on the first such day (no lock running),
## and every such day restarts its lock: host_day is today.
static func step_day(repo: DataRepository, state: GameState, besieged: Dictionary[String, String]) -> void:
	var today := state.absolute_day()
	var kingdoms: Array = state.realm.realms.keys()
	kingdoms.sort()
	for kingdom: String in kingdoms:
		var why := __at_arms(repo, state, kingdom, besieged.get(kingdom, ""))
		if why.is_empty():
			continue
		var host_day := ForeignRealm.of(state, kingdom).host_day
		if host_day < 0 or today >= host_day + int(repo.bal("standing_lock_days")):
			move(repo, state, kingdom, int(repo.bal("standing_host_cross")) - standing(state, kingdom), why)
		ForeignRealm.edit_of(state, kingdom).host_day = today

## A foreign realm's month of crown income, whole gold: its people (urban and
## rural, but for those on land another realm has taken: HeldLand) × its poll tax ×
## foreign_income_per_head_milli / 1000, floored once.
static func month_income(repo: DataRepository, state: GameState, kingdom: String) -> int:
	var base := "economy.kingdoms.%s." % kingdom
	var people := int(WorldFigures.value_of(repo, state, base + "urban_population")) \
		+ int(WorldFigures.value_of(repo, state, base + "rural_population")) - HeldLand.people_lost(repo, state, kingdom)
	var poll := float(WorldFigures.value_of(repo, state, base + "poll_tax"))
	return int(floorf(float(people) * poll * repo.bal("foreign_income_per_head_milli") / 1000.0))

## The month abroad: what the land foes hold gives their realms (HeldLand.pay_foes); then, per kingdom in code order, an open trade route raises the
## standing by standing_trade_open up to standing_trade_cap; then the tribute
## is paid (__pay_tribute); then a hostile realm with money to spare plots
## (__plot); then the treasury moves foreign_treasury_refill_permille of the
## way toward foreign_treasury_months of its month_income, the step cut to
## whole gold toward zero. Returns the crown treasury's lines (the tribute),
## for the month's report.
static func settle_month(repo: DataRepository, state: GameState) -> Array[Change.OfMetric]:
	var lines: Array[Change.OfMetric] = []
	HeldLand.pay_foes(repo, state)
	var open: Dictionary = {}
	for route: Dictionary in MarketSystem.routes(repo, state):
		if bool(route["open"]):
			open[String(route["kingdom"])] = true
	var cap := int(repo.bal("standing_trade_cap"))
	var kingdoms: Array = state.realm.realms.keys()
	kingdoms.sort()
	for kingdom: String in kingdoms:
		var standing_now := standing(state, kingdom)
		if open.has(kingdom) and standing_now < cap:
			move(repo, state, kingdom, mini(int(repo.bal("standing_trade_open")), cap - standing_now),
				Msg.make("realm.reason.trade_open", {"kingdom": kingdom}))
		__pay_tribute(repo, state, kingdom, lines)
		__plot(repo, state, kingdom)
		__refill(repo, state, kingdom)
	return lines

## The kingdom's toll on the crown's trade, per mille of the full toll: its
## band's toll_permille; a treaty, or a kingdom without a record, reads Neutral.
static func toll_permille(repo: DataRepository, state: GameState, kingdom: String) -> int:
	var row := __band_row(repo, band(state, kingdom))
	if row == null:
		row = __band_row(repo, "Neutral")
	return row.toll_permille

## Sets the realm's tribute: gold a month for months; gold 0 ends it. The
## tribute_row is left as it is: the next settled month decides it.
static func set_tribute(_repo: DataRepository, state: GameState, kingdom: String, gold: int, months: int) -> void:
	var tribute: ForeignRealm.Tribute = null
	if gold > 0:
		tribute = ForeignRealm.Tribute.new()
		tribute.gold = gold
		tribute.months_left = months
	ForeignRealm.edit_of(state, kingdom).tribute = tribute

## The month's tribute (§8: the last payment of the month, after the men's
## pay): the treasury pays what it holds of it, never below zero, into the
## realm's treasury. Paid in full, the tribute_row grows and keeps the tick,
## the standing rises by tribute_standing and legitimacy moves by
## tribute_legitimacy; short, or with no tribute set, the row breaks, and a
## shortfall is not owed. At the end of its months the tribute ends; the row
## stays. The treasury's line is kept in `lines`, for the month's report.
static func __pay_tribute(repo: DataRepository, state: GameState, kingdom: String, lines: Array[Change.OfMetric]) -> void:
	var owed := ForeignRealm.of(state, kingdom).tribute
	if owed == null:
		ForeignRealm.edit_of(state, kingdom).tribute_row.paid = 0
		return
	var gold := owed.gold
	var paid := mini(gold, maxi(int(state.metrics.get("treasury", 0.0)), 0))
	var why := Msg.make("realm.reason.tribute", {"kingdom": kingdom})
	if paid > 0:
		var line := WorldLedger.apply(repo, state, "metrics.treasury", -float(paid), why, "realm:" + kingdom)
		lines.append(Change.OfMetric.new("treasury", line.delta, why))
		WorldLedger.apply(repo, state, "economy.kingdoms.%s.treasury" % kingdom, float(paid), why, "realm:" + kingdom)
	if paid == gold:
		var row := ForeignRealm.edit_of(state, kingdom).tribute_row
		row.paid += 1
		row.last_tick = state.tick
		move(repo, state, kingdom, int(repo.bal("tribute_standing")), why)
		WorldLedger.apply(repo, state, "metrics.legitimacy", repo.bal("tribute_legitimacy"), why, "realm:" + kingdom)
	else:
		ForeignRealm.edit_of(state, kingdom).tribute_row.paid = 0
	var r := ForeignRealm.edit_of(state, kingdom)
	r.tribute.months_left -= 1
	if r.tribute.months_left <= 0:
		r.tribute = null

## Why the host stays home on its appear_day, "" when it comes:
## "road_closed" when the story keeps it there (StoryHold.kept_home);
## "tribute" when it is a reserve and its realm's tribute_row reaches
## tribute_keeps_reserve_months with its last full payment in the month
## settled last before the host's appear_day (no month boundary between
## them). The main host and the foray always come.
static func keeps_home(repo: DataRepository, state: GameState, host_code: String) -> String:
	var row := EnemyHost.row_of(repo, state, host_code)
	if row == null:
		return ""
	if row.host_code in state.story_hold.kept_home:
		return "road_closed"
	if row.role != RaidHost.ROLE_RESERVE:
		return ""
	var row_now := ForeignRealm.of(state, __realm_of_host(repo, state, host_code)).tribute_row
	@warning_ignore("integer_division")
	var settled_before := (maxi(row.appear_day, 1) - 1) / Calendar.DAYS_PER_TICK
	if row_now.paid >= int(repo.bal("tribute_keeps_reserve_months")) and row_now.last_tick == settled_before:
		return "tribute"
	return ""

## What a tribute to the kingdom buys against its hosts, said before the king
## pays: for a realm with a reserve host not yet come to its camp, or still
## assembled there, not yet kept home and before its appear_day, the first such
## host (by appear_day, then code)
## whose closed road does not already keep it home gives
## realm.tribute.keeps_reserve (its crossing date and the months it takes), or
## realm.tribute.too_late when fewer months settle before that day than the
## tribute_row still needs; when the road keeps every one home,
## realm.tribute.road_already_closed. Msg.ok() for a realm with no such host.
static func tribute_buys(repo: DataRepository, state: GameState, kingdom: String) -> Dictionary:
	var first: RaidHost = null
	var any := false
	var today := state.absolute_day()
	var rows: Array[RaidHost] = repo.raid_hosts.duplicate()
	rows.sort_custom(func(a: RaidHost, b: RaidHost) -> bool: return a.host_code < b.host_code)
	for row in rows:
		var code := row.host_code
		if row.role != RaidHost.ROLE_RESERVE or today >= row.appear_day:
			continue
		if state.force.hosts.has(code):
			var record := EnemyHost.of(state, code)
			if record.mode != EnemyHost.MODE_ASSEMBLE or record.kept_home != "":
				continue
		elif today >= row.camp_day:
			continue
		var units := ArmySystem.host_units(repo, state, row)
		if units.is_empty() or ArmySystem.realm_of(repo, String(units[0]), state) != kingdom:
			continue
		any = true
		if keeps_home(repo, state, code) == "road_closed":
			continue
		if first == null or row.appear_day < first.appear_day:
			first = row
	if not any:
		return Msg.ok()
	if first == null:
		return Msg.make("realm.tribute.road_already_closed", {"kingdom": kingdom})
	var date := Calendar.date_of_day(first.appear_day)
	if __months_left(state, first.appear_day) < __months_needed(repo, state, kingdom):
		return Msg.make("realm.tribute.too_late", {"kingdom": kingdom, "date": date})
	return Msg.make("realm.tribute.keeps_reserve", {"kingdom": kingdom,
		"date": date, "n": int(repo.bal("tribute_keeps_reserve_months"))})

## The months still to settle before `appear_day`, this month's included.
static func __months_left(state: GameState, appear_day: int) -> int:
	@warning_ignore("integer_division")
	var settled_before := (maxi(appear_day, 1) - 1) / Calendar.DAYS_PER_TICK
	return settled_before - state.tick + 1

## The months of tribute in full the realm's row still needs to keep a reserve
## home: tribute_keeps_reserve_months less a row that runs to last month.
static func __months_needed(repo: DataRepository, state: GameState, kingdom: String) -> int:
	var row := ForeignRealm.of(state, kingdom).tribute_row
	var running := row.paid if row.last_tick == state.tick - 1 else 0
	return int(repo.bal("tribute_keeps_reserve_months")) - running

## The kingdom a host's columns serve, "" for a host with none.
static func __realm_of_host(repo: DataRepository, state: GameState, host_code: String) -> String:
	var codes := EnemyHost.regiments_of(state, host_code)
	return "" if codes.is_empty() else ArmySystem.realm_of(repo, String(codes[0]), state)

## A plot (§7): a Rival or Enemy realm whose treasury holds more than
## plot_spare_months of its month_income pays plot_permille of the excess,
## floored, to the house of the realm with the lowest regard (ties to the lower
## family name), its memory moved by plot_memory (HouseContract.paid_by_plot).
## `found` says whether the spymaster (plot_find_skill of intrigue) learns it,
## in which case a letter names payer and paid.
static func __plot(repo: DataRepository, state: GameState, kingdom: String) -> void:
	if not band(state, kingdom) in ["Rival", "Enemy"]:
		return
	var path := "economy.kingdoms.%s.treasury" % kingdom
	var line := int(repo.bal("plot_spare_months")) * month_income(repo, state, kingdom)
	@warning_ignore("integer_division")
	var gold := (int(WorldFigures.value_of(repo, state, path)) - line) * int(repo.bal("plot_permille")) / 1000
	var families := HouseContract.houses(repo, state)
	if gold <= 0 or families.is_empty():
		return
	var regards := HouseContract.regards(repo, state, families)
	var family: String = families[0]
	for f: String in families:
		if int(regards[f]) < int(regards[family]):
			family = f
	var why := Msg.make("house.reason.plot", {"kingdom": kingdom, "gold": gold})
	WorldLedger.apply(repo, state, path, -float(gold), why, "realm:" + kingdom)
	var spy: String = String(state.people.council.get("spymaster", ""))
	var found: bool = state.people.characters.has(spy) \
		and int(state.people.characters[spy].skills.get("sk_intrigue", 0)) >= int(repo.bal("plot_find_skill"))
	HouseContract.paid_by_plot(repo, state, family, gold, int(repo.bal("plot_memory")), why, found)
	if found:
		NewsBus.post(repo, state, PlotFound.of(kingdom, family, gold))

static func __refill(repo: DataRepository, state: GameState, kingdom: String) -> void:
	var path := "economy.kingdoms.%s.treasury" % kingdom
	var target := int(repo.bal("foreign_treasury_months")) * month_income(repo, state, kingdom)
	var gap := float(target) - float(WorldFigures.value_of(repo, state, path))
	var step := int(gap * repo.bal("foreign_treasury_refill_permille") / 1000.0)
	if step != 0:
		WorldLedger.apply(repo, state, path, float(step),
			Msg.make("realm.reason.treasury_refill", {"kingdom": kingdom}), "realm:" + kingdom)

## The band moves only past an edge by standing_band_margin: down, when the
## standing is below the current band's min_standing less the margin, into the
## band the standing lies in; up, into the highest band whose min_standing
## plus the margin it reaches. A treaty never moves.
static func __reband(repo: DataRepository, r: ForeignRealm) -> void:
	var now := __band_row(repo, r.band)
	if now == null:
		return
	var margin := int(repo.bal("standing_band_margin"))
	if r.standing < now.min_standing - margin:
		for row: StandingBand in repo.standing_bands:
			if r.standing >= row.min_standing:
				r.band = row.band
				return
		r.band = repo.standing_bands.back().band
		return
	for row: StandingBand in repo.standing_bands:
		if row.min_standing <= now.min_standing:
			return
		if r.standing >= row.min_standing + margin:
			r.band = row.band
			return

## The row of repo.standing_bands for a band, null for a treaty.
static func __band_row(repo: DataRepository, band_code: String) -> StandingBand:
	for row: StandingBand in repo.standing_bands:
		if row.band == band_code:
			return row
	return null

## Why the kingdom is at arms with the crown today, a message: its host stands in the player's
## realm, or the crown besieges its `town`; {} when neither is so.
static func __at_arms(repo: DataRepository, state: GameState, kingdom: String, town: String) -> Dictionary:
	if __host_in_realm(repo, state, kingdom):
		return Msg.make("realm.reason.host_crossed", {"kingdom": kingdom})
	return Msg.make("realm.reason.town_besieged", {"town": town}) if town != "" else {}


## Whether a foe column of the kingdom with men under arms stands in a province
## of the player's realm.
static func __host_in_realm(repo: DataRepository, state: GameState, kingdom: String) -> bool:
	for code: String in state.foes:
		if ArmySystem.realm_of(repo, code, state) != kingdom or ArmySystem.living_count(repo, state, code) <= 0:
			continue
		var province := Units.province_of_code(repo, state, code)
		if province != "" and MapOwnership.province_is_players(repo, state, province):
			return true
	return false


## A kingdom's diplomatic stance toward the crown, as a code: OUR_REALM; with
## a state that keeps the kingdom's record, the band of its standing
## (band); else the pack's diplomacy row's `stance`, or
## "Unknown". Its words are Intel.stance_word's.
static func stance_of(repo: DataRepository, state: GameState, kingdom: String) -> String:
	var realm := repo.resolve_realm("player_realm")
	if kingdom == realm:
		return OUR_REALM
	if state != null and state.realm.realms.has(kingdom):
		return band(state, kingdom)
	return repo.pack_stances.get("%s>%s" % [realm, kingdom], "Unknown")
