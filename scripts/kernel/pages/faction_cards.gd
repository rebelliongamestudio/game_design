class_name FactionCards
extends RefCounted
## A faction's page in the LEFT column (docs/design/COUNCIL_SYSTEM.md, "Factions"), a FactCard
## of kind "faction". It says what the king knows and nothing
## else: the stage he was last told of, the members he sees, a strength counted without the
## others, and a log with neither them nor a secret stage in it. DEV MODE writes the truth beside it (DevTruth).
## Read only.

const __HEADLINES: Dictionary[String, String] = {Faction.Line.JOIN: "card.faction.log.join", Faction.Line.LEAVE: "card.faction.log.leave",
	Faction.Line.COMMIT: "card.faction.log.commit", Faction.Line.FOUND: "card.faction.log.found", Faction.Line.OVER: "card.faction.log.over"}


## The page; null for a faction the king was never told of, but in DEV MODE. One that is over keeps its log.
static func card(repo: DataRepository, state: GameState, faction: String) -> FactCard:
	if not state.realm.factions.has(faction) or not repo.factions.has(faction) \
			or (state.realm.factions[faction].told == "" and not DevMode.on):
		return null
	var rule := repo.factions[faction]
	var title := Msg.make("card.faction", {"faction": rule.named()})
	var leader: Character = state.people.characters[FactionSystem.leader_of(repo, state, faction)]
	var page := FactCard.new("faction", faction, title, repo.resolve_realm("player_realm"), leader.display_name)
	page.house = leader.family_name
	page.ask = Msg.make("card.ask.what_known", {"name": title})
	if FactionSystem.stands(state, faction) and state.realm.factions[faction].told == "":
		page.say("faction_stage", Msg.make("dev.faction.never_told"))
	elif FactionSystem.stands(state, faction):
		__say_standing(page, repo, state)
		page.actions = FactionOrders.offers(repo, state, faction)
	else:
		page.say("faction_stage", Msg.make("card.faction.over"))
	DevTruth.say_on(page, DevTruth.of_faction(repo, state, faction) + DevTruth.of_members(repo, state, faction))
	__tell_log(page, repo, state)
	ActionSystem.check_offers(page.actions, repo, state)
	return page


## Its stage; the war with it once it has taken up arms, before that what it may come to; and who stands in it.
static func __say_standing(page: FactCard, repo: DataRepository, state: GameState) -> void:
	var faction := page.code
	page.say("faction_stage", repo.faction_stages[state.realm.factions[faction].told].named())
	if state.realm.factions[faction].told == FactionStage.OPEN_REVOLT and (RevoltReport.is_open(state, faction) or RevoltReport.is_over(state, faction)):
		__say_war(page, repo, state)
	else:
		__say_terms(page, repo, state)
	for who: String in __by_weight(repo, state, faction):
		page.say("faction_member", __member(repo, state, faction, who))


## The war with it: who rose and with what, how it is won and lost, and until when; once it is over, how it ended.
static func __say_war(page: FactCard, repo: DataRepository, state: GameState) -> void:
	if not state.realm.revolt.is_open():
		page.say("revolt_over", Msg.make("letter.text.revolt_" + state.realm.revolt.verdict))
		page.say("revolt_why", state.realm.revolt.reason)
		return
	page.say("revolt_houses", RevoltReport.houses(state))
	page.say("revolt_land", RevoltReport.land(repo, state))
	page.say("revolt_men", RevoltReport.men(state))
	page.say("revolt_until", RevoltReport.until(repo, state))
	for way in RevoltReport.ways(repo, state, Revolt.WON):
		page.say("revolt_win", way)
	for way in RevoltReport.ways(repo, state, Revolt.LOST):
		page.say("revolt_lose", way)


## What it may come to, what it asks, how strong it is, and what the king's own answers gave it or took from it.
static func __say_terms(page: FactCard, repo: DataRepository, state: GameState) -> void:
	var faction := page.code
	var next := FactionSystem.next_known(repo, state, faction)
	if not next.is_empty():
		page.say("faction_next", next)
	page.say("faction_asks", __asks(repo, state, faction))
	page.say("faction_strength", __strength(repo, state, faction))
	for given in FactionCourse.leverage_of(repo, state, faction):
		page.say("faction_helped" if given.power > 0 else "faction_hurt", given.named())


