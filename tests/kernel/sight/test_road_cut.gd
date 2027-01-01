extends GutTest
## Who cuts a supply road, as far as the crown knows, and what is said and drawn of it.

const SuiteData := preload("res://tests/suite_data.gd")
const HOST := "raid_main"

var repo: DataRepository
var s: GameState
var code := ""
var town := ""
var _stands: Dictionary = {}


func before_each() -> void:
	repo = SuiteData.repo()
	s = SuiteData.campaign(repo, 42)
	_stands = repo.pack_stances.duplicate()
	s.force.foes.clear()
	s.sight.sightings.clear()
	var realm := repo.resolve_realm("player_realm")
	for kingdom: String in s.realm.realms:
		repo.pack_stances["%s>%s" % [realm, kingdom]] = "Neutral"
		ForeignRealm.edit_of(s, kingdom).band = "Neutral"
	repo.pack_stances["%s>%s" % [realm, _raider()]] = "Enemy"
	ForeignRealm.edit_of(s, _raider()).band = "Enemy"
	# a road with no enemy near it, long enough for two to stand on it apart
	for unit: String in s.force.regiments:
		if Units.is_naval(repo, unit, s):
			continue
		for from: String in TownStores.realm_towns(repo, s):
			var road := SupplyLines.road_px(repo, s, unit, from)
			if SupplyLines.road_km(repo, road) > 60 and SupplyLines._cut_point(repo, s, road) == null:
				code = unit
				town = from
				s.march.set_line(code, SupplyLines._new_record(town, 1000, 1))
				s.march.line_to_write(code).state = SupplyLines.FLOWING
				return
	fail_test("no quiet road in the pack")


func after_each() -> void:
	repo.pack_stances = _stands
	DevMode.on = false


func _raider() -> String:
	return repo.resolve_realm("raider_realm")


func _garrisons() -> Array:
	var out: Array = s.force.army_roster.keys().filter(func(unit: String) -> bool:
		return s.force.army_roster[unit].kingdom_code == _raider() and not s.force.army_roster[unit].is_naval and ArmySeats.camped_by(repo, s, unit) != "")
	out.sort()
	return out


## The place `share` of the way along the road from the town, pack px.
func _on_the_road(share: float) -> Vector2:
	var road := SupplyLines.road_px(repo, s, code, town)
	return road[int(share * (road.size() - 1))]


func _stand(unit: String, share: float) -> void:
	var moved := s.force.unit_to_write(unit)
	moved.x = _on_the_road(share).x
	moved.y = _on_the_road(share).y


## `unit` becomes a column of `host`, on the road.
func _stand_as_host(unit: String, share: float, host := HOST) -> void:
	var entry := ArmySystem.starting_state(repo, s.force.army_roster[unit], s)
	entry.host = host
	s.force.put_foe(unit, entry)
	var at := MapCoords.pack_to_metres(repo, _on_the_road(share))
	Regiment.edit_of(s, unit).x_m = at.x
	Regiment.edit_of(s, unit).y_m = at.y


## The crown sees nothing, or only the places of `units`.
func _seeing(units: Array = []) -> RoadCut.Today:
	var today := RoadCut.Today.of(repo, s)
	var view := today.view(repo, s)
	view.fans = []
	view.points = units.map(func(unit: String) -> Vector2i: return Units.at_m(repo, s, unit))
	view.reach_m = 100
	return today


func _who(cut: RoadCut) -> String:
	return Words.text(NameAnswers._of(repo, s), cut.who(s))


func _help(cut: RoadCut) -> String:
	return Words.text(NameAnswers._of(repo, s), cut.help())


func _cut_day() -> Array:
	var news := SupplyLines.day_step(repo, s, s.post.couriers).filter(func(e: RegimentNews) -> bool: return e.kind == "cut")
	assert_eq(SupplyLines.state_of(s, code), SupplyLines.CUT)
	return news


