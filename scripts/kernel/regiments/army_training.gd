class_name ArmyTraining
extends RefCounted
## How well the men who take the king's orders are drilled (docs/design/GAME_RULES.md, "Drill"). Each
## regiment's training (Regiment.training) is what battles and marches read. The realm's
## figure `army_quality` is the mean of it by men, worked out when it is read (RealmFigures) and
## written by nobody. Training moves here, but for what foraging takes off it (ArmyConduct).

const FIGURE := "army_quality"


## The land regiments that take the king's orders today and have men, in code order: the crown's own,
## a hired company among them, and a house's that serves and has come (HouseMen.is_kings). A town's
## militia is not among them: it takes no order.
static func under_orders(repo: DataRepository, state: GameState) -> Array[String]:
	var out: Array[String] = []
	for code: String in state.force.regiments:
		if not Units.is_naval(repo, code, state) and not ServiceTerms.of(repo, state, code).stays_in_its_town() \
				and not (state.force.regiments[code] as Regiment).tie.captured and HouseMen.is_kings(repo, state, code) \
				and ArmySystem.living_count(repo, state, code) > 0:
			out.append(code)
	out.sort()
	return out


## The realm's figure: the mean training of those regiments by men, 0 with none.
static func quality(repo: DataRepository, state: GameState) -> float:
	return __mean(repo, state, under_orders(repo, state))


## Who would learn by a drill today: those of them that neither fight nor hold a town under siege
## (HouseLevies.engaged), and are under drill_training_most. One on the march or cut off from its
## supply drills where it is: the order names no place and rides with no courier.
static func pupils(repo: DataRepository, state: GameState) -> Array[String]:
	var most := int(repo.bal("drill_training_most"))
	return under_orders(repo, state).filter(func(code: String) -> bool:
		return (state.force.regiments[code] as Regiment).training < most and not HouseLevies.engaged(repo, state, code))


## What a drill costs today, in whole gold: drill_gold_per_1000 for the men who drill, rounded up to
## a full 10.
static func price(repo: DataRepository, state: GameState) -> int:
	return __price(repo, state, pupils(repo, state))


## The same for one regiment alone in its camp (CampOrders).
static func price_of(repo: DataRepository, state: GameState, code: String) -> int:
	return __price(repo, state, [code])


@warning_ignore("integer_division")  # whole gold
static func __price(repo: DataRepository, state: GameState, codes: Array[String]) -> int:
	var milli := __men(repo, state, codes) * int(repo.bal("drill_gold_per_1000"))
	return (milli + 9999) / 10000 * 10


## One drill: each pupil gains drill_training, up to drill_training_most.
static func drill(repo: DataRepository, state: GameState, why: Variant) -> Change.OfMetric:
	return __drill(repo, state, pupils(repo, state), why)


## The drill of one regiment alone in its camp: the same gain, up to the same most.
static func drill_one(repo: DataRepository, state: GameState, code: String, why: Variant) -> Change.OfMetric:
	return __drill(repo, state, [code], why)


static func __drill(repo: DataRepository, state: GameState, codes: Array[String], why: Variant) -> Change.OfMetric:
	return __move(repo, state, codes, int(repo.bal("drill_training")), int(repo.bal("drill_training_most")), why)


## The day of those who live in a camp (CampSystem.finish_day), the enemy's too: a point for every
## army_camp_training_days full days in it, up to drill_training_most.
static func camp_day(repo: DataRepository, state: GameState) -> void:
	var needs := maxi(1, int(repo.bal("army_camp_training_days")))
	for table: Dictionary in [state.force.regiments, state.force.foes]:
		for code: String in table:
			var seen: Regiment = table[code]
			if not CampSystem.lives_in(seen) or seen.camp_state.idle_days < needs:
				continue
			CampSystem.count_days_anew(state, code)
			if seen.training < int(repo.bal("drill_training_most")):
				Regiment.edit_of(state, code).training += 1


## An answer of the king's that trains his men or lets them go slack: every regiment under his orders
## moves by `points`. None falls under forage_training_floor by it.
static func shift(repo: DataRepository, state: GameState, points: int, why: Variant) -> Change.OfMetric:
	return __move(repo, state, under_orders(repo, state), points, 100, why)


