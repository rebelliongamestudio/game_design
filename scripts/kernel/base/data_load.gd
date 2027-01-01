class_name DataLoad
extends RefCounted
## The register of DataRepository's tables: every table that the kernel's rules read has one line here, which says what
## its lines become and where in the repository they go. `_load_into` reads them in this order. A new table needs its row
## in data/tables.csv, the class of its rows, its field in DataRepository and its line here.


## One table of data/tables.csv, and what is done with each of its lines.
class __Table:
	extends RefCounted
	var name := ""
	var take: Callable  ## (line: CsvLine)

	func _init(p_name: String, p_take: Callable) -> void:
		name = p_name
		take = p_take


## Reads every table. False, with DataCsv.last_error, when one cannot be read or says what cannot be.
static func _load_into(repo: DataRepository, dir: String) -> bool:
	for table in __court(repo) + __story(repo) + __realm(repo) + __goods_and_ground(repo) + __ledger(repo) \
			+ __intelligence(repo) + __battle(repo) + __tactics(repo) + __army(repo):
		if not DataCsv.read_lines(DataCsv.table_path(dir, table.name), table.take):
			return false
	# The scenes are not a table: the story documents hold them alone, so that no copy can drift from them.
	repo.event_scenes_authored = StorySource.load_all_scenes()
	repo.event_scenes = repo.event_scenes_authored.duplicate()
	repo.event_titles = StorySource.load_all_titles()
	__set_in_order(repo)
	DataCsv.last_error = __missing(repo, dir)
	return DataCsv.last_error == ""


## The tactics of a field battle and what each is worth against each other, from the two tables of the
## folder `dir`.
static func _tactics(repo: DataRepository, dir: String) -> bool:
	return __tactics(repo).all(func(table: __Table) -> bool:
		return DataCsv.read_lines(dir.path_join(table.name + ".csv"), table.take))


## Why the loser's fate cannot be drawn from `fates`, "" when it can.
static func _duel_fates_error(fates: Array[DuelFate]) -> String:
	var total := 0
	for some in fates:
		total += some.weight
	return "" if total > 0 else "duel_fates.csv weights total 0"


# --- The register ------------------------------------------------------------------

## The orders, what each always costs and what the council thinks of it; the council's seats, the traits, the people the
## story has, and who of them may command.
static func __court(repo: DataRepository) -> Array[__Table]:
	return [
		__keyed("policy_actions_court_additions", "action_code", __court_order, repo.actions),
		__keyed("policy_actions_domain", "action_code", ActionRule.of, repo.actions),
		__keyed("order_costs", "action_code", OrderCost.of, repo.order_costs),
		__listed("action_signatures", ActionSignature.of, repo.signatures),
		__keyed("character_traits", "trait_code", CharacterTrait.of, repo.traits),
		__keyed("council_seats", "seat_code", CouncilSeat.of, repo.seats),
		__listed("founding_council", AuthoredPerson.of, repo.founding),
		__listed("roles", AuthoredPerson.of, repo.roles),
		__keyed("commanders", "character_id", Commission.of, repo.commissions),
		__keyed("noble_quality", "identity", SoldierQuality.of, repo.noble_quality),
		__listed("relationships", AuthoredTie.of, repo.relationships),
		__listed("facts", AuthoredFact.of, repo.facts),
		__listed("candidates", SeatCandidate.of, repo.candidates),
		__listed("council_phases", PhaseRule.of, repo.council_phases),
		__listed("order_lessons", OrderLesson.of, repo.order_lessons),
		__listed("concerns", ConcernRule.of, repo.concerns),
	]


static func __story(repo: DataRepository) -> Array[__Table]:
	return [
		__keyed("world_rules", "rule_code", WorldRule.of, repo.world_rules),
		__keyed("regions", "region_code", Region.of, repo.regions),
		__keyed("locations", "location_code", Location.of, repo.locations),
		__listed("templates", TemplateLine.of, repo.templates),
		__keyed("maps", "map_id", MapPack.of, repo.maps),
		__listed("events", StoryEvent.of, repo.events),
		__listed("chapter_events", StoryEvent.of, repo.chapter_events),
		__listed("event_choices", EventChoice.of, repo.event_choices),
		__listed("chapter_event_choices", EventChoice.of, repo.chapter_event_choices),
		__Table.new("chapter_branches", func(line: CsvLine) -> void:
			var rule := BranchRule.of(line)
			(repo.chapter_branches.get_or_add(rule.branch_id, [] as Array[BranchRule]) as Array[BranchRule]).append(rule)),
		__listed("chapter_arcs", ArcEnding.of, repo.chapter_arcs),
		__listed("arc_beats", ArcBeat.of, repo.arc_beats),
		__listed("arc_stages", ArcStage.of, repo.arc_stages),
		__listed("arc_moves", ArcAnswers.of, repo.arc_moves),
		__listed("arc_texts", ArcText.of, repo.arc_texts),
		__listed("chapter_cards", TitleCard.of, repo.chapter_cards),
		__Table.new("story_people", func(line: CsvLine) -> void:
			var need := StoryNeed.of(line)
			(repo.story_needs.get_or_add(need.person, [] as Array[StoryNeed]) as Array[StoryNeed]).append(need)),
		__listed("crown_proofs", CrownProof.of, repo.crown_proofs),
		__keyed("happenings", "happening", HappeningRule.of, repo.happenings),
	]


