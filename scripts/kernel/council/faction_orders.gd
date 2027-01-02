class_name FactionOrders
extends RefCounted
## The king's orders against a faction (COUNCIL_SYSTEM.md, "Factions"): FACTION_NEGOTIATE gives
## it what it demands, all or half of the way, and FACTION_SPLIT buys one of its members.
## What the pages, the letters and the council ask of them stands here, the orders themselves in NegotiateOrder and
## SplitOrder. No random number: the price or the refusal says why. Rows: data/council/faction_demands.csv; figures: the `faction_concede_*`,
## `faction_split_*` and `faction_moderate_commitment` rows of data/council/balance.csv.

const NEGOTIATE := "FACTION_NEGOTIATE"
const SPLIT := "FACTION_SPLIT"
const ALL := "all"
const PART := "part"
const __PRICE_STEP := 10   # a price is a round sum


## What a faction asks for now: a law, the value it wants it at, and the value half of the way
## there, "" where there is no half.
class Demand extends RefCounted:
	var law := ""
	var value := ""
	var half := ""

	## The value the king gives on `terms`, ALL or PART.
	func granted(terms: String) -> String:
		return value if terms == ALL else half


## The faction `named` by its id or its label; "" for none that stands and the king knows of.
static func find(repo: DataRepository, state: GameState, named: String) -> String:
	var want := named.strip_edges().to_lower()
	for faction: String in state.realm.factions:
		if FactionSystem.stands(state, faction) and repo.factions.has(faction) and __known(state.realm.factions[faction]) \
				and want in [faction, repo.factions[faction].label.to_lower()]:
			return faction
	return ""


## Whether the king has heard what the faction wants, so that he can deal with it and with
## its members (`bargain_after` in factions.csv, the stage whose beat says so). Never with one that has
## taken up arms, nor after its war while it stands at that stage or has won the crown: the peace settles them, not an offer.
static func is_open(repo: DataRepository, state: GameState, faction: String) -> bool:
	return FactionSystem.stands(state, faction) and not __has_risen(state, faction) \
		and state.realm.factions[faction].heard.has(repo.factions[faction].bargain_after)


## What the faction asks for: its first demand that is not met; null when it has them all.
static func demand(repo: DataRepository, state: GameState, faction: String) -> Demand:
	for wanted in repo.faction_demands:
		if wanted.faction_id == faction and TriggerDsl.evaluate(wanted.unmet, state, repo):
			var asked := Demand.new()
			asked.law = wanted.law
			asked.value = wanted.value
			asked.half = __half(repo, state, asked)
			return asked
	return null


## The decree that `params` of a valid FACTION_NEGOTIATE sends: {law, value}, LAW_SET's params.
static func decree_params(repo: DataRepository, state: GameState, params: Dictionary) -> Dictionary:
	var asked := demand(repo, state, find(repo, state, str(params["faction"])))
	return {"law": asked.law, "value": asked.granted(String(params["terms"]))}


## Why FACTION_SPLIT is refused, Msg.ok() when it may be given. A member the king does not see
## is refused in the words for one who is none.
static func split_refusal(repo: DataRepository, state: GameState, params: Dictionary) -> Dictionary:
	var faction := find(repo, state, str(params.get("faction", "")))
	var shut := deal_refusal(repo, state, faction, str(params.get("faction", "")))
	if not Msg.is_ok(shut):
		return shut
	var who := str(params.get("character", ""))
	var f := state.realm.factions[faction]
	if not f.members.has(who) or f.members[who].hidden:
		return Msg.make("order.refused.faction_not_member", {"character": who, "faction": repo.factions[faction].named()})
	if who == FactionSystem.leader_of(repo, state, faction):
		return Msg.make("order.refused.faction_leader", {"character": who, "faction": repo.factions[faction].named()})
	if not is_moderate(repo, f.members[who]):
		return Msg.make("order.refused.faction_not_for_sale", {"character": who})
	return Msg.ok()