func test_an_open_road_is_cut_by_nobody() -> void:
	SupplyLines.day_step(repo, s, s.post.couriers)
	assert_null(RoadCut.of(repo, s, code))
	assert_eq(RoadCut.broken_words(repo, s, code), "")
	assert_true(RoadCut.roads(repo, s).is_empty())


func test_two_hosts_of_one_realm_are_told_by_their_number() -> void:
	var units := _garrisons().slice(0, 2)
	_stand_as_host(units[0], 0.4)
	_stand_as_host(units[1], 0.7, "raid_reserve")
	_cut_day()
	assert_eq(_who(RoadCut.of(repo, s, code, _seeing(units))), "2 hosts of %s" % repo.realm_label("raider_realm"))


func test_a_garrison_is_named_by_its_town() -> void:
	var unit: String = _garrisons()[0]
	var its_town := ArmySeats.camped_by(repo, s, unit)
	_stand(unit, 0.5)
	_cut_day()
	var cut := RoadCut.of(repo, s, code, _seeing([unit]))
	assert_eq(_who(cut), "the garrison of %s" % repo.burg_label(its_town))
	assert_string_contains(_help(cut), "Take %s first" % repo.burg_label(its_town))


func test_a_host_is_driven_off() -> void:
	var unit: String = _garrisons()[0]
	_stand_as_host(unit, 0.5)
	_cut_day()
	var cut := RoadCut.of(repo, s, code, _seeing([unit]))
	assert_eq(_who(cut), Words.text(NameAnswers._of(repo, s), Msg.make("sighting.host")))
	assert_string_starts_with(_help(cut), "Drive them off")


func test_two_on_the_road_are_both_named_and_the_wagons_stop_at_the_first() -> void:
	var units := _garrisons()
	var its_town := ArmySeats.camped_by(repo, s, units[0])
	_stand(units[0], 0.75)
	_stand_as_host(units[1], 0.25)
	_cut_day()
	var cut := RoadCut.of(repo, s, code, _seeing([units[0], units[1]]))
	assert_eq(cut.known.size(), 2)
	assert_eq(cut.known[0].host, HOST, "from the town outward")
	assert_eq(cut.known[1].town, its_town)
	assert_lt(cut.at.distance_to(_on_the_road(0.25)), cut.at.distance_to(_on_the_road(0.75)))
	assert_string_contains(_help(cut), "drive the host off")


## Neither the words nor the place give away who an unseen enemy is, whatever DEV MODE shows.
func test_an_enemy_nobody_has_seen_is_not_named() -> void:
	var units := _garrisons()
	_stand_as_host(units[0], 0.5)
	_cut_day()
	for on: bool in [false, true]:
		DevMode.on = on
		var cut := RoadCut.of(repo, s, code, _seeing())
		assert_true(cut.known.is_empty())
		assert_eq(_who(cut), "an enemy we have not seen")
		var said := Words.text(NameAnswers._of(repo, s), cut.words(repo, s, town))
		assert_string_contains(said, Words.text(NameAnswers._of(repo, s), MapManors.place_label(repo, s, cut.at)))
		assert_false(said.contains(repo.realm_label(_raider())), said)
		var line := SupplyLines.line(s, code)
		assert_eq(cut.at, MapCoords.metres_to_pack(repo, Vector2i(line.cut_x_m, line.cut_y_m)), "where the line says it was cut")


## A foe the crown knows of is named, and one it has not seen beside him is not told of.
func test_an_unseen_enemy_beside_a_known_one_is_left_out() -> void:
	var units := _garrisons()
	_stand(units[0], 0.75)
	_stand_as_host(units[1], 0.25)
	_cut_day()
	var cut := RoadCut.of(repo, s, code, _seeing([units[0]]))
	assert_eq(cut.known.size(), 1)
	assert_ne(cut.known[0].town, "")


