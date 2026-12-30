extends RefCounted
## For tools/random_reign.gd `--events`: a state in which an event may open, and what an answer's text of
## effects promises, against what the state shows afterwards.


const InvasionPlay := preload("res://tests/invasion_play.gd")
const EARLIEST := {"c0_": 6, "war": 7, "c0_01": 1}  ## the month from which a state is taken, by event or by how the id begins


## What must hold for `id` to open: its own trigger, or for a beat of the chapter the first fork to it.
static func opens_when(repo: DataRepository, id: String) -> String:
	var own: String = repo.events_by_id[id].trigger
	if own != "never":
		return own
	for branch: String in repo.chapter_branches:
		for rule: BranchRule in repo.chapter_branches[branch]:
			if rule.event_id == id:
				return rule.requires
	return own


## Makes the faction stand that brings `id` before the council, with the nobles at court beside its leader.
## Whom an answer calls back is gone first, and whom one brings out of a faction stands in it unseen.
static func stand(repo: DataRepository, state: GameState, id: String) -> void:
	for beat in repo.faction_beats:
		var faction := beat.faction_id
		if not repo.branch_opens(beat.branch, id) or FactionSystem.stands(state, faction):
			continue
		var nobles := state.people.characters.keys().filter(func(who: String) -> bool:
			return state.people.characters[who].category == "noble" and not Character.LEFT_COURT in state.people.characters[who].flags)
		state.realm.factions.erase(faction)
		var ministers: Array = state.people.council.values()
		ministers.sort()
		FactionSystem.found(repo, state, faction, "petition", 60, nobles, ministers[0])   # who leads one that forms by itself
	for row in repo.event_choices_all():
		if row.event_id == id:
			for op: String in row.effects.split(";", false):
				if op.strip_edges().begins_with("return_court:"):   # one can only come back who is gone
					EventEffects.apply("leave_court:%s:away" % op.get_slice(":", 1), state, repo)
				elif op.strip_edges().begins_with("free:"):   # and only one who is held can be let go
					EventEffects.apply("hold:%s:taken" % op.get_slice(":", 1), state, repo)
				elif op.strip_edges().begins_with("faction_leave:"):
					FactionSystem.found(repo, state, op.get_slice(":", 1), "petition", 60, ["?" + op.get_slice(":", 2)])


## The clauses of `trigger` that no fixture can meet: the calendar's, which a month must be found for, and
## the war's.
static func of_the_calendar(trigger: String) -> Array[String]:
	var out: Array[String] = []
	for clause: String in trigger.split("&"):
		if clause.strip_edges().trim_prefix("!").begins_with("season=") or clause.strip_edges().begins_with("year>="):
			out.append(clause.strip_edges())
	return out


## The first month, from `from` on, in which `trigger` may hold; -1 when there is none in ten years.
static func month_for(repo: DataRepository, trigger: String, from: int) -> int:
	var state := GameState.new()
	for month in range(from, from + 120):
		state.tick = month
		if of_the_calendar(trigger).all(func(clause: String) -> bool: return TriggerDsl.evaluate(clause, state, repo)):
			return month
	return -1


## Makes every clause of `trigger` hold in `state` but the calendar's and the war's. True when all of it
## holds then.
static func meet(repo: DataRepository, state: GameState, trigger: String) -> bool:
	if trigger.strip_edges() in ["", "always", "never"]:
		return true
	for raw: String in trigger.split("&"):
		var clause := raw.strip_edges()
		var wanted := not clause.begins_with("!")
		clause = clause.trim_prefix("!")
		if TriggerDsl.evaluate(clause, state, repo) != wanted:
			__set(repo, state, clause, wanted)
	return TriggerDsl.evaluate(trigger, state, repo)


