extends GutTest

const Rows := preload("res://tests/view_rows.gd")
const People := preload("res://tests/fixtures/military_people.gd")
const SuiteData := preload("res://tests/suite_data.gd")
## The slip over a WAR ROOM piece.

var repo: DataRepository
var state: GameState


func before_each() -> void:
	repo = SuiteData.repo()
	state = SuiteData.campaign(repo, 42)


func _land() -> String:
	for r: Unit in Units.regiments_of(repo, repo.resolve_realm("player_realm")):
		if not r.is_naval:
			return r.regiment_code
	return ""


func test_a_regiments_reading_is_its_own_figures_and_days_in_hand() -> void:
	var code := _land()
	var reg := Units.row(repo, code)
	ArmySystem.ensure(repo, state)
	Regiment.edit_of(state, code).supplies = 600
	assert_true(People.move(repo, state, code, "fit", "wounded", 10, "slip_wounded").is_ok())
	var r := WarPieceSlip._reading(repo, state, [code])[0]
	var use := ArmyStores.supply_use(repo, reg, state)
	assert_gt(use, 0)
	assert_eq(r.supplies, 600)
	@warning_ignore("integer_division")
	assert_eq(r.days, 600 * 30 / use, "units x 30 / the month's use, whole days")
	assert_eq(r.heads, ArmySystem.headcount(repo, reg))
	assert_eq(r.fit, ArmySystem.headcount(repo, reg) - 10)
	assert_eq(r.defend, ArmyPower.power(repo, state, code, "defend"), "on the ground where it stands")
	assert_eq(r.attack, ArmyPower.power(repo, state, code, "attack"))
	assert_eq(r.readiness, ArmySystem.bars_of(repo, state, code).x)


func test_supplies_are_a_figure_with_the_days_in_brackets() -> void:
	assert_eq(Words.text(NameAnswers.of_the_tables(repo), WarPieceSlip._supplies_text(Rows.fill(WarPieceSlip.Reading.new(), {"supplies": 1240, "days": 18}))), "Supplies 1,240 (≈\u00a018\u00a0days)")
	assert_eq(Words.text(NameAnswers.of_the_tables(repo), WarPieceSlip._supplies_text(Rows.fill(WarPieceSlip.Reading.new(), {"supplies": 40, "days": 1}))), "Supplies 40 (≈\u00a01\u00a0day)")
	assert_eq(Words.text(NameAnswers.of_the_tables(repo), WarPieceSlip._supplies_text(Rows.fill(WarPieceSlip.Reading.new(), {"supplies": 0, "days": -1}))), "Supplies 0", "a banner that eats nothing has no days")


func test_one_regiments_slip_names_it_and_says_its_figures() -> void:
	var code := _land()
	var lines: Array = Words.worded(NameAnswers._of(repo, state), Rows.of(WarPieceSlip._lines(repo, WarPieceSlip._reading(repo, state, [code]))))
	assert_eq(String(lines[0]["text"]), Units.label_of(repo, code))
	assert_eq(String(lines[0]["kind"]), "title")
	var texts: Array = lines.map(func(l: Dictionary) -> String: return String(l["text"]))
	assert_true(texts.any(func(t: String) -> bool: return t.begins_with("Defend ")), str(texts))
	assert_true(texts.any(func(t: String) -> bool: return t.begins_with("Readiness ")), str(texts))
	assert_true(texts.any(func(t: String) -> bool: return t.begins_with("Supplies ")), str(texts))


func test_a_garrisons_slip_lists_each_regiment_briefly() -> void:
	var codes: Array = []
	for r: Unit in Units.regiments_of(repo, repo.resolve_realm("player_realm")):
		if not r.is_naval and codes.size() < 2:
			codes.append(r.regiment_code)
	var town := String(repo.burgs.keys()[0])
	var lines: Array = Words.worded(NameAnswers._of(repo, state), Rows.of(WarPieceSlip._lines(repo, WarPieceSlip._reading(repo, state, codes), town)))
	assert_eq(String(lines[0]["text"]), "Garrison of %s" % repo.burgs[town].label)
	assert_eq(lines.filter(func(l: Dictionary) -> bool: return String(l["kind"]) == "rubric").size(), 2, "a heading per regiment")
	assert_eq(lines.filter(func(l: Dictionary) -> bool: return String(l["text"]).contains("Supplies ")).size(), 2)