func test_the_last_word_of_a_foe_counts_while_he_stands_there() -> void:
	var unit: String = _garrisons()[0]
	_stand_as_host(unit, 0.5)
	_cut_day()
	var at := Units.at_m(repo, s, unit)
	Sighting._record(s, unit, Sighting._make(Sighting.KIND_UNIT, unit, at, 1, Sighting.SPY, 500))
	assert_eq(RoadCut.of(repo, s, code, _seeing()).known.size(), 1, "a spy told where he stands")
	Sighting._record(s, unit, Sighting._make(Sighting.KIND_UNIT, unit, at + Vector2i(5000, 0), 2, Sighting.SPY, 500))
	assert_true(RoadCut.of(repo, s, code, _seeing()).known.is_empty(), "he has moved since")


func test_the_letter_and_the_card_say_it() -> void:
	var unit: String = _garrisons()[0]
	_stand(unit, 0.5)
	s.post.missives.clear()
	ArmyLetters._file(repo, s, _cut_day())
	var cut := RoadCut.of(repo, s, code)
	var said := Words.text(NameAnswers._of(repo, s), s.post.missives[0].facts[0].told())
	assert_string_contains(said, _who(cut))
	assert_string_contains(said, _help(cut))
	assert_eq(RoadCut.broken_words(repo, s, code), cut.words(repo, s, town))
	var stats := MapRegiments._army_card(repo, code, s).stats.filter(func(one: FactCard.Stat) -> bool: return one.code == "army_supply_line")
	assert_string_contains(Words.text(NameAnswers._of(repo, s), stats[0].text), _who(cut))
	assert_true(stats[0].warns)


## Regiments whose roads one enemy cuts at one place share a line; another cut has its own.
func test_roads_cut_alike_share_a_line() -> void:
	_stand(_garrisons()[0], 0.5)
	var beside: String = s.force.regiments.keys().filter(func(unit: String) -> bool: return unit != code and not Units.is_naval(repo, unit, s))[0]
	var there := Regiment.edit_of(s, beside)
	there.x_m = Units.at_m(repo, s, code).x
	there.y_m = Units.at_m(repo, s, code).y
	s.march.set_line(beside, SupplyLines._new_record(town, 1000, 1))
	s.march.line_to_write(beside).state = SupplyLines.FLOWING
	var letter := MissiveWriter._supply_dispatch(repo, s, _cut_day())
	assert_eq(letter.facts.size(), 1)
	for unit: String in [code, beside]:
		assert_string_contains(Words.text(NameAnswers._of(repo, s), letter.facts[0].told()), Units.label_of(repo, unit, s))
	Regiment.edit_of(s, beside).x_m += 60000
	assert_eq(MissiveWriter._supply_dispatch(repo, s, RegimentNews._of_rows([{"type": "cut", "regiment": code, "town": town, "by": _raider()},
		{"type": "low", "regiment": beside, "town": town, "days": 3}])).facts.size(), 2)


func test_the_road_is_drawn_from_the_town_to_the_cut() -> void:
	_stand(_garrisons()[0], 0.5)
	_cut_day()
	var roads := RoadCut.roads(repo, s)
	assert_eq(roads.keys(), [code])
	var whole := SupplyLines.road_px(repo, s, code, town)
	assert_eq(roads[code][0], whole[0])
	assert_almost_eq(roads[code][-1].distance_to(RoadCut.of(repo, s, code).at), 0.0, 0.5)
	assert_lt(SupplyLines.road_km(repo, roads[code]), SupplyLines.road_km(repo, whole))


## Reading it changes nothing, and the save holds nothing of it.
func test_reading_it_writes_nothing() -> void:
	_stand(_garrisons()[0], 0.5)
	_cut_day()
	var before := JSON.stringify(s.to_dict())
	RoadCut.roads(repo, s)
	RoadCut.broken_words(repo, s, code)
	assert_eq(JSON.stringify(s.to_dict()), before)
