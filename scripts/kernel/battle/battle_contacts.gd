class_name BattleContacts
extends RefCounted
## How battles begin: contact between hostile units, or their drawing up in sight of each other
## (BattleApproach), contact with a town, who joins which side, reinforcements, and the day's
## contact scan before the battles step.

## The town a foe's host besieges: its host (EnemyHost) deploying or in a
## siege; "" any other time. Such a foe meets that town's GARRISON only in the storm its
## host is owed (SiegeStorm), but any other regiment of the player's as ever: a relief
## force in the open is fought in the field.
static func __siege_town_of(repo: DataRepository, state: GameState, code: String) -> String:
	var foe: Regiment = state.force.foes.get(code)
	var host := foe.host if foe != null else ""
	if host == "" or not state.force.hosts.has(host):
		return ""
	var record := EnemyHost.of(state, host)
	if record.mode not in ["DEPLOYING", "SIEGE"]:
		return ""
	return record.target_id


## The town a foe assaults when it stands within the reach
## (data/army/army_town_reach.csv) of `town`, the held town a player unit
## garrisons (ArmyGround.garrison_town: its seat or camp); "" otherwise.
static func town_contact(repo: DataRepository, state: GameState, town: String, f: String) -> String:
	if town == "":
		return ""
	return _town_contact_at(repo, state, town, f, Units.position_of(repo, state, Units.row(repo, f, state)))


## town_contact with the foe's pack position `at` already read, and the reads
## that hold for a whole scan in `scan` (_contact_scan): detect asks this of
## every garrisoned town for every foe, each tactical substep.
static func _town_contact_at(repo: DataRepository, state: GameState, town: String, f: String, at: Vector2,
		scan: Dictionary = {}) -> String:
	if town == "":
		return ""
	if scan.is_empty():
		scan = _contact_scan(repo)
	var b := repo.burgs[town]
	var reach: Dictionary = scan["reach_px"]
	if not reach.has(town):
		reach[town] = ArmyTerrain.town_reach_px(repo, b)
	var away := at.distance_to(b.at)
	if away <= float(reach[town]):
		return town
	# a column halted before the unit on a village's point stands the two arms'
	# radii off it, outside the village's reach: it touches within a few metres of that
	if bool(scan["clearance"]):
		# beyond any two units' radii and the touch, no seat or arm can bring it
		# within (both radii are at most max_radius): most pairs end here
		if roundi(away * float(scan["metres_per_px"])) > int(scan["touch_bound_m"]):
			return ""
		var seat := Units.row(repo, ArmySeats.seat_of(repo, state, town), state)
		var r_seat := CampSlots.max_radius(repo) if seat == null else CampSlots.unit_radius(repo, seat)
		var limit := r_seat + CampSlots.unit_radius(repo, Units.row(repo, f, state)) \
			+ int(repo.bal("army_clearance_touch_m"))
		if roundi(away * float(MapCoords.metres_per_pack_px(repo))) <= limit:
			return town
	return ""


## What _town_contact_at reads that holds for a whole scan.
static func _contact_scan(repo: DataRepository) -> Dictionary:
	var clearance := CampSlots.clearance_on(repo)
	return {"clearance": clearance, "metres_per_px": MapCoords.metres_per_pack_px(repo),
		"touch_bound_m": 2 * CampSlots.max_radius(repo) + int(repo.bal("army_clearance_touch_m")) if clearance else 0,
		"reach_px": {}}


## The battle fought at `town` (the earliest id), null when none.
static func battle_at(state: GameState, town: String) -> Battle:
	var out: Battle = null
	for b: Battle in state.battle.battles:
		if b.town == town and (out == null or b.id < out.id):
			out = b
	return out


## The side of battle `b` that `code` would fight on: the side already
## holding its own allegiance, else the free one; "" when neither fits.
static func _side_for(state: GameState, b: Battle, code: String) -> String:
	var foe := Units.is_foe(state, code)
	for side: String in Battle.SIDES:
		for c: Variant in b.side(side).units:
			if Units.is_foe(state, String(c)) == foe:
				return side
	for side: String in Battle.SIDES:
		if (b.side(side).units as Array).is_empty():
			return side
	return ""


