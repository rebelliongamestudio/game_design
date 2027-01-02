class_name DefeatSystem
extends RefCounted
## What a lost town costs the crown — never a Game Over: the campaign plays on.
## SiegeSystem._capture calls on_town_lost once the town's manors have moved.
##
##  1. the treasury: battle_defeat_treasury_permille of a POSITIVE treasury,
##     whole gold rounded down (treasury x permille / 1000), one ledger line
##     (WorldLedger.apply, source "defeat", reason "lost <town> to <host>");
##     an empty or indebted treasury loses nothing more, and a share of a
##     positive one never makes it negative;
##  2. the people: battle_defeat_morale points of metrics.peasant_contentment,
##     as far as the schema's floor lets it fall (WorldLedger, reason "−N: lost
##     <town> to the raiders", N what actually falls); none left to fall, no line;
##  3. the council: each seat's opinion moves by
##     −round(battle_defeat_opinion x (1 + OpinionDrift.weight(BATTLE_LOST, seat)))
##     — the existing drift weight (ideology alignment x policy_sensitivity x
##     (1 − pragmatism)) of the BATTLE_LOST signature (data/realm/action_signatures.csv),
##     so a seat that prizes arms and reach takes it harder; never a gain;
##     reason in OpinionDrift's form "lost <town> to the raiders (opposes, <axis>)";
##
## A conquest lost again, a town that is no town of the realm (`conquest`), costs the third alone, and no scene
## follows; it is in no list of the crown's losses.
##
## The scene the council has of it is the story's: WarBeats hears of the town (TownFell).
## Once per loss: SiegeData.town_losses keeps a TownTake.Loss; the same key
## again does nothing. Taking the town back (liberation) calls nothing here, so
## nothing is refunded. Whole numbers but the drift weight, no random number.

const __SIGNATURE := "BATTLE_LOST"
const __SOURCE := "defeat"


## The loss of `town_code` to `host_code` today: the three costs above. Returns
## null for a loss already paid, else what it cost.
static func _on_town_lost(repo: DataRepository, state: GameState, town_code: String, host_code: String,
		conquest := false) -> SiegeNews.Cost:
	var day := state.absolute_day()
	if conquest:
		var blow: SiegeNews.Cost = SiegeNews.of(SiegeNews.COST, host_code, town_code, day)
		blow.conquest = true
		blow.opinion = StateRecord.save_list(_council(repo, state, town_code, "opinion.reason.conquest_lost"))
		return blow
	for l: TownTake.Loss in state.siege.town_losses:
		if l.is_loss(town_code, host_code, day):
			return null
	state.siege.add_loss(TownTake.Loss.lost(town_code, host_code, day))
	var cost: SiegeNews.Cost = SiegeNews.of(SiegeNews.COST, host_code, town_code, day)
	cost.gold = _treasury(repo, state, town_code, host_code)
	cost.morale = _morale(repo, state, town_code, host_code)
	cost.opinion = StateRecord.save_list(_council(repo, state, town_code, EnemyHost.told_of(state, host_code, "opinion.reason.town_lost")))
	return cost


## The gold a loss takes from `treasury`: permille of it, rounded down; 0 for
## an empty or indebted treasury.
static func __treasury_loss(treasury: int, permille: int) -> int:
	if treasury <= 0 or permille <= 0:
		return 0
	@warning_ignore("integer_division")  # whole gold, rounded down
	return treasury * mini(permille, 1000) / 1000


## One seat's blow: −round(base x (1 + weight)), weight in −1..1, so 0..−2 x base.
static func __opinion_loss(base: int, w: float) -> int:
	return -roundi(float(base) * (1.0 + clampf(w, -1.0, 1.0)))


## --- inside ------------------------------------------------------------------

static func _treasury(repo: DataRepository, state: GameState, town: String, host_code: String) -> int:
	var gold := __treasury_loss(int(state.realm.treasury), int(repo.bal("battle_defeat_treasury_permille")))
	if gold <= 0:
		return 0
	var out := WorldLedger.apply(repo, state, "metrics.treasury", -float(gold),
		Msg.make("world.reason.town_lost_treasury", {"town": town, "host": SiegeSystem.host_label(repo, state, host_code)}), __SOURCE)
	return -int(out.delta)


static func _morale(repo: DataRepository, state: GameState, town: String, host_code: String) -> int:
	var path := "metrics.peasant_contentment"
	var points := float(int(repo.bal("battle_defeat_morale")))
	var now: Variant = WorldFigures.value_of(repo, state, path)
	var row := WorldField.schema_for(repo, path)
	if now == null or row == null:
		return 0
	# what the schema's floor lets fall: the reason names THAT, and nothing
	# that cannot fall writes a line
	var lose := minf(points, float(now) - row.lowest)
	if lose <= 0.0:
		return 0
	var out := WorldLedger.apply(repo, state, path, -lose,
		Msg.make(EnemyHost.told_of(state, host_code, "world.reason.town_lost_morale"), {"points": _points(lose), "town": town}), __SOURCE)
	return roundi(-out.delta)


## A figure in a reason: whole as a whole number ("8"), else two places.
static func _points(v: float) -> String:
	return str(int(v)) if v == floorf(v) else String.num(v, 2)


## `why`: the key of the reason.
static func _council(repo: DataRepository, state: GameState, town: String, why: String) -> Array[Change.OfOpinion]:
	var out: Array[Change.OfOpinion] = []
	var sig := OpinionDrift.signature_for(repo, __SIGNATURE, {})
	var base := int(repo.bal("battle_defeat_opinion"))
	var seats: Array = state.people.council.keys()
	seats.sort()
	for seat: String in seats:
		var id := String(state.people.council[seat])
		var c: Character = state.people.characters.get(id)
		if c == null:
			continue
		var delta := __opinion_loss(base, OpinionDrift.weight(sig, c) if not sig.is_empty() else 0.0)
		if delta == 0:
			continue
		var axis := OpinionDrift.dominant_axis(sig, c.ideology) if not sig.is_empty() else "realm"
		var reason := Msg.make(why, {"town": town, "stance": "opposes", "axis": axis})
		Character.edit_of(state, id).change_opinion(delta, reason, state.tick)
		out.append(Change.OfOpinion.new(id, delta, reason))
	return out
