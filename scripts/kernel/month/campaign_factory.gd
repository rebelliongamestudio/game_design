class_name CampaignFactory
extends RefCounted
## Builds a new reign's GameState from the data: the opening metrics, the
## council, the army and its personnel, the raid hosts, the town stores, the
## laws, the prologue's scheduled beats. GameState is the state alone.

## Why the last new_campaign returned null ("" after a good one): the kernel's
## own reason, not player wording.
static var last_error: Variant = ""   # a message (a diagnostic), or ""

## A fresh reign from `seed_value`, or null with last_error set.
static func new_campaign(data: DataRepository, seed_value: int) -> GameState:
	NewsRegister.open()
	last_error = ""
	var split := ArmySplit.opening_sources(data)
	if not split.is_ok():
		last_error = split.error
		return null
	var s := GameState.new()
	s.map_id = data.map_id
	s.land.lay(LandMap.of(data))
	s.rng = Rng.new(seed_value)
	WorldLedger.open_figures(data, s)
	s.people.bring(CharacterFactory.build_roster(data))
	for person in data.founding:
		s.people.fill_seat(person.seat, person.id)
	s.family_name = s.people.characters["you"].family_name.strip_edges()
	# One truth: the pack's economy row seeds the
	# player's treasury and rates over the balance defaults above — after the
	# roster, because the chest is the crown's own provinces'
	# and the crown is the player character's house.
	LawSystem.begin(data, s, WorldLedger.opening_rates(data))   # first: the stores open with months of what the rates bring
	WorldLedger.seed_metrics(data, s)
	HouseContract.ensure(data, s)
	ForeignCourts.ensure(data, s)
	# The validated army as its units.
	for code: String in split.roster:
		s.force.put_unit(code, split.roster[code])
	for town: String in split.seats:
		s.land.seat_unit(town, split.seats[town])
	var personnel := MilitaryBootstrap._initialize(data, s)
	if not personnel.is_ok():
		last_error = personnel.error
		return null
	ArmySystem.ensure(data, s)
	HouseLevies.ensure(data, s)
	# The raid hosts whose camp_day has come stand at their assembly points:
	# foes, not regiments. The others come to theirs on it (EnemyAi.step_day).
	for host in data.raid_hosts:
		if host.camp_day <= s.absolute_day():
			EnemyAi.spawn(data, s, host)
	# The pools as each town holds them.
	TownStores.seed_from_pools(data, s)
	ProvinceMarkets.open_reign(data, s)
	Purses.close_month(s)   # the founding is no month's gain
	CampLaws.begin_for_foes(data, s)
	DevelopmentSystem.seed(data, s)
	# The prologue is a chain, not a pool (data/story/chapter_events.csv, game_story/chapter_0/chapter_0_events.md).
	EventSystem.lay_prologue(data, s)
	s.people.begin(RelationshipGraph.init_from_data(data), KnowledgeBase.init_from_data(data, s))
	SourceTrust.init_from_relationships(data, s)
	# The pack's zones are the reign's opening hazards.
	Hazards.seed_pack(data, s, 0)
	# The reign opens with its provinces' wealth already settled.
	Intel.settle_wealth_tiers(data, s)
	# The lean year takes from the months to come, not from what the reign opens with.
	Hazards.open_reign(data, s)
	StoryWatch.settle(data, s)
	return s
