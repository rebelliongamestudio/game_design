class_name SiegeSystem
extends RefCounted
## The siege. A host in mode SIEGE (EnemyAi sets it on arrival) sits before a town
## the player's regiments GARRISON (ArmyGround.garrison_town), or the crown's units before an
## enemy's: they close its ways (SiegeBlockade), break its walls and make ladders (SiegeTactics)
## and storm it. A host STORMS the town by its doctrine, once that can be done (SiegeStorm): the
## assault is one battle at the town, which SiegeStorm sends its columns into while the record's
## `assault` flag is up. No count of days takes a town. It falls when its last defender breaks in
## the storm, when its garrison yields to hunger, when it opens its gates on terms (SiegeTerms), or
## when nobody fit defends it and a besieger stands at its gate; it falls at the MANOR level
## (capture): the province, its border and its capital never move. Whole numbers, host code order, no random number.
##
## The figures live on the town's record (Siege, SiegeData:
## days, assault, assault_due, starved), with the hosts in it and those
## that have left and are still to be told of. The record's SIDES drive
## it: its attacker besieges with the hosts' stationed columns and the
## record's own `units` (a crown besieger), its defender holds the town with
## ArmyGround.defenders_of. A town taken is OCCUPIED (Town.occupation,
## either side's); its holder (MapOwnership.town_holder) is the occupier until it is freed.

## The prefix of a crown besieger's events (siege_ours_begin, _day, _repulsed,
## _storm_off {fought}: no food for it, _taken, _lifted, _liberated).
const OURS := "siege_ours_"

## The `siege` column of a tier (data/battle/battle_outcomes.csv) whose round takes the walls.
const _TIER_BREACH := "breach"


## The record `host` is in, null for none (Siege.of_host). Read only.
static func _record_of(state: GameState, host: String) -> Siege:
	return Siege.of_host(state, host)


## True when the host is in its record and the record's assault flag is up:
## tomorrow's battles may storm the town.
static func __assault_armed(state: GameState, host: String) -> bool:
	var rec := Siege.of_host(state, host)
	return rec != null and host in rec.hosts and rec.assault


## True while the player's realm holds the target: a town it besieges, to relieve; a town's holder
## (MapOwnership.town_holder: its occupier while occupied, else its province's
## owner), a manor's province as it stands now (Land.province_of) — and no
## one OCCUPIES that manor (Occupation.occupier_of: a town taken by a siege
## and its manors around it are no target while the occupier holds them).
static func target_held(repo: DataRepository, state: GameState, kind: String, id: String) -> bool:
	var player := repo.resolve_realm("player_realm")
	if kind == EnemyHost.KIND_TOWN:
		return repo.burgs.has(id) and MapOwnership.town_holder(repo, state, id) == player
	if kind == EnemyHost.KIND_RELIEF:
		var rec := Siege.at_town(state, id)
		return rec != null and rec.attacker == player and record_active(repo, state, Siege.of_town(state, id))
	var cell := int(id)
	if not repo.manors.has(cell):
		return false
	return state.land.realm_of(state.land.province_of(cell)) == player \
		and Occupation.occupier_of(state, cell) == ""


## The occupation the host `host` took (Town.occupation, its `host`), null
## for none: a reserve that HOLDs beside it took nothing.
static func occupation_of_host(state: GameState, host: String) -> Occupation:
	for town: String in state.land.occupied_towns():
		if state.land.occupation_of(town).host == host:
			return state.land.occupation_of(town)
	return null


## True while record `id` is a siege under way: a host before it is active, or
## one of its own units is stationed at the town.
static func record_active(repo: DataRepository, state: GameState, id: String) -> bool:
	return not SiegeGround.stationed(repo, state, id).is_empty()


## The besieging side of record `id` in words for a reason: the crown's
## "<player realm>'s royal army", else the leading host's (host_label).
static func side_label(repo: DataRepository, state: GameState, id: String) -> Variant:
	var rec := Siege.by_id(state, id)
	if rec != null and rec.attacker == repo.resolve_realm("player_realm"):
		return Msg.make("siege.royal_army")
	return host_label(repo, state, SiegeGround.lead_of(repo, state, rec.town if rec != null else ""))


## The besiegers' power: every live column of every host in SIEGE before the
## town that stands at it (at_town), and every unit of the town's record
## stationed there, ArmyPower.power "attack".
static func attack_power(repo: DataRepository, state: GameState, town: String) -> int:
	var total := 0
	for h: String in SiegeGround._besiegers(repo, state, town):
		for c: String in ArmySystem.live_regiments(repo, state, h):
			if SiegeGround.deployed_at(repo, state, c, town):
				total += ArmyPower.power(repo, state, c, "attack")
	var rec := Siege.at_town(state, town)
	for c: String in rec.units if rec != null else []:
		if state.force.regiments.has(c) and ArmySystem.fit_count(repo, state, c) > 0 and SiegeGround.deployed_at(repo, state, c, town):
			total += ArmyPower.power(repo, state, c, "attack")
	return total


## Occupation uses the same physical gate reach as a real town assault: a
## stationed column of `hosts`, or a stationed unit of `units`, within it, or
## storming the town with a row at its walls (SiegeStorm._at_walls).
static func _at_gate(repo: DataRepository, state: GameState, town: String, hosts: Array, units: Array = []) -> bool:
	var codes: Array = []
	for h: String in hosts:
		codes.append_array(ArmySystem.live_regiments(repo, state, h))
	for c: String in units:
		if state.force.regiments.has(c) and ArmySystem.fit_count(repo, state, c) > 0:
			codes.append(c)
	for c: String in codes:
		if SiegeGround.deployed_at(repo, state, c, town) and (BattleContacts.town_contact(repo, state, town, c) == town
				or SiegeStorm._at_walls(repo, state, town, c)):
			return true
	return false


