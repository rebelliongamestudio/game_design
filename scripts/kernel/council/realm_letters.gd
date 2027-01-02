class_name RealmLetters
extends RefCounted
## The letters of the council's affairs: a decree sent and how far it reached, a faction's stage, a revolt from its
## first day to its last. LawDecrees, FactionCourse and Revolts file them.


## The chancery's letter as a decree is sealed: the law, its value and how
## many couriers carry it (`last_days`, when known: the longest ride).
static func _law_decree(repo: DataRepository, state: GameState, law: String, couriers: int,
		last_days: int = -1) -> Missive:
	var value := LawSystem.decreed(repo, state, law)
	var facts: Array[Missive.Fact] = [Missive.Said.new("decree", Msg.make("letter.label.decree"), __law_said(repo, law, value)),
		Missive.Exact.new("couriers", Msg.make("letter.label.couriers"), couriers)]
	if last_days >= 0:
		facts.append(Missive.Exact.new("last_days", Msg.make("letter.label.last_days"), last_days))
	return Missive.new("law", "truth", state.absolute_day(), MapManors.home_target(repo, state),
		Msg.make("letter.title.decree_sent", {"law_label": law}), facts)


## The chancery's letter when the decree's last courier is home or lost:
## "reached X of Y places in N days", and the places it has not (`not_reached`, their labels).
static func _law_reach(repo: DataRepository, state: GameState, law: String, reached: int, total: int,
		days: int, not_reached: Array[String]) -> Missive:
	var value := LawSystem.decreed(repo, state, law)
	var facts: Array[Missive.Fact] = [Missive.Said.new("decree", Msg.make("letter.label.decree"), __law_said(repo, law, value)),
		Missive.Exact.new("reached", Msg.make("letter.label.reached"), reached),
		Missive.Exact.new("total", Msg.make("letter.label.total"), total),
		Missive.Exact.new("days", Msg.make("letter.label.days"), days)]
	if not not_reached.is_empty():
		facts.append(Missive.Said.new("not_reached", Msg.make("letter.label.not_reached"), Msg.make("letter.places", {"items": not_reached})))
	var title := Msg.make("letter.title.decree_in_force", {"law_label": law})
	if reached < total:
		title = Msg.make("letter.title.decree_reached", {"reached": reached, "total": total, "law_label": law})
	return Missive.new("law", "truth", state.absolute_day(), MapManors.home_target(repo, state), title, facts)


## "<law>: <value>", as a message (the letter's screen words it).
static func __law_said(_repo: DataRepository, law: String, value: String) -> Dictionary:
	return Msg.make("law.said", {"law_label": law, "value_word": value})


## A faction's stage (FactionSystem): where it stands, those of its members the king
## can see, what each of their houses keeps from the crown, and, where it may go further, how it does and from when. About the faction.
static func _faction_stage(repo: DataRepository, state: GameState, faction: String) -> Missive:
	var f := state.realm.factions[faction]
	var seen: Array = f.member_ids().filter(func(who: String) -> bool: return not f.members[who].hidden)
	var facts: Array[Missive.Fact] = [Missive.Said.new("stage", Msg.make("letter.label.faction_stage"), repo.faction_stages[f.stage].named()),
		Missive.Said.new("members", Msg.make("letter.label.faction_members"), Msg.make("words.items",
			{"items": seen.map(func(who: String) -> Dictionary: return Msg.make("letter.text.faction_member", {"character": who}))}))]
	var in_arms: Array[String] = []
	if state.realm.revolt != null and state.realm.revolt.is_open() and state.realm.revolt.faction == faction:
		in_arms = state.realm.revolt.houses
	var obstructing := FactionSystem.obstructing(repo, state)
	for family: String in obstructing:
		if family in in_arms:
			continue   # there is nothing left that it only holds back
		var how := obstructing[family]
		@warning_ignore("integer_division")  # whole per cent
		var said := {"percent": how.dues_withheld_permille / 10}
		facts.append(Missive.Said.new("obstructs@" + family, Msg.make("letter.label.faction_obstructs", {"house": family}),
			Msg.make("letter.text.faction_lays_aside" if how.lays_decrees_aside else "letter.text.faction_slow", said)))
	var next := FactionSystem.next_known(repo, state, faction)
	if not next.is_empty():
		facts.append(Missive.Said.new("next", Msg.make("letter.label.faction_next"), next))
	return Missive.new("faction", "truth", state.absolute_day(), MapTarget.faction(faction),
		Msg.make("letter.title.faction", {"faction": repo.factions[faction].named()}), facts)


