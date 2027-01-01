class_name CourierCard
extends RefCounted
## A courier's fact card for the left column
## (invariant 10): a FactCard.Rider. The painting is CardArt's, by courier kind.

## The ground a rider is on, by its code: the key of its words.
const __GROUND := {"road": "courier.ground.road", "trail": "courier.ground.trail", "offroad": "courier.ground.offroad",
	"river": "courier.ground.river", "sea": "courier.ground.sea"}
## A courier's kind, by its code: the key of its word.
const __KINDS := {"ordinary": "courier.kind.ordinary", "secret": "courier.kind.secret"}


## A courier's title, a message: where he rides and for what.
static func _title(repo: DataRepository, state: GameState, id: int) -> Dictionary:
	var c := Courier.find(state, id) if state != null else null
	if c == null:
		return Msg.make("courier.title.unknown")
	return Errands.of(repo, state, c, c.first()).title()


## What a courier carries, an order after another in the sequence they run
## ("Supply orders for … · Orders to carry 10 days · Orders to march"): a
## message whose `orders` the screen words and joins.
static func _carrying_words(repo: DataRepository, state: GameState, c: Courier) -> Dictionary:
	return Msg.make("courier.carrying", {"orders": Errands.all_of(repo, state, c).map(func(errand: Errand) -> Dictionary:
		return errand.carried())})


## "Rain ×0.85", or just "Clear": the province and manor cards say what the
## factor is for; a courier's card is about his ride. The weather's label, or
## a message with its factor.
static func _weather_short(repo: DataRepository, kind: String) -> Variant:
	var permille := Weather.speed_permille(repo, kind)
	if permille >= 1000:
		return WeatherKind.label_of(repo, kind)
	return Msg.make("courier.card.weather", {"weather": WeatherKind.label_of(repo, kind), "times": "%.2f" % (float(permille) / 1000.0)})


## Whether the weather here is foul enough for the card's foul-weather
## painting: it slows a rider to courier_paint_foul_permille or less. The
## card carries the flag; which painting that is, and whether it is
## installed, is CardArt's (scripts/ui/).
static func _foul_weather(repo: DataRepository, weather: String) -> bool:
	return repo.weather_kinds.has(weather) \
		and Weather.speed_permille(repo, weather) <= int(repo.bal("courier_paint_foul_permille"))


## The card; null for a courier who rides no more.
static func _card(repo: DataRepository, state: GameState, id: int) -> FactCard.Rider:
	var c := Courier.find(state, id) if state != null else null
	if c == null:
		return null
	var realm := repo.resolve_realm("player_realm")
	var realm_label := repo.realm_label(realm)
	var wx := Weather.at(repo, state, MapCoords.metres_to_pack(repo, c.at()), state.absolute_day())
	var ground := String(c.path[0][2]) if not c.path.is_empty() else "offroad"
	var out := FactCard.Rider.new("courier", "", _title(repo, state, id), realm, "C")
	out.subtitle = Msg.make("courier.card.spy_of", {"kingdom_label": realm_label}) if c.is_spy() \
		else Msg.make("courier.card.courier_of", {"kind": Msg.make(String(__KINDS.get(c.kind, "courier.kind.ordinary"))),
			"kingdom_label": realm_label})
	out.courier_kind = c.kind
	out.foul_weather = _foul_weather(repo, wx)
	# short: the fixed left column wraps a long value line by line, and
	# the title already names the regiment
	out.say("carrying", Errands.of(repo, state, c, c.first()).carried() if c.is_spy() else _carrying_words(repo, state, c))
	out.say("ordered", Calendar.date_of_day(c.issued))
	out.say("arrives", Msg.make("courier.card.arrives", {"n": CourierSystem.days_left(repo, state, c)}))
	out.say("ground", Msg.make(String(__GROUND[ground])) if __GROUND.has(ground) else ground)
	out.say("weather", _weather_short(repo, wx))
	return out