## Fit defenders of the entire town, including its seat and outer camps
## (defenders_of).
static func garrison_fit(repo: DataRepository, state: GameState, town: String) -> int:
	var total := 0
	for p: String in ArmyGround.defenders_of(repo, state, town):
		total += ArmySystem.fit_count(repo, state, p)
	return total


## The defenders' power: each unit that defends the town (defenders_of),
## ArmyPower.power "defend" — a crown seat's works in it.
static func defend_power(repo: DataRepository, state: GameState, town: String) -> int:
	var total := 0
	for p: String in ArmyGround.defenders_of(repo, state, town):
		total += ArmyPower.power(repo, state, p, "defend")
	return total


## True when the town STARVES: its own stores (TownStores: crown, lord and
## house) are spent AND its garrison's hungriest regiment has no day in hand
## (ArmyStores.days_in_hand) — the men eat what they carry first. A town with
## no garrison does not. A town the crown does not hold starves when its
## record's stores (SiegeBlockade) are spent and defenders stand in it.
static func starving(repo: DataRepository, state: GameState, town: String) -> bool:
	if MapOwnership.town_holder(repo, state, town) != repo.resolve_realm("player_realm"):
		var rec := Siege.at_town(state, town)
		return rec != null and rec.has_blockade() and rec.stores <= 0 and not ArmyGround.defenders_of(repo, state, town).is_empty()
	if TownStores.stock_of(state, town).total() > 0:
		return false
	var garrison := ArmyGround.garrison_of(repo, state, town)
	if garrison.is_empty():
		return false
	var least := -1
	for p: String in garrison:
		var days := ArmyStores.days_in_hand(state.force.regiments[p].supplies,
			ArmyStores.supply_use(repo, Units.row(repo, p, state), state))
		least = days if least < 0 else mini(least, days)
	return least <= 0


## Why the crown's occupation of a town ends (siege_ours_liberated) when it needs none any longer.
const LAND_IS_OURS := "its province is the crown's again"


## The crown's sieges (records with `units` and the player's realm as
## attacker, id order) after the hosts': each active one, and one whose units were driven
## from the town in today's storm, runs the shared day (_siege_day, no lead host); one with no unit left in it is lifted, `recalled` when the king
## called the last of them away. Then
## each town the crown occupies is held or freed (_crown_hold_day).
static func _crown_sieges(repo: DataRepository, state: GameState, fights: Array[FoughtAtTown]) -> void:
	var player := repo.resolve_realm("player_realm")
	var ids: Array = Siege.ids(state)
	ids.sort()
	for id: String in ids:
		if Siege.by_id(state, id) == null:
			continue
		var rec := Siege.by_id(state, id)
		if rec.attacker != player:
			continue
		if rec.units.is_empty():
			_crown_lifted(repo, state, id, "recalled")
		elif record_active(repo, state, id) or _assault_day(repo, state, rec.town, [], rec.units, fights).fought:
			_siege_day(repo, state, "", id, fights)
		elif not rec.units.any(func(c: String) -> bool:
				return state.force.regiments.has(c) and ArmySystem.fit_count(repo, state, c) > 0):
			_crown_lifted(repo, state, id, "no unit left")
	var towns: Array = state.land.occupied_towns()
	towns.sort()
	for town: String in towns:
		if state.land.occupation_of(town).occupier == player:
			_crown_hold_day(repo, state, town)


## Takes the besieged town of `host_code` (a host in SIEGE before a town the
## crown still holds; anything else is refused with null), at the MANOR level:
## the town's own manor and its province's manors within
## siege_capture_radius_km of the town go to the host's kingdom's ruling house
## (MapManors.set_owner, reason "taken by <host>: siege of <town>"), each
## one's house before kept on the town's occupation (Town.occupation,
## its `host` this host) to give it back when the host leaves; no province,
## border or capital moves (_take, occupy). An assault
## still being fought there is called off; the garrison still standing marches
## out for the nearest town of its own (as a column falling back from a
## battle); every host before the town turns HOLD. The loss then costs the
## crown (DefeatSystem._on_town_lost: treasury, contentment, the council, the
## beat; once per loss). Returns the siege_fallen it told, before the
## defeat's own (defeat_town_lost). Every host's change of mode is told by itself (HostIntent).
static func _capture(repo: DataRepository, state: GameState, host_code: String, stormed := false) -> SiegeNews.Fall:
	if not state.force.hosts.has(host_code):
		return null
	var record := EnemyHost.of(state, host_code)
	var town := record.target_id
	if not SiegeGround._active(repo, state, host_code) or record.target_kind != EnemyHost.KIND_TOWN \
			or not target_held(repo, state, EnemyHost.KIND_TOWN, town):
		return null
	if garrison_fit(repo, state, town) == 0 and not stormed and not _at_gate(repo, state, town, SiegeGround._besiegers(repo, state, town)):
		return null
	return _take(repo, state, town, kingdom_of(repo, state, host_code), repo.resolve_realm("player_realm"),
		host_label(repo, state, host_code), host_code, SiegeGround._besiegers(repo, state, town), [])


