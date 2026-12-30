class_name LandAnswers
extends KernelAnswers
## What the kernel answers about the land (docs/architecture/KERNEL_INTERFACE.md §6): `kernel.land`: who
## holds each province, manor and town now, what a place is called, the borders, the weather, the people and
## the manors. A view asks by code and hands in neither the tables nor the state; the rules are MapOwnership's,
## MapManors', TownLand's and the others' of scripts/kernel/land/. Worked out when asked.

## The land a realm's name is written on: the middle of its largest piece (pack px), and that piece's
## ground (square px of the pack).
class Ground:
	var centre := Vector2.ZERO
	var px2 := 0.0


## A province's people.
class People:
	var rural := 0
	var urban := 0

	func all() -> int:
		return rural + urban


## A province where the king could build a road.
class RoadOffer:
	var province := ""
	var price := 0   ## from his own purse
	var gain := 0    ## gold a month


## A manor in the list of them. Of land whose books the king does not see (`full` false) `people` and `tax`
## hold only what a letter or common talk says, in words, `tax` "" for nothing; `value` and
## `buildings` are 0 and `focus` "".
class ManorRow:
	var cell := -1
	var house := ""
	var province := ""
	var full := false
	var people: Variant = 0    ## int, or a message
	var tax: Variant = 0       ## int, or a message
	var value := 0.0
	var buildings := 0
	var focus := ""


## Many manors at once: those asked for, by cell, how many each house holds of them all, and what the
## crown's house draws from its own among them.
class ManorList:
	var rows: Array[ManorRow] = []
	var houses: Dictionary[String, int] = {}
	var count := 0
	var crown_tax := 0


# --- Who holds what ------------------------------------------------------------------

## The realm that holds `province`; "" for none.
func realm_of(province: String) -> String:
	return MapOwnership.owner_of(_repo, _state(), province)


## The provinces `realm` holds, in the pack's order.
func provinces_of(realm: String) -> Array[String]:
	return MapOwnership.provinces_of(_repo, _state(), realm)


## The realm in whose land `target` lies; "" for none.
func realm_at(target: MapTarget) -> String:
	var province := MapManors.province_at(_repo, target, _state())
	return realm_of(province) if province != "" else ""


## The king's family; "" with no reign.
func crown() -> String:
	return MapManors.crown(_state())


## The province the player's view opens on; "" for none.
func home_province() -> String:
	return MapManors.home_province(_repo, _state())


## Every manor of the map by the house that holds it and the province it lies in, for who colours or fills the
## whole map.
func holdings() -> Array[MapManors.Holding]:
	return MapManors.holdings(_repo, _state())


## What the pack calls `house`: another name than its own only for a crown that was renamed as the reign began.
func pack_name_of(house: String) -> String:
	var state := _state()
	return state.house_was if state != null and state.house_was != "" and house == MapManors.crown(state) else house


## The province a town lies in; "" for no such town.
func province_of_town(town: String) -> String:
	return TownLand.province_of(_repo, _state(), town)


## The realm whose land a town stands on, whoever has taken it by arms; "" for no such town.
func realm_of_town(town: String) -> String:
	return TownLand.realm_of(_repo, _state(), town)


## The realm that holds a town now: its occupier, else the realm whose land it stands on; "" for no such town.
func holder_of_town(town: String) -> String:
	return MapOwnership.town_holder(_repo, _state(), town)


# --- What the map draws ----------------------------------------------------------------

## The land each realm's name is written on, for those that hold any, in the pack's order.
func name_grounds() -> Dictionary[String, Ground]:
	var state := _state()
	var out: Dictionary[String, Ground] = {}
	for realm in MapOwnership.holders_in(_repo, state.province_owner if state != null else {}):
		var ground := Ground.new()
		ground.centre = MapOwnership.label_anchor(_repo, state, realm)
		ground.px2 = MapOwnership.ground_of(_repo, MapOwnership.largest_piece(_repo, state, realm))
		out[realm] = ground
	return out


## Moves when a province or a manor goes to another realm or province: a change key (KERNEL_INTERFACE.md §6.3).
func border_key() -> int:
	var state := _state()
	return hash([state.get_instance_id(), state.province_owner.hash(), state.manor_province.hash()]) if state != null else 0


## Moves with anything `holdings` tells and with the crown's house, whose land has a colour of its own: a change key.
func holdings_key() -> int:
	var state := _state()
	return hash([border_key(), state.manor_owner.hash(), MapManors.crown(state), state.house_was]) if state != null else 0


## The borders as they are now, the caller's own: it holds no state and may go to a thread.
func borders() -> RealmBorders:
	return RealmBorders.now(_repo, _state())


## The borders as they are now, kept until one moves and shared by all who draw them: read, never written.
func borders_drawn() -> RealmBorders:
	return RealmBorders.of(_repo, _state())


## The outline of `province`, closed loops in pack px.
func outline_of(province: String) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	out.assign(RealmBorders.of(_repo, _state()).province_loops(province))
	return out


## Moves when the weather of any day would be another: with the reign's dice, and with a manor that goes to another
## province. A change key (KERNEL_INTERFACE.md §6.3).
func weather_key() -> int:
	var state := _state()
	return hash([state.rng.seed_value() if state.rng != null else 0, state.manor_province.hash()]) if state != null else 0


## The weather over `province` on an absolute day (weather_odds.csv's kinds).
func weather_of(province: String, day: int) -> String:
	return Weather.of(_repo, _state(), province, day)


## The same today.
func weather_now(province: String) -> String:
	return weather_of(province, _state().absolute_day())


## The province a manor lies in.
func province_of_manor(cell: int) -> String:
	return MapManors.province_of(_repo, cell, _state())


