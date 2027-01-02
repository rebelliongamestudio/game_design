class_name CampCards
extends RefCounted
## The card of an enemy host's camp with the order it offers: what the crown knows of it (EnemyFood.camp_card), and
## to burn it (CampBurning), whose sheet says who could go and what it costs.

## The kind of the card that says what the errand costs and brings (`terms`).
const SHEET := "burn_camp"


## The card of the camp of `host`; null for one the crown does not know of.
static func _card(repo: DataRepository, state: GameState, host: String) -> FactCard:
	var out := EnemyFood.camp_card(repo, state, host)
	if out == null:
		return null
	var burn := OrderOffer.make("ARMY_MARCH", {"burn": host}, Msg.make("card.camp.burn"))
	burn.sheet = SHEET
	burn.hint = Msg.make("card.camp.burn_hint")
	burn.error = CampBurning.unfit(repo, state, host)
	out.actions.append(burn)
	return out


## What the errand asks and what it brings, as the crown knows it, for the regiment `code` ("" for none chosen yet).
static func _terms(repo: DataRepository, state: GameState, code: String, host: String) -> FactCard:
	var realm := repo.resolve_realm("raider_realm")
	var card := FactCard.new(SHEET, host, Msg.make("card.burn_camp.title"), realm, repo.realm_label(realm))
	card.subtitle = Msg.make("card.camp.title")
	if code != "":
		__say_the_way(card, repo, state, code, host)
	card.say("burn_guard", __guard(repo, state, host))
	__say_the_town(card, repo, state, host)
	card.say("burn_host", Msg.make("card.burn_camp.host_afield" if EnemyFood.news_of(state, host) != null else "card.burn_camp.host_unclear"))
	card.say("burn_depot", Msg.make("card.burn_camp.depot", {"n": int(repo.bal("host_depot_burnt_days"))}))
	return card


static func __say_the_way(card: FactCard, repo: DataRepository, state: GameState, code: String, host: String) -> void:
	var ride := 0 if CourierSystem.needs_none(state, code) else CourierSystem.eta_days(repo, state, CourierKind.ORDINARY, code)
	var march := MarchForecast.arrival_days(repo, state, code, EnemyFood.camp_px(repo, state, host), Vector2(-1, -1), ride)
	card.say("burn_ride", Msg.make("card.burn_camp.at_once") if ride == 0 else Msg.make("card.burn_camp.days", {"n": ride}))
	if march == MarchForecast.NEVER:
		card.say("burn_march", MarchForecast.never_word(state, [code]))
		return
	march -= ride
	card.say("burn_march", Msg.make("card.burn_camp.days", {"n": march}))
	var held := ArmyStores.days_in_hand(Units.record_or_start(repo, state, code).supplies,
		ArmyStores.supply_use(repo, Units.row(repo, code, state), state))
	var spare := held - ride - 2 * march
	card.say("burn_food", Msg.make("card.burn_camp.food_left", {"n": spare}) if spare >= 0 \
		else Msg.make("card.burn_camp.food_short", {"n": -spare}))
	card.fact("burn_food").warns = spare < 0


## The men the crown knows to be about the camp: seen or reported there, as long as such news lasts.
static func __guard(repo: DataRepository, state: GameState, host: String) -> Dictionary:
	var camp := EnemyHost.home_m(repo, state, host)
	var reach := int(repo.bal("army_spread_reach_m"))
	var men := 0
	var last := -1
	for g: Sighting in Sight.sightings(state).values():
		if g.kind == Sighting.KIND_UNIT and MapCoords.within_m(Vector2i(g.x_m, g.y_m), camp, reach):
			men += g.men
			last = maxi(last, g.day)
	if men == 0:
		return Msg.make("card.burn_camp.guard_unclear")
	var age := state.absolute_day() - last
	return Msg.make("card.burn_camp.guard", {"men": Msg.num(men),
		"ago": Msg.make("sighting.ago_today") if age <= 0 else Msg.make("sighting.ago", {"n": age})})


## The nearest town that his realm holds, and how far from the camp it lies.
static func __say_the_town(card: FactCard, repo: DataRepository, state: GameState, host: String) -> void:
	var camp := EnemyHost.home_m(repo, state, host)
	var realm := repo.resolve_realm("raider_realm")
	var best := ""
	for town: String in repo.burgs:
		if state.land.realm_of_town(town) == realm and (best == "" \
				or MapCoords.dist2(MapManors.town_point_m(repo, town), camp) < MapCoords.dist2(MapManors.town_point_m(repo, best), camp)):
			best = town
	if best != "":
		card.say("burn_town", Msg.make("card.burn_camp.town", {"town": best,
			"km": roundi(sqrt(float(MapCoords.dist2(MapManors.town_point_m(repo, best), camp))) / 1000.0)}))