## The laws, the factions, the houses' answers, the realm's development and what it may learn.
static func __realm(repo: DataRepository) -> Array[__Table]:
	return [
		__keyed("faction_escalation", "stage_code", FactionStage.of, repo.faction_stages),
		__keyed("factions", "faction_id", FactionRule.of, repo.factions),
		__listed("faction_leverage", FactionLeverage.of, repo.faction_leverage),
		__listed("faction_demands", FactionDemand.of, repo.faction_demands),
		__listed("faction_beats", FactionBeat.of, repo.faction_beats),
		__listed("revolt_commands", RevoltCommand.of, repo.revolt_commands),
		__listed("revolt_kin", RevoltKin.of, repo.revolt_kin),
		__listed("revolt_ends", RevoltEnd.of, repo.revolt_ends),
		__listed("world_schema", WorldField.of, repo.world_schema),
		__whole("metric_polarity", "metric", "good_direction", repo.metric_polarity),
		__listed("summons_answers", SummonsAnswer.of, repo.summons_answers),
		__listed("standing_bands", StandingBand.of, repo.standing_bands),
		__listed("held_land_shares", HeldShare.of, repo.held_shares),
		__keyed("laws", "law_code", LawRule.of, repo.laws),
		__listed("law_effects", LawEffect.of, repo.law_effects),
		__listed("development_axes", DevelopmentTier.of, repo.development_axes),
		__listed("development_tier_effects", TierEffect.of, repo.development_tier_effects),
		__keyed("learning", "code", LearningRule.of, repo.learnings),
		__Table.new("learning_effects", func(line: CsvLine) -> void:
			repo.learning_effects.append(LearningEffect.of(line))
			if not repo.learnings.has(line.text("code")):
				line.wrong("code", "learning.csv has no such thing")),
		__Table.new("honour_bound_options", func(line: CsvLine) -> void:
			(repo.honour_bound_options.get_or_add(line.text("law_code"), []) as Array).append(line.text("value"))),
	]


## army_speed.csv has every arm and is read before the other tables of the arms: its order is the arms' order, in the
## lists and in a regiment's split.
static func __goods_and_ground(repo: DataRepository) -> Array[__Table]:
	return [
		__keyed("goods_economy", "good_code", GoodWorth.of, repo.goods_economy),
		__keyed("goods_economy_defaults", "tag", GoodWorth.of, repo.goods_economy_defaults),
		__keyed("manor_buildings", "building_code", BuildingRule.of, repo.manor_buildings),
		__Table.new("building_inputs", func(line: CsvLine) -> void:
			var eater: BuildingRule = repo.manor_buildings.get(line.text("building_code"))
			if eater == null:
				line.wrong("building_code", "no manor raises a \"%s\"" % line.text("building_code"))
			else:
				eater.eat(line)),
		__keyed("manor_focus", "focus_code", FocusRule.of, repo.manor_focus),
		__listed("manor_estates", ManorEstate.of, repo.manor_estates),
		__listed("workshop_rates", WorkshopRate.of, repo.workshop_rates),
		__Table.new("landmark_names", func(line: CsvLine) -> void:
			(repo.landmark_names.get_or_add(line.text("kind"), []) as Array).append(line.text("pattern"))),
		__Table.new("army_terrain_biomes", func(line: CsvLine) -> void:
			repo.army_terrain_biomes[line.whole("biome_id")] = line.text("terrain")),
		__Table.new("army_town_reach", func(line: CsvLine) -> void:
			repo.army_town_reach[line.text("group")] = line.number("reach_km")),
		__whole("army_ground_speed", "key", "permille", repo.army_ground_speed),
		__arm("army_speed", repo, func(rule: ArmRule, line: CsvLine) -> void:
			rule.km_per_day = line.whole("km_per_day")),
		__arm("army_split", repo, func(rule: ArmRule, line: CsvLine) -> void:
			rule.split = ArmRule.Split.of(line)),
		__arm("army_clearance", repo, func(rule: ArmRule, line: CsvLine) -> void:
			rule.clear_m = line.whole("clear_m")),
		__arm("army_scouting", repo, func(rule: ArmRule, line: CsvLine) -> void:
			rule.scout_km = line.whole("scout_km")
			rule.arc_deg = line.whole("arc_deg")),
		__arm("recruitment", repo, func(rule: ArmRule, line: CsvLine) -> void:
			rule.hire = ArmRule.Hire.of(line)),
		__keyed("companies", "company", CompanyRule.of, repo.companies),
	]