## Bring `code` into battle `battle_id` on `side` ("att" / "def"): refused
## (false) for an unknown battle or side, a battle whose round is still being
## written, a regiment with no state, one already in a battle, a side of the
## other allegiance, one that broke in this battle or is too worn to stand in
## any (MilitaryQuality.worn), a side that is beaten, and one without room (`has_room`). A joiner halts, its
## march waiting (BattleMarch), and takes an empty cell (BattleDeployment._lay_out).
static func _join(repo: DataRepository, state: GameState, battle_id: int, code: String, side: String) -> bool:
	var b := Battle.edit_of(state, battle_id)
	if b == null or not side in Battle.SIDES or Units.record(state, code) == null \
			or b.pending_round != null:
		return false
	if Battle.of(state, code) != null or _side_for(state, b, code) != side \
			or b.flight.routed_side == side or b.flight.broken.has(code) \
			or MilitaryQuality.worn(repo, state, code) or not has_room(repo, state, b, side):
		return false
	if b.talk.parley != null:   # the frozen terms are inherited: the reinforcement becomes a party
		b.talk.parley.parties.of(side).append(code)
	(b.side(side).units as Array).append(code)
	BattleBreak._bring(b, side, code)
	BattleReport._enroll(state, b, code, side)
	if state.absolute_day() > b.start_day or b.rounds > 0:   # those who meet the foe together, before a blow, relieve nobody
		b.happenings.event_reinforcements.append(code)
	var arrival := Battle.Arrival.new()
	arrival.unit = code
	arrival.side = side
	arrival.day = state.absolute_day()
	arrival.reason = Msg.make("battle.reason.joined")
	b.happenings.reinforcement_evidence.append(arrival)
	BattleMarch._halt(state, code)
	BattleDeployment._lay_out(repo, state, b)
	return true


## Whether `side` has fewer than battle_max_units units that are not leaving.
static func has_room(repo: DataRepository, state: GameState, b: Battle, side: String) -> bool:
	return (b.side(side).units as Array).filter(func(c: String) -> bool: return not BattleEngagement.leaving(state, b, c)).size() \
		< int(repo.bal("battle_max_units"))


## Find the day's contacts and start or join battles; fights no round.
static func _detect_contacts(repo: DataRepository, state: GameState) -> void:
	detect(repo, state, [])


