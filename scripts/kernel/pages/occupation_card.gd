class_name OccupationCard
extends RefCounted
## What the card of a town taken by arms says of it (MapCards.burg_card), whichever side took it: since when,
## whose it was, who holds it and how long, and what it brings. Read only.

const WALLS: Dictionary[String, String] = {"citadel": "card.taken.walls.citadel", "walls": "card.taken.walls.walls", "town": "card.taken.walls.town"}


## The occupation of `town`, null for none. One whose land has come to the occupier is over, though its record
## stands till the day is settled (SiegeSystem).
static func __held(repo: DataRepository, state: GameState, town: String) -> Occupation:
	var held: Occupation = state.occupations.get(town) if state != null else null
	return held if held != null and MapOwnership.owner_of(repo, state, repo.province_of_burg(town)) != held.occupier else null


## The line under the town's name: where it lies, and that it is held by arms.
static func under_the_name(repo: DataRepository, state: GameState, town: String, inner: Variant, outer: Variant) -> Dictionary:
	var key := "map.within"
	if __held(repo, state, town) != null:
		key = "map.within_ours" if is_ours(repo, state, town) else "map.within_theirs"
	return Msg.make(key, {"inner": inner, "outer": outer})


## Whether `town` is held by arms, by either side.
static func is_taken(repo: DataRepository, state: GameState, town: String) -> bool:
	return __held(repo, state, town) != null


## Whether `town` is another realm's and the crown's men have taken it.
static func is_ours(repo: DataRepository, state: GameState, town: String) -> bool:
	var held := __held(repo, state, town)
	return held != null and held.occupier == repo.resolve_realm("player_realm")


static func say(card: FactCard.Land, repo: DataRepository, state: GameState) -> void:
	var held := __held(repo, state, card.code)
	if held == null:
		return
	card.say("taken_since", Msg.make("card.taken.since", {"date": Calendar.date_of_day(held.day),
		"day": state.absolute_day() - held.day + 1}))
	if not is_ours(repo, state, card.code):
		card.say("taken_by", held.by)
		card.say("taken_brings", __brings(repo, state, card.code, "card.taken.brings_them"))
		return
	card.say("taken_from", MapObjects.realm_title(repo, held.from), RealmCards.page_of(repo, state, held.from))
	var units := SiegeSystem.holders_of(repo, state, card.code)
	var men := 0
	for code in units:
		men += ArmySystem.fit_count(repo, state, code)
	card.say("taken_garrison", Msg.make("card.taken.garrison", {"n": units.size(), "men": Msg.grouped(men)}))
	card.say("taken_walls", Msg.make(WALLS[TownWalls.works_of(repo, state, card.code)]))
	card.say("taken_stores", Msg.make("card.taken.stores"))
	card.say("taken_brings", __brings(repo, state, card.code, "card.taken.brings_us"))
	card.say("taken_kept", Msg.make("card.taken.kept"))
	var worth := RevoltReport.worth_of(repo, state, card.code)
	if not Msg.is_ok(worth):
		card.say("taken_war", worth)


## The share its holder gets of what the land makes, what that is, and the share that comes next.
static func __brings(repo: DataRepository, state: GameState, town: String, key: String) -> Dictionary:
	var month := HeldLand.month_of(repo, state, town)
	@warning_ignore("integer_division")  # the shares are whole per cents
	var said := {"share": HeldLand.share_of(repo, state, town) / 10, "tax": Msg.num(month.tax),
		"strategic": Msg.num(month.strategic), "civil": Msg.num(month.civil), "next": ""}
	var next := HeldLand.next_share(repo, state, town)
	if next != null:
		@warning_ignore("integer_division")
		said["next"] = Msg.make("card.taken.next", {"share": next.share_permille / 10,
			"date": Calendar.date_of_day(HeldLand.day_of(state, town, next))})
	return Msg.make(key, said)