static func __asks(repo: DataRepository, state: GameState, faction: String) -> Dictionary:
	if not FactionOrders.is_open(repo, state, faction):
		return Msg.make("card.faction.asks_unheard")
	var asked := FactionOrders.demand(repo, state, faction)
	return Msg.make("card.faction.asks_nothing") if asked == null \
		else Msg.make("card.faction.asks", {"law_label": asked.law, "value_word": asked.value})


## What the strength he can see is enough for, by the stage he was told of.
static func __strength(repo: DataRepository, state: GameState, faction: String) -> Dictionary:
	var power := FactionCourse.known_power(repo, state, faction)
	if not repo.faction_stages[state.realm.factions[faction].told].borne_by(power):
		return Msg.make("card.faction.too_weak")
	var next := FactionSystem.stage_after(repo, faction, state.realm.factions[faction].told)
	return Msg.make("card.faction.may_go_further") if next != null and next.borne_by(power) \
		else Msg.make("card.faction.holds")


## The members the king sees: the leader, then those who bring most as far as they will go.
static func __by_weight(repo: DataRepository, state: GameState, faction: String) -> Array:
	var f := state.realm.factions[faction]
	var leader := FactionSystem.leader_of(repo, state, faction)
	var ids: Array = f.member_ids().filter(func(who: String) -> bool: return not f.members[who].hidden)
	var brings := {}
	for who: String in ids:
		brings[who] = 1 << 30 if who == leader else f.members[who].commitment * (FactionCourse.weight_of(repo, state, who)
			+ FactionCourse.men_of(repo, state, (state.people.characters[who] as Character).family_name))
	ids.sort_custom(func(a: String, b: String) -> bool:
		return int(brings[a]) > int(brings[b]) if brings[a] != brings[b] else a < b)
	return ids


## How far he will go, where that is heading, and the two feelings that move it.
static func __member(repo: DataRepository, state: GameState, faction: String, who: String) -> Dictionary:
	var leader := FactionSystem.leader_of(repo, state, faction)
	var goes := state.realm.factions[faction].members[who].commitment
	var resolve := FactionSystem.resolve_of(state, who, leader)
	var words := {"character": who, "goes": Msg.make(__band(repo, goes)),
		"heading": Msg.make("card.faction.rising" if resolve > goes else "card.faction.cooling" if resolve < goes else "card.faction.steady"),
		"opinion_signed": int((state.people.characters[who] as Character).opinion)}
	if who == leader:
		return Msg.make("card.faction.leader", words)
	words["character_to"] = leader
	words["tie_signed"] = int(Tie.feeling(state, who, leader))
	return Msg.make("card.faction.member", words)


static func __band(repo: DataRepository, commitment: int) -> String:
	if commitment < int(repo.bal("faction_band_wavering")):
		return "card.faction.wavering"
	if commitment < int(repo.bal("faction_moderate_commitment")):
		return "card.faction.moderate"
	return "card.faction.determined" if commitment < int(repo.bal("faction_band_sworn")) else "card.faction.sworn"


## The newest faction_card_max_log lines of its log that the king knows of, newest first,
## each a row named by what happened.
static func __tell_log(page: FactCard, repo: DataRepository, state: GameState) -> void:
	var lines := DevTruth.log_of(repo, state, page.code)
	lines.reverse()
	for line in lines.slice(0, int(repo.bal("faction_card_max_log"))):
		page.tell(line.said(), Calendar.month(line.row.tick))


## The factions a page may say `who` stands in: those the king knows of, in DEV MODE all.
static func shown_of(repo: DataRepository, state: GameState, who: String) -> Array:
	return FactionSystem.all_of(state, who).filter(func(faction: String) -> bool: return repo.factions.has(faction)) \
		if DevMode.on else FactionSystem.known_of(repo, state, who)


## A line of a faction's log, by what happened.
static func log_line(e: Faction.Line) -> Dictionary:
	var headline: String = __HEADLINES.get(e.kind, "")
	if e.kind == Faction.Line.STAGE:
		headline = "card.faction.log.further" if e.delta > 0 else "card.faction.log.back"
	return Msg.make(headline, {"character": e.who, "change_signed": e.delta, "reason": e.reason})