static func __ledger(repo: DataRepository) -> Array[__Table]:
	return [
		__listed("ledger_clusters", LedgerCluster.of, repo.ledger_clusters),
		__listed("ledger_static_nodes", LedgerStaticNode.of, repo.ledger_static_nodes),
		__listed("ledger_static_links", LedgerStaticLink.of, repo.ledger_static_links),
		__listed("ledger_object_types", LedgerType.of, repo.ledger_types),
		__listed("ledger_link_types", LedgerLinkType.of, repo.ledger_links),
		__listed("ledger_actions", LedgerOrder.of, repo.ledger_actions),
		__listed("ledger_loops", LedgerLoop.of, repo.ledger_loops),
		__keyed("ledger_governance", "flow_type", GovernedFlow.of, repo.ledger_governance),
	]


## What rides, marches and is known goes by: the roads, the weather, the hazards, the couriers, what can be learned, the
## sieges, the enemy's doctrines and the terms between two sides.
static func __intelligence(repo: DataRepository) -> Array[__Table]:
	return [
		__whole("road_speed", "key", "permille", repo.road_speed),
		__whole("spy_difficulty", "key", "permille", repo.spy_difficulty),
		__Table.new("army_hostile_stances", func(line: CsvLine) -> void:
			repo.army_hostile_stances.append(line.text("stance"))),
		__keyed("weather", "kind", WeatherKind.of, repo.weather_kinds),
		__Table.new("weather_odds", repo._add_weather_odds),
		__keyed("hazard_kinds", "kind", HazardKind.of, repo.hazard_kinds),
		__keyed("war_mark_hazards", "type", MarkHazard.of, repo.war_mark_hazards),
		__keyed("courier_kinds", "kind", CourierKind.of, repo.courier_kinds),
		__keyed("intel_facts", "key", IntelFact.of, repo.intel_facts),
		__keyed("task_kinds", "kind", TaskKind.of, repo.task_kinds),
		__keyed("siege_tactics", "works", TownWorks.of, repo.siege_tactics),
		__keyed("siege_terms", "garrison", SiegeTermsRule.of, repo.siege_terms),
		__whole("siege_entries", "group", "entry_share", repo.siege_entries),
		__listed("town_militia", MilitiaRule.of, repo.town_militia),
		__keyed("ai_doctrines", "role", AiDoctrine.of, repo.ai_doctrines),
		__keyed("prisoner_terms", "kind", PrisonerTerm.of, repo.prisoner_terms),
		__keyed("parley_clauses", "clause", ParleyClause.of, repo.parley_clauses),
		__listed("duel_fates", DuelFate.of, repo.duel_fates),
	]


static func __battle(repo: DataRepository) -> Array[__Table]:
	return [
		# an arm's matchups stand in the file's order
		__Table.new("army_matchups", func(line: CsvLine) -> void:
			var met := FightFactor.of_arm(repo, line.text("arm"))
			var factor := FightFactor.of(line, "defense_permille")
			factor.braced = line.flag("braced")
			met[line.text("vs_arm")] = factor
			repo.army_matchups[line.text("arm")] = met),
		__listed("battle_outcomes", RoundTier.of, repo.battle_outcomes),
		__keyed("formations", "formation", FormationRule.of, repo.battle_formations),
		__keyed("orders", "kind", BattleOrderRule.of, repo.battle_orders),
		__keyed("behaviors", "task", BattleTaskKind.of, repo.battle_behaviors),
		__keyed("battle_events", "event_id", BattleEventRule.of, repo.battle_events),
		__listed("battle_event_choices", BattleChoice.of, repo.battle_event_choices),
		__keyed("battle_stances", "stance", StanceRule.of, repo.battle_stances),
	]


static func __tactics(repo: DataRepository) -> Array[__Table]:
	return [
		__keyed("tactics", "tactic", TacticRule.of, repo.battle_tactics),
		__Table.new("tactic_matchups", func(line: CsvLine) -> void:
			var tactic: TacticRule = repo.battle_tactics.get(line.text("tactic"))
			if tactic == null or not repo.battle_tactics.has(line.text("vs_tactic")):
				line.wrong("tactic", "tactics.csv has no such pair")
			else:
				tactic.against[line.text("vs_tactic")] = line.whole("attack_permille")),
	]


