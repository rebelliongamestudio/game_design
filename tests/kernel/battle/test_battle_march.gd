extends GutTest
## The march of a regiment that a battle stops (BattleMarch): it goes on when the battle is over, by a
## newer order it does not, and one that fell back is told of in the battle's letter, which offers it again.
const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")

## Everybody the test does not place stands here, out of the way.
const FAR := Vector2i(1000, 1000)
const TOWARD := Vector2i(0, 40000)

var repo: DataRepository
var s: GameState
var engine: TickEngine
var marcher: String
var comrade: String
var foe: String
var home: Vector2i


func before_each() -> void:
	repo = SuiteData.flat_ground(SuiteData.repo())
	repo.balance["army_clearance_on"] = 0.0
	s = SuiteData.summoned(repo, SuiteData.campaign(repo, 61042))
	s.tick = 1
	s.day = 10
	Battle.take_off(s, Battle.ids(s))
	SuiteData.clear_hosts(s)
	var land := Play.by_size(repo, Play.land_regiments(repo), false)
	comrade = String(land[0])
	marcher = String(land[1])
	foe = String(s.force.foes.keys()[0])
	s.force.foes = {foe: s.force.foes[foe]}
	for unit: String in s.force.regiments:
		_put(unit, FAR)
	home = _dry_ground()
	_put(marcher, home)
	_put(foe, FAR + Vector2i(0, 300000))
	engine = TickEngine.new(repo)


func _dry_ground() -> Vector2i:
	for burg: Burg in repo.burgs.values():
		var at := MapCoords.pack_to_metres(repo, burg.at)
		var dry := func(by: Vector2i) -> bool:
			return Msg.is_ok(ActionValidators.place_refusal(repo, Units.row(repo, marcher, s),
				MapCoords.metres_to_pack(repo, at + by), "off_map", "sea"))
		if [Vector2i.ZERO, Vector2i(3000, 8000), Vector2i(6000, 8000), Vector2i(0, 20000), TOWARD].all(dry):
			return at
	return Vector2i.ZERO


func _put(unit: String, at: Vector2i) -> void:
	var e := Regiment.edit_of(s, unit)
	e.x_m = at.x
	e.y_m = at.y
	e.dest_x_m = at.x
	e.dest_y_m = at.y
	e.order = ArmySystem.ORDER_GARRISON
	for key: String in ["departure", "route_m", "waypoints_m"]:
		e.march.unset(key)
	e.unset("camp_town")
	e.camp_state = Regiment.from_dict({"camp_state": {"phase": CampSystem.NONE}}).camp_state
	e.supplies = 400000
	e.morale = 90


## A comrade fights the foe beside the road, and the marcher is sent past them.
func _fight_beside_the_road() -> void:
	_put(comrade, home + Vector2i(3000, 8000))
	_put(foe, home + Vector2i(6000, 8000))
	ArmyRoute.set_march_m(repo, s, marcher, home + TOWARD, [home + Vector2i(0, 20000)])
	Regiment.edit_of(s, marcher).hold_after = Regiment.HoldAfter.new("hold", 90, 1)


func _at() -> Vector2i:
	return Units.at_m(repo, s, marcher)


func _until(what: Callable, days := 30) -> bool:
	for _i: int in days:
		if what.call():
			return true
		Play.day(engine, s, true)
	return what.call()


func _joined() -> bool:
	return _until(func() -> bool: return Battle.of(s, marcher) != null, 6)


func _over() -> bool:
	return _until(func() -> bool: return Battle.of(s, marcher) == null)


func _letters(key: String) -> Array:
	var out: Array = []
	for letter: Missive in s.post.missives:
		for fact in letter.facts:
			if Msg.key_of(fact.told()) == key:
				out.append(letter)
	return out