## The fall of `town` to `attacker`, either side's: the assault under way
## there is called off (the attacker's side the victor); a town that opened its gates on terms is
## spared, and its garrison let go, as they say; the manors move
## (occupy: a fresh occupation, or the town taken back from its occupier);
## the defenders leave — a crown garrison marches out, an occupying host in
## HOLD there turns home; the besieging hosts turn HOLD; the crown's record is
## closed. A fall of a crown town then costs the crown
## (DefeatSystem._on_town_lost). Returns siege_fallen (siege_ours_taken for a
## crown besieger), which is told before what it costs; `starved`: hunger opened its gates.
static func _take(repo: DataRepository, state: GameState, town: String, attacker: String, defender: String,
		by: Variant, lead: String, hosts: Array, units: Array, starved := false) -> SiegeNews.Fall:
	var player := repo.resolve_realm("player_realm")
	var label := repo.burg_label(town)
	var id := Siege.of_town(state, town)
	var rec := Siege.by_id(state, id)
	var days := rec.days if rec != null else 0
	var terms := rec.terms if rec != null and rec.has_agreed() else null
	var besiegers := SiegeGround.stationed(repo, state, id) if terms != null else []
	# the assault under way ends with the town
	for bt: Battle in Battle.all(state).duplicate():
		if bt.town == town and _holds_side(state, bt, hosts, units):
			var winner := ""
			for side: String in Battle.SIDES:
				for unit: String in bt.side(side).units:
					if Units.realm_of(repo, unit, state) == attacker: winner = side
			BattleRetreat.call_off(state, bt.id, repo, winner)
	var garrison := ArmyGround.defenders_of(repo, state, town)
	# the town's month, read before its manors move (the sack's measure)
	var month := ManorBars.month_of(repo, state, MapManors.target_cell(repo, EnemyHost.KIND_TOWN, town)) \
		if attacker == player and (terms == null or not terms.spared) else 0
	var won_back := __wins_back(state, town, attacker, defender)
	var conquest := state.land.realm_of_town(town) != player   # a town of the crown's by arms alone
	var reason: Variant = _occupy(repo, state, town, attacker, defender, by, lead)
	var gains := __Gains.new()
	if attacker == player and state.land.occupation_of(town) != null and state.land.occupation_of(town).occupier == player:
		# a fresh occupation of a foreign town (a retake ends the occupation instead)
		gains = _occupation_gains(repo, state, town, defender, units, month)
	var at := MapManors.target_point_m(repo, EnemyHost.KIND_TOWN, town)
	var out := 0
	for p: String in garrison:
		# a militia marches nowhere: it stands down once the record is gone
		if ArmySystem.fit_count(repo, state, p) > 0 and not ServiceTerms.of(repo, state, p).stays_in_its_town():
			if terms != null:
				SiegeTerms._march_out(repo, state, p, at, terms, besiegers)
			elif state.force.regiments.has(p):
				BattleRetreat.march_out(repo, state, p, at)
			out += 1
	if defender != player:
		for x: String in EnemyHost.host_codes(state):
			var record := EnemyHost.of(state, x)
			if record.mode == EnemyHost.MODE_HOLD and record.target_id == town:
				BattleRetreat.send_host_home(repo, state, x, EnemyHost.MODE_RETREAT, "the town was taken back")
	for h: String in hosts:
		HostIntent.turn(repo, state, h, EnemyHost.MODE_HOLD, "took " + label)
		Siege.drop(state, h)
	if attacker == player and Siege.by_id(state, id) != null:
		__break_camp(repo, state, id)
	NewsBus.post(repo, state, TownFell._of(town, attacker, defender, lead, won_back))
	var fell: SiegeNews.Fall = SiegeNews.of((OURS + "taken") if attacker == player else "siege_fallen", lead, town, state.absolute_day())
	fell.days = days
	fell.reason = reason
	fell.garrison_out = out
	fell.won_back_by = attacker if won_back else ""
	fell.opinion = gains.opinion
	fell.sack = gains.sack
	if terms != null:
		fell.terms = terms.garrison
	elif starved:
		fell.yielded = 1
	NewsBus.post(repo, state, SiegeTold.of(fell))
	if defender == player:
		# what the fall costs the crown, once the manors have moved
		var cost := DefeatSystem._on_town_lost(repo, state, town, lead, conquest)
		if cost != null:
			NewsBus.post(repo, state, SiegeTold.of(cost))
	return fell


## What a town taken brings the crown.
class __Gains:
	var opinion: Array = []   ## what the council made of it (SiegeNews.Fall)
	var sack := 0             ## gold


## What a capture gives the crown, once per occupation
## (SiegeData.town_takes, a TownTake of the town and the occupation's day):
##  - the council: each seat +round(battle_victory_opinion x (1 + w)), w the
##    OpinionDrift.weight of TOWN_TAKEN (the mirror of DefeatSystem's loss), so
##    0..2 x base and never a loss; reason "took <town> from <realm> (supports,
##    <axis>)";
##  - the sack: when the plunder law of the lead unit (the first of `units` in
##    code order) reads allow, `month` (the town's own manor, before the fall)
##    x siege_sack_permille / 1000, whole gold rounded down, into
##    metrics.strategic (WorldLedger, source "sack", reason "sacked <town>").
## The occupied manors' lines pay their holder as any manor's do: nothing extra.
## {opinion [{character_id, delta, reason}], sack (gold)}.
static func _occupation_gains(repo: DataRepository, state: GameState, town: String, defender: String, units: Array,
		month: int) -> __Gains:
	var out := __Gains.new()
	var occ: Occupation = state.land.occupation_of(town)
	var day := occ.day if occ != null else state.absolute_day()
	if state.siege.town_takes.any(func(t: TownTake) -> bool: return t.is_of(town, day)):
		return out
	state.siege.add_take(TownTake._make(town, day))
	out.opinion = StateRecord.save_list(_council_gain(repo, state, town, repo.resolve_realm(defender)))
	out.sack = _sack(repo, state, town, units, month)
	return out


