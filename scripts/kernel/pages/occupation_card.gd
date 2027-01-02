class_name OccupationCard
extends RefCounted
## What the card of a town taken by arms says of it (MapCards._burg_card), whichever side took it: since when,
## whose it was, who holds it and how long, and what it brings. Read only.

const __WALLS: Dictionary[String, String] = {"citadel": "card.taken.walls.citadel", "walls": "card.taken.walls.walls", "town": "card.taken.walls.town"}

## When the town is its holder's for good: as the days run, while it is besieged, and while his land does not reach it.
const __TERM_OURS: Array[String] = ["card.taken.term_ours", "card.taken.term_ours_besieged", "card.taken.term_ours_inland"]
const __TERM_THEIRS: Array[String] = ["card.taken.term_theirs", "card.taken.term_theirs_besieged", "card.taken.term_theirs_inland"]


## The occupation of `town`, null for none. One whose land has come to the occupier is over, though its record
## stands till the day is settled (SiegeSystem).
static func __held(repo: DataRepository, state: GameState, town: String) -> Occupation:
	var held: Occupation = state.land.occupation_of(town) if state != null else null
	return held if held != null and LandMap.land(repo, state).realm_of_town(town) != held.occupier else null


## The line under the town's name: where it lies, and that it is held by arms.
static func _under_the_name(repo: DataRepository, state: GameState, town: String, inner: Variant, outer: Variant) -> Dictionary:
	var key := "map.within"
	if __held(repo, state, town) != null:
		key = "map.within_ours" if _is_ours(repo, state, town) else "map.within_theirs"
	return Msg.make(key, {"inner": inner, "outer": outer})


## Whether `town` is held by arms, by either side.
static func _is_taken(repo: DataRepository, state: GameState, town: String) -> bool:
	return __held(repo, state, town) != null


## Whether `town` is another realm's and the crown's men have taken it.
static func _is_ours(repo: DataRepository, state: GameState, town: String) -> bool:
	var held := __held(repo, state, town)
	return held != null and held.occupier == repo.resolve_realm("player_realm")


static func _say(card: FactCard.OfLand, repo: DataRepository, state: GameState) -> void:
	var held := __held(repo, state, card.code)
	if held == null:
		return
	card.say("taken_since", Msg.make("card.taken.since", {"date": Calendar.date_of_day(held.day),
		"day": state.absolute_day() - held.day + 1}))
	if not _is_ours(repo, state, card.code):
		card.say("taken_by", held.by)
		card.say("taken_brings", __brings(repo, state, card.code, "card.taken.brings_them"))
		__say_term(card, repo, state, false)
		return
	card.say("taken_from", MapObjects._realm_title(repo, held.from), RealmCards._page_of(repo, state, held.from))
	var units := SiegeSystem.holders_of(repo, state, card.code)
	var men := 0
	for code in units:
		men += ArmySystem.fit_count(repo, state, code)
	card.say("taken_garrison", Msg.make("card.taken.garrison", {"n": units.size(), "men": Msg.grouped(men)}))
	card.say("taken_walls", Msg.make(__WALLS[TownWalls.works_of(repo, state, card.code)]))
	card.say("taken_stores", Msg.make("card.taken.stores"))
	card.say("taken_brings", __brings(repo, state, card.code, "card.taken.brings_us"))
	__say_term(card, repo, state, true)
	card.say("taken_kept", Msg.make("card.taken.kept"))
	var worth := RevoltReport.worth_of(repo, state, card.code)
	if not Msg.is_ok(worth):
		card.say("taken_war", worth)


## How long until the town is its holder's for good (TownPasses), or what keeps it from being so.
static func __say_term(card: FactCard.OfLand, repo: DataRepository, state: GameState, ours: bool) -> void:
	if not TownPasses.counts(repo, state, card.code):
		return
	var days := TownPasses.days_left(repo, state, card.code)
	var says := __TERM_OURS if ours else __TERM_THEIRS
	var key := says[0]
	if TownPasses.is_besieged(repo, state, card.code):
		key = says[1]
	elif TownPasses.goes_to(repo, state, card.code) == "":
		key = says[2]
	card.say("taken_term", Msg.make(key, {"days": days}))


## The share its holder gets of what the land makes, what that is, and the share that comes next.
static func __brings(repo: DataRepository, state: GameState, town: String, key: String) -> Dictionary:
	var month := HeldLand.month_of(repo, state, town)
	@warning_ignore("integer_division")  # the shares are whole per cents
	var words := {"share": HeldLand.share_of(repo, state, town) / 10, "tax": Msg.num(month.tax),
		"strategic_as_strategic_carts": month.strategic, "civil_as_civil_carts": month.civil, "next": ""}
	var next := HeldLand.next_share(repo, state, town)
	if next != null:
		@warning_ignore("integer_division")
		words["next"] = Msg.make("card.taken.next", {"share": next.share_permille / 10,
			"date": Calendar.date_of_day(HeldLand.day_of(state, town, next))})
	return Msg.make(key, words)
