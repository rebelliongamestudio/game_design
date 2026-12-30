class_name TriggerDsl
extends RefCounted
## Deterministic trigger evaluator for events.csv, a choice's `requires` and
## a chapter branch's rule. No RNG.
##
## An expression is clauses joined by `&`; a clause may be negated with a
## leading `!`. `always` is true, `never` is false — a chapter beat is fired
## off its chain, never sampled, and says so in its own trigger column.

## One figure of the realm held against a line: the clause `<metric>>n` or `<metric><n`.
class MetricLine extends RefCounted:
	var metric := ""
	## Whether the figure must stand above the line; below it otherwise.
	var above := true
	var bound := 0.0

	## `figures` (metric -> figure) stands before the realm's own of today.
	func now(state: GameState, data: DataRepository, figures: Dictionary[String, float] = {}) -> float:
		return figures[metric] if figures.has(metric) else RealmFigures.now(data, state, metric)

	## Whether the figure stands on the right side of the line.
	func holds(state: GameState, data: DataRepository, figures: Dictionary[String, float] = {}) -> bool:
		return now(state, data, figures) > bound if above else now(state, data, figures) < bound


## The clause as a MetricLine, null when it asks something else.
static func metric_line(clause: String) -> MetricLine:
	var c := clause.strip_edges()
	var sign_at := maxi(c.find(">"), c.find("<"))
	if sign_at <= 0 or "=" in c:
		return null
	var out := MetricLine.new()
	out.metric = c.substr(0, sign_at)
	out.above = c[sign_at] == ">"
	out.bound = float(c.substr(sign_at + 1))
	return out


## `figures` (metric -> figure): what a metric's line is held against in place of the realm's figure
## of today (Bond._figures_for).
static func evaluate(expr: String, state: GameState, data: DataRepository,
		figures: Dictionary[String, float] = {}) -> bool:
	var e := expr.strip_edges()
	if e == "always":
		return true
	if e == "never":
		return false
	for clause in e.split("&"):
		var c := clause.strip_edges()
		if c.begins_with("!"):
			if __clause(c.substr(1).strip_edges(), state, data, figures):
				return false
		elif not __clause(c, state, data, figures):
			return false
	return true