## One seat's gain: round(base x (1 + w)), w clamped to -1..1, so 0..2 x base.
static func _opinion_gain(base: int, w: float) -> int:
	return roundi(float(base) * (1.0 + clampf(w, -1.0, 1.0)))


static func _council_gain(repo: DataRepository, state: GameState, town: String, kingdom: String) -> Array[Change.OfOpinion]:
	var out: Array[Change.OfOpinion] = []
	var sig := OpinionDrift.signature_for(repo, "TOWN_TAKEN", {})
	var base := int(repo.bal("battle_victory_opinion"))
	var seats: Array = state.people.council.keys()
	seats.sort()
	for seat: String in seats:
		var id := String(state.people.council[seat])
		var c: Character = state.people.characters.get(id)
		if c == null:
			continue
		var delta := _opinion_gain(base, OpinionDrift.weight(sig, c) if not sig.is_empty() else 0.0)
		if delta == 0:
			continue
		var axis := OpinionDrift.dominant_axis(sig, c.ideology) if not sig.is_empty() else "realm"
		var reason := Msg.make("opinion.reason.town_taken", {"town": town, "kingdom": kingdom, "stance": "supports", "axis": axis})
		Character.edit_of(state, id).change_opinion(delta, reason, state.tick)
		out.append(Change.OfOpinion.new(id, delta, reason))
	return out


static func _sack(repo: DataRepository, state: GameState, town: String, units: Array, month: int) -> int:
	var lead := units.duplicate()
	lead.sort()
	if lead.is_empty() or CampLaws.value(repo, state, "plunder", String(lead[0])) != "allow":
		return 0
	@warning_ignore("integer_division")  # whole gold, rounded down
	var gold := maxi(month, 0) * int(repo.bal("siege_sack_permille")) / 1000
	if gold <= 0:
		return 0
	var out := WorldLedger.apply(repo, state, "metrics.strategic", float(gold), Msg.make("world.reason.sacked", {"town": town}), "sack")
	return int(out.delta)


## Whether `town`, which `defender` holds by arms, is `attacker`'s own: he wins it back, and nobody occupies it any
## longer. Anybody else who storms it takes it like any other town, one who held it before too.
static func __wins_back(state: GameState, town: String, attacker: String, defender: String) -> bool:
	var held: Occupation = state.land.occupation_of(town)
	return held != null and held.occupier == defender and state.land.realm_of_town(town) == attacker


## The manors of `town` move to `attacker`, with their reason (returned): a
## town that its own realm takes back from its occupier (__wins_back) gives each manor the occupier's house still holds
## back to its house before, "liberated: <by> retook <town> from <occupier>",
## and the occupation ends; else the town's manors (taken_cells) go to the
## attacker's ruling house, "taken by <by>: siege of <town>", and the town is
## occupied (Town.occupation, the houses before kept), also where that house had all of them already;
## a foe of the crown's then holds what the town had in store (TownStores.hand_over).
## Where a third side takes it from its occupier, that occupation ends (__let_go) as the new one begins. A manor that
## the attacker's house has already by another town it took is of both: it stays while one of them stands.
static func _occupy(repo: DataRepository, state: GameState, town: String, attacker: String, defender: String,
		by: Variant, host: String) -> Variant:
	var occ: Occupation = state.land.occupation_of(town)
	if __wins_back(state, town, attacker, defender):
		var back := Msg.make("siege.reason.liberated", {"by": by, "town": town, "occupier": occ.by})
		_give_back(repo, state, town, Msg.make("manor.reason.liberated", {"by": by, "town": town, "occupier": occ.by}))
		return back
	var reason := Msg.make("siege.reason.taken", {"by": by, "town": town})
	var house := MapManors.crown(state) if attacker == repo.resolve_realm("player_realm") else _house_of(repo, state, attacker)
	if house == "":
		return reason
	var land := _taken_cells(repo, state, town)
	if not MapManors.is_known_house(repo, state, house):
		return reason
	var goes_to: Dictionary[int, String] = {}
	if occ != null:
		goes_to = __let_go(repo, state, occ)
		state.land.end_occupation(town)   # and the new one is the newest
	var cells: Dictionary = {}
	for cell: int in land:
		var was: String = goes_to.get(cell, MapManors.owner_of(repo, state, cell))
		if MapManors.set_owner(repo, state, cell, house, Msg.make("manor.reason.taken_in_siege", {"by": by, "town": town}), true):
			cells[str(cell)] = was
		elif not Occupation.over(state, cell).is_empty():
			cells[str(cell)] = house
	for cell in goes_to:
		if not cell in land:
			MapManors.set_owner(repo, state, cell, goes_to[cell], Msg.make("manor.reason.occupier_left", {"by": occ.by, "town": town}), true)
	var made := Occupation.make(town, attacker, defender, house, host, by, state.absolute_day(), cells)
	state.land.occupy(made)
	if attacker != repo.resolve_realm("player_realm"):
		made.put_stores(TownStores.hand_over(repo, state, town))
	return reason


