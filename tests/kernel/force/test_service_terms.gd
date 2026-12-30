extends GutTest
## What a regiment serves by (ServiceTerms): a company for hire has terms of its own, any other the common ones, and no
## rule asks which kind it is.

const SourceCode := preload("res://tests/source_code.gd")
const SuiteData := preload("res://tests/suite_data.gd")

## What may name a unit's company: its terms, and what makes, saves or looks after the companies themselves.
const MAY_NAME := ["service_terms.gd", "unit.gd", "companies.gd", "company_rule.gd", "company_hire_order.gd"]

var repo: DataRepository
var s: GameState


func before_each() -> void:
	repo = SuiteData.repo()
	s = SuiteData.campaign(repo, 44)


func test_a_regiment_with_nothing_of_its_own_has_the_common_terms() -> void:
	for code: String in s.regiments:
		var terms := ServiceTerms.of(repo, s, code)
		assert_eq([terms.pay_permille(), terms.has_home(), terms.brings_its_captain(), terms.takes_recruits(), terms.colours(), terms.is_for_hire()],
			[1000, true, false, true, "", false], code)
		assert_eq(terms.named(), Units.label_of(repo, code, s))
		assert_eq(terms.first_training(repo), int(repo.bal("army_start_training")))


func test_a_company_serves_by_its_own() -> void:
	for company in repo.companies:
		var rule := repo.companies[company]
		var unit := Unit.from_row({"regiment_code": "x", "label": "A company", "company": company})
		var terms := ServiceTerms.of_unit(repo, unit)
		assert_eq([terms.pay_permille(), terms.has_home(), terms.brings_its_captain(), terms.takes_recruits(), terms.is_for_hire()],
			[rule.pay_permille, false, true, false, true], company)
		assert_eq(terms.named(), rule.named())
		assert_eq(terms.first_training(repo), rule.training)
		assert_eq(MapPalette.named(terms.colours()), MapPalette.named("company_" + company), "it wears its own colours")


func test_one_with_no_row_asks_nothing_special() -> void:
	var terms := ServiceTerms.of(repo, s, "nobody")
	assert_eq([terms.pay_permille(), terms.brings_its_captain(), terms.named()], [1000, false, ""])


## A rule that looks whether a unit is a company's would have to be found again for the next kind.
func test_no_rule_asks_whether_a_regiment_is_hired() -> void:
	var asks := RegEx.create_from_string("\\b(unit|row|r|reg|u|_unit)\\.company\\b|\\.company\\s*[!=]=")
	for path: String in SourceCode.scripts():
		if not path.get_file() in MAY_NAME:
			assert_null(asks.search(SourceCode.of(path)), path)