## `bound`: the crown's units told to besiege, and their town (ArmyTasks.besiegers): on the road to it
## too they pass its garrison by.
static func detect(repo: DataRepository, state: GameState, events: Array[BattleNews], bound: Dictionary[String, String] = {}) -> void:
	ArmySystem.ensure(repo, state)
	# a column that fell back is fair game again once its march has ended; one
	# a quiet battle let go (`let_go`, BattleSystem) meets no one until then or
	# until it is apart from those it left; one that fled, a draw let go or a parley's
	# terms spare, until its days are out (`let_go_until`, BattleBreak.let_go)
	for table: Dictionary in [state.force.regiments, state.force.foes]:
		for code: String in table:
			var e: Regiment = table[code]
			var marching := e.order == ArmySystem.ORDER_MARCH
			if not marching and e.tie.disengaging != 0:
				e = Regiment.edit_of(state, code)
				e.tie.unset("disengaging")
			if e.tie.let_go_until >= 0:
				if state.absolute_day() <= e.tie.let_go_until:
					continue
				e = Regiment.edit_of(state, code)
				e.tie.unset("let_go_until")
				e.tie.unset("let_go")
			if not e.tie.let_go.is_empty() and (not marching or BattleRetreat._separated(repo, state, code,
					e.tie.let_go.filter(func(c: Variant) -> bool: return Units.can_fight(repo, state, String(c))))):
				Regiment.edit_of(state, code).tie.unset("let_go")
	var mine: Array = state.force.regiments.keys().filter(func(c: Variant) -> bool:
		var tie: Regiment.BattleTie = state.force.regiments[c].tie
		return Units.can_fight(repo, state, String(c)) and tie.let_go.is_empty() and tie.let_go_until < 0)
	var theirs: Array = state.force.foes.keys().filter(func(c: Variant) -> bool:
		var tie: Regiment.BattleTie = state.force.foes[c].tie
		return Units.can_fight(repo, state, String(c)) and tie.let_go.is_empty() and tie.let_go_until < 0)
	mine.sort()
	theirs.sort()
	var reach := BattleApproach._contact_m(repo)
	var sight := BattleApproach.sight_m(repo)
	# the mirror: a crown besieger meets the town's defenders only in the storm
	# (SiegeStorm); read only while the crown besieges somewhere, or has units on the way to
	var crown_sieges := not bound.is_empty() or SiegeGround.crown_besieges(state)
	# The pairs the last scan passed over are passed over again unless one of the two has stirred, until
	# a contact is acted on: the scan runs every tactical substep, and most units stand all day.
	var last_refused := __refused(state)
	var quiet := QuietPairs._recall(repo, state, mine + theirs)
	if crown_sieges:
		quiet.forget()   # what holds a pair apart there reads more than it keeps
	var met: Dictionary = {}   # the foes that did not pass every one of mine over
	var any_acted := false
	var garrisons: Dictionary = {}   # the town each of mine garrisons ("" none), read once
	var stirred: Array[bool] = []    # by place in `mine`
	var look := false                # whether every foe is looked at, for one of mine that has stirred
	for pc: Variant in mine:
		stirred.append(quiet._has_stirred(pc))
		look = look or stirred[-1]
		garrisons[pc] = ArmyGround.garrison_town(repo, state, String(pc)) if stirred[-1] else quiet.town_of(pc)
	# Read fresh: a column halted in a town's reach today is its garrison now.
	# Only a contact ACTED on (a start or a join halts columns) changes what a
	# pair reads, so the town reads are kept until one is and forgotten then:
	# the scan runs every tactical substep over every pair, and the town check
	# per pair was most of a quiet day.
	var now: Dictionary = garrisons.duplicate()   # p -> the town it garrisons NOW
	var touch: Dictionary = {}                    # "town|f" -> town_contact
	var foe_px: Dictionary = {}                   # f -> where it stands, pack px (_town_contact_at)
	var scan := _contact_scan(repo)                # _town_contact_at's reads for the whole scan
	var at: Dictionary = {}                       # code -> where it stands, metres
	var invest: Dictionary = {}   # p -> the town it besieges
	var guards: Dictionary = {}   # town -> its defenders (ArmyGround.defenders_of)
	# A refused contact (no way between the two, a full side) is not tried again while nothing
	# it read has changed: the scan runs every tactical substep.
	var refused: Dictionary = {}   # "p|f" -> what this scan's refusals read (_contact_sig)
	var fields: Variant = null     # what every attempt reads of the battles (__fields_sig); null: not read yet
	var read: Dictionary = {}      # code -> what an attempt reads of that unit (__unit_sig)
	if crown_sieges:
		for pc: Variant in mine:
			invest[pc] = SiegeGround.investing(state, String(pc))
			if invest[pc] == "":
				invest[pc] = bound.get(pc, "")
	# Most pairs stand far apart: one glance passes them over. A crown siege reads its
	# record, not the distance, so then every pair is read in full.
	var near := {}   # __near_bounds, laid again after a contact acted on
	for fc: Variant in theirs:
		var f := String(fc)
		var f_stirred := quiet._has_stirred(f)
		if not (f_stirred or any_acted or look):
			continue
		var held_off := __siege_town_of(repo, state, f)
		var f_m := Units.at_m(repo, state, f)
		var f_px := Units.position_of(repo, state, Units.row(repo, f, state))
		for i: int in mine.size():
			if not (f_stirred or stirred[i] or any_acted):
				continue
			if not crown_sieges:
				if near.is_empty():
					near = __near_bounds(repo, state, mine, now, scan)
				var apart: Vector2i = f_m - (near["at_m"] as Array[Vector2i])[i]
				if apart.x * apart.x + apart.y * apart.y > sight * sight \
						and f_px.distance_to((near["town_px"] as PackedVector2Array)[i]) > (near["town_reach"] as PackedFloat64Array)[i]:
					continue
			var pc: Variant = mine[i]
			var p := String(pc)
			if held_off != "" and String(garrisons[pc]) == held_off:
				continue    # a besieged town's garrison is met in the storm (SiegeStorm)
			if crown_sieges and String(invest[pc]) != "":
				var sieged := String(invest[pc])
				if not guards.has(sieged):
					guards[sieged] = ArmyGround.defenders_of(repo, state, sieged)
				if f in (guards[sieged] as Array):
					continue
			if not now.has(pc):
				now[pc] = ArmyGround.garrison_town(repo, state, p)
			var town := String(now[pc])
			if town != "":
				var key := town + "|" + f
				if not touch.has(key):
					if not foe_px.has(f):
						foe_px[f] = Units.position_of(repo, state, Units.row(repo, f, state))
					touch[key] = _town_contact_at(repo, state, town, f, foe_px[f], scan)
				town = String(touch[key])
			var by_sight := false
			if town == "":
				if not at.has(fc):
					at[fc] = Units.at_m(repo, state, f)
				if not at.has(pc):
					at[pc] = Units.at_m(repo, state, p)
				by_sight = not MapCoords.within_m(at[fc], at[pc], reach)
				if by_sight and not (MapCoords.within_m(at[fc], at[pc], sight) and BattleApproach._faces(repo, state, p, f)):
					continue
			met[f] = true
			var bf := Battle.of(state, f)
			var bp := Battle.of(state, p)
			if bf != null and bp != null:
				continue    # both already fight: nothing moved, the reads stand
			if bf == null and bp == null and not BattleApproach._begins(repo, state, p, f):
				continue
			if fields == null:
				fields = __fields_sig(repo, state)
			var key := p + "|" + f
			for code: String in [p, f]:
				if not read.has(code):
					read[code] = __unit_sig(repo, state, code)
			var sig := hash([fields, town, read[p], read[f]])
			if last_refused.get(key) == sig:
				refused[key] = sig
				continue    # refused before, and nothing it read has changed since
			var at_town: Battle = battle_at(state, town) if town != "" else null
			var acted := false
			if at_town != null and bf == null and bp == null:
				# one battle a town: a town contact joins the assault already
				# fought there (each side's cap holding); one left out waits
				acted = join_event(repo, state, at_town, f, events)
				acted = join_event(repo, state, at_town, p, events) or acted
			elif by_sight and bf == null and bp == null and __join_in_sight(repo, state, p, f, events):
				acted = true
			elif bf == null and bp == null:
				acted = start_battle(repo, state, p, f, town, events)
				if acted and town == "":
					# those beside the two come in before a pair of them opens a battle of its own
					__reinforce(repo, state, mine + theirs, reach, events, refused)
			elif bf == null:
				acted = join_event(repo, state, bp, f, events)
			else:
				acted = join_event(repo, state, bf, p, events)
			if not acted:
				refused[key] = sig
				continue    # a refusal moves nothing: the reads stand
			any_acted = true
			fields = null
			read.clear()
			near.clear()
			f_m = Units.at_m(repo, state, f)
			f_px = Units.position_of(repo, state, Units.row(repo, f, state))
			now.clear()
			touch.clear()
			foe_px.clear()
			at.clear()
			guards.clear()
	if any_acted or crown_sieges:
		quiet.forget()
	else:
		quiet.keep(garrisons, met)
	__reinforce(repo, state, mine + theirs, reach, events, refused)
	__ground_of_all(repo, state, events)
	__refused(state).assign(refused)


