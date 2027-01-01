extends GutTest
## Where the rebels are bound when they break camp, as far as the crown's own men see them (SightLetters.way_of).

const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")

var repo: DataRepository
var s: GameState
var host := ""


func before_each() -> void:
	repo = SuiteData.repo()
	s = SuiteData.campaign(repo, 7)
	s.tick = 1
	s.day = 1
	FactionSystem.found(repo, s, "half_brother", "conspiracy", 70, ["char_lady_corina", "char_lord_edgar"])
	assert_true(Revolts._open(repo, s, "half_brother"))
	host = s.realm.revolt.host
	for code: String in s.force.regiments.keys():
		Play.place(repo, s, code, Play.town_m(repo, TownStores.depot(repo, s)), ArmySystem.ORDER_STANDBY)


## The letter of the day the rebels break camp, when the crown's men see `km` far.
func __letter(km: float) -> Missive:
	repo.balance["player_sight_km"] = km
	s.day += repo.ai_doctrines[RaidHost.ROLE_REBEL].muster_days
	var events := Play.hosts_tell(s, EnemyAi.step_day.bind(repo, s))
	events.append_array(Play.hosts_tell(s, EnemyAi._think_day.bind(repo, s)))
	return MissiveWriter._host_news(repo, s, events)


func __lines(m: Missive) -> Array:
	return m.facts.map(func(f: Missive.Fact) -> String: return Msg.key_of(f.told()))


func test_our_men_who_see_them_say_which_way_they_march() -> void:
	var m := __letter(2000.0)
	assert_eq(__lines(m), ["letter.battle.host_news_advance_rebels", "letter.battle.host_way_seen"])
	var way := Vector2.ZERO
	for code in EnemyHost.regiments_of(s, host):
		if way == Vector2.ZERO:
			way = ArmyRoute.heading_of(repo, s, code)
	assert_ne(way, Vector2.ZERO)
	assert_eq(m.facts[1].told()["params"]["compass"], MapCoords.compass_words(MapCoords.facing_deg(way)))
	assert_false(Words.text(NameAnswers._of(repo, s), m.facts[1].told()).contains(repo.burg_label(s.force.hosts[host].target_id)),
		"it does not read the rebels' mind")


func test_unseen_nobody_can_say() -> void:
	var m := __letter(0.0)
	assert_eq(__lines(m), ["letter.battle.host_news_advance_rebels", "letter.battle.host_way_unseen"])
	assert_eq(Words.text(NameAnswers._of(repo, s), m.facts[1].told()), "None of our men has them in sight, so nobody can say where they are bound.")


func test_men_seen_standing_are_not_told_as_marching() -> void:
	repo.balance["player_sight_km"] = 2000.0
	for code in EnemyHost.regiments_of(s, host):
		Regiment.edit_of(s, code).order = ArmySystem.ORDER_STANDBY
	assert_eq(SightLetters.way_of(repo, s, host), Msg.ok())
