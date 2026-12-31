class_name BattleTactics
extends RefCounted
## A unit's tactic in a field battle (data/battle/tactics.csv) and what beats what
## (tactic_matchups.csv): what a pair of tactics makes of two units' strength, the tactic a
## commander picks of himself, and how far his hint of the foe's is to be trusted. Pure
## arithmetic on the tables; it draws no dice and reads no state.

const _FOOT := "foot"
const _HORSE := "horse"
const _ARCHERS := "archers"


## The tactics of an arm in the order they are offered; [] for guns, which have none.
static func _of_arm(repo: DataRepository, arm: String) -> Array[String]:
	var out: Array[String] = []
	for tactic: String in repo.battle_tactics:
		if repo.battle_tactics[tactic].arm == arm:
			out.append(tactic)
	return out


## Per mille of its power a unit under `own` fights at against one under `foe`: its attack, changed
## by what it meets, by its defence. "" is a unit with no tactic, 1000. `acting` is false for horse
## on a day they regroup: they stand in their cell at 1000. `wide`: horse that envelop and go wide of
## the foe's waves (BattleTacticUse._goes_wide).
static func _strength_permille(repo: DataRepository, own: String, foe: String, acting := true, wide := false) -> int:
	if own == "" or not acting:
		return 1000
	var rule := repo.battle_tactics[own]
	var against: int = int(repo.bal("battle_wide_arc_permille")) if wide else rule.against.get(foe, 1000)
	@warning_ignore("integer_division")
	return rule.attack_permille * against * rule.defence_permille / 1000000


## The tactics that one clearly beats (`strong`) and clearly loses to (`weak`).
class Edges:
	var strong: Array[String] = []
	var weak: Array[String] = []


## The tactics that `own` clearly beats and clearly loses to between even units:
## those its odds stand at least `battle_tactic_edge_permille` above or below even against. The choices
## of a small force (SmallForce._ARM) are none of them.
static func edges(repo: DataRepository, own: String) -> Edges:
	var out := Edges.new()
	var edge := int(repo.bal("battle_tactic_edge_permille"))
	for foe: String in repo.battle_tactics:
		if repo.battle_tactics[foe].arm == SmallForce._ARM:
			continue
		var odds := BattleRounds.odds_permille(_strength_permille(repo, own, foe), _strength_permille(repo, foe, own))
		if odds >= 500 + edge:
			out.strong.append(foe)
		elif odds <= 500 - edge:
			out.weak.append(foe)
	return out


## Per mille of its strength a unit under `own` keeps while another strikes its flank or rear.
static func _flanked_permille(repo: DataRepository, own: String) -> int:
	return int(repo.bal("battle_flanked_permille")) if own == "" else repo.battle_tactics[own].flanked_permille


## Whether a unit under `tactic` _acts on it on `today`. Only horse ever wait: for the `ready_day` they
## may ride again (BattleCharge._ready_day).
static func _acts(repo: DataRepository, tactic: String, ready_day: int, today: int) -> bool:
	return tactic != "" and (repo.battle_tactics[tactic].arm != _HORSE or today >= ready_day)


## The first day a unit may ride again that rode under `tactic` on `day`.
static func _ready_after(repo: DataRepository, tactic: String, day: int) -> int:
	return day + 1 + repo.battle_tactics[tactic].rest_days


## The tactic a commander picks of himself among those `offered`, "" for none: the best odds on
## average over all that the `foe_arms` he faces might do, moved by his `boldness` and by his unit's
## `stance` (attack or hold). Equal ones go to the first offered.
static func _choose(repo: DataRepository, offered: Array[String], foe_arms: Array[String], boldness: int, stance: String) -> String:
	var best := ""
	var best_score := 0
	for tactic: String in offered:
		var rule := repo.battle_tactics[tactic]
		var score := __mean_odds(repo, tactic, foe_arms) + (boldness - 50) * rule.bold_lean
		if rule.stance == stance:
			score += int(repo.bal("battle_tactic_stance_permille"))
		if best == "" or score > best_score:
			best = tactic
			best_score = score
	return best


## `tactic`'s odds, per mille, over every tactic of every one of `foe_arms`; even against none.
static func __mean_odds(repo: DataRepository, tactic: String, foe_arms: Array[String]) -> int:
	var sum := 0
	var count := 0
	for arm: String in foe_arms:
		for foe: String in _of_arm(repo, arm):
			sum += BattleRounds.odds_permille(_strength_permille(repo, tactic, foe), _strength_permille(repo, foe, tactic))
			count += 1
	@warning_ignore("integer_division")
	return sum / count if count > 0 else 500


## Per mille at which a commander of `martial` skill is right about the foe's tactic; `spied`: the
## crulen's spies know that foe.
static func _hint_permille(repo: DataRepository, martial: int, spied: bool) -> int:
	var chance := int(repo.bal("battle_hint_permille")) + (martial - 50) * int(repo.bal("battle_hint_martial_permille"))
	if spied:
		chance += int(repo.bal("battle_hint_spied_permille"))
	return clampi(chance, int(repo.bal("battle_hint_least_permille")), int(repo.bal("battle_hint_most_permille")))


## How sure he sounds: 0 he guesses, 1 he thinks so, 2 he would swear to it. His skill alone says
## so, never whether he is right.
static func _hint_sureness(repo: DataRepository, martial: int) -> int:
	if martial < int(repo.bal("battle_hint_unsure_martial")):
		return 0
	return 2 if martial >= int(repo.bal("battle_hint_sure_martial")) else 1


## The tactic he names: the `truth` when `right`, else the `pick`-th (any whole number) of the
## others of that arm. The truth when it has no other.
static func _hinted(repo: DataRepository, truth: String, right: bool, pick: int) -> String:
	var others := _of_arm(repo, repo.battle_tactics[truth].arm)
	others.erase(truth)
	return truth if right or others.is_empty() else others[posmod(pick, others.size())]
