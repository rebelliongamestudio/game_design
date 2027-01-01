class_name ScorchedLand
extends RefCounted
## The crown lays a province of its own waste (GAME_RULES.md, "Laying land waste"): order PROVINCE_WASTE, by courier. On
## the day he arrives nothing is left there to forage (Province.stripped), so that a hungry host
## (HostHunger) and a raid find no food; the land comes back as any stripped land does. Until then the province's manors
## lie under the hazard `Wasted` and yield less, and the realm and the house that controls the province remember it.
##
## His courier rides alone to the province's scope key (Courier.wastes) and is no more than his order's name.

const ORDER := CourierOrder.WASTE
const _HAZARD_KIND := "Wasted"
const __HAZARD_PREFIX := "wasted:"
## The kind of the card that says what the order costs and brings (`terms`).
const SHEET := "waste_land"

## The facts of that card that are the king's loss.
const __PRICE: Array[String] = ["waste_aside", "waste_yield", "waste_people", "waste_house"]


## Whether there is a war to lay land waste in: the crown knows of a host's camp, or sees one of its columns. The card of
## a province offers the order only then.
static func is_offered(repo: DataRepository, state: GameState) -> bool:
	return not EnemyFood.known_camps(repo, state).is_empty() or not Sight.seen_foes(repo, state).is_empty()


## Why `province` cannot be laid waste now, Msg.ok() when it can; the gold is ActionSystem's to ask.
static func refusal(repo: DataRepository, state: GameState, province: String) -> Dictionary:
	if not repo.provinces.has(province):
		return Msg.make("order.refused.no_such_province", {"province": province})
	if not __is_ours(repo, state, province):
		return Msg.make("order.refused.waste_not_ours", {"province": province})
	if not is_offered(repo, state):
		return Msg.make("order.refused.waste_no_enemy")
	if Forage.stripped(state, province) >= int(repo.bal("waste_bare_permille")):
		return Msg.make("order.refused.waste_bare", {"province": province})
	if CourierSystem.riders(state).any(func(c: Courier) -> bool: return c.wastes() == province):
		return Msg.make("order.refused.waste_rides", {"province": province})
	return Msg.ok()


## The courier who rides there with the order.
static func send(repo: DataRepository, state: GameState, province: String) -> Courier:
	return CourierSystem.dispatch_to(repo, state, CourierKind.ORDINARY, LawsHeld.PROVINCE_PREFIX + province,
		CourierOrder.new(ORDER), MapManors.province_px(repo, state, province))


## He is there: the land burns, and a letter tells what it cost. A province the crown has lost meanwhile does not burn,
## nor one whose house lays the king's orders aside (FactionSystem.lays_aside), and the letter says which. The day's event.
static func arrive(repo: DataRepository, state: GameState, c: Courier) -> CourierRide:
	var province := c.wastes()
	if not __is_ours(repo, state, province):
		MissiveLog.add(repo, state, __letter(repo, state, province, "letter.title.waste_too_late",
			[Msg.make("letter.waste.too_late", {"province": province})]))
		return CourierSystem.event_of(CourierRide.LOST, c)
	if FactionSystem.lays_aside(repo, state, province):
		MissiveLog.add(repo, state, __letter(repo, state, province, "letter.title.waste_too_late",
			[Msg.make("letter.waste.aside", {"house": MapManors.controller_of(repo, state, province), "province": province})]))
		return CourierSystem.event_of(CourierRide.LAID_ASIDE, c)
	var told: Array[Dictionary] = [Msg.make("letter.waste.done", {"province": province, "n": __months_back(repo, 1000)})]
	state.land.strip_to(province, 1000)
	__lay_hazard(repo, state, province)
	var why := Msg.make("world.reason.land_wasted", {"province": province})
	var source := "waste:%s:%d" % [province, state.absolute_day()]
	WorldLedger.apply(repo, state, "metrics.peasant_contentment", -repo.bal("waste_contentment"), why, source, true)
	WorldLedger.apply(repo, state, "metrics.unrest", repo.bal("waste_unrest"), why, source, true)
	told.append(Msg.make("letter.waste.people", __toll_words(repo)))
	var kin := __kin(repo, state, province)
	for who in kin:
		OpinionDrift.move(state, who, -int(repo.bal("waste_house_opinion")), Msg.make("opinion.reason.land_wasted", {"province": province}))
	if not kin.is_empty():
		told.append(Msg.make("letter.waste.house", __grudge_words(repo, state, province)))
	MissiveLog.add(repo, state, __letter(repo, state, province, "letter.title.waste_done", told))
	return CourierSystem.event_of(CourierRide.DELIVERED, c)


## The hazard id of `province`'s laying waste.
static func hazard_of(province: String) -> String:
	return __HAZARD_PREFIX + province


## The months until `province`, laid waste, is whole again; 0 for land that is not.
static func months_left(state: GameState, province: String) -> int:
	var id := hazard_of(province)
	return state.country.hazards[id].months_left(state) if Hazards.is_active(state, id) else 0