## What it costs to buy the member: a sum for asking him at all, and gold for each point he
## brings the faction, as far as he will go for it. His house's men count where nobody else of
## the house stands in it: else they stay.
static func price_of(repo: DataRepository, state: GameState, faction: String, who: String) -> int:
	var f := state.realm.factions[faction]
	var family := (state.people.characters[who] as Character).family_name
	var points := FactionCourse.weight_of(repo, state, who)
	if not f.member_ids().any(func(id: String) -> bool:
			return id != who and (state.people.characters[id] as Character).family_name == family):
		points += FactionCourse.men_of(repo, state, family)
	var gold := repo.bal("faction_split_base_gold") \
		+ points * f.members[who].commitment * repo.bal("faction_split_gold_per_point") / 100.0
	return ceili(gold / __PRICE_STEP) * __PRICE_STEP


## The orders the king has against the faction now, refused ones too, unchecked.
## Half of the demand only where there is a half; a member only where he sees him.
static func offers(repo: DataRepository, state: GameState, faction: String) -> Array[OrderOffer]:
	var out: Array[OrderOffer] = []
	if not is_open(repo, state, faction):
		return out
	var asked := demand(repo, state, faction)
	if asked != null:
		out.append(__concession(faction, asked, ALL))
		if asked.half != "":
			out.append(__concession(faction, asked, PART))
	for who: String in state.realm.factions[faction].member_ids():
		if who != FactionSystem.leader_of(repo, state, faction) and not state.realm.factions[faction].members[who].hidden:
			out.append(split_offer(repo, state, faction, who))
	return out


## The order to buy one member, with its price.
static func split_offer(repo: DataRepository, state: GameState, faction: String, who: String) -> OrderOffer:
	return OrderOffer.make(SPLIT, {"faction": faction, "character": who},
		Msg.make("card.order.faction_split", {"character_upper": who,
			"gold": Msg.grouped(price_of(repo, state, faction, who))}))


## The members of a house whom the king sees in a faction he can deal with, but its leader:
## [[faction, id]], by faction and id.
static func of_house(repo: DataRepository, state: GameState, family: String) -> Array:
	var out: Array = []
	var ids: Array = state.realm.factions.keys()
	ids.sort()
	for faction: String in ids:
		if not is_open(repo, state, faction):
			continue
		for who: String in state.realm.factions[faction].member_ids():
			if (state.people.characters[who] as Character).family_name == family and who != FactionSystem.leader_of(repo, state, faction) \
					and not state.realm.factions[faction].members[who].hidden:
				out.append([faction, who])
	return out


static func __concession(faction: String, asked: Demand, terms: String) -> OrderOffer:
	return OrderOffer.make(NEGOTIATE, {"faction": faction, "terms": terms},
		Msg.make("card.order.faction_all" if terms == ALL else "card.order.faction_part",
			{"law_label_upper": asked.law, "value_word_upper": asked.granted(terms)}))


## Half of the way to a range law's value, never more than half; a choice and a last step have none.
static func __half(repo: DataRepository, state: GameState, asked: Demand) -> String:
	if not LawRule.def(repo, asked.law).is_range():
		return ""
	var now := int(LawSystem.decreed(repo, state, asked.law))
	@warning_ignore("integer_division")  # whole steps
	var step := (int(asked.value) - now) / 2
	return str(now + step) if step != 0 else ""


## Why the king cannot deal with the faction at all, Msg.ok() when he can; `named` is what he called it.
static func deal_refusal(repo: DataRepository, state: GameState, faction: String, named: String) -> Dictionary:
	if faction == "":
		return Msg.make("order.refused.no_such_faction", {"named": named})
	if __has_risen(state, faction):
		return Msg.make("order.refused.faction_in_arms", {"faction": repo.factions[faction].named()})
	if not is_open(repo, state, faction):
		return Msg.make("order.refused.faction_unheard", {"faction": repo.factions[faction].named()})
	return Msg.ok()


static func __has_risen(state: GameState, faction: String) -> bool:
	return state.realm.factions[faction].stage in [FactionStage.OPEN_REVOLT, FactionStage.DEPOSITION]


static func __known(f: Faction) -> bool:
	return f.told != "" or not f.heard.is_empty()


## Whether the member is not so far gone that he cannot be bought or won by half.
static func is_moderate(repo: DataRepository, member: Faction.Member) -> bool:
	return member.commitment < int(repo.bal("faction_moderate_commitment"))
