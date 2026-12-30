class_name Punishments
extends RefCounted
## Whom the king holds, whom he could take off the court, and what that would cost him (COUNCIL_SYSTEM.md, "Arrest
## and exile"). The orders are PunishOrder and FreeOrder.

const ORDER := "CHARACTER_PUNISH"
const FREE := "CHARACTER_FREE"
const REPRIMAND := "reprimand"   ## what an order that names no mode means
const IMPRISON := "imprison"
const EXILE := "exile"
const MODES: Array[String] = [REPRIMAND, IMPRISON, EXILE]
const __BY_BLOOD: Array[String] = ["kin", "marriage"]
const __PLOT := "conspiracy"     # from this stage on, to stand in a faction is a crime


## What taking `who` away by `mode` (IMPRISON, EXILE) costs the crown's legitimacy (0 or less).
static func legitimacy_of(repo: DataRepository, state: GameState, who: String, mode: String) -> int:
	return int(repo.bal(mode + ("_legitimacy_proven" if is_proven(repo, state, who) else "_legitimacy")))


## Whether the king can show what he punishes `who` for: an audit caught them, he knows them to
## stand in a faction whose conspiracy has been told him, or the story gave him the proof
## (data/council/crown_proofs.csv).
static func is_proven(repo: DataRepository, state: GameState, who: String) -> bool:
	return state.caught.any(func(once: CaughtSkim) -> bool: return once.who == who) \
		or state.factions.keys().any(func(faction: String) -> bool: return __known_plotter(repo, state, faction, who)) \
		or repo.crown_proofs.any(func(proof: CrownProof) -> bool:
			return proof.person == who and TriggerDsl.evaluate(proof.requires, state, repo))


## Those at court who would hold it against the king, sorted: tied to `who` by blood or marriage,
## or of their house with a seat at the council or a part in the story (StoryPeople); not one who
## has no love for them. The rest of a house answers through its regard for the crown.
static func kin_of(repo: DataRepository, state: GameState, who: String) -> Array[String]:
	var family := (state.characters[who] as Character).family_name
	var out: Array[String] = []
	for id: String in state.characters:
		if id == who or not FactionSystem.at_kings_court(repo, state, id) or Tie.feeling(state, id, who) < 0.0:
			continue
		var tie := Tie.edge(state, id, who)
		var one := state.characters[id] as Character
		if (tie != null and tie.type in __BY_BLOOD) \
				or (family != "" and one.family_name == family and (one.seat != "" or repo.story_needs.has(id))):
			out.append(id)
	out.sort()
	return out


## The orders on `who` for their page: the cell and exile, or for one the king holds the way out.
static func offers(who: String, held: bool) -> Array[OrderOffer]:
	if held:
		return [OrderOffer.new(ActionRequest.make(FREE, {}, who), Msg.make("card.order.free"))]
	return [OrderOffer.new(ActionRequest.make(ORDER, {"mode": IMPRISON}, who), Msg.make("card.order.imprison")),
		OrderOffer.new(ActionRequest.make(ORDER, {"mode": EXILE}, who), Msg.make("card.order.exile"))]


## Whether `who` sits in the crown's cells: held, and gone from the court.
static func in_a_cell(state: GameState, who: String) -> bool:
	return (state.characters[who] as Character).is_held() and not FactionSystem.at_court(state, who)


## Everybody in the crown's cells, by id.
static func in_cells(state: GameState) -> Array[String]:
	var held: Array[String] = []
	for who: String in state.characters:
		if in_a_cell(state, who):
			held.append(who)
	held.sort()
	return held


static func __known_plotter(repo: DataRepository, state: GameState, faction: String, who: String) -> bool:
	var f := state.factions[faction]
	return f.told != "" and repo.faction_stages[f.told].rank >= repo.faction_stages[__PLOT].rank \
		and f.members.has(who) and not f.members[who].hidden