## Two who draw up in sight of a field battle go to its lines; whether either had room there.
static func __join_in_sight(repo: DataRepository, state: GameState, p: String, f: String, events: Array[BattleNews]) -> bool:
	var battle := BattleApproach._battle_in_sight(repo, state, p, f)
	if battle == null:
		return false
	var came := join_event(repo, state, battle, f, events)
	return join_event(repo, state, battle, p, events) or came


## The ground of each battle that began in `events` and draws up from tomorrow is chosen for everybody
## in it now, not for the two who met first; its `start` tells of that place.
static func __ground_of_all(repo: DataRepository, state: GameState, events: Array[BattleNews]) -> void:
	for event in events:
		if event.kind != BattleNews.START:
			continue
		var battle := Battle.edit_of(state, event.battle_id)
		if BattleDeployment.standoff_on(repo, battle):
			BattleDeployment._choose_ground(repo, state, battle)
			event.field.stand_at(battle.at())


## What passes a far pair over (detect), by place in `mine`: `at_m` where each unit stands,
## `town_px` the town it garrisons and `town_reach` how far from it a foe can touch it, pack px
## (-1 with no town). Fills `now` with the towns.
static func __near_bounds(repo: DataRepository, state: GameState, mine: Array, now: Dictionary, scan: Dictionary) -> Dictionary:
	var at_m: Array[Vector2i] = []
	var town_px := PackedVector2Array()
	var town_reach := PackedFloat64Array()
	var touch_px := float(scan["touch_bound_m"]) / float(scan["metres_per_px"])
	for pc: Variant in mine:
		var p := String(pc)
		if not now.has(pc):
			now[pc] = ArmyGround.garrison_town(repo, state, p)
		var town := String(now[pc])
		at_m.append(Units.at_m(repo, state, p))
		if town == "":
			town_px.append(Vector2.ZERO)
			town_reach.append(-1.0)
			continue
		var b := repo.burgs[town]
		town_px.append(b.at)
		town_reach.append(maxf(ArmyTerrain.town_reach_px(repo, b), touch_px) + 1.0)
	return {"at_m": at_m, "town_px": town_px, "town_reach": town_reach}