## How the revolt ended and why (Revolts._end). About the faction.
static func _revolt_over(repo: DataRepository, state: GameState) -> Missive:
	var facts: Array[Missive.Fact] = [
		Missive.Said.new("verdict", Msg.make("letter.label.revolt_over"), Msg.make("letter.text.revolt_" + state.realm.revolt.verdict)),
		Missive.Said.new("reason", Msg.make("letter.label.revolt_why"), state.realm.revolt.reason)]
	return Missive.new("faction", "truth", state.absolute_day(), MapTarget.faction(state.realm.revolt.faction),
		Msg.make("letter.title.revolt_over", {"faction": repo.factions[state.realm.revolt.faction].named()}), facts)


## Whether `letter` tells that a revolt is over.
static func tells_the_wars_end(letter: Missive) -> bool:
	return Msg.key_of(letter.title) == "letter.title.revolt_over"


## The realm waits `days` more for the king to have a success against the rebels, and what would be one
## (RevoltClock). About the faction.
static func _revolt_drags_on(repo: DataRepository, state: GameState, days: int) -> Missive:
	var facts: Array[Missive.Fact] = [
		Missive.Said.new("until", Msg.make("letter.label.revolt_until"), Calendar.date_of_day(state.absolute_day() + days)),
		Missive.Said.new("needs", Msg.make("letter.label.revolt_needs"), Msg.make("letter.text.revolt_needs"))]
	return Missive.new("faction", "truth", state.absolute_day(), MapTarget.faction(state.realm.revolt.faction),
		Msg.make("letter.title.revolt_drags_on", {"faction": repo.factions[state.realm.revolt.faction].named()}), facts)


## The king lets `who` go, whom he held against a `faction` that is no more (RevoltHostage). About the faction.
static func _kin_let_go(repo: DataRepository, state: GameState, faction: String, who: String) -> Missive:
	var facts: Array[Missive.Fact] = [
		Missive.Said.new("let_go", Msg.make("letter.label.kin_let_go"), Msg.make("letter.text.kin_let_go", {"character": who}))]
	return Missive.new("faction", "truth", state.absolute_day(), MapTarget.faction(faction),
		Msg.make("letter.title.kin_let_go", {"character": who}), facts)


## The king's regiments that stand `beside` rebels on the day they rise (Revolts): those that `parted`
## from them, and to which day those rebels let them go, and those that still stand there.
static func _beside_rebels(repo: DataRepository, state: GameState, beside: Array, parted: Array[String], until: int) -> Array[Missive.Fact]:
	var said := func(codes: Array) -> Array:
		return codes.map(func(code: String) -> Dictionary: return Msg.make("letter.text.regiment_at", {"regiment": code,
			"place": MapManors.place_label(repo, state, MapCoords.metres_to_pack(repo, state.force.regiments[code].at()))}))
	var out: Array[Missive.Fact] = []
	if not parted.is_empty():
		out.append(Missive.Said.new("beside_parted", Msg.make("letter.label.beside_parted"),
			Msg.make("letter.text.beside_parted", {"items": said.call(parted), "date": Calendar.date_of_day(until)})))
	var still := beside.filter(func(code: String) -> bool: return not code in parted)
	if not still.is_empty():
		out.append(Missive.Said.new("beside_still", Msg.make("letter.label.beside_still"),
			Msg.make("letter.text.beside_still", {"items": said.call(still)})))
	return out
