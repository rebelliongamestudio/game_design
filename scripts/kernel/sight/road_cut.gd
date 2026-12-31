class_name RoadCut
extends RefCounted
## Who stands on a cut supply road, as far as the crown knows: a town's garrison, a host in the field, or an
## enemy nobody of the king's has seen. Read only: a line keeps where it was cut and by which kingdom
## (SupplyLine), and who stands there today is read from the state. What the crown knows is `Sight`'s, never
## DEV MODE's, for a letter keeps it.

## The town whose garrison stands on the road, "" for none; of a foe the crown knows.
class Cutter:
	extends RefCounted
	var town := ""
	var host := ""
	var regiment := ""


## What many roads of one day are read against: where the foes stand and, for the first that needs it, what the
## crown sees.
class Today:
	extends RefCounted
	var foes: SupplyLines.Foes = null
	var __view: Sight.View = null

	static func of(repo: DataRepository, state: GameState) -> Today:
		var out := Today.new()
		out.foes = SupplyLines.Foes.of(repo, state)
		return out

	func view(repo: DataRepository, state: GameState) -> Sight.View:
		if __view == null:
			__view = Sight.View.of(repo, state)
		return __view


## Where the wagons stop, PACK px: at the first known foe on the road from the town; with none known, where the
## line says it was cut.
var at := Vector2.ZERO
## Each known garrison, host or lone regiment once, from the town outward; empty for a foe nobody has seen.
var known: Array[Cutter] = []
## The whole road from the town to the regiment, PACK px.
var __road := PackedVector2Array()


## The cut of `code`'s supply road, null when it is not cut.
static func of(repo: DataRepository, state: GameState, code: String, today: Today = null) -> RoadCut:
	var ln := SupplyLines.line(state, code)
	if ln == null or ln.state != SupplyLines.CUT:
		return null
	var out := RoadCut.new()
	out.at = MapCoords.metres_to_pack(repo, Vector2i(ln.cut_x_m, ln.cut_y_m))
	var route := SupplyRoad.route_px(repo, state, code)
	out.__road = route
	var siege := SupplyLines.siege_cut(repo, state, code, route)
	if not siege.is_empty():   # the king's own town is besieged: he knows by whom
		out.at = siege["at"]
		out.__add("", siege["host"], "")
		return out
	if today == null:
		today = Today.of(repo, state)
	for foe in SupplyLines.on_road(repo, route, today.foes):
		if foe.way_out_of == "" and not __is_known(repo, state, foe.unit, today):
			continue
		if out.known.is_empty():
			out.at = foe.at
		var town := foe.way_out_of if foe.way_out_of != "" else __garrison_town(repo, state, foe.unit)
		var host := state.force.foes[foe.unit].host if town == "" and state.force.foes.has(foe.unit) else ""
		out.__add(town, host, foe.unit if town == "" and host == "" else "")
	return out


## Whether the crown knows that `unit` stands where it does: its last word of the unit names that place, or it
## sees the place.
static func __is_known(repo: DataRepository, state: GameState, unit: String, today: Today) -> bool:
	var stands := Units.at_m(repo, state, unit)
	var last: Sighting = state.sight.sightings.get(unit)
	return (last != null and Vector2i(last.x_m, last.y_m) == stands) or today.view(repo, state).sees(stands)


## The town `unit` garrisons, "" for a host's unit and one away from its post.
static func __garrison_town(repo: DataRepository, state: GameState, unit: String) -> String:
	if state.force.foes.has(unit):
		var town: String = state.force.foes[unit].garrison_of
		return town if town != "" and TownMilitia.at_post(repo, state, unit, town) else ""
	var seat := ArmySeats.seated_in(repo, state, unit)
	return seat if seat != "" else ArmySeats.camped_by(repo, state, unit)


func __add(town: String, host: String, regiment: String) -> void:
	for one in known:
		if one.town == town and one.host == host and one.regiment == regiment:
			return
	var cutter := Cutter.new()
	cutter.town = town
	cutter.host = host
	cutter.regiment = regiment
	known.append(cutter)


## Who cuts the road: "the garrison of Rothbrid", "the host of …", "an enemy we have not seen".
func who(state: GameState) -> Dictionary:
	if known.is_empty():
		return Msg.make("card.supply.cutter.unseen")
	var names: Array = []
	var of_the_realm := Msg.make("sighting.host")
	for one in known:
		if one.town != "":
			names.append(Msg.make("card.supply.cutter.garrison", {"town": one.town}))
		elif one.host != "":
			names.append(Msg.make(EnemyHost.told_of(state, one.host, "sighting.host")))
		else:
			names.append(Msg.make("words.regiment", {"regiment": one.regiment}))
	var hosts := names.count(of_the_realm)
	if hosts > 1:   # they have no names of their own: told once, by their number
		names[names.find(of_the_realm)] = Msg.make("card.supply.cutter.hosts", {"count": hosts})
		names = names.filter(func(name: Dictionary) -> bool: return name != of_the_realm)
	return __joined(names)


## What the king can do about it.
func help() -> Dictionary:
	if known.is_empty():
		return Msg.make("card.supply.cut_help.unseen")
	var towns := known.filter(func(one: Cutter) -> bool: return one.town != "").map(func(one: Cutter) -> Dictionary:
		return Msg.make("words.town", {"town": one.town}))
	if towns.is_empty():
		return Msg.make("card.supply.cut_help.field")
	return Msg.make("card.supply.cut_help.towns" if towns.size() == known.size() else "card.supply.cut_help.both",
		{"towns": __joined(towns)})


static func __joined(names: Array) -> Dictionary:
	return Msg.list(names)


## The whole of it for a card or the folio: the road from `town` is cut near what place, by whom, what helps.
func words(repo: DataRepository, state: GameState, town: String) -> Dictionary:
	return Msg.make("card.supply.cut_tip", {"town": town, "place": MapManors.place_label(repo, state, at),
		"who": who(state), "help": help()})


## Why `code`'s line feeds nobody, for the folio: its town lies ahead of the column, or its road is cut; "" for
## any other line.
static func broken_words(repo: DataRepository, state: GameState, code: String) -> Variant:
	var cut := of(repo, state, code)
	return SupplyLines.front_words(repo, state, code) if cut == null else cut.words(repo, state, SupplyLines.town_of(state, code))


## Every cut line's road from its town to where the wagons stop, PACK px, by regiment in code order: what the
## maps draw.
static func roads(repo: DataRepository, state: GameState) -> Dictionary[String, PackedVector2Array]:
	var out: Dictionary[String, PackedVector2Array] = {}
	var today: Today = null
	for code in SupplyLines.codes(state):
		if SupplyLines.state_of(state, code) != SupplyLines.CUT:
			continue
		if today == null:
			today = Today.of(repo, state)
		var cut := of(repo, state, code, today)
		out[code] = MapGeometry.stopped_at(cut.__road, cut.at)
	return out
