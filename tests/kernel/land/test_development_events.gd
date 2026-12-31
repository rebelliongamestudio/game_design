extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")
## The threshold events of the development axes: ev_22..ev_30 fire off the
## crossing flags DevelopmentSystem.move raises, ev_21 off the bombard mastered (Learnings).

const IDS: Array = ["ev_21", "ev_22", "ev_23", "ev_24", "ev_25", "ev_26", "ev_27",
	"ev_28", "ev_29", "ev_30"]

var repo: DataRepository
var s: GameState
var es: EventSystem
var player: String
var neighbor: String


func before_each() -> void:
	repo = SuiteData.repo()
	s = SuiteData.campaign(repo, 42)
	player = repo.resolve_realm("player_realm")
	neighbor = repo.resolve_realm("neighbor_realm")
	# Only the development pool, and a roll that always fires, so a test sees
	# exactly which of these events the flags make eligible.
	repo.events = repo.events.filter(func(r: StoryEvent) -> bool: return IDS.has(r.event_id))
	repo.balance["event_base_chance"] = 1.0
	s.court.close_event()
	s.court.event_state_to_write().scheduled.clear()
	s.court.event_state_to_write().flags.clear()
	es = EventSystem.new(repo)


func _flags() -> Array:
	return s.court.event_state.flags


func _roll() -> String:
	s.court.close_event()
	s.court.event_state_to_write().pity = 99
	return PendingEvent.id_of(es.roll(s))


func _row(id: String) -> StoryEvent:
	return repo.events_by_id[id]


## The flag its trigger opens with; what else the trigger asks comes behind an `&`.
func _flag_of(id: String) -> String:
	return _row(id).trigger.get_slice("&", 0).trim_prefix("flag=")


func test_ten_events_with_the_agreed_shape() -> void:
	assert_eq(repo.events.size(), 10)
	for id: String in IDS:
		var row := _row(id)
		assert_true(row.once, id)
		assert_eq(row.category, "realm", id)
		assert_true(row.trigger.begins_with("flag=dev_") or id == "ev_21", id)
		assert_gte(row.weight, 50.0, id)
		var n := 0
		for c in repo.event_choices:
			if c.event_id == id:
				n += 1
				assert_ne(c.effects.strip_edges(), "", "%s/%s has a consequence" % [id, c.choice_id])
		assert_between(n, 2, 3, id + " choices")


func test_every_dev_event_resolves_in_random_events_md() -> void:
	var titles := StorySource.load_all_titles()
	for id: String in IDS:
		assert_true(repo.event_scenes.has(id), id + " scene")
		assert_ne(String(repo.event_scenes[id]).strip_edges(), "", id + " scene text")
		assert_ne(String(titles.get(id, "")).strip_edges(), "", id + " title")


func test_each_event_has_a_reachable_trigger_flag() -> void:
	# Drive a realm up through every tier and back down, and collect the flags.
	var made := {}
	for realm: String in [player, neighbor, repo.resolve_realm("raider_realm")]:
		for axis: String in DevelopmentTier.AXES:
			s.court.event_state_to_write().flags.clear()
			DevelopmentSystem.move(repo, s, realm, axis, 1000, "up")
			DevelopmentSystem.move(repo, s, realm, axis, -1000, "down")
			for f: String in _flags():
				made[f] = true
	for code in repo.learnings:
		made[Learnings.FLAG + code] = true
	for id: String in IDS:
		assert_true(made.has(_flag_of(id)), "%s trigger %s is raised by move or by what is mastered" % [id, _flag_of(id)])


func test_crossing_makes_the_event_eligible_once() -> void:
	assert_eq(_roll(), "", "no crossing, nothing fires")
	s.country.development_to_write(player).chivalry = 190
	DevelopmentSystem.move(repo, s, player, "chivalry", 20, "a tourney")
	assert_eq(_roll(), "ev_25")
	assert_true("ev_25" in s.court.event_state.once)
	assert_eq(_roll(), "", "spent")


func test_each_tier_up_event_follows_its_own_flag() -> void:
	var want := {"renaissance": ["ev_22", "ev_23"], "chivalry": ["ev_25", "ev_26", "ev_27"]}
	for axis: String in want:
		s.court.event_state_to_write().flags.clear()
		s.court.event_state_to_write().once.clear()
		DevelopmentSystem.move(repo, s, player, axis, 1000, "to the top")
		var fired: Array = []
		for i in want[axis].size():
			fired.append(_roll())
		fired.sort()
		assert_eq(fired, want[axis], axis + ": one event per tier crossed, but for the bombard's")
		assert_eq(_roll(), "")
		s.country.development_to_write(player).set(axis, 100)
		s.country.development_to_write(player).set("tier_" + axis, 0)