func test_a_march_with_a_fight_beside_the_road_arrives_whole() -> void:
	_fight_beside_the_road()
	assert_true(_joined(), "it comes to help")
	assert_eq(s.force.regiments[marcher].order, ArmySystem.ORDER_GARRISON, "and stands in the line")
	s = SuiteData.reloaded(s)
	Regiment.edit_of(s, foe).morale = 1   # the foe is soon beaten
	assert_true(_over())
	assert_ne(_at(), home + TOWARD)
	assert_true(_until(func() -> bool: return _at() == home + TOWARD), "stands at %s, bound for %s" % [_at(), home + TOWARD])
	assert_eq(s.force.regiments[marcher].facing_deg, 90, "to the front it was to take")
	assert_eq(s.force.regiments[marcher].march.departure, null)
	assert_gt(s.force.regiments[marcher].supplies, 0)
	assert_true(_until(func() -> bool: return _letters("letter.battle.march_goes_on").size() == 1), "the battle's letter said so")


func test_a_newer_order_ends_the_march_that_waits() -> void:
	for order: String in ["ARMY_GARRISON", "ARMY_MARCH"]:
		before_each()
		_fight_beside_the_road()
		assert_true(_joined())
		var stands := _at()
		if order == "ARMY_GARRISON":
			ArmyRoute.set_garrison(repo, s, marcher)
		else:
			ArmyRoute.set_march_m(repo, s, marcher, home)
		assert_eq(s.force.regiments[marcher].march.departure, null, order)
		Regiment.edit_of(s, foe).morale = 1
		assert_true(_over())
		for _i: int in 4:
			Play.day(engine, s, true)
		assert_lt(_at().y, home.y + 20000, "%s: it does not go the old way from %s" % [order, stands])


func test_one_that_falls_back_gives_its_march_up_and_the_letter_offers_it_again() -> void:
	_fight_beside_the_road()
	assert_true(_joined())
	Regiment.edit_of(s, marcher).morale = 1
	assert_true(_until(func() -> bool: return not _letters("letter.battle.march_given_up").is_empty()), "the king is told")
	assert_eq(s.force.regiments[marcher].march.departure, null)
	var letter: Missive = _letters("letter.battle.march_given_up")[0]
	s.realm.treasury = 5000.0
	var again := func() -> Array:
		return MissiveBoard.orders_of(repo, s, letter).filter(func(o: OrderOffer) -> bool: return o.request.params["regiment"] == marcher)
	assert_true(_over())
	var offers: Array = again.call()
	assert_eq(offers.size(), 1)
	assert_eq(offers[0].error, Msg.ok())
	assert_eq(offers[0].request.action_code, "ARMY_MARCH")
	var out := engine.actions.execute(offers[0].request, s)
	assert_true(out.ok, str(out.to_dict()))
	if CourierSystem.riding_march(s, marcher) != null:
		assert_eq(Msg.key_of((again.call() as Array)[0].error), "order.refused.march_rides", "sent, and not to be paid twice")
	assert_true(_until(func() -> bool: return CourierSystem.riding_march(s, marcher) == null, 20))
	var e: Regiment = s.force.regiments[marcher]
	assert_true(MapCoords.within_m(Vector2i(e.dest_x_m, e.dest_y_m), home + TOWARD, 100), "sent there again: %s" % [Vector2i(e.dest_x_m, e.dest_y_m) - home])
	assert_eq(again.call(), [], "on its way: nothing more to offer")


func test_one_that_stood_or_follows_a_foe_keeps_no_march() -> void:
	_fight_beside_the_road()
	Regiment.edit_of(s, marcher).follow_foe = foe
	BattleMarch._halt(s, marcher)
	assert_eq(s.force.regiments[marcher].march.departure, null, "ArmyAttack aims it anew each day")
	Regiment.edit_of(s, marcher).unset("follow_foe")
	BattleMarch._halt(s, marcher)
	assert_eq(s.force.regiments[marcher].march.departure, null, "it stood")
	assert_eq(BattleMarch.goes_on_to(repo, s, marcher), CampSlots.NONE)
	assert_eq(BattleMarch.given_up(repo, s, marcher), CampSlots.NONE)
