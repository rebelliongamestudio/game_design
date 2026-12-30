class_name WallMending
extends RefCounted
## How a town's battered works are mended once the siege is over (GAME_RULES.md, "Mending the walls").
##
## The end of a siege leaves its walls' state with the town (Town.damage, WallDamage.leave), and the townsmen mend it at
## no cost, whoever holds the town. A breached wall is mended from the ground up. No work is done under
## siege: a new siege begins with the works as they stand (SiegeOpening), and its defenders mend them (SiegeTactics).


## One day's work on every damaged wall but those of the `besieged` towns.
static func work_day(repo: DataRepository, state: GameState, besieged: Array[String]) -> void:
	for town in state.land.battered_towns():
		if town in besieged:
			continue
		var damage := state.land.damage_to_write(town)
		damage.work(__days(repo), __closes(repo))
		if damage.integrity >= 1000:
			state.land.mend(town)


## The days until the walls of `damage` are whole.
static func days_left(repo: DataRepository, damage: WallDamage) -> int:
	return __days_to(repo, damage, 1000)


## The days until its breach is closed; 0 without one.
static func days_open(repo: DataRepository, damage: WallDamage) -> int:
	return __days_to(repo, damage, __closes(repo)) if damage.breach else 0


## The towns whose walls stand breached, in code order, but for the `besieged`.
static func breached(state: GameState, besieged: Array[String]) -> Array[String]:
	var out: Array[String] = []
	for town in state.land.battered_towns():
		if state.land.town(town).damage.breach and not town in besieged:
			out.append(town)
	out.sort()
	return out


static func __days_to(repo: DataRepository, damage: WallDamage, integrity: int) -> int:
	return maxi(ceili((integrity - damage.start) * __days(repo) / 1000.0) - damage.mended, 0)


static func __days(repo: DataRepository) -> int:
	return maxi(int(repo.bal("wall_mend_days")), 1)


static func __closes(repo: DataRepository) -> int:
	return int(repo.bal("wall_breach_closes_permille"))