## The occupation of `town` ends: each manor its house still holds goes to
## the newest of the occupations left that took it too, or with none left to
## the house that had it before the first (MapManors.set_owner with `reason`),
## in cell order; a manor someone took back already stays as it is. What is
## left of the town's stores is the crown's again (TownStores.hand_back).
static func _give_back(repo: DataRepository, state: GameState, town: String, reason: Dictionary) -> void:
	var occ: Occupation = state.land.occupation_of(town)
	if occ == null:
		return
	var goes_to := __let_go(repo, state, occ)
	for cell in goes_to:
		MapManors.set_owner(repo, state, cell, goes_to[cell], reason, true)
	state.land.end_occupation(town)
	TownStores.hand_back(repo, state, town, occ.stores)


## What becomes of the manors of `occ`, which stands yet, as it ends, in cell order: those it has as the newest of the
## occupations that took them, each with the house it goes to. One that a newer occupation took from it stays where it
## is, and that one has from now on as the house before it the one that `occ` had: so whoever goes first, the next
## gives the manor to who is left, and the last to the house of old.
static func __let_go(repo: DataRepository, state: GameState, occ: Occupation) -> Dictionary[int, String]:
	var out: Dictionary[int, String] = {}
	var cells: Array = occ.cells.keys().map(func(key: String) -> int: return int(key))
	cells.sort()
	for cell: int in cells:
		if occ.cells[str(cell)] == null:
			continue
		var before := String(occ.cells[str(cell)])
		var over := Occupation.over(state, cell)
		if over.back() != occ.town:
			state.land.occupation_to_write(over[over.find(occ.town) + 1]).now_before(cell, before)
		elif MapManors.owner_of(repo, state, cell) == occ.house:
			out[cell] = before
	return out


## The manors a capture of `town` takes: its own manor (MapManors.target_cell)
## and its province's manors whose centre lies within siege_capture_radius_km
## of the town's point, excluding other towns' own manors, in cell order.
static func _taken_cells(repo: DataRepository, state: GameState, town: String) -> Array:
	var at := MapManors.target_point_m(repo, EnemyHost.KIND_TOWN, town)
	var r := int(round(repo.bal("siege_capture_radius_km") * 1000.0))
	var own := MapManors.target_cell(repo, EnemyHost.KIND_TOWN, town)
	var other_towns := {}
	for other: String in repo.burgs:
		if other != town:
			other_towns[MapManors.target_cell(repo, EnemyHost.KIND_TOWN, other)] = true
	var out: Array = []
	for cell: int in state.land.manors_of(state.land.province_of_town(town)):
		var m := MapCoords.pack_to_metres(repo, MapCoords.cell_center(repo, repo.cells[cell]))
		var dx := m.x - at.x
		var dy := m.y - at.y
		if cell == own or (not other_towns.has(cell) and dx * dx + dy * dy <= r * r):
			out.append(cell)
	if own >= 0 and not own in out:
		out.append(own)
	out.sort()
	return out


## A host in words for a reason, a message: "<raider realm>'s <role> host", or the rebels' host.
static func host_label(repo: DataRepository, state: GameState, host_code: String) -> Dictionary:
	var role := EnemyHost.role_of(repo, state, host_code)
	return Msg.make(EnemyHost.told_of(state, host_code, "siege.host"), {"role": role if role != "" else host_code})


## --- inside ------------------------------------------------------------------