static func __clause(c: String, state: GameState, data: DataRepository, figures: Dictionary[String, float]) -> bool:
	if c == "always":
		return true
	if c == "never":
		return false
	if c == "host_hungry":
		return ArmyStores.any_hungry(data, state)
	if c == "in_debt":
		# a loan its lender may call in (EV-18): one in default is past that
		return CrownLoans.to_call(state) != null
	if c == "loan_payable":
		var called := CrownLoans.to_call(state)
		return called != null and Msg.is_ok(CrownLoans.repay_refusal(data, state, called.id))
	if c == "loan_renewable":
		return CrownLoans.renewable(data, state, CrownLoans.to_call(state))
	if c == "faction_scene_waits":
		return FactionCourse._scene_waits(data, state, true)
	if c.begins_with("season="):
		return state.season() == c.substr(7)
	if c.begins_with("year>="):
		return state.year() >= int(c.substr(6))
	if c.begins_with("trait_at_court="):
		var t := c.substr(15)
		var present: Dictionary = {"you": true}
		for id: String in state.people.council.values():
			present[id] = true
		var ids: Array = present.keys()
		ids.sort()
		for id: String in ids:
			var person: Character = state.people.characters.get(id) as Character
			if person != null and t in person.traits:
				return true
		return false
	if c.begins_with("trait_of="):
		# trait_of=<seat or character id>:<trait> — ONE person's trait, which
		# is what a branch on "is your spymaster ambitious" actually asks.
		# An empty seat or an unknown id is false, never an error: a council
		# seat can be vacant and the chapter still has to go somewhere.
		var parts := c.substr(9).split(":")
		if parts.size() != 2:
			push_error("TriggerDsl: trait_of needs <who>:<trait>: " + c)
			return false
		var who := __resolve(String(parts[0]), state)
		if who == "":
			return false
		return String(parts[1]) in state.people.characters[who].traits
	if c.begins_with("seat_filled="):
		return state.people.council.has(c.substr(12))
	if c.begins_with("holds="):
		# holds=<seat>:<character id>: that very person sits there, for a scene that
		# means the person and not whoever has the seat
		return state.people.council.get(c.substr(6).get_slice(":", 0), "") == c.get_slice(":", 1)
	if c.begins_with("held="):
		# held=<character id>: the crown holds that person, in a cell or at court
		var prisoner: Character = state.people.characters.get(c.substr(5))
		return prisoner != null and prisoner.is_held()
	if c.begins_with("opinion>="):
		# opinion>=<seat or character id>:<n> — what that person thinks of the
		# king; false for an empty seat
		var asks := c.substr(9).split(":")
		var whose := __resolve(asks[0], state)
		return asks.size() == 2 and whose != "" and state.people.characters[whose].opinion >= int(asks[1])
	if c.begins_with("promises_kept="):
		# promises_kept=<seat or character id> — the king has broken no promise to
		# that person; one that is not due yet breaks nothing
		var promised := __resolve(c.substr(14), state)
		return promised != "" and not state.court.promises.any(func(p: RoyalPromise) -> bool:
			return p.to == promised and p.is_broken())
	if c.begins_with("faction_spent="):
		# faction_spent=<faction> — it stands in name only (FactionSystem.spent)
		return FactionSystem.spent(data, state, c.substr(14))
	if c.begins_with("faction_seen="):
		# faction_seen=<faction>:<character id> — the king has seen that person in it,
		# who may have left it since
		return FactionSystem.was_seen(state, c.substr(13).get_slice(":", 0), c.get_slice(":", 1))
	if c.begins_with("faction_left="):
		# faction_left=<faction>:<character id> — that person was bought out of it, or left
		# it by an answer of the king's, and is not back
		var once_in: Faction = state.realm.factions.get(c.substr(13).get_slice(":", 0))
		return once_in != null and c.get_slice(":", 1) in once_in.left
	if c.begins_with("action_since="):
		var parts2 := c.substr(13).split(":")
		var last := state.court.event_state._last_action(parts2[0])
		return last >= state.tick - int(parts2[1])
	if c.begins_with("at_court="):
		# at_court=<character id> — that person lives and has not left the court
		return FactionSystem.at_court(state, c.substr(9))
	if c.begins_with("flag="):
		# flag=<flag>, flag=<flag>|<flag> — it stands, or one of them does
		return Array(c.substr(5).split("|")).any(func(flag: String) -> bool: return flag in state.court.event_state.flags)
	if c.begins_with("heard="):
		# heard=<event>|<event> — the king has answered one of these scenes
		return Array(c.substr(6).split("|")).any(func(id: String) -> bool: return EventState.has_heard(state, id))
	if c.begins_with("faction_told="):
		# faction_told=<faction>:<stage> — the stage the king was last told of, whatever it
		# has come to since
		var heard_of: Faction = state.realm.factions.get(c.substr(13).get_slice(":", 0))
		return heard_of != null and heard_of.told == c.get_slice(":", 1)
	if c.begins_with("faction>="):
		# faction>=<faction>:<stage> — it stands, at that stage or past it
		var reached := c.substr(9).split(":")
		if reached.size() != 2 or not data.faction_stages.has(reached[1]):
			push_error("TriggerDsl: no such stage: " + c)
			return false
		return FactionSystem.stands(state, reached[0]) \
			and data.faction_stages[state.realm.factions[reached[0]].stage].rank >= data.faction_stages[reached[1]].rank
	if c.begins_with("arc="):
		# arc=<arc>:<outcome> — how one of the chapter's stories ended
		var ended := c.substr(4).split(":")
		return ended.size() == 2 and ended[1] != "" and ChapterArcs.outcome_of(state, ended[0]) == ended[1]
	if c.begins_with("law=") or c.begins_with("law>="):
		# law=<code>:<value>, law>=<code>:<value> — what the crown has decreed
		# (LawSystem.decreed), whether or not its couriers have arrived; `>=`
		# compares numbers (LawSystem.as_number)
		var asked := c.get_slice("=", 1).split(":")
		if asked.size() != 2 or not LawSystem.allowed(data, asked[0], asked[1]):
			push_error("TriggerDsl: no such law or value: " + c)
			return false
		var stands := LawSystem.decreed(data, state, asked[0])
		if c.begins_with("law="):
			return stands == asked[1]
		return LawSystem.as_number(data, asked[0], stands) >= LawSystem.as_number(data, asked[0], asked[1])
	if c.begins_with("host_beaten="):
		# host_beaten=<host role>: the crown beat a raid host of that role; in every
		# clause of a host role, "main|reserve" asks about both
		return EnemyAi.beaten(data, state, c.substr(12))
	if c.begins_with("host_plunder="):
		# host_plunder=<host role>:<gold>: its hosts carry at least that much
		var want := c.substr(13).split(":")
		return want.size() == 2 and EnemyAi.plunder_of(data, state, want[0]) >= int(want[1])
	if c.begins_with("host_came_on="):
		# host_came_on=<host role>: one of them fought, besieged or raided
		return EnemyHost.hosts_in(data, state, c.substr(13)).any(func(h: String) -> bool:
			return HostMemory.came_on(state, h))
	if c.begins_with("host_out="):
		# host_out=<host role>: one of them crossed the border and is not gone
		return EnemyHost.hosts_in(data, state, c.substr(9)).any(func(h: String) -> bool:
			return state.force.hosts[h].mode != EnemyHost.MODE_ASSEMBLE and not WarBeats._gone(data, state, h))
	if c.begins_with("town_lost="):
		# town_lost=<host role>: one of them took a town of the crown's, held still or not
		var takers := EnemyHost.hosts_in(data, state, c.substr(10))
		return TownTake.losses(state).any(func(l: TownTake.Loss) -> bool: return l.host in takers)
	if c.begins_with("town_held="):
		# town_held=<host role>: a town one of them took is still the enemy's, held or his for good (TownPasses)
		var holders := EnemyHost.hosts_in(data, state, c.substr(10))
		return state.land.occupied_towns().any(func(town: String) -> bool: return state.land.occupation_of(town).host in holders) \
			or TownTake.losses(state).any(func(l: TownTake.Loss) -> bool:
				return l.host in holders and MapOwnership.town_holder(data, state, l.town) == SiegeSystem.kingdom_of(data, state, l.host))
	if c.begins_with("field_held_by="):
		# field_held_by=<character id>:<host role>: that person led the crown on a
		# field one of them left
		var led := c.substr(14).split(":")
		return led.size() == 2 and EnemyHost.hosts_in(data, state, led[1]).any(func(h: String) -> bool:
			return HostMemory.left_a_field_to(state, h, led[0]))
	if c.begins_with("faction_was="):
		# faction_was=<faction>:<stage> — the stage it stood at before the one it stands at now
		return FactionCourse._stage_before(data, state, c.substr(12).get_slice(":", 0)) == c.get_slice(":", 1)
	if c == "works_begun":
		# a mill or a granary stands on the crown's grain land or is under way
		return StoryWorks.site(data, state).building != ""
	if c == "works_going_up":
		# the story's mill or granary is begun and does not stand yet
		var going := StoryWorks.site(data, state)
		return going.building != "" and not going.stands
	if c.begins_with("men_to_send="):
		# men_to_send=<arm> — a regiment of that arm takes the king's orders and is not at the works
		var ready := StoryWorks.nearest(data, state, c.substr(12))
		return ready != "" and not ready in StoryWorks._men_there(data, state)
	if c == "men_bound":
		# men_bound — a regiment of the king's stands by the works, marches there or has the order on its way
		return StoryWorks._men_bound(data, state)
	if c == "men_can_camp":
		# men_can_camp — the first of those by the works can make a camp where they stand
		var there := StoryWorks._first_there(data, state)
		return there != "" and Msg.is_ok(CampOrders.pitch_refusal(data, state, there))
	if c == "men_at_works" or c.begins_with("men_at_works="):
		# men_at_works[=<arm>] — a regiment of the king's, of that arm, stands by the story's works
		return not StoryWorks._men_there(data, state, c.trim_prefix("men_at_works").trim_prefix("=")).is_empty()
	if c.begins_with("grain_works>="):
		# grain_works>=<n> — so many mills and granaries stand on the crown's grain manors
		return ManorBuildings.grain_works(data, state) >= int(c.substr(13))
	if c.begins_with("dead="):
		# dead=<character id>
		return MilitaryIndex.is_dead(state, c.substr(5))
	if c.begins_with("revolt="):
		# revolt=<faction>:<open|won|lost|terms>[:<months>] — it is in arms, or its war
		# ended so, and that for so many months at least
		var war := c.substr(7).split(":")
		if war.size() < 2 or not war[1] in ["open", Revolt.WON, Revolt.LOST, Revolt.TERMS]:
			push_error("TriggerDsl: no such end of a revolt: " + c)
			return false
		return Revolts._stands(state, war[0], war[1], int(war[2]) if war.size() > 2 else 0)
	if c.begins_with("revolt_due="):
		# revolt_due=<won|lost> — the war still fought ends so tonight, as things stand
		var due := Revolts._due_end(data, state)
		return due != null and due.verdict == c.substr(11)
	if c == "rebels_in_arms":
		return Revolts._is_in_arms(data, state)
	if c == "rebels_beaten":
		return Revolts._is_beaten(state)
	if c.begins_with("rebel_houses>="):
		return Revolts._houses_in_arms(state) >= int(c.substr(14))
	if c == "realm_waits_no_longer":
		return state.realm.revolt != null and RevoltClock._days_left(data, state) <= 0
	if c == "rebels_hold=capital":
		var capital := data.capital_of(data.resolve_realm("player_realm"))
		return capital != null and capital.code in Revolts._towns_taken(data, state, 0)
	if c.begins_with("rebels_hold>="):
		# rebels_hold>=<n>[:<days>] — so many towns taken from the crown, each held so long
		var many := c.substr(13).split(":")
		return Revolts._towns_taken(data, state, int(many[1]) if many.size() > 1 else 0).size() >= int(many[0])
	if c.begins_with("crown_holds="):
		# crown_holds=<seat|chief_towns>[:<days>] — the rebels' seat, or the chief town of
		# every province that rose, taken by the crown and each held so long
		var what := c.substr(12).split(":")
		var for_days := int(what[1]) if what.size() > 1 else 0
		if what[0] == "seat":
			return Revolts._seat_is_taken(data, state, for_days)
		if what[0] == "chief_towns":
			return Revolts._chief_towns_are_taken(data, state, for_days)
	if c.begins_with("faction_in="):
		# faction_in=<faction>:<character id> — that person stands in it now, for all to see
		var joined: Faction = state.realm.factions.get(c.substr(11).get_slice(":", 0))
		var person_in := c.get_slice(":", 1)
		return joined != null and joined.stands() and joined.members.has(person_in) and not joined.members[person_in].hidden
	var line := metric_line(c)
	if line != null:
		return line.holds(state, data, figures)
	push_error("TriggerDsl: unknown clause: " + c)
	return false

## A seat code or a character id, resolved the same way EventEffects resolves
## an opinion op's target — one rule for who a row means.
static func __resolve(key: String, state: GameState) -> String:
	if state.people.characters.has(key):
		return key
	if state.people.council.has(key):
		return String(state.people.council[key])
	return ""