## The regiments `codes`, of those under his orders, lose `points` of training, as by gear that was not made good
## (ArmyGear). None falls under forage_training_floor by it. Returns what the realm's figure moved by, or null where
## no regiment lost a point.
static func slacken(repo: DataRepository, state: GameState, codes: Array[String], points: int, why: Variant) -> Change.OfMetric:
	var before := __points(state, codes)
	var out := __move(repo, state, codes, -points, 100, why)
	return out if __points(state, codes) < before else null


## The men of `code` learn `points` by what they came through; what they gained, for nobody knows more than 100.
static func learn(state: GameState, code: String, points: int) -> int:
	var entry := Regiment.edit_of(state, code)
	var before := entry.training
	entry.training = clampi(before + points, 0, 100)
	return entry.training - before


## The training of `code` is `to` from now on (DEV MODE).
static func set_to(state: GameState, code: String, to: int) -> void:
	Regiment.edit_of(state, code).training = to


## The month's wear: every army_training_wear_months months (0: never) each regiment of the realm, a
## house's at home too, loses a point of what it learned. It keeps what it began with (__began).
static func wear_month(repo: DataRepository, state: GameState, why: Variant) -> Change.OfMetric:
	var every := int(repo.bal("army_training_wear_months"))
	var led := under_orders(repo, state)
	var before := __mean(repo, state, led)
	if every > 0 and state.tick % every == 0:
		for code: String in state.force.regiments:
			if (state.force.regiments[code] as Regiment).training > __began(repo, state, code):
				Regiment.edit_of(state, code).training -= 1
	return __change(before, __mean(repo, state, led), why)


## A month in which nobody sees to the army, for the Marshal's seat is empty (EmptySeats): each regiment
## under the king's orders loses `share` percent of its training, to the nearest point and never past
## what it began with. 0: nothing is lost.
static func untended_month(repo: DataRepository, state: GameState, share: float, why: Variant) -> Change.OfMetric:
	var led := under_orders(repo, state)
	var before := __mean(repo, state, led)
	for code in led:
		var now := (state.force.regiments[code] as Regiment).training
		var left := maxi(now - roundi(float(now) * share / 100.0), __began(repo, state, code))
		if left < now:
			Regiment.edit_of(state, code).training = left
	return __change(before, __mean(repo, state, led), why)


## The training a regiment joins with.
static func __began(repo: DataRepository, state: GameState, code: String) -> int:
	return ServiceTerms.of(repo, state, code).first_training(repo)


static func __move(repo: DataRepository, state: GameState, codes: Array[String], points: int, most: int, why: Variant) -> Change.OfMetric:
	var led := under_orders(repo, state)
	var before := __mean(repo, state, led)
	var least := int(repo.bal("forage_training_floor"))
	for code in codes:
		var now := (state.force.regiments[code] as Regiment).training
		Regiment.edit_of(state, code).training = maxi(now, mini(now + points, most)) if points > 0 \
			else mini(now, maxi(now + points, least))
	return __change(before, __mean(repo, state, led), why)


## What the figure moved by, to a tenth.
static func __change(before: float, after: float, why: Variant) -> Change.OfMetric:
	return Change.OfMetric.new(FIGURE, snappedf(after - before, 0.1), why)


static func __mean(repo: DataRepository, state: GameState, codes: Array[String]) -> float:
	var men := 0
	var sum := 0
	for code in codes:
		var here := ArmySystem.living_count(repo, state, code)
		men += here
		sum += here * (state.force.regiments[code] as Regiment).training
	return float(sum) / float(men) if men > 0 else 0.0


static func __points(state: GameState, codes: Array[String]) -> int:
	return codes.reduce(func(sum: int, code: String) -> int: return sum + (state.force.regiments[code] as Regiment).training, 0)


static func __men(repo: DataRepository, state: GameState, codes: Array[String]) -> int:
	return codes.reduce(func(sum: int, code: String) -> int: return sum + ArmySystem.living_count(repo, state, code), 0)