## The provinces that lie waste, each with what is left of its fire, 1000 the day the months begin and 0 when they are
## over, by the day.
static func burnt_permille(state: GameState) -> Dictionary[String, int]:
	var out: Dictionary[String, int] = {}
	for id: String in Hazards.active_ids(state):
		var h := state.country.hazards[id]
		if h.kind == _HAZARD_KIND and h.end > h.start:
			var days := (h.end - state.tick) * Calendar.DAYS_PER_TICK - (state.day - 1)
			@warning_ignore("integer_division")  # whole per mille
			out[id.trim_prefix(__HAZARD_PREFIX)] = clampi(days * 1000 / ((h.end - h.start) * Calendar.DAYS_PER_TICK), 0, 1000)
	return out


## What the order asks and what it brings; for a province whose house will lay it aside, that and what it costs all the same.
static func terms(repo: DataRepository, state: GameState, province: String) -> FactCard:
	var realm := repo.resolve_realm("player_realm")
	var card := FactCard.new(SHEET, province, Msg.make("card.waste_land.title"), realm, repo.realm_label(realm))
	card.subtitle = Msg.make("words.province", {"province": province})
	card.say("waste_ride", Msg.make("card.waste_land.days", {"n": CourierSystem.eta_days_to(repo, state, CourierKind.ORDINARY,
		MapManors.province_px(repo, state, province))}))
	if FactionSystem.lays_aside(repo, state, province):
		card.say("waste_aside", Msg.make("card.waste_land.aside", {"house": MapManors.controller_of(repo, state, province)}))
	else:
		__say_the_fire(card, repo, state, province)
	__say_the_council(card, repo, state)
	for fact in card.facts:
		fact.warns = fact.warns or fact.code in __PRICE
	return card


# --- inside ----------------------------------------------------------------------

static func __is_ours(repo: DataRepository, state: GameState, province: String) -> bool:
	return state.land.realm_of(province) == repo.resolve_realm("player_realm")


## The months until land stripped to `permille` can be foraged as before.
static func __months_back(repo: DataRepository, permille: int) -> int:
	return ceili(float(permille) / repo.bal("forage_recover_permille"))


## The hazard on the province's manors that no foe holds.
static func __lay_hazard(repo: DataRepository, state: GameState, province: String) -> void:
	var cells := Array(state.land.manors_of(province)).filter(func(cell: int) -> bool:
		return MapManors.foe_town_of(repo, state, cell) == "")
	Hazards.add(state, hazard_of(province), _HAZARD_KIND, Msg.make("hazard.label.wasted", {"province": province}), cells,
		state.tick, HazardKind.find(repo, _HAZARD_KIND).end_from(state.tick), "waste")


static func __toll_words(repo: DataRepository) -> Dictionary:
	return {"contentment": int(repo.bal("waste_contentment")), "unrest": int(repo.bal("waste_unrest"))}


## What the fire takes from the enemy and from the realm.
static func __say_the_fire(card: FactCard, repo: DataRepository, state: GameState, province: String) -> void:
	var kind := HazardKind.find(repo, _HAZARD_KIND)
	card.say("waste_forage", Msg.make("card.waste_land.forage"))
	card.say("waste_back", Msg.make("card.waste_land.back", {"n": __months_back(repo, 1000)}))
	@warning_ignore("integer_division")  # whole per cent
	card.say("waste_yield", Msg.make("card.waste_land.yield", {"pct": (1000 - kind.yield_permille) / 10, "n": kind.months}))
	card.say("waste_people", Msg.make("card.waste_land.people", __toll_words(repo)))
	if not __kin(repo, state, province).is_empty():
		card.say("waste_house", Msg.make("card.waste_land.house", __grudge_words(repo, state, province)))


## What the order itself moves in the council: a fact named by the person for each seat its row of order_costs.csv names
## that is filled.
static func __say_the_council(card: FactCard, repo: DataRepository, state: GameState) -> void:
	var moves := repo.order_costs[ORDER].opinion_moves
	for seat in moves:
		if String(state.people.council.get(seat, "")) == "":
			continue
		var fact := FactCard.Fact.new("waste_council",
			Msg.make("card.waste_land.falls" if moves[seat] < 0 else "card.waste_land.rises", {"points": absi(moves[seat])}))
		fact.label = Msg.make("card.waste_land.who", {"character": state.people.council[seat]})
		fact.warns = moves[seat] < 0
		card.facts.append(fact)


## The members at court of the house that controls the province, by id; nobody where the crown does.
static func __kin(repo: DataRepository, state: GameState, province: String) -> Array[String]:
	var out: Array[String] = []
	var house := MapManors.controller_of(repo, state, province)
	if house == "" or house == MapManors.crown(state):
		return out
	for id: String in state.people.characters:
		if (state.people.characters[id] as Character).family_name == house and FactionSystem.at_court(state, id):
			out.append(id)
	out.sort()
	return out


static func __grudge_words(repo: DataRepository, state: GameState, province: String) -> Dictionary:
	return {"house": MapManors.controller_of(repo, state, province), "points": int(repo.bal("waste_house_opinion"))}


static func __letter(repo: DataRepository, state: GameState, province: String, title: String, told: Array[Dictionary]) -> Missive:
	var facts: Array[Missive.Fact] = []
	for line in told:
		facts.append(Missive.Said.new("report" if facts.is_empty() else "report_%d" % (facts.size() + 1), Msg.make("letter.label.report"), line))
	return Missive.new("waste", "truth", state.absolute_day(), MapManors.province_target(repo, province),
		Msg.make(title, {"province": province}), facts)