## What a regiment stands on, eats, carries and shows, and the places, the works and the strokes of a plan that the WAR
## ROOM knows.
static func __army(repo: DataRepository) -> Array[__Table]:
	return [
		__Table.new("army_terrain", func(line: CsvLine) -> void:
			repo.army_terrain["%s|%s" % [line.text("terrain"), line.text("arm")]] = FightFactor.of(line)),
		__Table.new("army_town_defence", func(line: CsvLine) -> void:
			repo.army_town_defence["%s|%s" % [line.text("works"), line.text("arm")]] = FightFactor.of(line)),
		__listed("army_height_supply", HeightTier.of, repo.army_height_supply),
		__listed("army_morale_bands", MoraleBand.of, repo.army_morale_bands),
		__listed("army_training_grades", TrainingGrade.of, repo.army_training_grades),
		__listed("army_carry_loads", CarryLoad.of, repo.army_carry_loads),
		__listed("army_formations", PieceFormation.of, repo.army_formations),
		__Table.new("army_group_names", func(line: CsvLine) -> void:
			repo.army_group_names.append(line.text("name"))),
		__listed("army_orders", MenuOrder.of, repo.army_orders),
		__Table.new("army_camp_blocked", func(line: CsvLine) -> void:
			repo.army_camp_blocked[line.text("terrain")] = true),
		__keyed("war_marks", "type", MarkKind.of, repo.war_marks),
		__keyed("war_plan_kinds", "kind", StrokeKind.of, repo.war_plan_kinds),
		__keyed("war_works", "good_code", WorksGood.of, repo.war_works),
	]


# --- What a line of the register says ----------------------------------------------

## A row's object goes into `into` under what its line says in the column `key`.
static func __keyed(table: String, key: String, of: Callable, into: Dictionary) -> __Table:
	return __Table.new(table, func(line: CsvLine) -> void: into[line.text(key)] = of.call(line))


## The rows' objects stand in `into` in the file's order.
static func __listed(table: String, of: Callable, into: Array) -> __Table:
	return __Table.new(table, func(line: CsvLine) -> void: into.append(of.call(line)))


## The whole number of a line's `column` goes into `into` under its `key`.
static func __whole(table: String, key: String, column: String, into: Dictionary) -> __Table:
	return __Table.new(table, func(line: CsvLine) -> void: into[line.text(key)] = line.whole(column))


## A table that says something of the arms, one a line: `read` puts it on the arm's rule.
static func __arm(table: String, repo: DataRepository, read: Callable) -> __Table:
	return __Table.new(table, func(line: CsvLine) -> void:
		read.call(repo.arm_rules.get_or_add(line.text("arm"), ArmRule.new()), line))


## An order of the council's: the realm's orders have no column `personal`.
static func __court_order(line: CsvLine) -> ActionRule:
	var rule := ActionRule.of(line)
	rule.personal = line.text("personal") == "yes"
	return rule


# --- Once all are read ---------------------------------------------------------------

## What is worked out from the tables, and those that stand in another order than their file's. Of the bands, the first
## that is reached holds: the carried loads and the formations go up, the heights and the morale down.
static func __set_in_order(repo: DataRepository) -> void:
	for event in repo.events + repo.chapter_events:
		repo.events_by_id[event.event_id] = event
	for id in repo.chapter_branches:
		repo.chapter_branches[id].sort_custom(func(a: BranchRule, b: BranchRule) -> bool: return a.order < b.order)
	repo.battle_outcomes.sort_custom(func(a: RoundTier, b: RoundTier) -> bool: return a.eff_min < b.eff_min)
	repo.workshop_rates.sort_custom(func(a: WorkshopRate, b: WorkshopRate) -> bool: return a.rate_permille < b.rate_permille)
	repo.army_height_supply.sort_custom(func(a: HeightTier, b: HeightTier) -> bool: return a.min_height > b.min_height)
	repo.army_morale_bands.sort_custom(func(a: MoraleBand, b: MoraleBand) -> bool: return a.min_score > b.min_score)
	repo.army_carry_loads.sort_custom(func(a: CarryLoad, b: CarryLoad) -> bool: return a.days < b.days)
	repo.army_formations.sort_custom(func(a: PieceFormation, b: PieceFormation) -> bool: return a.min_fit_permille < b.min_fit_permille)


## What no campaign can be without, "" when it is there.
static func __missing(repo: DataRepository, dir: String) -> String:
	if repo.traits.is_empty() or repo.seats.is_empty():
		return "no traits or no seats of the council in " + dir
	return _duel_fates_error(repo.duel_fates)