## One town's siege day: an AI record kept by its leading host `lead`, or —
## `lead` "" — the crown's record `id`. The same rules for both sides; the
## crown's has no assault timer (an assault is owed only by order) and its events are siege_ours_*.
## Returns the hosts that are to march at once: those before a town whose defenders are gone, a
## column of theirs for its gate.
static func _siege_day(repo: DataRepository, state: GameState, lead: String, id: String, fights: Array[FoughtAtTown]) -> Array:
	var crown := lead == ""
	var k := OURS if crown else "siege_"
	var rec := Siege.by_id(state, id)
	var record: EnemyHost = null if crown else state.force.hosts[lead]
	var town: String = rec.town if crown else record.target_id
	var hosts: Array = [] if crown else SiegeGround._besiegers(repo, state, town)
	if not crown and hosts.is_empty():
		hosts = [lead]
	var units: Array = rec.units.duplicate() if crown else []
	var today := state.absolute_day()
	if crown:
		if MapOwnership.town_holder(repo, state, town) != rec.defender:
			_crown_lifted(repo, state, id, "lost")
			return []
	elif record.target_kind != EnemyHost.KIND_TOWN \
			or not target_held(repo, state, EnemyHost.KIND_TOWN, town):
		# the town is no longer the crown's (it rose with the rebels, say): nothing to besiege, nothing to
		# take; each host looks for another tomorrow (EnemyAi._think)
		for x: String in hosts:
			HostIntent.turn(repo, state, x, EnemyHost.MODE_ADVANCE, "the town is no longer the enemy's to take")
			state.force.host_to_write(x).choose_again()
		_host_lifted(repo, state, lead, "lost")
		for x: String in hosts:
			Siege.drop(state, x)
		return []
	if not crown:
		# one record a town: the lead joins it first, then every besieger (a
		# reserve that sat down first opened it; its figures carry on)
		SiegeOpening.ensure_for(repo, state, lead)
		for x: String in hosts:
			SiegeOpening.ensure_for(repo, state, x)
	var sid := id if crown else Siege.of_town(state, town)
	# today's assault, round by round
	var a := _assault_day(repo, state, town, hosts, units, fights)
	rec = state.siege.siege_to_write(sid)
	if a.fought:
		rec._owe_assault(false)
		rec._note_storm()
	if a.breach and __holds_out(repo, state, town):
		a.breach = false
		rec._owe_assault(true)
	var no_food := (rec.assault or rec.assault_due) and not a.breach and SiegeStorm._off_for_food(repo, state, sid)
	if no_food:
		rec._owe_assault(false)
		rec._arm_assault(false)
		if crown:
			var off: SiegeNews.StormOff = SiegeNews.of(k + "storm_off", lead, town, today)
			off.fought = a.fought
			NewsBus.post(repo, state, SiegeTold.of(off))
	elif a.fought and not a.breach and not rec.assault_due \
			and not _assault_running(state, town, hosts, units):
		var repulsed: SiegeNews.Repulsed = SiegeNews.of(k + "repulsed", lead, town, today)
		repulsed.ladders = rec.ladders > 0
		NewsBus.post(repo, state, SiegeTold.of(repulsed))
		SiegeTactics._lose_ladders(state, sid)
	if garrison_fit(repo, state, town) == 0:
		# An established siege remains an occupation order when its defenders
		# depart. A camp in the outer ring has not yet occupied the town; those who
		# won today's storm have.
		if a.breach or _at_gate(repo, state, town, hosts, units):
			_fall(repo, state, lead, id, hosts, false, a.breach)
			return []
		rec._arm_assault(false)
		return hosts
	if a.breach:
		_fall(repo, state, lead, id, hosts)
		return []
	if crown and not record_active(repo, state, id):
		# all of them were thrown back from the town: nobody is there to go on with the siege today
		rec._arm_assault(false)
		return []
	# an offer of terms is answered, and a town that agreed to it opens its gates on the day
	if __opens_its_gates(repo, state, sid, k, lead, id, hosts):
		return []
	var truce := Siege.by_id(state, sid).has_agreed()
	# the men's plan for today (SiegeTactics), the mine (SiegeMine), the engines and the
	# bombardment against the repair, the ladders (none of it while the town
	# has agreed to terms), then the blockade's day: entries close, the stores
	# move, and a starving garrison may yield under the laws, handing the town over
	SiegeTactics._day(repo, state, sid)
	var stormable := SiegeStorm.possible(repo, state, Siege.by_id(state, sid))
	var whole := not Siege.by_id(state, sid).breach
	var dug := Siege.by_id(state, sid).mine
	if not truce:
		SiegeMine._dig(repo, state, sid)
		SiegeTactics._bombard(repo, state, sid)
		SiegeTactics._make_ladders(repo, state, sid)
	var blockade := SiegeBlockade._day(repo, state, sid)
	if not truce and SiegeBlockade._yields(repo, state, sid) \
			and SiegeBlockade._hand_over(repo, state, sid, Msg.make("army.personnel.siege_yield", {"town": town})).is_ok():
		_fall(repo, state, lead, id, hosts, true)
		return []
	var hungry := starving(repo, state, town)
	rec = state.siege.siege_to_write(sid)
	rec._count_day()
	var day: SiegeNews.Day = SiegeNews.of(k + "day", lead, town, today)
	day.attack = attack_power(repo, state, town)
	day.defend = defend_power(repo, state, town)
	day.starving = hungry
	day.ways = rec.entries.size()
	day.closed = rec.closed_ways()
	day.open_share = blockade.open_share
	day.stores = blockade.stores
	if rec.days == 1:
		var begin := day.clone() as SiegeNews.Day
		begin.kind = k + "begin"
		NewsBus.post(repo, state, SiegeTold.of(begin))
	NewsBus.post(repo, state, SiegeTold.of(day))
	__tell_mine(repo, state, rec, k, lead, dug)
	if whole and rec.breach:
		var breached: SiegeNews.Breached = SiegeNews.of(k + "breached", lead, town, today)
		breached.mined = SiegeMine._ready(repo, state, rec)
		NewsBus.post(repo, state, SiegeTold.of(breached))
	elif not stormable and SiegeStorm.possible(repo, state, rec):
		NewsBus.post(repo, state, SiegeTold.of(SiegeNews.of(k + "ladders", lead, town, today)))
	var guns := SiegeTactics._guns_line(rec)
	if crown and guns != null and guns.kind == Siege.GUNS_LEFT and guns.day == today:
		NewsBus.post(repo, state, SiegeTold.of(__because(k + "guns_left", lead, town, today, guns.reason)))
	if hungry and not rec.starved:
		rec._mark_starved()
		NewsBus.post(repo, state, SiegeTold.of(SiegeNews.of(k + "starving", lead, town, today)))
	if not crown and not truce and SiegeStorm._wanted(repo, state, sid):
		if not SiegeTerms._host_offers(repo, state, sid):
			rec._owe_assault(true)
		elif not SiegeTerms._player_answers(repo, rec):
			# a town that is not the crown's answers at once; the player is asked tomorrow
			if __opens_its_gates(repo, state, sid, k, lead, id, hosts):
				return []
			rec = state.siege.siege_to_write(sid)
			rec._owe_assault(not rec.has_agreed())
	# tomorrow's battles: an owed assault, or the assault still being fought
	rec._arm_assault(rec.assault_due or _assault_running(state, town, hosts, units))
	return []