## The provinces where the armies have left nothing to forage, sorted.
func stripped_bare() -> Array[String]:
	var out: Array[String] = []
	out.assign(Forage.stripped_bare(_repo, _state()))
	return out


## Whether a wall stands round `town`.
func has_walls(town: String) -> bool:
	return TownWalls.has_walls(_repo, _state(), town)


## Its best works: "citadel", "walls", or "town" for neither.
func works_of(town: String) -> String:
	return TownWalls.works_of(_repo, _state(), town)


## The walls the crown has paid for, in building or standing, copies.
func paid_walls() -> Array[TownWall]:
	var out: Array[TownWall] = []
	if _state() != null:
		for wall in _state().town_walls:
			out.append(wall.clone() as TownWall)
	return out


## The works in building on the crown's manors, copies.
func works_under_way() -> Array[ManorWork]:
	var out: Array[ManorWork] = []
	if _state() != null:
		for work in _state().manor_works:
			out.append(work.clone() as ManorWork)
	return out


## The towns whose wall the crown has built: what a drawing of the towns turns with.
func new_walls() -> Array[String]:
	return TownWalls.standing(_state())


## The cells of land laid waste, each with what is left of its fire, 1 to 1000 (ScorchedLand.burnt_permille).
func burnt_cells() -> Dictionary[int, int]:
	var state := _state()
	var out: Dictionary[int, int] = {}
	if state == null:
		return out
	var left := ScorchedLand.burnt_permille(state)
	for province in left:
		for cell in state.hazards[ScorchedLand.hazard_of(province)].cells:
			out[cell] = left[province]
	return out


# --- What a place is called ---------------------------------------------------------------

## What lies at a point (pack px): its manor and province, or the open sea. A name, or a message.
func place_label(at: Vector2) -> Variant:
	return MapManors.place_label(_repo, _state(), at)


# --- People and manors ----------------------------------------------------------------------

## The people of each province the crown itself controls, by code.
func crown_people() -> Dictionary[String, People]:
	var state := _state()
	var out: Dictionary[String, People] = {}
	for province: String in MapManors.controlled_provinces(_repo, state):
		var people := People.new()
		people.rural = WorldFigures.whole(_repo, state, WorldField.people_path(province, "rural_population"))
		people.urban = WorldFigures.whole(_repo, state, WorldField.people_path(province, "urban_population"))
		out[province] = people
	return out


## The days `building` would take at a manor, at its province's pace now.
func days_to_build(cell: int, building: String) -> int:
	return ManorBuildings.days_to_build(_repo, _state(), cell, building)


## Where the king could build a road, the most gold first.
func road_offers() -> Array[RoadOffer]:
	var state := _state()
	var out: Array[RoadOffer] = []
	for province in ProvinceRoads.sites(_repo, state):
		var offer := RoadOffer.new()
		offer.province = province
		offer.price = ProvinceRoads.price_of(_repo, state, province)
		offer.gain = ProvinceRoads.gain_of(_repo, state, province)
		out.append(offer)
	return out


## The manors of the player's realm, or with `whole_map` every one, each with what the king knows of it. With
## `house` the rows are that house's alone; the counts are of them all.
func manors(whole_map := false, house := "") -> ManorList:
	var state := _state()
	var cells: Array = []
	if whole_map:
		cells = _repo.manors.keys()
	else:
		for province in provinces_of(_repo.resolve_realm("player_realm")):
			cells.append_array(MapManors.manors_of_province(_repo, province, state))
	cells.sort()
	# a province's month is checked once, not once a manor
	var lines := RealmEconomy.lines_table(_repo, state, cells)
	var family := crown()
	var out := ManorList.new()
	out.count = cells.size()
	for cell: int in cells:
		var line: Dictionary = lines.get(cell, {})
		var holder := MapManors.owner_of(_repo, state, cell)
		out.houses[holder] = out.houses.get(holder, 0) + 1
		if holder == family:
			out.crown_tax += int(line.get("tax", 0))
		if house == "" or holder == house:
			out.rows.append(__manor_row(state, cell, holder, line))
	return out


## The change key of what letters say in `manors`: a row the king does not know in full tells its people and
## its tax by the newest letter about them, and by none once that letter is gone.
func manors_told_key() -> Array[int]:
	var out: Array[int] = []
	for letter in _state().missives:
		if letter.fact("people") != null or letter.fact("tax") != null:
			out.append(letter.id)
	return out


func __manor_row(state: GameState, cell: int, holder: String, line: Dictionary) -> ManorRow:
	var row := ManorRow.new()
	row.cell = cell
	row.house = holder
	row.province = MapManors.province_of(_repo, cell, state)
	var people := int(line.get("people", 0))
	var place := MapTargets.on_map(_repo, MapTarget.manor(cell))
	row.full = Intel.level(_repo, state, place) == "full"
	if row.full:
		# of a manor whose books he does not see, neither its buildings nor its work (MapCards.manor_card)
		row.buildings = ManorBuildings.buildings_of(state, cell).size()
		row.focus = ManorFocus.focus_of(_repo, state, cell)
		row.people = people
		row.tax = int(line.get("tax", 0))
		row.value = ManorPrice.value_of_line(_repo, state, cell, line)
	else:
		row.people = Intel.fact(_repo, state, place, "people", people)["text"]
		row.tax = Intel.estimate(_repo, state, place, "tax").get("text", "")
	return row


# --- A landmark -----------------------------------------------------------------------------

## What a height or a fort in the land is, a fact a line (MapObjects.landmark_lines).
func landmark_lines(cell: int) -> Array:
	return MapObjects.landmark_lines(_repo, _state(), cell)