func test_oscillation_inside_hysteresis_does_not_refire() -> void:
	s.country.development_to_write(player).chivalry = 190
	DevelopmentSystem.move(repo, s, player, "chivalry", 20, "up")
	DevelopmentSystem.move(repo, s, player, "chivalry", -20, "back")
	DevelopmentSystem.move(repo, s, player, "chivalry", 20, "up again")
	assert_eq(DevelopmentSystem.tier(s, player, "chivalry"), 1)
	assert_eq(_flags().count("dev_chivalry_up_1"), 1)
	assert_false(_flags().has("dev_chivalry_down_1"))
	assert_eq(_roll(), "ev_25")
	assert_eq(_roll(), "")
	assert_eq(s.court.event_state.once.count("ev_25"), 1)


## The bombard's event waits for the bombard, not for the tier that lets the king choose it.
func test_the_bombards_event_waits_until_it_is_mastered() -> void:
	s.country.development_to_write(player).renaissance = 190
	DevelopmentSystem.move(repo, s, player, "renaissance", 20, "a school")
	assert_eq(_roll(), "")
	Learnings.begin(repo, s, "bombard")
	assert_eq(_roll(), "")
	Learnings.chosen(s, "renaissance", 1).begun -= repo.learnings["bombard"].days
	TickEngine.new(repo).resolve_day(s)
	assert_eq(_roll(), "ev_21")


func test_decline_event_fires_on_fall() -> void:
	s.country.development_to_write(player).chivalry = 210
	s.country.development_to_write(player).tier_chivalry = 1
	DevelopmentSystem.move(repo, s, player, "chivalry", -40, "the horse sold")
	assert_true(_flags().has("dev_chivalry_down_1"))
	assert_eq(_roll(), "ev_28")
	s.country.development_to_write(player).renaissance = 210
	s.country.development_to_write(player).tier_renaissance = 1
	DevelopmentSystem.move(repo, s, player, "renaissance", -40, "the founders left")
	assert_eq(_roll(), "ev_24")


func test_monthly_foreign_step_raises_the_flag_and_the_event() -> void:
	var ruler := ForeignRulers.ruler_of(repo, s, neighbor)
	assert_not_null(ruler)
	ruler = Character.edit_of(s, ruler.id)
	repo.traits["t_lean"] = SuiteData.filled(CharacterTrait.new(), {"trait_code": "t_lean", "leanings": {"renaissance": 80, "chivalry": 80} as Dictionary[String, int]})
	ruler.traits = ["crowned_head", "t_lean"]
	var raider := repo.resolve_realm("raider_realm")
	var warchief := ForeignRulers.ruler_of(repo, s, raider)
	assert_not_null(warchief)
	warchief = Character.edit_of(s, warchief.id)
	warchief.traits = ["crowned_head", "t_lean"]
	s.country.development_to_write(neighbor).renaissance = 198
	s.country.development_to_write(raider).chivalry = 198
	DevelopmentSystem.settle_month(repo, s, ForeignRulers.lines(repo, s))
	assert_eq(DevelopmentSystem.score(s, neighbor, "renaissance"), 213, "one step of dev_ai_step (15)")
	assert_eq(DevelopmentSystem.tier(s, neighbor, "renaissance"), 1)
	assert_true(_flags().has("dev_foreign_neighbor_realm_renaissance_up_1"))
	assert_true(_flags().has("dev_foreign_raider_realm_chivalry_up_1"))
	var fired := [_roll(), _roll()]
	fired.sort()
	assert_eq(fired, ["ev_29", "ev_30"])
	assert_eq(_roll(), "")


