extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")

var data: DataRepository

func before_each() -> void:
	data = SuiteData.repo()

## One truth: the player's rates are seeded from the pack's economy row
## through balance factors, and the treasury from the towns of the
## provinces the crown controls; the two goods pools from months of the
## crown's own production, and the drift baselines still from
## balance.csv.
func test_new_campaign_seeds_from_the_pack_and_balance() -> void:
	var s := CampaignFactory.new_campaign(data, 42)
	assert_eq(s.tick, 0)
	var purse := data.kingdoms[data.resolve_realm("player_realm")].purse
	assert_not_null(purse, "the pack has the player's economy row")
	assert_gt(WorldLedger._crown_town_treasury(data, s), 0.0, "the crown's towns hold something")
	# Two purses: the lord's gold is what the towns of the
	# crown's own provinces hold; the crown's treasury its share of the rest.
	assert_eq(s.realm.lord_gold,
		roundf(WorldLedger._crown_town_treasury(data, s) * data.bal("pack_treasury_scale")
			* data.bal("start_lord_gold_scale")))
	assert_eq(s.realm.treasury,
		roundf(WorldLedger._realm_share_town_treasury(data, s) * data.bal("pack_treasury_scale")))
	assert_eq(LawSystem.figure(data, s, "tax_rate"),
		clampf(roundf(purse.poll_tax * data.bal("tax_rate_per_poll_tax")), 1.0, 10.0))
	assert_eq(LawSystem.figure(data, s, "tariff_rate"),
		clampf(roundf(purse.sales_tax * data.bal("tariff_rate_per_sales_tax")), 0.0, 10.0))
	# the stores are months of a full year's yield; the lean year comes after (Hazards.open_reign)
	SuiteData.no_hazard(s, "dearth")
	var p := RealmEconomy.purses(data, s)
	var cv := int(data.bal("start_civil_months"))
	var st := int(data.bal("start_strategic_months"))
	assert_eq(s.realm.lord_civil, float(p.lord.civil * cv))
	assert_eq(s.realm.lord_strategic, float(p.lord.strategic * st))
	assert_eq(s.realm.grain, roundf(float(p.crown.civil) * data.bal("start_crown_civil_months")))
	assert_eq(s.realm.strategic, float(p.crown.strategic * st))
	assert_eq(s.realm.legitimacy, data.bal("start_metric_default"))
	assert_true(s.world.is_empty(), "seeding writes the metric, not an override")

func test_a_pack_without_an_economy_row_falls_back_to_balance() -> void:
	var stripped := SuiteData.repo()
	stripped.kingdoms[stripped.resolve_realm("player_realm")].purse = null
	var s := CampaignFactory.new_campaign(stripped, 42)
	assert_eq(s.realm.treasury, stripped.bal("start_treasury"))
	assert_eq(LawSystem.decreed(stripped, s, "tax_rate"), str(int(stripped.bal("start_tax_rate"))))

func test_seasons_and_years() -> void:
	var s := CampaignFactory.new_campaign(data, 1)
	assert_eq(s.season(), "spring")
	s.tick = 7
	assert_eq(s.season(), "autumn")
	s.tick = 11
	assert_eq(s.season(), "winter")
	s.tick = 12
	assert_eq(s.season(), "winter")
	assert_eq(s.year(), 1)
	s.tick = 13
	assert_eq(s.season(), "spring")
	assert_eq(s.year(), 2)

func test_round_trip() -> void:
	var s := CampaignFactory.new_campaign(data, 42)
	s.tick = 9
	s.realm.treasury = 123.5
	s.orders.cooldowns["LEVY_RAISE"] = 12
	var s2 := SuiteData.reloaded(s)
	assert_eq(s2.tick, 9)
	assert_eq(s2.realm.treasury, 123.5)
	assert_eq(s2.orders.cooldowns["LEVY_RAISE"], 12)
	assert_eq(s2.rng.randi_range(0, 9999), s.rng.randi_range(0, 9999))

## The figures stand in the save under `metrics`, by their names, and nowhere else.
func test_a_save_has_every_figure_once() -> void:
	var s := CampaignFactory.new_campaign(data, 42)
	s.realm.tax_income = 12.5
	var d := s.to_dict()
	assert_eq(d["metrics"].keys(), RealmData.FIGURES)
	assert_false(RealmData.FIGURES.any(func(name: String) -> bool: return d.has(name)))
	assert_eq(SuiteData.load_save(data, d).realm.figures(), s.realm.figures())
