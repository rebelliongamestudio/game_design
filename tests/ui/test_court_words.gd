extends GutTest
## CourtWords says who answers a typed order, and with what words.

const SuiteData := preload("res://tests/suite_data.gd")

func test_the_reply_is_named_from_the_speaker_id() -> void:
	var repo := SuiteData.repo()
	var state := SuiteData.campaign(repo, 7)
	var kernel := SuiteData.kernel(repo, state)
	var id: String = state.people.characters.keys()[0]
	var said := CourtWords.said_by(kernel, id, "Aye.")
	assert_eq(said.speaker, id, "by id: the screen words the name")
	assert_eq(said.text, "Aye.")
	var absent := CourtWords.nobody_here(kernel)
	assert_eq(absent.speaker, "herald", "only the absent were named: the herald answers")
	assert_true(Msg.is_message(absent.text), "in a line of the table, worded again in another language")
	assert_ne(Words.text(NameAnswers.of(repo, state), absent.text), "")


## The model writes in the language the player reads: the typed
## order's prompt names the current locale's language for its narrative and
## reasons, and keeps the codes as given.
func test_the_order_prompt_asks_for_the_current_language() -> void:
	var repo := SuiteData.repo()
	var state := SuiteData.campaign(repo, 7)
	var id: String = state.people.characters.keys()[0]
	TranslationServer.set_locale("en")
	assert_string_contains(PromptBuilder.language_line(), "in English")
	var prompts := PromptBuilder.order_prompts("How is the army?", id, SuiteData.kernel(repo, state))
	assert_string_contains(String(prompts["system"]), PromptBuilder.language_line())


## The screens count both pools of goods in carts, so the model is told them in carts too: the stores, each
## goods field's value and its cap (rounded down to what it may move), and what a delta on one counts.
func test_the_order_prompt_states_goods_in_carts() -> void:
	var repo := SuiteData.repo()
	var state := SuiteData.campaign(repo, 7)
	state.realm.grain = 1106.0
	state.realm.strategic = 1089.0
	TranslationServer.set_locale("en")
	var system := String(PromptBuilder.order_prompts("Open the stores.", "", SuiteData.kernel(repo, state))["system"])
	assert_string_contains(system, "grain 55.3 carts")
	for path: String in ["metrics.grain", "metrics.civil", "economy.kingdoms.player_realm.civil"]:
		assert_string_contains(system, "- %s = 55.3 carts (cap 1.5 carts)" % path)
	for path: String in ["metrics.strategic", "economy.kingdoms.player_realm.strategic"]:
		assert_string_contains(system, "- %s = 13.6 carts (cap 0.3 carts)" % path)
	assert_string_contains(system, "- metrics.unrest = %d (cap " % int(state.realm.unrest))
	assert_string_contains(system, "A field whose value is shown in carts takes its delta in carts, decimals allowed (-0.5 is half a cart). Gold is counted in gold.")
	assert_false(system.contains("1106") or system.contains("1,106"), "no store is told in units")


## An order takes goods at their worth in gold, so the model is told what a cart is worth.
func test_the_order_prompt_states_what_a_cart_is_worth() -> void:
	var repo := SuiteData.repo()
	var state := SuiteData.campaign(repo, 7)
	TranslationServer.set_locale("en")
	var system := String(PromptBuilder.order_prompts("Sell a hundred carts of grain.", "", SuiteData.kernel(repo, state))["system"])
	assert_string_contains(system, "At the base price a cart of civil goods is worth 20 gold, a cart of strategic goods 80; what is paid for them follows the market. An action that takes gold for goods takes their worth at the base price: a hundred carts of civil goods is gold 2000.")


## Only goods are told otherwise than as the whole figure: a figure that is no goods loses its fraction.
func test_the_realm_facts_state_no_fraction_of_a_figure_that_is_no_goods() -> void:
	var repo := SuiteData.repo()
	var state := SuiteData.campaign(repo, 7)
	state.realm.unrest = 12.15
	state.realm.legitimacy = 49.7
	assert_string_contains(PromptBuilder.realm_facts(SuiteData.kernel(repo, state)), ", unrest 12, legitimacy 49, ")


## What the model answers in carts is read back into the kernel's units before the cap cuts it.
func test_a_reply_in_carts_is_read_in_units() -> void:
	for path: String in ["metrics.grain", "metrics.civil"]:
		assert_eq(__read_delta(path, -1.0), -20.0, path + ": a cart, converted once")
	assert_eq(__read_delta("metrics.grain", -5.0), -30.0, "cut to the cap, which stays in units")
	assert_eq(__read_delta("metrics.strategic", 0.25), 20.0)
	assert_eq(__read_delta("metrics.strategic", 0.26), 21.0, "to whole units")
	assert_eq(__read_delta("metrics.unrest", 2.0), 2.0, "no goods: as it was said")


func __read_delta(path: String, delta: float) -> float:
	var repo := SuiteData.repo()
	var kernel := SuiteData.kernel(repo, SuiteData.campaign(repo, 7))
	var reply := JSON.stringify({"narrative": "So be it.",
		"impacts": {"actions": [], "world": [{"path": path, "delta": delta, "reason": "the carts"}]}})
	var answer := ResponseValidator.parse_order(reply, repo, kernel.realm)
	assert_eq(answer.world.size(), 1, path)
	return answer.world[0].delta if answer.world.size() == 1 else NAN