## A herald with a friendly challenge does not come from a realm that is at war with the crown.
func test_the_challenge_waits_until_the_raiders_are_out_of_the_realm() -> void:
	var raider := repo.resolve_realm("raider_realm")
	s.country.development_to_write(raider).chivalry = 190
	DevelopmentSystem.move(repo, s, raider, "chivalry", 20, "vows")
	assert_true(_flags().has(_flag_of("ev_30")))
	var host := Play.host(repo, RaidHost.ROLE_RAIDER)
	HostIntent.turn(repo, s, host, EnemyHost.MODE_ADVANCE, "test")
	assert_eq(_roll(), "", "its riders are over the border")
	HostIntent.turn(repo, s, host, EnemyHost.MODE_ASSEMBLE, "test")
	var town: String = TownStores.realm_towns(repo, s)[0]
	s.land.occupy(Occupation.make(town, raider, player, "", host, "", s.absolute_day(), {}))
	assert_eq(_roll(), "", "it holds a town of the crown's")
	s.land.end_occupation(town)
	assert_eq(_roll(), "ev_30")


func test_no_prose_names_a_kingdom() -> void:
	var names: Array = []
	for slot: String in repo.realm_bindings:
		names.append(repo.resolve_realm(slot).to_lower())
		names.append(repo.realm_label(slot).to_lower())
	var titles := StorySource.load_all_titles()
	for id: String in IDS:
		var texts: Array = [String(repo.event_scenes_authored[id]), String(titles[id])]
		for c in repo.event_choices:
			if c.event_id == id:
				texts.append(c.label)
		for t: Array in [texts]:
			for text: String in t:
				for n: String in names:
					if n != "":
						assert_eq(text.to_lower().find(n), -1, "%s names %s" % [id, n])
	for t in repo.templates:
		if t.key.begins_with("event_ev_2") or t.key.begins_with("event_ev_30"):
			var authored: String = t.authored_text
			for n: String in names:
				if n != "":
					assert_eq(authored.to_lower().find(n), -1, "%s names %s" % [t.key, n])


## The shipped roster, no injected traits: twelve real months lift the
## neighbour's Renaissance and the raider's Chivalry to tier 1. Hand values:
## start 100, step dev_ai_step a month, so min(100 + 12 x step, target).
func test_shipped_roster_reaches_tier_one_in_a_year() -> void:
	var raider := repo.resolve_realm("raider_realm")
	var step := int(repo.bal("dev_ai_step"))
	var per := int(repo.bal("dev_ai_target_per_pref"))
	# The invasion is not this test's: an empty town's militia fights the hosts in
	# the first months, and its battle waits for the player's acknowledgement.
	SuiteData.clear_hosts(s)
	s.force.foes.clear()
	var eng := TickEngine.new(repo)
	for i in 12:
		eng.advance(s)
	var n_pref := DevelopmentSystem.preference(repo, ForeignRulers.ruler_of(repo, s, neighbor), "renaissance")
	var r_pref := DevelopmentSystem.preference(repo, ForeignRulers.ruler_of(repo, s, raider), "chivalry")
	assert_eq(DevelopmentSystem.score(s, neighbor, "renaissance"), mini(100 + 12 * step, 100 + n_pref * per))
	assert_eq(DevelopmentSystem.score(s, raider, "chivalry"), mini(100 + 12 * step, 100 + r_pref * per))
	assert_gte(DevelopmentSystem.score(s, neighbor, "renaissance"), 200)
	assert_gte(DevelopmentSystem.score(s, raider, "chivalry"), 200)
	assert_true(_flags().has("dev_foreign_neighbor_realm_renaissance_up_1"))
	assert_true(_flags().has("dev_foreign_raider_realm_chivalry_up_1"))


## An order that is only tried on a copy moves the score there, and the story's flag is raised there alone.
func test_a_trial_raises_no_flag_in_the_reign() -> void:
	var first := repo.development_axes.filter(func(t: DevelopmentTier) -> bool: return t.axis == "chivalry" and t.tier == 1)[0] as DevelopmentTier
	var stands := s.country.development_to_write(player)
	stands.renaissance = 210
	stands.tier_renaissance = 1
	stands.chivalry = first.min_score - first.hysteresis   # as low as the tier still holds
	stands.tier_chivalry = 1
	var ask := ActionRequest.make(Learnings.ORDER, {"learning": "bombard"})
	s.realm.treasury = 100000.0
	var orders := ActionSystem.new(repo)
	assert_eq(orders.validate(ask, s), Msg.ok())
	assert_not_null(orders.cost_of(ask, s))
	assert_eq([_flags().size(), s.news_posts], [0, 0], "nothing is known of it here")
	orders.execute(ask, s)
	assert_eq(_flags(), ["dev_chivalry_down_1"])
