class_name CapitalGuard
extends RefCounted
## The council's warning of a capital with nobody to hold it, while the king knows that a party which can rise in
## arms stands in his way (COUNCIL_SYSTEM.md, "Factions"). ConcernScanner says it, by a row of
## data/council/concerns.csv. It is said once: `Faction.heard` keeps the month under __SAID, until the party has
## fallen back below __WARNED_FROM and the king was told so. Read and settled without a random number.

## What Faction.heard keeps the warning by.
const __SAID := "capital_empty"
## The stage from which the party is a danger to the capital.
const __WARNED_FROM := "obstruction"
const __SEAT := "marshal"


## The month that begins: whether the warning is made in it. Asked before the new month forgets who was heard.
static func settle_month(repo: DataRepository, state: GameState) -> void:
	for faction: String in state.realm.factions:
		var f := state.realm.factions[faction]
		if not f.stands() or __told_rank(repo, f) < repo.faction_stages[__WARNED_FROM].rank or __went_unheard(repo, state, f):
			if f.heard.has(__SAID):
				Faction.edit_of(state, faction).heard.erase(__SAID)
	var danger := __danger(repo, state)
	if danger != "" and not state.realm.factions[danger].heard.has(__SAID) and _stands_empty(repo, state):
		Faction.edit_of(state, danger).heard[__SAID] = state.tick


## The party the warning of this month is about, "" for none: it was made in this month and is still true.
static func _warned_of(repo: DataRepository, state: GameState) -> String:
	var danger := __danger(repo, state)
	return danger if danger != "" and state.realm.factions[danger].heard.get(__SAID, -1) == state.tick \
		and _stands_empty(repo, state) else ""


## What the warning names besides the party.
static func _said(repo: DataRepository) -> Dictionary:
	return {"town": capital(repo)}


## Whether the capital is the crown's, no siege lies before it, and no man who can fight is in it.
static func _stands_empty(repo: DataRepository, state: GameState) -> bool:
	var town := capital(repo)
	return town != "" and ArmySeats.holds(repo, state, repo.resolve_realm("player_realm"), town) \
		and Siege.at_town(state, town) == null and SiegeSystem.garrison_fit(repo, state, town) == 0


## The town that is the crown's capital, "" for none.
static func capital(repo: DataRepository) -> String:
	var burg := repo.capital_of(repo.resolve_realm("player_realm"))
	return burg.code if burg != null else ""


## The first party, in the order of their ids, that can rise in arms, has not yet, and stands at __WARNED_FROM or
## past it as far as the king was told; "" for none.
static func __danger(repo: DataRepository, state: GameState) -> String:
	var ids := state.realm.factions.keys()
	ids.sort()
	var arms := repo.faction_stages[FactionStage.OPEN_REVOLT].rank
	for faction: String in ids:
		var f := state.realm.factions[faction]
		var rank := __told_rank(repo, f)
		if f.stands() and repo.factions.has(faction) and repo.factions[faction].stage_cap >= arms \
				and rank >= repo.faction_stages[__WARNED_FROM].rank and rank < arms:
			return faction
	return ""


static func __told_rank(repo: DataRepository, f: Faction) -> int:
	return repo.faction_stages[f.told].rank if f.told != "" else 0


## Whether it was said in the month that ends and the king did not hear the one who said it.
static func __went_unheard(repo: DataRepository, state: GameState, f: Faction) -> bool:
	return f.heard.get(__SAID, -1) == state.tick - 1 and \
		not MattersHeard.was_heard(state, state.people.council.get(EmptySeats.speaker(repo, state, __SEAT), ""))