## A free unit within `reach` of a unit that stands in a live field battle joins the side holding
## its allegiance. Its own clearance halts a column behind the line, beyond reach of every foe, so
## the foe-pair scan alone never admits it.
## A withdrawing unit, a homeward host, a seated garrison and a unit a siege holds at its post
## (`__siege_posts`) stay out. A join refused is kept in `refused` ("unit>battle id") and not
## tried again while nothing it read has changed.
static func __reinforce(repo: DataRepository, state: GameState, codes: Array, reach: int, events: Array[BattleNews],
		refused: Dictionary = {}) -> void:
	var last_refused := __refused(state)
	var lines := {}   # battle index -> where its units stand
	for i: int in state.battle.battles.size():
		var b: Battle = state.battle.battles[i]
		if b.town == "" and not (b.att.units as Array).is_empty() and not (b.def.units as Array).is_empty():
			lines[i] = (b.att.units + b.def.units).filter(func(unit: String) -> bool: return __holds_the_line(state, unit)).map(
				func(unit: String) -> Vector2i: return Units.at_m(repo, state, unit))
	if lines.is_empty(): return
	var sorted := codes.duplicate()
	sorted.sort()
	var fields: Variant = null   # __fields_sig, read again after a join
	var posts: Variant = null    # __siege_posts, read once a unit is near enough to ask
	for code: String in sorted:
		var at := Units.at_m(repo, state, code)
		var near_ids: Array = lines.keys().filter(func(i: int) -> bool: return (lines[i] as Array).any(
			func(point: Vector2i) -> bool: return MapCoords.within_m(at, point, reach)))
		if near_ids.is_empty(): continue
		var e := Units.record(state, code)
		if Battle.of(state, code) != null or e.tie.battle_retreat \
				or e.tie.disengaging != 0 or e.tie.let_go_until >= 0 or EnemyHost.homeward(state, code) or ArmySeats.seated_in(repo, state, code) != "":
			continue
		if posts == null:
			posts = __siege_posts(repo, state)
		if (posts as Dictionary).has(code):
			continue
		for i: int in near_ids:
			var b: Battle = state.battle.battles[i]
			var side := _side_for(state, b, code)
			if side == "" or (b.side(side).units as Array).is_empty(): continue
			if fields == null:
				fields = __fields_sig(repo, state)
			var key := "%s>%d" % [code, b.id]
			var sig := hash([fields, __unit_sig(repo, state, code)])
			if last_refused.get(key) == sig:
				refused[key] = sig
			elif join_event(repo, state, b, code, events):
				fields = null
			else:
				refused[key] = sig
			break


## The contacts the last scan refused, "crown unit|foe" or "unit>battle" -> what the refusal read, so that one is not drawn up
## again until that changes (StateCache). A refusal also writes `contact_declined` and tells of it, which its key leaves out:
## `detect` is not run in a transaction that may be dropped, or the state would hold the refusal without its news.
static func __refused(state: GameState) -> Dictionary:
	return StateCache.of(state, &"contacts_refused")


## The units a siege under way holds at their posts, as a set, whichever side besieges: the
## besiegers stationed at the town and its defenders, seat and camp. A battle fought nearby
## draws none of them off; a defender leaves by an order to march, and then is no defender.
static func __siege_posts(repo: DataRepository, state: GameState) -> Dictionary:
	var out := {}
	for id in Siege.ids(state):
		var besiegers := SiegeGround.stationed(repo, state, id)
		if besiegers.is_empty():
			continue
		for code: String in besiegers + ArmyGround.defenders_of(repo, state, Siege.by_id(state, id).town):
			out[code] = true
	return out