## What is told of the mine today, dug `before` this day: to the king every answer to its danger; to a town of
## his that the enemy has begun to dig, and that his mine fell in.
static func __tell_mine(repo: DataRepository, state: GameState, rec: Siege, prefix: String, lead: String, before: int) -> void:
	var today := state.absolute_day()
	for line in SiegeMine._told_today(state, rec):
		if prefix == OURS:
			NewsBus.post(repo, state, SiegeTold.of(__because(prefix + "tunnel", lead, rec.town, today, line.reason)))
		elif line.kind == SiegeMine._COLLAPSED:
			NewsBus.post(repo, state, SiegeTold.of(SiegeNews.of(prefix + "mine_fell", lead, rec.town, today)))
			return
	if prefix != OURS and before == 0 and rec.mine > 0:
		NewsBus.post(repo, state, SiegeTold.of(SiegeNews.of(prefix + "mining", lead, rec.town, today)))


static func __because(kind: String, lead: String, town: String, today: int, reason: Variant) -> SiegeNews.Reasoned:
	var news: SiegeNews.Reasoned = SiegeNews.of(kind, lead, town, today)
	news.reason = reason
	return news


## The day of the terms put to the town of record `sid` (SiegeTerms._day); true when it opened its gates and fell.
static func __opens_its_gates(repo: DataRepository, state: GameState, sid: String, prefix: String, lead: String, id: String,
		hosts: Array) -> bool:
	if not SiegeTerms._day(repo, state, sid, prefix, lead) or not SiegeTerms._open_gates(repo, state, sid).is_ok():
		return false
	_fall(repo, state, lead, id, hosts, true)
	return true


## The town falls to the record's besiegers (an AI record's leading host
## `lead`, or the crown's record `id`). `yielded`: its garrison gave it up, to
## hunger as the besiegers' captives (SiegeBlockade._hand_over) or on terms, so no
## column needs to stand at the gate; the fall's event carries `terms`, or yielded 1 for hunger. `stormed`: they won its
## storm today, which put them inside.
static func _fall(repo: DataRepository, state: GameState, lead: String, id: String, hosts: Array, yielded := false,
		stormed := false) -> void:
	if lead == "":
		var rec := Siege.by_id(state, id)
		_take(repo, state, rec.town, rec.attacker, rec.defender, side_label(repo, state, id), "", [], rec.units.duplicate(), yielded)
	elif yielded:
		var town: String = state.force.hosts[lead].target_id
		_take(repo, state, town, kingdom_of(repo, state, lead), repo.resolve_realm("player_realm"),
			host_label(repo, state, lead), lead, SiegeGround._besiegers(repo, state, town), [], true)
	else:
		# the capture reads its host in SIEGE: every host before the town still is
		_capture(repo, state, lead, stormed)
	for x: String in hosts:
		Siege.drop(state, x)


## The crown's units that hold `town` for it: those on land with fit men that stand at it, in code order.
static func holders_of(repo: DataRepository, state: GameState, town: String) -> Array[String]:
	var out: Array[String] = []
	out.assign(state.force.regiments.keys().filter(func(code: String) -> bool:
		return not Units.is_naval(repo, code, state) and ArmySystem.fit_count(repo, state, code) > 0 \
			and SiegeGround.at_town(repo, state, code, town)))
	out.sort()
	return out


## A town the crown occupies: when its manor is another house's again (taken
## back) or no land unit of the crown's with fit men stands at it, the crown
## holds it no more and its manors go back (give_back, reason "liberated:
## <the crown's army> left <town>"), told once as siege_ours_liberated.
static func _crown_hold_day(repo: DataRepository, state: GameState, town: String) -> void:
	var occ: Occupation = state.land.occupation_of(town)
	var cell := MapManors.target_cell(repo, EnemyHost.KIND_TOWN, town)
	var why := ""
	if cell >= 0 and occ.took_cell(cell) and MapManors.owner_of(repo, state, cell) != occ.house:
		why = "the town was taken back"
	elif state.land.realm_of_town(town) == occ.occupier:
		why = LAND_IS_OURS
	elif holders_of(repo, state, town).is_empty():
		why = "no unit left in the town"
	if why == "":
		return
	_give_back(repo, state, town, Msg.make("manor.reason.occupier_left", {"by": occ.by, "town": town}))
	NewsBus.post(repo, state, SiegeTold.of(__ended(OURS + "liberated", "", town, state.absolute_day(), why)))


## A host that took a town and holds it no more gives its manors back: each
## manor its house still holds returns to the house it had (MapManors.set_owner,
## reason "liberated: <host> left <town>"); a manor someone took back already
## stays as it is. Told once as siege_liberated.
static func _liberate(repo: DataRepository, state: GameState, h: String, why: String) -> void:
	var occ := occupation_of_host(state, h)
	if occ == null:
		return
	var town := occ.town
	_give_back(repo, state, town, Msg.make("manor.reason.occupier_left", {"by": host_label(repo, state, h), "town": town}))
	NewsBus.post(repo, state, SiegeTold.of(__ended("siege_liberated", h, town, state.absolute_day(), why)))


static func __ended(kind: String, lead: String, town: String, today: int, why: String) -> SiegeNews.Ended:
	var news: SiegeNews.Ended = SiegeNews.of(kind, lead, town, today)
	news.why = why
	return news


