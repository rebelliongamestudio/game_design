extends GutTest
## What a regiment serves by (ServiceTerms): the crown's own have the common terms, a company for hire, a house's men, a
## militia and the household terms of their own, and no rule asks which kind it is.

const SourceCode := preload("res://tests/source_code.gd")
const SuiteData := preload("res://tests/suite_data.gd")

## What may name a unit's company: its terms, and what makes, saves or looks after the companies themselves.
const MAY_NAME := ["service_terms.gd", "unit.gd", "companies.gd", "company_rule.gd", "company_hire_order.gd"]

var repo: DataRepository
var s: GameState


func before_each() -> void:
	repo = SuiteData.repo()
	s = SuiteData.campaign(repo, 44)


func test_the_crowns_own_have_the_common_terms() -> void:
	var seen := 0
	for code: String in s.force.regiments:
		if HouseMen.house_of(repo, s, code) != MapManors.crown(s) or Units.row(repo, code, s).is_royal:
			continue
		seen += 1
		var terms := ServiceTerms.of(repo, s, code)
		assert_eq([terms.pay_permille(), terms.has_home(), terms._brings_its_captain(), terms.takes_recruits(), terms.colours(), terms.is_for_hire()],
			[1000, true, false, true, "", false], code)
		assert_eq([terms.paid_by(true), terms.paid_by(false), terms.is_paid_at_home(), terms.is_called_home_unpaid(), terms.eats_its_houses_stores()],
			["crown_home", "crown_field", true, false, false], code)
		assert_eq([terms.stays_in_its_town(), terms.breaks_up_when_beaten(), terms.may_send_a_champion()], [false, false, true], code)
		assert_eq(terms.named(), Units.label_of(repo, code, s))
		assert_eq(terms.first_training(repo), int(repo.bal("army_start_training")))
	assert_gt(seen, 0)


## A house's regiment of the realm, at home.
func __levy() -> String:
	for code: String in s.force.regiments:
		if HouseMen.house_of(repo, s, code) != MapManors.crown(s):
			return code
	return ""


func test_a_houses_men_are_paid_by_their_house_until_their_free_days_are_spent() -> void:
	var code := __levy()
	var terms := ServiceTerms.of(repo, s, code)
	assert_eq([terms.paid_by(true), terms.paid_by(false), terms.is_paid_at_home()], ["house_home", "house_field", false])
	assert_eq([terms.is_called_home_unpaid(), terms.eats_its_houses_stores()], [false, true])
	var service := Regiment.edit_of(s, code).house_service
	service.service = Regiment.Service.new()
	service.service.from_day = s.absolute_day()
	service.free_days = 1
	assert_eq(ServiceTerms.of(repo, s, code).paid_by(true), "house_field")
	service.free_days = 0
	terms = ServiceTerms.of(repo, s, code)
	assert_eq([terms.paid_by(true), terms.is_called_home_unpaid(), terms.eats_its_houses_stores()], ["crown_field", true, false])
	service.going_home = true
	terms = ServiceTerms.of(repo, s, code)
	assert_eq([terms.paid_by(false), terms.is_called_home_unpaid()], ["house_field", false])


func test_a_militia_never_leaves_its_town() -> void:
	var code: String = s.force.regiments.keys()[0]
	Regiment.edit_of(s, code).militia_town = "a_town"
	var terms := ServiceTerms.of(repo, s, code)
	assert_eq([terms.stays_in_its_town(), terms.breaks_up_when_beaten(), terms.paid_by(false)], [true, true, "crown_field"])


func test_the_household_sends_nobody_out() -> void:
	var household := Unit.from_row({"regiment_code": "x", "is_royal": true})
	assert_false(ServiceTerms.of_unit(repo, household).may_send_a_champion())


func test_a_company_serves_by_its_own() -> void:
	for company in repo.companies:
		var rule := repo.companies[company]
		var unit := Unit.from_row({"regiment_code": "x", "label": "A company", "company": company})
		var terms := ServiceTerms.of_unit(repo, unit)
		assert_eq([terms.pay_permille(), terms.has_home(), terms._brings_its_captain(), terms.takes_recruits(), terms.is_for_hire()],
			[rule.pay_permille, false, true, false, true], company)
		assert_eq(terms.named(), rule.named())
		assert_eq(terms.first_training(repo), rule.training)
		assert_eq(MapPalette.named(terms.colours()), MapPalette.named("company_" + company), "it wears its own colours")


func test_one_with_no_row_asks_nothing_special() -> void:
	var terms := ServiceTerms.of(repo, s, "nobody")
	assert_eq([terms.pay_permille(), terms._brings_its_captain(), terms.named()], [1000, false, ""])


## A rule that looks whether a unit is a company's would have to be found again for the next kind.
func test_no_rule_asks_whether_a_regiment_is_hired() -> void:
	var asks := RegEx.create_from_string("\\b(unit|row|r|reg|u|_unit)\\.company\\b|\\.company\\s*[!=]=")
	for path: String in SourceCode.scripts():
		if not path.get_file() in MAY_NAME:
			assert_null(asks.search(SourceCode.of(path)), path)


## The same of a militia: its own rules look for it, and HouseMen, which says whose a regiment is.
func test_no_rule_asks_whether_a_regiment_is_a_militia() -> void:
	for path: String in SourceCode.scripts():
		if not path.get_file() in ["service_terms.gd", "town_militia.gd", "regiment.gd", "house_men.gd"]:
			assert_false(SourceCode.of(path).contains("militia_town"), path)