## A unit in a battle that a reinforcement can come up to: not one leaving the field
## (`battle_retreat`, `disengaging`, homeward). A routed unit is wherever it is fleeing to, so a
## free friend standing by it is not drawn into the battle.
static func __holds_the_line(state: GameState, unit: String) -> bool:
	var e := Units.record(state, unit)
	var tie := e.tie if e != null else Regiment.BattleTie.new()
	return not (tie.battle_retreat or tie.disengaging != 0 or EnemyHost.homeward(state, unit))


## What a start or a join reads of the battles, as one number: every battle whole, every unit
## in one (`__unit_sig`), the day and whether it is being resolved, the balance and the ground.
## ponytail: a 32-bit hash; a collision would hold one refused contact back until its next change.
static func __fields_sig(repo: DataRepository, state: GameState) -> int:
	var units: Array = []
	for b: Battle in state.battle.battles:
		for side: String in Battle.SIDES:
			for code: Variant in b.side(side).units:
				units.append(__unit_sig(repo, state, String(code)))
	var fields := state.battle.battles.map(func(b: Battle) -> int: return b.fingerprint())
	return hash([fields, units, state.absolute_day(), state.day_resolution == null, repo.balance,
		MarchPath.of_pack(repo)])


## What a start or a join reads of one unit: its saved entry (less the standoffs it was
## told of, which a refusal itself writes), its roster row, fit people, tasks and seat.
static func __unit_sig(repo: DataRepository, state: GameState, code: String) -> int:
	var entry := Units.record(state, code).clone() as Regiment
	entry.tie.unset("contact_declined")
	var tasks: UnitTasks = state.battle.unit_tasks.get(code)
	return hash([code, entry.fingerprint(), Units.row(repo, code, state), ArmySystem.fit_count(repo, state, code),
		tasks.fingerprint() if tasks != null else 0, ArmySeats.seated_in(repo, state, code)])


## Whether `code` joined `b`.
static func join_event(repo: DataRepository, state: GameState, b: Battle, code: String, events: Array[BattleNews]) -> bool:
	var side := _side_for(state, b, code)
	if side == "" or not _join(repo, state, b.id, code, side):
		return false
	events.append(BattleNews.Joined.of(b.id, code, side))
	return true


## A host's commander meets the foe as he will look at the fight every morning (EnemyAnswer): he
## attacks if he would take it, else he holds.
static func __contact_doctrine(repo: DataRepository, state: GameState, b: Battle) -> void:
	for side: String in Battle.SIDES:
		var actor := String(b.side(side).units[0])
		if Units.is_foe(state, actor):
			var host := Units.record(state, actor).host
			if host != "" and not EnemyHost.homeward(state, actor):
				var take_fight := EnemyAnswer._takes_fight(repo, state, b, side)
				b.side(side).order = Battle.Order.new("attack" if take_fight else "hold", Msg.make("battle.reason.doctrine"))


## A new battle's record as the contact makes it; allocates nothing and moves nobody.
## With `crown_storms` the player's `p` storms the town (its siege record's
## assault): it attacks there and its plan is the attack.
static func _contact_skeleton_candidate(repo: DataRepository, state: GameState, p: String, f: String, town: String = "",
		crown_storms := false) -> Battle:
	var pe := Units.record(state, p)
	# the side that marched into a standing enemy attacks: a column that halted
	# in front of one today (halt_day, ArmyMarch.__halt_before) did exactly that. A garrison
	# at its post (TownMilitia) comes to nobody
	var marched := pe.order == ArmySystem.ORDER_MARCH \
		or pe.march.halt_day == state.absolute_day()
	var fe := Units.record(state, f)
	var player_attacks := crown_storms or (town == "" and (marched or fe.garrison_of != "") \
		and fe.order != ArmySystem.ORDER_MARCH)
	var att: Array = [p] if player_attacks else [f]
	var def: Array = [f] if player_attacks else [p]
	var place := Units.at_m(repo, state, String(def[0]))
	if town != "":
		place = MapManors.town_point_m(repo, town)
	var b := Battle.from_dict({"id": state.battle.foe_next_id + 1, "att": {"units": att}, "def": {"units": def}, "start_day": state.absolute_day(),
		"rounds": 0, "place_x_m": place.x, "place_y_m": place.y, "town": town})
	b.att.order = null
	b.def.order = null
	for side: String in Battle.SIDES:
		var actor := String(b.side(side).units[0])
		var entry := Units.record(state, actor)
		var kind := String(entry.extra.get("battle_plan", "hold"))
		var advanced := entry.order == ArmySystem.ORDER_MARCH \
			or entry.march.halt_day == state.absolute_day()
		if advanced or (crown_storms and actor == p):
			kind = "attack"
		if EnemyHost.homeward(state, actor) or entry.tie.battle_retreat:
			kind = "retreat"
		b.side(side).order = Battle.Order.new(kind, Msg.make("battle.reason.advance_plan") if kind == "attack" else Msg.make("battle.reason.keep_distance"))
	BattleRules.freeze(repo, state, b)
	BattleFormation.ensure(b)
	return b


