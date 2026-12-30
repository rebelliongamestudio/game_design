extends GutTest
## ManorWorkOffers: the figures on an order that sets a manor to other work are those of the months it brings.

const SuiteData := preload("res://tests/suite_data.gd")

var repo: DataRepository
var state: GameState
var field: int   ## the crown's grain manor with the most people


func before_each() -> void:
	repo = SuiteData.loaded()
	state = CampaignFactory.new_campaign(repo, 42)
	state.metrics["lord_gold"] = 100000.0
	field = ManorBuildings.first_site(repo, state, "mill")


func __goods() -> int:
	var line := ManorEconomy.line_of(repo, state, field, state.tick)
	return int(line["strategic"]) + int(line["civil"])


func __offer(focus: String) -> OrderOffer:
	for offer in ManorWorkOffers.of(repo, state, field):
		if offer.request.params["focus"] == focus:
			return offer
	return null


func __figure(message: Dictionary, param: String) -> int:
	return int(message["params"][param])


func test_each_order_says_what_the_goods_are_worth_now_and_settled_in() -> void:
	var now := __goods()
	assert_gt(now, 0)
	var offers := ManorWorkOffers.of(repo, state, field)
	assert_eq(offers.size(), ManorFocus.focuses_for(repo, field).size() - 1)
	for offer in offers:
		var focus := String(offer.request.params["focus"])
		var wait := repo.manor_focus[focus].transition_ticks
		state.manor_focus.erase(str(field))
		assert_eq([__figure(offer.changes, "worth_from"), __figure(offer.changes, "ticks")], [now, wait], focus)
		state.manor_focus[str(field)] = {"focus": focus, "since": state.tick - wait}
		assert_eq(__figure(offer.changes, "worth_to"), __goods(), "%s settled in" % focus)
		state.manor_focus[str(field)] = {"focus": focus, "since": state.tick}
		assert_eq(__figure(offer.loses, "worth_to"), __goods(), "%s as it is set" % focus)


func test_only_work_that_yields_something_is_thrown_away() -> void:
	var stone := __offer("stone")
	assert_false(stone.loses.is_empty(), "the fields are settled")
	assert_true(ActionSystem.new(repo).execute(stone.request, state).ok)
	var back := __offer(ManorFocus.default_focus(repo, field))
	assert_true(back.loses.is_empty(), "the quarry has yielded nothing yet")
	assert_eq(__figure(back.changes, "worth_from"), 0, "nor do the fields come back at once")
	assert_gt(__figure(back.changes, "worth_to"), 0)


func test_the_words_stand_in_both_languages() -> void:
	var was := TranslationServer.get_locale()
	for lang: String in ["en", "zh"]:
		TranslationServer.set_locale(lang)
		for offer in ManorWorkOffers.of(repo, state, field):
			for said: Dictionary in [offer.changes, offer.hint, offer.loses]:
				var text := Words.text(NameAnswers.of(repo, state), said)
				assert_false(text.contains("{") or text == Msg.key_of(said), "%s: %s" % [lang, text])
	TranslationServer.set_locale(was)
