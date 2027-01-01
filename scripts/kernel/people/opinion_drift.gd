class_name OpinionDrift
extends RefCounted
## Deterministic ideology-distance opinion drift. No RNG.

## The key of the reason a decision leaves in the log of a minister it moved (CourtTies reads it).
const REASON := "opinion.reason.drift"

## What a decision stands for on the five axes, {} for one no row speaks of.
static func signature_for(data: DataRepository, code: String, params: Dictionary) -> Dictionary:
	var row := row_for(data, code, params)
	return row.leaning if row != null else {}


## The row of the signature table that speaks for a decision, null for none.
static func row_for(data: DataRepository, code: String, params: Dictionary) -> ActionSignature:
	for row in data.signatures:
		if row.action_code == code and row.fits(params):
			return row
	return null


static func __alignment(sig: Dictionary, ideology: Dictionary) -> float:
	var dot := 0.0
	var norm := 0.0
	for ax in AuthoredPerson.AXES:
		dot += float(sig.get(ax, 0)) * float(ideology.get(ax, 0))
		norm += absf(float(sig.get(ax, 0)))
	if norm == 0.0:
		return 0.0
	return dot / (norm * 100.0)

static func dominant_axis(sig: Dictionary, ideology: Dictionary) -> String:
	var best := ""
	var best_v := -1.0
	for ax in AuthoredPerson.AXES:
		var v := absf(float(sig.get(ax, 0)) * float(ideology.get(ax, 0)))
		if v > best_v:
			best_v = v
			best = ax
	return best

## How far apart two ideologies lie: the straight line across the five axes, 0 to about 447.
static func distance(one: Dictionary, other: Dictionary) -> float:
	var sum := 0.0
	for ax: String in AuthoredPerson.AXES:
		sum += pow(float(one.get(ax, 0)) - float(other.get(ax, 0)), 2.0)
	return sqrt(sum)


## Moves what `who` thinks of the king by an order's own effect; the ledger line.
static func move(state: GameState, who: String, delta: int, reason: Dictionary) -> Change.OfOpinion:
	Character.edit_of(state, who).change_opinion(delta, reason, state.tick)
	var change := Change.OfOpinion.new(who, delta, reason)
	change.kind = "opinion"
	return change


## How strongly one councillor feels a signature, -1..1: its alignment with
## his ideology, x his policy_sensitivity, x (1 - his pragmatism). apply scales
## it by opinion_drift_scale; DefeatSystem scales a lost town's blow by it.
static func weight(sig: Dictionary, c: Character) -> float:
	return __alignment(sig, c.ideology) * float(c.ideology.get("policy_sensitivity", 50)) / 100.0 \
		* (1.0 - float(c.attributes.get("pragmatism", 50)) / 100.0)

## Moves every seated councillor by what a decision stands for. A `monthly` one leaves alone whom a
## decision of the same name has moved in this month (ActionSignature). `adviser` is the id of who proposed
## it, "" for nobody: his regard does not fall because the king took his own advice.
static func apply(data: DataRepository, state: GameState, sig: Dictionary, label: Variant, monthly := false,
		adviser := "") -> Array[Change.OfOpinion]:
	var out: Array[Change.OfOpinion] = []
	if sig.is_empty():
		return out
	# seat code order, the same before and after a load (a save's keys come back
	# sorted): the drifts are saved in this order with their outcome
	var seats: Array = state.people.council.keys()
	seats.sort()
	for seat: String in seats:
		var char_id: String = state.people.council[seat]
		var c: Character = state.people.characters[char_id]
		var delta := roundi(weight(sig, c) * data.bal("opinion_drift_scale"))
		if delta == 0 or (delta < 0 and char_id == adviser) or (monthly and __moved_this_month(state, c, label)):
			continue
		var reason := Msg.make(REASON, {"label": label, "stance": "approves" if delta > 0 else "opposes", "axis": dominant_axis(sig, c.ideology)})
		Character.edit_of(state, char_id).change_opinion(delta, reason, state.tick)
		out.append(Change.OfOpinion.new(char_id, delta, reason))
	return out


static func __moved_this_month(state: GameState, c: Character, label: Variant) -> bool:
	for i in range(c.opinion_log.size() - 1, -1, -1):
		var entry := c.opinion_log[i]
		if entry.tick < state.tick:
			return false
		if Msg.key_of(entry.reason) == REASON and entry.reason["params"]["label"] == label:
			return true
	return false


## The opinion every council minister takes from a decree that shifts an axis:
## roundi(preference x sign x dev_decree_opinion_per_100 / 100), one reasoned
## line per axis, applied now.
static func decree_opinions(repo: DataRepository, state: GameState, law: String, value: String, adviser := "") -> Array[Change.OfOpinion]:
	var out: Array[Change.OfOpinion] = []
	var per_100 := repo.bal("dev_decree_opinion_per_100")
	for axis: String in DevelopmentTier.AXES:
		var s := DevelopmentSystem.decree_sign(repo, law, value, axis)
		if s == 0:
			continue
		var seats: Array = state.people.council.keys()
		seats.sort()   # the same order before and after a load: `out` is saved
		for seat: String in seats:
			var id := String(state.people.council[seat])
			if not state.people.characters.has(id):
				continue
			var c: Character = state.people.characters[id]
			var delta := roundi(DevelopmentSystem.preference(repo, c, axis) * s * per_100 / 100.0)
			if delta == 0 or (delta < 0 and id == adviser):
				continue
			var reason := Msg.make("opinion.reason.decreed_development", {"law": law, "stance": "favours" if delta > 0 else "opposes", "dev_axis": axis})
			Character.edit_of(state, id).change_opinion(delta, reason, state.tick)
			out.append(Change.OfOpinion.new(id, delta, reason))
	return out
