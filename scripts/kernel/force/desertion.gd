class_name Desertion
extends RefCounted
## Desertion: a land unit that is
## broken, untrained, unfed or unpaid (ECONOMY_SYSTEM.md §8 step 3) loses men
## each day. Whole men, integers only: the rate is per 100000 of the fit men
## and the fraction carries in `desert_rem`; `deserters` is the sum so far. The same rule for both sides: the crown's
## units on home land (ArmyConduct), a host's in the field once it has nothing left to eat (HostHunger).

const SCALE := 100000
## The law that says what becomes of a man who ran.
const LAW := "desertion_penalty"


static func _is_fleet(repo: DataRepository, state: GameState, code: String) -> bool:
	return Units.is_naval(repo, code, state)


## Which of the four lines hold ("morale", "training", "hunger", "unpaid"): morale and training under their marks, the
## days in hand at or under the supply mark (unless it was brought its whole ration
## today, `fed`), and pay owed for
## army_unpaid_desert_months or more. None for a unit that eats nothing. `use`: what it uses a month, where
## that is known; below 0 it is worked out here.
static func reasons(repo: DataRepository, state: GameState, code: String, fed := false, use := -1) -> Array[String]:
	var out: Array[String] = []
	var entry := Units.record(state, code)
	var reg := Units.row(repo, code, state)
	if entry == null or reg == null:
		return out
	if ArmySystem.fit_count(repo, state, code) <= 0:
		return out
	if entry.morale < int(repo.bal("desert_morale")):
		out.append("morale")
	if entry.training < int(repo.bal("desert_training")):
		out.append("training")
	if not fed and ArmyStores.days_in_hand(entry.supplies, use if use >= 0 else ArmyStores.supply_use(repo, reg, state)) <= int(repo.bal("desert_supply_days")):
		out.append("hunger")
	if entry.house_service.owed_months >= int(repo.bal("army_unpaid_desert_months")):
		out.append("unpaid")
	return out


## The law's multiplier, per mille: `desert_mult_<fine|lenient|hanging>`. The crown's laws do not bind a foe: his men
## leave as under a fine.
static func multiplier_permille(repo: DataRepository, state: GameState, code: String) -> int:
	if Units.is_foe(state, code):
		return permille_under(repo, "fine")
	return permille_under(repo, CampLaws.value(repo, state, LAW, code))


## The multiplier while the law stands at `value`, per mille.
static func permille_under(repo: DataRepository, value: String) -> int:
	return int(repo.bal("desert_mult_" + value))


## How many men a regiment lost to desertion so far (`deserters`), not counting other releases such as prisoners.
static func total(state: GameState, code: String) -> int:
	var entry := Units.record(state, code)
	return entry.desertion.deserters if entry != null else 0


## A day's release and fractional carry commit together; even a zero-loss
## day consumes its cursor. Repeating it cannot build up another fraction.
static func daily_loss(repo: DataRepository, state: GameState, code: String, fed := false, use := -1) -> int:
	var entry := Units.record(state, code)
	if _is_fleet(repo, state, code) or entry == null or not state.military_rosters.has(code):
		return 0
	var today := state.absolute_day()
	if entry.desertion.desert_day == today:
		return 0
	var n := reasons(repo, state, code, fed, use).size()
	var fit := ArmySystem.fit_count(repo, state, code)
	if n == 0 or fit <= 0:
		Regiment.edit_of(state, code).desertion.desert_day = today
		return 0
	@warning_ignore("integer_division")
	var rate := int(repo.bal("desert_permille_per_day")) * 100 * n * multiplier_permille(repo, state, code) / 1000
	var units := fit * rate + entry.desertion.desert_rem
	@warning_ignore("integer_division")
	var lost := mini(units / SCALE, fit)
	if lost > 0:
		var result := MilitaryRoster.transfer_units(repo, state, "desertion:%d:%s" % [today, code],
			[MenMove.OfUnit.new(code, "fit", "released", lost)], Msg.make("army.personnel.desertion", {"regiment": code}))
		if not result.is_ok():
			return 0
		Regiment.edit_of(state, code).desertion.deserters += lost
	var group := Regiment.edit_of(state, code).desertion
	group.desert_rem = 0 if lost >= fit else units % SCALE
	group.desert_day = today
	return lost