static func __set(repo: DataRepository, state: GameState, clause: String, wanted: bool) -> void:
	var flags := state.court.event_state_to_write().flags
	var name := clause.get_slice("=", 0)
	var value := clause.get_slice("=", 1)
	match name:
		"flag":
			if wanted: flags.append(value.get_slice("|", 0))
			else:
				for flag in value.split("|"): flags.erase(flag)
		"at_court":
			if wanted: CouncilSeats.come_back(state, value)
			else: CouncilSeats.vacate(state, value)
		"seat_filled":
			if wanted: __seat(state, value)
			else: state.people.empty_seat(value)
		"holds":
			if wanted: state.people.fill_seat(value.get_slice(":", 0), value.get_slice(":", 1))
			else: state.people.empty_seat(value.get_slice(":", 0))
		"held":   # in a cell, as every scene that asks has it: gone from the court as well
			Character.edit_of(state, value).hold(wanted)
			if wanted: CouncilSeats.vacate(state, value)
			else: CouncilSeats.come_back(state, value)
		"trait_at_court", "trait_of":
			var who := String(state.people.council.get(value.get_slice(":", 0), value.get_slice(":", 0))) if name == "trait_of" else String(state.people.council.values()[0])
			if who != "" and wanted: Character.edit_of(state, who).traits.append(value.get_slice(":", 1) if name == "trait_of" else value)
			elif who != "": Character.edit_of(state, who).traits.erase(value.get_slice(":", 1))
		"in_debt":
			state.realm.loans.clear()
			if wanted: CrownLoans.borrow(repo, state, CrownLoans.GUILDS, 1000,
				CrownLoans.default_security(repo, state, CrownLoans.GUILDS, 1000))
		"action_since":
			state.court.event_state_to_write()._note_action(value.get_slice(":", 0), state.tick)
		"opinion>":
			var thinks := value.get_slice(":", 0)
			thinks = String(state.people.council.get(thinks, thinks))
			if state.people.characters.has(thinks): Character.edit_of(state, thinks).opinion = int(value.get_slice(":", 1)) - (0 if wanted else 1)
		"arc":
			state.court.story(value.get_slice(":", 0))._end(value.get_slice(":", 1) if wanted else "", state.tick, {})
		"works_begun", "works_going_up":
			var field: int = ManorBuildings.grain_manors(repo, state)[0]
			if wanted: ManorBuildings.start_work(repo, state, field, "granary", "test")
			elif name == "works_going_up": ManorBuildings.build(repo, state, field, "granary", "test")
		"men_at_works":
			var code := StoryWorks.nearest(repo, state, value if "=" in clause else "infantry")
			if wanted and code != "":
				InvasionPlay.arrive(repo, state, code, MapManors.target_point_m(repo, EnemyHost.KIND_MANOR, str(StoryWorks.site(repo, state).cell)))
		"faction_spent":
			state.realm.factions.erase(value)
			FactionSystem.found(repo, state, value, "petition", 60, [])
		"faction_seen":
			if wanted: FactionCourse._find_out(repo, state, value.get_slice(":", 0), value.get_slice(":", 1), "seen")
		"law", "law>":
			var law := value.get_slice(":", 0)
			var held := value.get_slice(":", 1)
			if not wanted:
				held = repo.laws[law].default_value
			LawDecrees.impose(repo, state, law, held)
		_:
			for mark: String in ["<", ">"]:
				if mark in clause and clause.get_slice(mark, 0) in RealmData.FIGURES:
					var limit := float(clause.get_slice(mark, 1))
					state.realm.set_figure(clause.get_slice(mark, 0), limit + (1.0 if (mark == ">") == wanted else -1.0))


static func __seat(state: GameState, seat: String) -> void:
	for id: String in state.people.characters:
		var c := state.people.characters[id]
		if state.people.seat_of(id) == "" and c.category in ["minister", "noble"] and not Character.LEFT_COURT in c.flags:
			state.people.fill_seat(seat, id)
			return


## The ops of `effects` that left no trace in `done`, what the answer replied; not those that may rightly
## find nothing to do.
static func unsaid(effects: String, done: Array[Effect]) -> Array[String]:
	var out: Array[String] = []
	var kinds := {"gold": "metric", "training": "metric", "rel": "relationship", "schedule_day": "schedule", "await": "schedule", "send_men": "order", "camp_men": "order", "call_men_home": "order"}
	var left := done.map(__op_of)
	for raw: String in effects.split(";", false):
		var op := raw.strip_edges()
		var kind := op.get_slice(":", 0)
		if op == "" or kind in ["branch", "harvest_works", "manor_work", "show_manor", "show_regiment", "works_delay"]:
			continue
		var at := left.find(kinds.get(kind, kind))
		if at < 0:
			out.append(op)
		else:
			left.remove_at(at)
	return out


## The op an effect came of, as `unsaid` names them.
static func __op_of(effect: Effect) -> String:
	if effect is Effect.LawSet:
		return "decree" if (effect as Effect.LawSet).decreed else "law"
	if effect is Effect.Ordered:
		return "order"
	return "metric" if effect is Change.OfMetric else "" if effect is Effect.Note else effect.get("kind")


## What an answer says of the metrics, metric -> delta.
static func promised(effects: String) -> Dictionary:
	var out := {}
	for raw: String in effects.split(";", false):
		var p := raw.strip_edges().split(":")
		var metric := "treasury" if p[0] == "gold" else ArmyTraining.FIGURE if p[0] == "training" else p[1] if p[0] == "metric" else p[1].trim_prefix("metrics.") if p[0] == "world" else ""
		if metric != "":
			out[metric] = float(out.get(metric, 0.0)) + float(p[1] if p[0] in ["gold", "training"] else p[2])
	return out
