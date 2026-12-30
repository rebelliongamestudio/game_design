extends GutTest
## What the realm keeps of its own affairs (RealmData).

var realm: RealmData


func before_each() -> void:
	realm = RealmData.new()


func test_its_shape_is_a_subject_s() -> void:
	assert_eq(realm.misnamed(), [] as Array[String])


func test_a_month_of_a_purse_begins_with_its_first_move() -> void:
	realm.month_of("treasury").count("treasury", 40.0, Msg.make("k"), false)
	realm.month_of("treasury").count("treasury", -10.0, Msg.make("k"), true)
	assert_eq(realm.purse_month.keys(), ["treasury"] as Array[String])
	assert_eq(realm.purse_month["treasury"].moved(), 30.0)
	var closed := realm.take_purse_months()
	assert_eq(closed["treasury"].moved(), 30.0)
	assert_true(realm.purse_month.is_empty())


func test_a_copy_has_its_own() -> void:
	realm.month_of("grain").count("grain", 5.0, Msg.make("k"), false)
	var faction := Faction.new()
	faction.stage = "petition"
	realm.found("f", faction)
	realm.ask_by_custom("knight")
	var other := realm.copy() as RealmData
	other.month_of("grain").count("grain", 5.0, Msg.make("k"), false)
	other.faction_to_write("f").stage = "grumbling"
	other.ask_by_custom("ransom")
	other.ask_outside_custom(7)
	assert_eq(realm.purse_month["grain"].moved(), 5.0)
	assert_eq(realm.factions["f"].stage, "petition")
	assert_eq(realm.aids_asked, ["knight"] as Array[String])
	assert_eq(realm.aids_outside, [] as Array[int])


func test_it_comes_back_from_a_save() -> void:
	realm.month_of("grain").count("grain", 5.0, Msg.make("k"), false)
	realm.log_world(Change.Entry.of(3, "metrics.grain", "", Msg.make("k")).by(5.0))
	realm.ask_outside_custom(7)
	realm.found("f", Faction.new())
	var saved := {}
	realm.save_into(saved)
	var back := RealmData.new()
	back.load_from(JSON.parse_string(JSON.stringify(saved)))
	assert_eq(back.to_dict(), realm.to_dict())
	assert_eq(typeof(back.aids_outside[0]), TYPE_INT)