## A new battle between player regiment `p` and foe `f`: at a town the foe
## assaults — unless the crown storms it (`crown_storms`, its siege record's
## assault); in the open the side that marched into a standing enemy attacks,
## else the foe. Fought on the ground between the two (BattleDeployment._choose_ground;
## the town's point at a town). A crowded or narrow place never stops it; two with
## no way over land between them start none. Whether it began (false: declined).
static func start_battle(repo: DataRepository, state: GameState, p: String, f: String, town: String,
		events: Array[BattleNews], crown_storms := false) -> bool:
	var b := _contact_skeleton_candidate(repo, state, p, f, town, crown_storms)
	if not __way_between(repo, Units.at_m(repo, state, p), Units.at_m(repo, state, f)):
		__decline(state, p, f, b, Msg.diag("battle_contacts.no_way_between"), events)
		return false
	state.battle.next_id()   # the one its candidate has
	state.battle.add_battle(b)
	for side: String in Battle.SIDES:
		for member: String in b.side(side).units:
			if not MilitaryQuality.worn(repo, state, member):   # his flight is no loss to the friends beside him
				BattleBreak._bring(b, side, member)
			BattleReport._enroll(state, b, member, side)
	BattleDeployment._choose_ground(repo, state, b)
	__contact_doctrine(repo, state, b)
	var turn := CampSlots.clearance_on(repo)   # the clearance's facing; none with the rule off
	if not Units.record(state, p).tie.battle_retreat:
		BattleMarch._halt(state, p, Units.at_m(repo, state, f) if turn else Vector2i(-1, -1))
	if not Units.record(state, f).tie.battle_retreat:
		BattleMarch._halt(state, f, Units.at_m(repo, state, p) if turn else Vector2i(-1, -1))
	if BattleDeployment.standoff_on(repo, b):
		b.ground.deployed_day = state.absolute_day()   # the day of contact draws nobody up; the next prepare_day does
	else:
		BattleDeployment.deploy_day(repo, state, b)
	events.append(BattleNews.new(BattleNews.START, b.id, BattleNews.Field.of(b)))
	return true


## Whether two units stand on the same piece of open ground.
static func __way_between(repo: DataRepository, a: Vector2i, b: Vector2i) -> bool:
	var grid := MarchPath.of_pack(repo)
	if grid == null:
		return true
	var goal := grid.nearest_open(grid.cell_of(b))
	return goal.x >= 0 and grid.joins(a, grid.centre_m(goal))


## A contact with no way between the two starts no battle and halts no one;
## the player hears it once per standoff (`contact_declined`: foe -> the last
## day it was declined, on the player's regiment; a day's gap is a new one), as a BattleNews.Declined.
static func __decline(state: GameState, p: String, f: String, b: Battle, reason: Variant, events: Array[BattleNews]) -> void:
	var today := state.absolute_day()
	var seen: Dictionary = Regiment.edit_of(state, p).tie.contact_declined
	var last := int(seen.get(f, -2))
	seen[f] = today
	if last >= today - 1: return
	var declined := BattleNews.Declined.new(BattleNews._DECLINED, -1, BattleNews.Field.of(b))
	declined.reason = reason
	for code: String in b.att.units + b.def.units:
		declined.fighters[code] = BattleReport._identity(state, code)
	events.append(declined)


## Contact discovery after another substep never repeats daily withdrawals.
static func discover_contacts(repo: DataRepository, state: GameState, bound: Dictionary[String, String] = {}) -> Array[BattleNews]:
	var events: Array[BattleNews] = []
	detect(repo, state, events, bound)
	return events