## A siege that ended otherwise (the host beaten, hungry, gone home) told once:
## siege_lifted {why}, for all the hosts that have left the town.
static func _host_lifted(repo: DataRepository, state: GameState, h: String, why: String) -> void:
	var rec := Siege.of_host(state, h)
	var town := rec.town if rec != null else ""
	if town == "":
		town = state.force.hosts[h].target_id
	Siege.drop(state, h)
	if town == "" or SiegeGround.besieged(repo, state, town):
		return
	var left := Siege.at_town(state, town)
	if left != null:
		for other: String in left.untold.duplicate():   # told for all who have left it
			Siege.drop(state, other)
	NewsBus.post(repo, state, SiegeTold.of(__ended("siege_lifted", h, town, state.absolute_day(), why)))


## The crown's siege `id` is over: its units go, the walls stay as they are, and the record closes.
static func __break_camp(repo: DataRepository, state: GameState, id: String) -> void:
	var rec := Siege.by_id(state, id)
	CampSystem.siege_over(repo, state, rec.units)
	WallDamage.leave(state, rec.town, rec.integrity, rec.breach)
	state.siege.end(id)


## The crown's siege `id` ends without the town (lost to it, its units gone):
## the record closes, told once as siege_ours_lifted {why}.
static func _crown_lifted(repo: DataRepository, state: GameState, id: String, why: String) -> void:
	var town: String = Siege.by_id(state, id).town
	__break_camp(repo, state, id)
	NewsBus.post(repo, state, SiegeTold.of(__ended(OURS + "lifted", "", town, state.absolute_day(), why)))


## Whether the besiegers fought at the town today, and whether they are in.
class _Assault:
	var fought := false
	var breach := false


## Today's assault on `town`, from what was fought at the towns (`fights`): the battles at the
## town a besieging unit fought in (a column of `hosts`, or one of `units`).
## A ROUND the besiegers fought as attackers takes the walls when its tier's
## `siege` column says `breach` (data/battle/battle_outcomes.csv); so does an assault
## that ENDED with the besiegers keeping the field (the garrison broke or left). {fought, breach}.
static func _assault_day(repo: DataRepository, state: GameState, town: String, hosts: Array, units: Array,
		fights: Array[FoughtAtTown]) -> _Assault:
	var out := _Assault.new()
	for one in fights:
		if one.town != town:
			continue
		var side := __besiegers_side(state, one, hosts, units)
		if side == "":
			continue
		out.fought = true
		if one.winner == side or (side == "att" and __takes_the_walls(repo, one.tier)):
			out.breach = true
	return out


static func __takes_the_walls(repo: DataRepository, tier: String) -> bool:
	return repo.battle_outcomes.any(func(row: RoundTier) -> bool: return row.tier == tier and row.siege == _TIER_BREACH)


## Whether `town` still has a defender on its feet: fit men, and not leaving the field.
## The rout of the others is no breach then, and the storm goes on against the rest.
static func __holds_out(repo: DataRepository, state: GameState, town: String) -> bool:
	return ArmyGround.defenders_of(repo, state, town).any(func(code: String) -> bool:
		var e := Units.record(state, code)
		return ArmySystem.fit_count(repo, state, code) > 0 and not e.tie.battle_retreat \
			and e.tie.disengaging == 0)


## The side ("att" / "def") the besiegers fought on in `fight`; "" when none of them was in it.
static func __besiegers_side(state: GameState, fight: FoughtAtTown, hosts: Array, units: Array) -> String:
	for side: String in Battle.SIDES:
		var theirs := fight.att if side == "att" else fight.def
		if theirs.any(func(code: String) -> bool: return _of_side(state, code, hosts, units)):
			return side
	return ""


## True while a battle at the town holds a besieging unit.
static func _assault_running(state: GameState, town: String, hosts: Array, units: Array) -> bool:
	for b: Battle in Battle.all(state):
		if b.town == town and _holds_side(state, b, hosts, units):
			return true
	return false


static func _holds_side(state: GameState, b: Battle, hosts: Array, units: Array) -> bool:
	for side: String in Battle.SIDES:
		for c: Variant in b.side(side).units:
			if _of_side(state, String(c), hosts, units):
				return true
	return false


## True for a column of one of `hosts`, or one of `units`.
static func _of_side(state: GameState, code: String, hosts: Array, units: Array) -> bool:
	return code in units or (state.force.foes.has(code) and state.force.foes[code].host in hosts)


## The kingdom a host fights for: its first foe's pack kingdom_code, else the
## raider realm's.
static func kingdom_of(repo: DataRepository, state: GameState, host_code: String) -> String:
	for c: String in EnemyHost.regiments_of(state, host_code):
		var k := Units.realm_of(repo, c, state)
		if k != "" and repo.kingdoms.has(k):
			return k
	return repo.resolve_realm("raider_realm")


## A kingdom's ruling house: the house of the province its capital stands in
## (MapProvince.house_name_of), the rebels' their first house in arms; "" with none.
static func _house_of(repo: DataRepository, state: GameState, kingdom: String) -> String:
	if state.realm.revolt != null and state.realm.revolt.realm == kingdom:
		return "" if state.realm.revolt.houses.is_empty() else state.realm.revolt.houses[0]
	var capital := repo.capital_of(kingdom)
	return MapProvince.house_name_of(repo, capital.province_code) if capital != null else ""
