class_name ForeignRulers
extends RefCounted
## Who rules each foreign realm, and where his leaning takes its development (DevelopmentSystem.settle_month).


## The ruler of a foreign realm: the lowest-id character with trait
## `crowned_head` whose `kingdom` names the realm. The roster's `kingdom` column
## holds the SLOT (`raider_realm`), not the kingdom code, so a character matches
## when `kingdom` is the realm's code or a slot that resolves to it. null for
## the player's realm or when nobody rules it.
static func ruler_of(repo: DataRepository, state: GameState, realm: String) -> Character:
	if realm == "" or realm == repo.resolve_realm("player_realm"):
		return null
	var keys: Array = [realm]
	for slot: String in DevelopmentSystem.SLOTS:
		if repo.resolve_realm(slot) == realm and not keys.has(slot):
			keys.append(slot)
	var ids: Array = state.people.characters.keys()
	ids.sort()
	for id in ids:
		var c: Character = state.people.characters[id]
		if c.traits.has("crowned_head") and keys.has(c.kingdom):
			return c
	return null


## Each foreign realm's monthly steps: the score
## steps toward clamp(start + preference x dev_ai_target_per_pref, 0, 1000) by
## at most dev_ai_step. Realms in sorted order, then DevelopmentTier.AXES order; a realm without
## a ruler, or already at its target, gives no line.
static func lines(repo: DataRepository, state: GameState) -> Array[DevelopmentSystem.Step]:
	DevelopmentSystem.seed(repo, state)
	var out: Array[DevelopmentSystem.Step] = []
	var player := repo.resolve_realm("player_realm")
	var per_pref := int(repo.bal("dev_ai_target_per_pref"))
	var step_max := maxi(int(repo.bal("dev_ai_step")), 0)
	for realm: String in DevelopmentSystem.realms(repo, state):
		if realm == player:
			continue
		var ruler := ruler_of(repo, state, realm)
		if ruler == null:
			continue
		for axis: String in DevelopmentTier.AXES:
			var pref := DevelopmentSystem.preference(repo, ruler, axis)
			var target := clampi(int(repo.bal("dev_start_" + axis)) + pref * per_pref, 0, DevelopmentTier.SCORE_MAX)
			var gap := target - DevelopmentSystem.score(state, realm, axis)
			var step := mini(step_max, absi(gap))
			if step == 0:
				continue
			out.append(DevelopmentSystem.Step.new(realm, axis, step if gap > 0 else -step,
				Msg.make("development.reason.ruler_favours" if gap > 0 else "development.reason.ruler_turns_from",
					{"character": ruler.id, "dev_axis": axis})))
	return out
