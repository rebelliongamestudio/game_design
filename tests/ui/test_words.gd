extends GutTest
## Words turns a message (Msg: {key, params}) into the player's words
## through the current language's table (docs/design/I18N.md). The kernel
## hands over keys and ids; the words, and the names of the ids, are chosen
## here, at display time, in the language of the moment.

const SourceCode := preload("res://tests/source_code.gd")
const SuiteData := preload("res://tests/suite_data.gd")
const EN := "res://locale/en.po"

var repo: DataRepository
var state: GameState
var zh: Translation


func before_all() -> void:
	repo = SuiteData.repo()
	state = SuiteData.campaign(repo, 7)


func after_each() -> void:
	if zh != null:
		TranslationServer.remove_translation(zh)
		zh = null
	TranslationServer.set_locale("en")


func _mine() -> String:
	for code: String in state.force.regiments:
		return code
	return ""


func test_a_legal_order_says_nothing() -> void:
	assert_eq(Words.text(NameAnswers._of(repo, state), Msg.ok()), "")
	assert_false(Words.refuses(Msg.ok()))
	assert_true(Words.refuses(Msg.make("order.refused.off_map")))


func test_a_key_is_looked_up_and_its_params_filled() -> void:
	assert_eq(Words.text(NameAnswers._of(repo, state), Msg.make("order.refused.no_gold", {"gold": 12,
		"action": repo.actions["CHARACTER_REWARD"].named()})),
		"Cannot afford to reward a courtier (needs 12 gold)")


func test_an_id_is_named_when_it_is_shown() -> void:
	var code := _mine()
	var label := Units.label_of(repo, code, state)
	assert_eq(Words.text(NameAnswers._of(repo, state), Msg.make("order.refused.not_yours", {"regiment": code})),
		label + " is not yours to command")
	var cell: int = repo.manors.keys()[0]
	assert_eq(Words.text(NameAnswers._of(repo, state), Msg.make("order.refused.manor_outside_realm", {"manor": cell})),
		ManorPlace.label_of(repo, cell) + " lies outside the realm")


## An enemy host is named by its role: the word, not the code, in every language.
func test_every_host_is_named_in_the_players_language() -> void:
	assert_gt(repo.raid_hosts.size(), 0)
	var realm := repo.kingdoms[repo.resolve_realm("raider_realm")].label
	var latin := RegEx.create_from_string("[A-Za-z]")
	for host: RaidHost in repo.raid_hosts:
		var m := SiegeSystem.host_label(repo, state, host.host_code)
		assert_eq(Words.text(NameAnswers._of(repo, state), m), "%s's %s host" % [realm, host.role])
		TranslationServer.set_locale("zh")
		assert_null(latin.search(Words.text(NameAnswers._of(repo, state), m).replace(realm, "")), Words.text(NameAnswers._of(repo, state), m))
		TranslationServer.set_locale("en")


## An answered event is named by its choice's own words: the log and the ledger of a typed answer
## say them in the player's language, never the English cell.
func test_an_answered_event_is_named_in_the_players_language() -> void:
	var events := EventSystem.new(repo)
	for row in repo.event_choices_all():
		if row.requires != "" or row.label.contains("{"):
			continue
		state.court.close_event()
		events._fire(row.event_id, state)
		if state.court.pending_event == null or not state.court.pending_event.offers(row.choice_id):
			continue
		var notes: Variant = events.apply_choice(row.choice_id, state).notes
		assert_eq(Words.text(NameAnswers._of(repo, state), notes), row.label)
		TranslationServer.set_locale("zh")
		assert_ne(Words.text(NameAnswers._of(repo, state), notes), row.label)
		TranslationServer.set_locale("en")
		return
	fail_test("an event that can be answered")


func test_a_capitalised_placeholder_opens_the_sentence() -> void:
	assert_eq(Words.text(NameAnswers._of(repo, state), Msg.make("order.refused.audit_no_books", {"flow": "works"})),
		"The building works keeps no books to audit")


## "Rebel Lords' bows", and in the same words "Kelvarn's bows".
func test_a_name_that_ends_in_s_takes_the_apostrophe_alone() -> void:
	var told := func(realm: String) -> String:
		return Words.say(NameAnswers._of(repo, state), "letter.battle.scout_line", {"unit": "A", "foe": "B", "foe_arm": Msg.make("army.arm.archers"),
			"realm": Msg.make(realm), "place": "C", "doing": "D", "men": 5})
	assert_string_contains(told.call("map.realm.rebels.label"), "Rebel Lords' ")
	assert_string_contains(Words.say(NameAnswers._of(repo, state), "courier.to_court", {"kingdom": repo.resolve_realm("player_realm")}), "'s court")


func test_a_pool_code_is_worded_through_the_table() -> void:
	assert_eq(Words.text(NameAnswers._of(repo, state), Msg.make("order.refused.goods_stock_low",
		{"pool": "civil", "have": GoodsFigure.stored("civil", 100)})), "The crown's civil stock holds only 5 carts of goods")


## A name, or words that somebody wrote, are shown as they are, and nothing as nothing.
func test_words_somebody_wrote_are_shown_as_they_are() -> void:
	assert_eq(Words.text(NameAnswers._of(repo, state), Msg.model("Let them go home")), "Let them go home")
	assert_eq(Words.text(NameAnswers._of(repo, state), "10th Archers"), "10th Archers")
	assert_eq(Words.text(NameAnswers._of(repo, state), ""), "")
	assert_eq([Msg.key_of(""), Msg.key_of("10th Archers")], ["", ""], "neither has a key")
	assert_true(Words.refuses("The chancery cannot pay"))
	assert_false(Words.refuses(""))


## The same message reads in whatever language is
## current, names included, with no change to the kernel or the state.
func test_the_same_message_reads_in_another_language() -> void:
	zh = Translation.new()
	zh.locale = "xx"
	zh.add_message("order.refused.not_yours", "{regiment}不归你指挥")
	TranslationServer.add_translation(zh)
	TranslationServer.set_locale("xx")
	var code := _mine()
	var m := Msg.make("order.refused.not_yours", {"regiment": code})
	assert_eq(Words.text(NameAnswers._of(repo, state), m), Units.label_of(repo, code, state) + "不归你指挥")
	assert_eq(Words.text(NameAnswers._of(repo, state), Msg.make("order.refused.off_map")), "That is off the map",
		"a key the language lacks falls back to English")


## Key prefixes the code builds from a code (`"army.arm." + arm`): a line
## under one is named by its code, which the data's completeness test below
## checks, not by a literal.
const COMPUTED := ["card.foe_food.", "card.foe_food.told_", "chronicle.story.", "chronicle.stage.", "chronicle.end.", "ui.book.section.", "ui.book.from.",
	"army.order.", "army.arm.", "army.morale.", "goods.pool.", "order.limit.", "opinion.stance.", "ideology.axis.", "ideology.quarrel.", "calendar.season.", "letter.label.supply_", "letter.label.conduct_", "letter.supply.", "letter.now.leaving_", "letter.battle.", "letter.battle.envoys_opening_", "letter.battle.envoys_agreed_", "letter.battle.envoys_parted_",
	"battle.envoys.opening.", "battle.envoys.agreed.", "battle.envoys.parted.", "battle.envoys.answer.", "battle.envoys.follows.", "battle.envoys.price.", "battle.rite.answer.", "battle.moved.", "battle.report.end.", "ui.report.stake.",
	"ui.recruit.status.", "card.store.", "card.field.", "order.tradeoff.", "order.route.", "order.supply.", "ui.war.legend.", "ui.war.pennant.", "ui.war.plan.colour.", "ui.missive.column.", "ui.menu.number.", "ui.speaker.", "ui.scene.", "opinion.tie.type.",
	"army.terrain.", "battle.outcome.", "battle.phase.", "supply.line.", "development.axis.", "dev.kind.", "battle.policy.", "battle.warrant_status.", "prisoner.status.", "card.king.travel.", "ui.settings.quality.", "ui.settings.daylight.",
	"army.strength.", "army.compass.", "map.town_group.", "map.town_type.", "map.town_works.", "map.province_form.", "map.realm_form.", "ui.skill.", "ui.skill_short.",
	"ui.dossier.tab.", "ui.manors.column.", "intel.wealth.", "aid.occasion.", "ui.talk.opinion_word.", "ui.talk.costs_from.", "hazard.label.",
	"law.does.", "law.figure.", "law.untouched.", "law.value_", "law.channel_", "law.phrase_", "law.group_", "law.page_", "law.refusal_", "battle.duel.fate.", "battle.duel.worst.", "battle.duel.odds.",
	"news.siege.", "revolt.reason.", "revolt.way.", "letter.text.revolt_", "letter.first_account.", "battle.tactic.name.", "battle.tactic.about.", "battle.tactic.foe.", "ui.battle.tactics.",
	"siege.tactic.", "siege.role.", "dev.mode.", "dev.kept_home.", "council.vacancy.", "story.seat.",
	"ui.learning.says.", "ui.learning.lawless.", "economy.head.", "economy.why.", "economy.why_realm."]
## The domains a key literal starts with.
const DOMAINS := "(?:dev|chronicle|revolt|territory|ui|order|outcome|prisoner|siege|army|battle|news|sighting|supply|intel|diplomacy|hazard|campaign|conduct|law|courier|court|words|war|goods|manor|opinion|attribute|ideology|card|world|model|development|record|calendar|ledger|letter|story|map|house|realm|loan|faction|economy)"


func _table() -> Dictionary:
	var table: Translation = load(EN)
	var out := {}
	for k: StringName in table.get_message_list():
		out[String(k)] = String(table.get_message(k))
	return out


func _sources() -> String:
	var src := ""
	for path: String in _scripts("res://scripts"):
		src += SourceCode.of(path) + "\n"
	return src


## Every scene text is a line of the table: each text,
## tooltip, placeholder or title with a letter in a .tscn under scenes/ has
## its line under SceneWords.key_of, saying what the scene says, so the
## editor's English and the game's cannot drift (tools/words/scene_words.py writes
## them).
func test_every_scene_text_is_a_line_of_the_table() -> void:
	var table := _table()
	var letter := RegEx.create_from_string("[A-Za-z]")
	var offences: Array = []
	var scenes := 0
	var dirs: Array = ["res://scenes"]
	while not dirs.is_empty():
		var dir: String = dirs.pop_back()
		for sub: String in DirAccess.get_directories_at(dir):
			dirs.append(dir + "/" + sub)
		for f: String in DirAccess.get_files_at(dir):
			if not f.ends_with(".tscn"):
				continue
			var path := dir + "/" + f
			var state := (load(path) as PackedScene).get_state()
			scenes += 1
			for i in state.get_node_count():
				var node := String(state.get_node_path(i)).trim_prefix("./")
				for j in state.get_node_property_count(i):
					var prop := String(state.get_node_property_name(i, j))
					var value: Variant = state.get_node_property_value(i, j)
					if not prop in SceneWords.PROPS or not value is String or letter.search(value) == null:
						continue
					var key := SceneWords.key_of(path, node, prop)
					if String(table.get(key, "")) != value:
						offences.append("%s: %s" % [key, value.left(40)])
	assert_gt(scenes, 0, "the scenes load")
	assert_eq(offences, [], "run tools/words/scene_words.py after changing a scene's text")


## Every mirrored data cell (data/words/words.csv) is the English table's line under
## its row's key, word for word as authored, and the table holds no other line
## under a mirrored prefix; a template reads its line in the current language.
func test_every_mirrored_data_cell_is_a_line_of_the_table() -> void:
	var table := _table()
	var offences: Array = []
	var keys := {}
	for m in repo.mirrored_tables:
		var rows: Array = m._rows_in(LookTables.all() if m.of_the_screens() else repo)
		assert_false(rows.is_empty(), "%s has rows" % m.table)
		for row: WordedRow in rows:
			var as_written: Dictionary = {}
			if row is AuthoredPerson:
				as_written = {"display_name": row.authored_name}
			elif row is AuthoredTie:
				as_written = {"reason": row.authored_reason}
			elif row is TemplateLine:
				as_written = {"text": row.authored_text}
			var key_of_row: String = row.words_key
			var op_col := m.ops
			if op_col != "":
				var n := -1
				for raw: String in String(as_written.get(op_col, row.get(op_col))).split(";", false):
					if raw.strip_edges() == "":
						continue
					n += 1
					var p := raw.strip_edges().split(":")
					var at := int(EventEffects._REASON_AT.get(p[0], p.size()))
					if p.size() <= at or p[at] == "":
						continue
					var line := "%s.%d" % [key_of_row + "." + op_col, n]
					keys[line] = true
					if String(table.get(line, "")) != p[at]:
						offences.append("%s: %s" % [line, p[at].left(40)])
			for col in m.columns:
				var authored := String(as_written.get(col, row.get(col)))
				if authored == "":
					continue
				var key := key_of_row + "." + col
				keys[key] = true
				if String(table.get(key, "")) != authored:
					offences.append("%s: %s" % [key, authored.left(40)])
		var stale: Array = table.keys().filter(func(k: String) -> bool:
			return k.begins_with(m.prefix + ".") and not keys.has(k))
		assert_eq(stale, [], "lines of a mirrored table that no row holds")
	assert_false(keys.is_empty(), "the manifest mirrors cells")
	assert_eq(offences, [], "run tools/words/data_words.py after changing a mirrored cell")


func test_a_seat_and_a_trait_are_named_from_their_mirrored_rows() -> void:
	assert_eq(Words.text(NameAnswers.of_the_tables(repo), Msg.make("ledger.source.office", {"seat": "chancellor", "character": "nobody"})),
		"Chancellor: nobody")
	assert_eq(Words.say(NameAnswers.of_the_tables(repo), "ledger.label.seat", {"seat": "marshal"}), "Marshal")
	assert_eq(repo.traits["amb_content"].words_key, "council.trait.amb_content")
	assert_eq(Words.text(NameAnswers.of_the_tables(repo), repo.traits["amb_content"].named()), "Content")


func test_a_building_a_focus_a_flow_and_a_law_are_named_from_their_mirrored_rows() -> void:
	assert_eq(Words.say(NameAnswers.of_the_tables(repo), "card.building", {"building": "manor_house"}), "Manor house")
	assert_eq(Words.say(NameAnswers.of_the_tables(repo), "card.order.hurry", {"building_upper": "manor_house", "gold": 5}), "HURRY MANOR HOUSE — 5g")
	assert_eq(Words.say(NameAnswers.of_the_tables(repo), "card.focus", {"focus": "grain"}), "Grain fields")
	assert_eq(repo.ledger_governance["workshop"].words_key, "data.flow.workshop")
	assert_eq(Words.law_label(NameAnswers.of_the_tables(repo), "tax_rate"), "Tax rate")
	var row: LawEffect = repo.law_effects.filter(func(r: LawEffect) -> bool: return r.law_code == "justice_severity")[0]
	var why: Variant = row.explained()
	assert_true(Msg.is_message(why), "a mirrored cell travels as its line's key")
	assert_eq(Words.text(NameAnswers.of_the_tables(repo), why), "the villages weigh the courts")


func test_an_event_choice_and_a_battle_choice_travel_as_their_lines() -> void:
	var ev := repo.event_choices[0]
	var said: Variant = ev.named()
	assert_true(Msg.is_message(said))
	assert_eq(Words.text(NameAnswers.of_the_tables(repo), said), ev.label)
	var bc := repo.battle_event_choices[0]
	assert_eq(String(bc.explained()["key"]),
		"data.battle_choice.%s.%s.effects_text" % [bc.event_id, bc.choice_id])


func test_an_ops_own_reason_travels_as_its_line() -> void:
	var row: EventChoice = repo.event_choices.filter(func(r: EventChoice) -> bool:
		return r.event_id == "ev_01" and r.choice_id == "accept")[0]
	var fresh: GameState = SuiteData.campaign(repo, 42)
	var out := EventEffects.apply(row.effects, fresh, repo, row.named(), row.line_of("effects"))
	assert_eq(out[0].reason, row.named(), "an op with no reason takes the choice's label")
	assert_eq(out[1].reason, Msg.make("data.event_choice.ev_01.accept.effects.1"))
	assert_eq(Words.text(NameAnswers._of(repo, fresh), out[1].reason), "touched by plain gratitude")


func test_a_template_line_reads_its_table_line() -> void:
	var row: TemplateLine = repo.templates.filter(func(r: TemplateLine) -> bool:
		return r.key == "concern_grain" and r.trait_code == "")[0]
	assert_eq(row.words_key, "council.template.concern_grain.any.0")
	assert_eq(TemplateVoicer.line_for(repo, "concern_grain", [], 0, {"value_as_civil_carts": 240, "pace": "We need 40."}),
		"Grain stores stand at 12 carts — thinner than I would like with winter ahead. We need 40.")


## A language's table holds no line the English one lacks, and each of its
## lines fills the same placeholders as the English line (I18N.md §4; a counted
## line's forms together, as a language may have fewer forms than English): a line
## a table lacks reads in English (the fallback), a line it holds never names
## a param the code does not hand it.
func test_every_table_matches_the_english_lines() -> void:
	var english := _table()
	var english_tr: Translation = load(EN)
	var slot := RegEx.create_from_string("\\{(\\w+)\\}")
	for file: String in ProjectSettings.get_setting("internationalization/locale/translations", PackedStringArray()):
		if file == EN:
			continue
		var tr := load(file) as Translation
		assert_not_null(tr, file + " loads")
		if tr == null:
			continue
		var extra: Array = []
		var slots_differ: Array = []
		for k: StringName in tr.get_message_list():
			var key := String(k)
			if key == "":
				continue
			if not english.has(key):
				extra.append(key)
				continue
			var want := _slots(slot, [String(english[key]), String(english_tr.get_plural_message(k, k, 2))])
			var have := _slots(slot, [String(tr.get_message(k)), String(tr.get_plural_message(k, k, 2))])
			if want != have:
				slots_differ.append(key)
		assert_eq(extra, [], file + " holds no line the English table lacks")
		assert_eq(slots_differ, [], file + " fills the English lines' placeholders")


## The placeholder names the lines of `forms` fill, each once, sorted.
static func _slots(slot: RegEx, forms: Array) -> Array:
	var seen := {}
	for form: String in forms:
		for m: RegExMatch in slot.search_all(form):
			seen[m.get_string(1)] = true
	var out := seen.keys()
	out.sort()
	return out


## A screen's own line hands display values, so it names no param Words reads
## as a code (Words.RESERVED: a town, a season, a rate … looked up or
## reformatted by name), unless it hands that code on purpose (CODE_PARAMS,
## each with its reason). A plain value under a reserved name is looked up
## and shown wrong.
const CODE_PARAMS := {
	"ui.menu.caption_when|season": "the season's code, capitalised by {Season}",
	"ui.recruit.reinforce|regiment": "the regiment's code, shown by its name",
	"ui.war.deploy.supplied_from|town": "the supply town's code",
	"ui.news.build_milestone|building": "the work's building code",
	"ui.news.build_milestone|manor": "the manor's cell",
	"ui.map.army.awaits_orders|regiment": "the regiment's code: the news bar words the line again",
	"ui.map.army.click_next|regiment": "the regiment's code: the news bar words the line again",
	"ui.map.army.click_town_to_supply|regiment": "the regiment's code: the news bar words the line again",
	"ui.map.army.courier_will_ride|regiment": "the regiment's code: the news bar words the line again",
	"ui.map.army.draft_struck|regiment": "the regiment's code: the news bar words the line again",
	"ui.map.army.halt_pencilled|regiment": "the regiment's code: the news bar words the line again",
	"ui.map.army.march_pencilled|regiment": "the regiment's code: the news bar words the line again",
	"ui.map.army.refused_one|regiment": "the regiment's code: the news bar words the line again",
	"ui.map.army.siege_pencilled|town": "the town's code: the news bar words the line again",
	"ui.map.army.waypoints_left_out|regiment": "the regiment's code: the news bar words the line again",
	"ui.map.army.will_set_out|regiment": "the regiment's code: the news bar words the line again",
	"ui.court.adviser|character": "the adviser's id",
	"ui.court.adviser|seat": "the code of the adviser's seat",
	"ui.shell.waits|character": "the presenter's id",
	"ui.shell.waits_behind|character": "the presenter's id",
	"ui.report.stake.duel_won|character": "the champion's id",
	"ui.report.stake.duel_won|fate": "the duel's fate code",
	"ui.report.stake.duel_lost|character": "the champion's id",
	"ui.report.stake.duel_lost|fate": "the duel's fate code",
	"ui.report.stake.duel_declined|character": "the champion's id",
	"ui.report.stake.raise|character": "the banneret's id",
	"ui.battle.parley.duel_won|character": "the person's id, the duel's winner",
	"ui.battle.parley.effect_morale|regiment": "the unit's code, a duel effect's `who`",
	"ui.battle.parley.effect_opinion|character": "the person's id, a duel effect's `who`",
	"ui.battle.parley.effect_prestige|character": "the person's id, a duel effect's `who`",
	"ui.war.deploy.besiege|town": "the besieged town's code",
	"ui.war.siege.title|town": "the besieged town's code",
	"ui.learning.foot.takes|dev_axis": "the code of the axis whose score falls",
	"ui.map.yield.produce|good": "the good's code",
	"ui.map.yield.eats|good": "the good's code",
	"ui.shell.report_in|month": "the month's place in its season, from the report's title, worded by its days",
	"ui.shell.report_in|season": "the season's code, from the report's title",
}


func test_a_screens_line_names_no_reserved_param() -> void:
	var slot := RegEx.create_from_string("\\{(\\w+)\\}")
	var offences: Array = []
	var table := _table()
	for key: String in table:
		if not key.begins_with("ui."):
			continue
		for m: RegExMatch in slot.search_all(String(table[key])):
			var name := m.get_string(1).to_lower()
			if name in Words.RESERVED and not CODE_PARAMS.has(key + "|" + name):
				offences.append("%s {%s}" % [key, m.get_string(1)])
	assert_eq(offences, [], "a screen's line hands a plain value under its own name")


## Amounts of goods are read in carts (Carts), so a line that shows one takes every figure of goods under a cart ending. These are
## the lines that show an amount of civil or strategic goods; a line somebody else's figure may be in, one
## worded for any pool, is handed it as a message (GoodsFigure) and is not listed.
const GOODS_LINES := [
	"card.order.build", "card.order.demolish", "card.order.granary", "card.order.granary_full", "card.taken.brings_us",
	"court.stores.line", "court.stores.never", "court.stores.reached",
	"council.template.concern_grain.any.0.text", "council.template.concern_grain.cynical.0.text",
	"council.template.concern_grain_bond.any.0.text", "council.template.concern_grain_bond_counted.any.0.text",
	"data.arc_text.hungry_crowd.gap_again.help.1.text", "data.arc_text.hungry_crowd.gap_again.help.4.text",
	"data.arc_text.hungry_crowd.sermons.help.1.text", "data.arc_text.hungry_crowd.sermons.help.2.text",
	"data.arc_text.hungry_crowd.sermons.help.7.text",
	"data.book.grain_policy.lines", "data.book.granary.lines", "data.book.mill.lines",
	"letter.battle.raid_spoils", "letter.first_account.crown", "letter.first_account.own", "letter.first_account.works",
	"letter.held.ours", "letter.held.theirs", "letter.siege.sacked",
	"letter.steward.grain", "letter.steward.grain_bond", "letter.steward.grain_bond_counted",
	"letter.steward.held_town", "letter.steward.province", "letter.steward.well",
	"news.raid.spoils", "order.army.drill.label", "order.refused.building_no_civil",
	"order.tradeoff.buy_grain", "order.tradeoff.buy_grain_bond", "order.tradeoff.dear_grain",
	"order.tradeoff.dear_grain_bond", "order.tradeoff.grain_ration", "order.tradeoff.granary_harvest",
	"order.tradeoff.granary_once", "order.tradeoff.granary_works", "order.tradeoff.stores_enough",
	"order.tradeoff.stores_short", "order.tradeoff.stores_short_bond",
	"ui.map.build_entry", "ui.map.yield.civil", "ui.report.spoils",
	"ui.talk.costs_from.grain", "ui.talk.costs_from.lord_civil", "ui.talk.costs_from.strategic",
	"ui.talk.costs_from.lord_strategic", "war.ground.works_live",
]
## Params that hold no amount of goods, in whatever line they stand: gold, counts of other things, and names.
const NO_GOODS_PARAMS: Array[String] = ["gold", "days", "days_as_days", "months", "n", "pct", "share", "people", "tax",
	"manor", "town", "place", "player_realm", "raider_realm", "building", "building_upper"]
## Params of one line that hold something else than an amount of goods, each with its reason.
const NOT_GOODS := {
	"ui.map.build_entry|brings": "lines worded each by its own maker",
	"war.ground.works_live|items_lower": "the works' names",
	"order.tradeoff.dear_grain|what": "a sentence",
	"order.tradeoff.dear_grain_bond|what": "a sentence",
	"order.tradeoff.dear_grain_bond|purse": "gold",
	"order.tradeoff.dear_grain_bond|line": "gold",
	"order.tradeoff.buy_grain_bond|purse": "gold",
	"order.tradeoff.buy_grain_bond|line": "gold",
	"card.taken.brings_us|next": "a sentence",
	"letter.held.ours|last": "a percentage",
	"letter.held.theirs|last": "a percentage",
	"council.template.concern_grain.any.0.text|pace": "a sentence",
	"council.template.concern_grain.cynical.0.text|pace": "a sentence",
	"data.book.grain_policy.lines|ration_signed": "contentment",
	"data.book.grain_policy.lines|open_signed": "contentment",
	"data.book.granary.lines|output_signed": "a percentage",
	"data.book.granary.lines|kept": "a percentage",
	"data.book.granary.lines|sells": "gold",
	"data.book.mill.lines|output_signed": "a percentage",
	"data.book.mill.lines|tax_signed": "a percentage",
	"data.arc_text.hungry_crowd.gap_again.help.1.text|peasant_contentment": "contentment",
	"data.arc_text.hungry_crowd.gap_again.help.4.text|peasant_contentment": "contentment",
	"data.arc_text.hungry_crowd.sermons.help.1.text|peasant_contentment": "contentment",
	"data.arc_text.hungry_crowd.sermons.help.2.text|peasant_contentment": "contentment",
	"data.arc_text.hungry_crowd.sermons.help.7.text|peasant_contentment": "contentment",
	"order.refused.goods_no_gold|goods": "a message: the carts of the order's pool",
	"outcome.goods.bought|goods": "a message: the carts of the order's pool",
	"outcome.goods.given|goods": "a message: the carts of the order's pool",
	"outcome.goods.sold|goods": "a message: the carts of the order's pool",
	"order.tradeoff.dear_grain|where": "a message: which market",
	"order.tradeoff.dear_grain|price": "gold",
	"order.tradeoff.dear_grain_bond|where": "a message: which market",
	"order.tradeoff.dear_grain_bond|price": "gold",
	"data.book.chief_good.lines|grain_gold": "gold",
	"data.book.chief_good.lines|grain_wait_as_months": "months",
	"economy.lever.sale|goods": "a message: the carts put on the market",
}


func test_no_line_shows_goods_uncounted_in_carts() -> void:
	var slot := RegEx.create_from_string("\\{(\\w+)\\}")
	var cart := RegEx.create_from_string("_as_(civil|strategic)_(cost|carts|carts_signed|figure)$")
	var goods := RegEx.create_from_string("goods|civil|strategic|grain|spoils")
	var table := _table()
	var offences: Array = []
	for key: String in GOODS_LINES:
		assert_true(table.has(key), key + " is a line of the table")
		var carted := false
		for m: RegExMatch in slot.search_all(String(table.get(key, ""))):
			var name := m.get_string(1)
			if cart.search(name) != null:
				carted = true
			elif not name in NO_GOODS_PARAMS and not NOT_GOODS.has(key + "|" + name):
				offences.append("%s {%s} has no cart ending" % [key, name])
		if not carted:
			offences.append(key + " shows no cart ending")
	for key: String in table:
		for m: RegExMatch in slot.search_all(String(table[key])):
			var name := m.get_string(1)
			if goods.search(name) != null and cart.search(name) == null and not NOT_GOODS.has(key + "|" + name):
				offences.append("%s {%s}" % [key, name])
	assert_eq(offences, [], "a goods figure is named for its cart ending")


## Whatever makes a line for any figure hands goods over in carts, never in units; goods' worth is named gold.
func test_every_maker_of_a_line_for_any_figure_tells_goods_in_carts() -> void:
	var names := NameAnswers._of(repo, state)
	var spent := Change.OfMetric.new("lord_civil", -125.0, Msg.make("world.month.lord_civil"))
	var outcome := OrderOutcome.new("MANOR_BUILD")
	outcome.effects = [spent]
	var report := Missive.Span.new("output", "", 54, 54)
	report.of_good("civil", 1)
	for said: Array in [
			[Words.text(names, spent.line(repo)), "6.3 carts", "a change's line"],
			[LawWords.amount(names, "lord_civil", -125.0), "6.3 carts", "a law's figure"],
			[Words.text(names, OrderLessons.of(repo, state, null, {}, outcome).changes[0]), "6.3 carts", "a lesson"],
			[Words.text(names, LedgerLink.Account.figure(125, "", 0, "civil").text), "6.2 carts", "the ledger's figure"],
			[Words.text(names, LedgerLink.Account.figure(125, "", 0, LedgerLink.Account.WORTH).text), "125 gold", "the ledger's worth"],
			[Words.text(names, report.told()), "2.7 carts", "a report's figure"]]:
		assert_string_contains(said[0], said[1], said[2])
		if said[1] != "125 gold":
			assert_false(String(said[0]).contains("125") or String(said[0]).contains("54"), "%s: %s" % [said[2], said[0]])


## Words.RESERVED is exactly the names its formatter matches, so the list the
## guard above reads cannot fall behind the formatter.
func test_the_reserved_names_are_the_formatters() -> void:
	var src := SourceCode.of("res://scripts/common/words/words.gd")
	var body := src.substr(src.find("static func __shown("))
	body = body.substr(body.find("\tmatch name:"))
	body = body.substr(0, body.find("\n\treturn id"))
	var found: Array = []
	var label := RegEx.create_from_string("\"(\\w+)\"")
	for line: String in body.split("\n"):
		if line.begins_with("\t\t\"") and line.strip_edges().ends_with(":"):
			for m: RegExMatch in label.search_all(line):
				found.append(m.get_string(1))
	var want: Array = Words.RESERVED.duplicate()
	found.sort()
	want.sort()
	assert_eq(found, want)


## Every key the code names is in the English table; every line of the table
## is named by the code — by a literal, by a computed prefix, or (the laws
## screen's words) by `_word("<w>")` for law.<w>, or by `told_of(…, "<key>")` for <key>_rebels.
func test_the_english_table_holds_exactly_the_keys_the_code_names() -> void:
	var in_table := _table()
	assert_false(in_table.is_empty(), EN + " loads")
	var src := _sources()
	var literal := {}
	for m: RegExMatch in RegEx.create_from_string("\"(" + DOMAINS + "\\.[a-z0-9_.]*[a-z0-9_])\"").search_all(src):
		literal[m.get_string(1)] = true
	var words := {}
	for m: RegExMatch in RegEx.create_from_string("_word\\(\"([a-z0-9_]+)\"\\)").search_all(src):
		words["law." + m.get_string(1)] = true
	for m: RegExMatch in RegEx.create_from_string("Words\\.word\\(\"([a-z_.]+)\", \"([a-z0-9_]+)\"\\)").search_all(src):
		words[m.get_string(1) + "." + m.get_string(2)] = true
	# a line told of a host has a second wording for the rebels' (EnemyHost.told_of)
	for m: RegExMatch in RegEx.create_from_string("told_of\\([^\"\n]*\"([a-z0-9_.]+)\"\\)").search_all(src):
		words[m.get_string(1) + "_rebels"] = true
	var missing: Array = literal.keys().filter(func(k: String) -> bool:
		return not in_table.has(k) and not COMPUTED.any(func(p: String) -> bool: return k == p or k == p.trim_suffix(".")))
	var mirrored: Array = repo.mirrored_tables.map(func(m: MirroredTable) -> String: return m.prefix + ".")
	var unused: Array = in_table.keys().filter(func(k: String) -> bool:
		return not literal.has(k) and not words.has(k) and not COMPUTED.any(func(p: String) -> bool: return k.begins_with(p)) \
			and not mirrored.any(func(p: String) -> bool: return k.begins_with(p)))
	assert_eq(missing, [], "keys the code names that %s lacks" % EN)
	assert_eq(unused, [], "lines of %s no code names: %s" % [EN, str(unused)])
	assert_true(ProjectSettings.get_setting("internationalization/locale/translations", PackedStringArray()).has(EN),
		"the project loads the English table")


## Every code a computed key is built from has its words.
func test_every_code_word_is_in_the_table() -> void:
	var want: Array = []
	for o: String in [ArmySystem.ORDER_MARCH, ArmySystem.ORDER_GARRISON, ArmySystem.ORDER_STANDBY, "afield", "camped"] + WarFolio._CAMP_WORDS.values():
		want.append("army.order." + o)
	for pool: String in EventSystem.POOLS:
		if pool != "treasury":  # its line is ui.talk.costs
			want.append("ui.talk.costs_from." + pool)
	for arm: String in repo.arms:
		want.append("army.arm." + arm)
	for row: MoraleBand in repo.army_morale_bands:
		want.append("army.morale." + row.band)
	for kind: String in repo.task_kinds:
		for narrowed in repo.task_kinds[kind].law_limits:
			want.append("order.limit." + narrowed.limit)
	for word: String in [EnemyFood._AMPLE, EnemyFood._TIGHT, EnemyFood.STARVING]:
		want.append_array(["card.foe_food." + word, "card.foe_food.judge_%s_open" % word, "card.foe_food.judge_%s_cut" % word])
	for source: String in [Sighting.SEEN, Sighting.SPY, Sighting.RUMOUR]:
		want.append("card.foe_food.told_" + source)
	for news: String in [EnemyFood._AMPLE, EnemyFood._TIGHT, EnemyFood.STARVING, EnemyFood._FOUND, EnemyFood.CUT, EnemyFood.OPEN]:
		want.append("letter.battle.host_food_" + news)
		if news != EnemyFood._FOUND:   # the rebels have no camp a road could be found from
			want.append("letter.battle.host_food_%s_rebels" % news)
	for row: AuthoredTie in repo.relationships:
		want.append("opinion.tie.type." + row.rel_type)
	for kind: String in [Tie.MET, Tie.FRIEND, Tie.RIVAL, Tie.FEUD]:
		if not want.has("opinion.tie.type." + kind):
			want.append("opinion.tie.type." + kind)
	# A kind the hazard op can lay is labelled hazard.label.<its id> (Hazards.lay_over_goods).
	for kind: String in repo.hazard_kinds:
		if not repo.hazard_kinds[kind].goods.is_empty():
			want.append("hazard.label." + kind.to_lower())
	for terrain: String in repo.army_terrain_biomes.values():
		want.append("army.terrain." + terrain)
	for row: HeightTier in repo.army_height_supply:
		want.append("army.terrain." + row.tier)
	for pool: String in GoodWorth.POOLS:
		for stands: String in ["dear", "cheap", "base"]:
			want.append("economy.head.%s.%s" % [pool, stands])
		for way: String in ["dearer", "cheaper"]:
			for cause: String in MarketCauses._CODES + [MarketCauses._LAND, MarketCauses._STEP]:
				want.append("economy.why.%s.%s.%s" % [cause, pool, way])
			for cause: String in ["trade", MarketCauses._LAND, "king", "army"]:
				want.append("economy.why_realm.%s.%s.%s" % [cause, pool, way])
	for row: RoundTier in repo.battle_outcomes:
		want.append("battle.outcome." + row.tier)
	for tactic: String in repo.battle_tactics:
		# only the crown's side makes a small force's choices: nobody says them of a foe
		for part: String in ["name", "about"] + ([] if repo.battle_tactics[tactic].arm == SmallForce._ARM else ["foe"]):
			want.append("battle.tactic.%s.%s" % [part, tactic])
	for sure: int in 3:
		want.append("ui.battle.tactics.hint_%d" % sure)
	for tactic: String in AiDoctrine.SIEGE_TACTICS:
		want.append("siege.tactic." + tactic)
	for mode: String in EnemyHost.TARGETING + EnemyHost.HOMEWARD + [EnemyHost.MODE_ASSEMBLE, EnemyHost.MODE_TRUCE]:
		want.append("dev.mode." + mode.to_lower())
	for seat: String in repo.seats:
		if repo.seats[seat].founding:
			want.append("council.vacancy." + repo.seats[seat].vacancy_of)
	for who: Dictionary in CouncilSeats.spoken_of(GameState.new()).values():
		want.append_array([Msg.key_of(who), Msg.key_of(who).replace(".clerk", ".held")])
	for why: String in ["road_closed", "tribute"]:   # ForeignCourts.keeps_home
		want.append("dev.kept_home." + why)
	for role: String in repo.ai_doctrines:
		want.append("siege.role." + role)
	want.append_array(["ui.battle.tactics.strong", "ui.battle.tactics.weak"])
	for stake: String in ["duel_won", "duel_lost", "duel_refused", "duel_declined", "raise", "pray", "banner", "strike", "banner_lost"]:
		want.append("ui.report.stake." + stake)
	for moved: String in ["morale", "morale_many", "opinion", "opinion_many", "councillors", "prestige", "legitimacy", "church", "chivalry"]:
		want.append("battle.moved." + moved)
	for phase: String in BattleOrderRule._PHASES:
		want.append("battle.phase." + phase)
	for gone: String in ["foe_", "own_"]:
		for how: String in ["unfought", "withdrawn", "emptied"]:   # BattleReport.__end_words
			want.append("battle.report.end." + gone + how)
	for line_state: String in [SupplyLines.ORDERED, SupplyLines.RIDING, SupplyLines.FLOWING, SupplyLines.CUT, SupplyLines.FRONT]:
		want.append("supply.line." + line_state)
	for axis: String in DevelopmentTier.AXES:
		want.append("development.axis." + axis)
	want.append("battle.policy.unspecified")   # a law's value a clause has no policy for (BattleRules)
	for clause: ParleyClause in repo.parley_clauses.values():
		for policy: String in clause.policies.values():
			if not want.has("battle.policy." + policy):
				want.append("battle.policy." + policy)
	for status: String in ["pending", "delivered", "invalid", "refused", "unreported"]:
		want.append("battle.warrant_status." + status)
	for status: String in ["proposed", "accepted", "rejected", "fulfilling", "fulfilled", "failed", "unconfirmed"]:
		want.append("prisoner.status." + status)
	for tier: String in LookTables.all().graphics_quality:
		want.append("ui.settings.quality." + tier)
	for way: String in GameSettings.DAYLIGHTS:
		want.append("ui.settings.daylight." + way)
	for tab: String in ["economy", "politics", "military"]:
		want.append("law.page_" + tab)
	for key: String in ["unchanged", "cooldown", "gold", "no_recipient", "honour_bound"]:
		want.append("law.refusal_" + key)
	for burg: Burg in repo.burgs.values():
		for word: Array in [["map.town_group.", burg.group], ["map.town_type.", burg.type]]:
			if String(word[1]) != "" and not want.has(String(word[0]) + String(word[1]).to_lower()):
				want.append(String(word[0]) + String(word[1]).to_lower())
	for prov: MapProvince in repo.provinces.values():
		want.append(Msg.key_of(MapObjects._province_title(repo, prov.code)))
	for realm: Kingdom in repo.kingdoms.values():
		want.append(Msg.key_of(MapObjects._realm_title(repo, realm.code)))
	for sk: String in AuthoredPerson.SKILLS:
		want.append_array(["ui.skill." + sk, "ui.skill_short." + sk])
	for tab: String in SpeakerDossier.TAB_NAMES:
		want.append("ui.dossier.tab." + tab.to_lower())
	for column: String in ManorMasterPanel.COLUMNS:
		want.append("ui.manors.column." + column)
	for speaker: String in ConversationScene.SPEAKER_CODES:
		want.append("ui.speaker." + speaker.to_lower())
	for band: String in ConversationScene.OPINION_BANDS:
		want.append("ui.talk.opinion_word." + band)
	for law: LawRule in repo.laws.values():
		for v in law.options:
			if not want.has("law.value_" + v):
				want.append("law.value_" + v)
	for tier: String in repo.intel_facts["wealth"].tiers:
		want.append("intel.wealth." + tier)
	for arc: String in ChapterArcs.ids(repo):
		want.append("chronicle.story." + arc)
	for row in repo.arc_stages:
		if not repo.faction_stages.has(row.stage) and not want.has("chronicle.stage." + row.stage):
			want.append("chronicle.stage." + row.stage)
	for rule in repo.chapter_arcs:
		if not want.has("chronicle.end." + rule.outcome):
			want.append("chronicle.end." + rule.outcome)
	var table := _table()
	assert_eq(want.filter(func(k: String) -> bool: return not table.has(k)), [], "codes with no words")


## A province's and a realm's title reads in English as the map pack writes it, and in
## Chinese keeps the name and nothing else in Latin letters.
func test_a_province_and_a_realm_are_titled_in_the_players_language() -> void:
	for prov: MapProvince in repo.provinces.values():
		assert_eq(Words.text(NameAnswers.of_the_tables(repo), MapObjects._province_title(repo, prov.code)), prov.full_name)
	for realm: Kingdom in repo.kingdoms.values():
		assert_eq(Words.text(NameAnswers.of_the_tables(repo), MapObjects._realm_title(repo, realm.code)), realm.full_name)
	TranslationServer.set_locale("zh")
	var latin := RegEx.create_from_string("[A-Za-z]")
	for prov: MapProvince in repo.provinces.values():
		var said := Words.text(NameAnswers.of_the_tables(repo), MapObjects._province_title(repo, prov.code))
		assert_string_starts_with(said, prov.label)
		assert_null(latin.search(said.trim_prefix(prov.label)), said)
	for realm: Kingdom in repo.kingdoms.values():
		assert_null(latin.search(Words.text(NameAnswers.of_the_tables(repo), MapObjects._realm_title(repo, realm.code)).trim_prefix(realm.label)))
	var rebels := repo.resolve_realm("rebel_realm")
	assert_eq(Words.text(NameAnswers.of_the_tables(repo), MapObjects._realm_title(repo, rebels)), "叛军")
	assert_eq(Words.text(NameAnswers.of_the_tables(repo), Msg.make("card.army.regiment_of", {"kingdom": rebels})).contains("叛军"), true)


## Every diplomatic stance the data uses has its words (Intel._STANCE_WORDS):
## a stance code is logic's, its word the screen's.
func test_every_stance_code_has_its_word() -> void:
	var table := _table()
	var missing: Array = []
	for code: String in repo.pack_stances.values():
		if not Intel._STANCE_WORDS.has(code) or not table.has(String(Intel._STANCE_WORDS[code])):
			missing.append(code)
	assert_eq(missing, [], "stances with no words")


## Invariant 5 holds for the tables too: no line names a kingdom. The one line that may say "Rebel Lords" is
## that realm's own name (map.realm.*), mirrored from the map pack.
func test_no_line_names_a_kingdom() -> void:
	var table := _table()
	for k: String in table:
		for kingdom: Kingdom in repo.kingdoms.values():
			if kingdom.words_key != "" and k == kingdom.line_of("label"):
				continue
			var name := kingdom.label.to_lower()
			assert_false(name != "" and String(table[k]).to_lower().contains(name), "%s names %s" % [k, kingdom.label])


## A law at a value: the table's own phrase, else one built from its label.
func test_law_phrases_and_values() -> void:
	assert_eq(Words.law_phrase(NameAnswers.of_the_tables(repo), "ransom", "ransom"), "ransom captives")
	assert_eq(Words.value_word("on"), "On")
	assert_eq(Words.value_word("restrained"), "No charge or pursuit")
	assert_eq(Words.value_word("sometimes"), "Sometimes", "a value with no word is capitalised")
	assert_eq(Words.text(NameAnswers._of(repo, state), Msg.make("law.reason.decreed", {"law_label": "tax_rate", "value_word_lower": "on",
		"n": 3, "days": Msg.make("words.days", {"n": 1})})), "Tax rate decreed on: 3 couriers, the last in about 1 day")


## An order, a task or a battle choice is named by its label, never by its
## code; {…_lower} puts the label inside a sentence.
func test_orders_tasks_and_battle_choices_are_named_by_their_labels() -> void:
	var r := func(key: String, p: Dictionary) -> String: return Words.text(NameAnswers._of(repo, state), Msg.make(key, p))
	assert_eq(r.call("outcome.carry.warrant", {"kind": BattleOrderRule.word(repo, "attack")}), "with a battlefield warrant: all-out attack")
	assert_eq(r.call("outcome.carry.task", {"task": BattleOrderRule.word(repo, "flank")}), "with a unit task: flank attack")
	assert_eq(r.call("outcome.carry.area_task", {"kind": TaskKind.name_of(repo, "raid")}), "with an area task: raid")
	assert_eq(r.call("battle.report_line", {"title": "The Nobles Ask to Charge",
		"choice": BattleEvents.choice_label(repo, "ev_32", "charge"), "reason": "They ride."}),
		"The Nobles Ask to Charge — Let the nobles charge. They ride.")
	assert_eq(r.call("battle.reason.casualties", {"phase": "shock"}),
		"Losses in a mounted charge")
	assert_eq(BattleOrderRule.word(repo, "no_such_order"), "no_such_order")


## A supply line's state, a development axis, a month and a law's value are
## words too, never the kernel's code.
func test_states_axes_months_and_law_values_are_words() -> void:
	var r := func(key: String, p: Dictionary) -> String: return Words.text(NameAnswers._of(repo, state), Msg.make(key, p))
	assert_true(r.call("war.folio.line", {"line_state": SupplyLines.RIDING, "town": "", "km": 9}).begins_with("on the way from"))
	assert_eq(r.call("opinion.reason.decreed_development", {"law": "patronage", "stance": "favours", "dev_axis": "renaissance"}),
		"decreed patronage (favours development towards the Renaissance)")
	assert_eq(r.call("order.refused.law_cooldown", {"law_label": "ransom", "date": Calendar.date(2, 1)}),
		"Ransom was changed too lately: not again before Spring 31, Year 1")
	assert_eq(r.call("order.refused.law_unchanged", {"law_label": "ransom", "value_word_lower": "ransom"}), "Ransom is already set to: ransom")
	TranslationServer.set_locale("zh")
	assert_eq(Words.law_phrase(NameAnswers.of_the_tables(repo), "quarter", "give"), "饶降：饶恕")


## Figures in tenths, plurals and lists.
func test_figures_plurals_and_lists() -> void:
	var r := func(key: String, p: Dictionary) -> String: return Words.text(NameAnswers._of(repo, state), Msg.make(key, p))
	assert_eq(r.call("law.amount", {"amount_figure_tenths": -4}), "−0.4")
	assert_eq(r.call("law.amount", {"amount_figure_tenths": 20}), "+2")
	assert_eq(r.call("law.reason.flat", {"law_phrase": "ransom:ransom", "channel": "treasury", "amount_tenths": 20, "why": "fees"}),
		"ransom captives: treasury +2.0 (fees)")
	assert_eq(r.call("words.days", {"n": 1}), "1 day")
	assert_eq(r.call("words.days", {"n": 4}), "4 days")
	assert_eq(r.call("outcome.manor.rushed", {"building": "chapel", "manor": -1, "days": 1}).get_slice(" is ", 1), "1 day nearer done")
	assert_eq(r.call("outcome.manor.focus_turns", {"focus": "", "manor": -1, "ticks": 3}).get_slice("; ", 1), "3 months to settle in")
	assert_eq(r.call("card.store.last", {"days": "12"}), "12 days at today's draw", "a grouped figure too")
	assert_eq(r.call("courier.carrying", {"orders": ["Orders to march", Msg.make("courier.decree", {"law_label": "tax_rate", "value_word": "on"})]}),
		"Orders to march · Decree: Tax rate → On")


static func _scripts(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f: String in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir + "/" + f)
	for sub: String in d.get_directories():
		out.append_array(_scripts(dir + "/" + sub))
	return out


## A building's ground and what must stand first: the land tokens in
## words, joined by "or"; the prerequisite named like a building.
func test_a_buildings_land_and_prerequisite_are_worded() -> void:
	assert_eq(Words.land(NameAnswers.of_the_tables(repo), "coast|town"), "the coast or a town")
	assert_eq(Words.land(NameAnswers.of_the_tables(repo), "any"), "nothing in particular")
	assert_eq(Words.text(NameAnswers._of(repo, state), Msg.make("order.refused.building_needs_first",
		{"building": "market", "prereq": "manor_house"})),
		"The %s needs the %s standing first" % [repo.manor_buildings["market"].label.to_lower(),
			repo.manor_buildings["manor_house"].label.to_lower()])


## A message whose own params name `n` is read in its key's plural form
## (Words.text, I18N.md §5 "Plurals"), so its key has one: a count in a key
## without a plural takes another name. Checks every Msg.make("<key>", {…})
## the code writes, its own params only (a nested message's are its own).
func test_a_key_counted_by_n_has_a_plural() -> void:
	var call := RegEx.create_from_string("Msg\\.make\\(\"(" + DOMAINS + "\\.[a-z0-9_.]*[a-z0-9_])\", \\{")
	var offences: Array = []
	var src := _sources()
	for m: RegExMatch in call.search_all(src):
		if _top_level_keys(src, m.get_end() - 1).has("n") and not _has_plural(m.get_string(1)):
			offences.append(m.get_string(1))
	assert_eq(offences, [], "keys made with a count n but no msgid_plural in " + EN)


## Whether the English table gives `key` a msgid_plural.
func _has_plural(key: String) -> bool:
	return FileAccess.get_file_as_string(EN).contains("msgid \"%s\"\nmsgid_plural" % key)


## The quoted keys at the top level of the dictionary literal opening at `at`.
static func _top_level_keys(src: String, at: int) -> Array:
	var out: Array = []
	var depth := 0
	var i := at
	while i < src.length():
		var ch := src[i]
		if ch == "\"":
			var end := src.find("\"", i + 1)
			if depth == 1 and src.substr(end + 1, 1) == ":":
				out.append(src.substr(i + 1, end - i - 1))
			i = end + 1
			continue
		if ch in "([{":
			depth += 1
		elif ch in ")]}":
			depth -= 1
			if depth == 0:
				return out
		i += 1
	return out


## The campaign's reasons reach the player worded: a
## detail that is a message is worded inside CampaignMessages' sentence; a
## String from a source with no key is shown as it stands.
func test_campaign_messages_word_their_detail() -> void:
	assert_eq(CampaignMessages.text(NameAnswers.of_the_tables(repo), Kernel.Result.PERSONNEL, Msg.make("campaign.no_save")),
		"Cannot restore the army's personnel: No saved realm found.")
	assert_eq(CampaignMessages.text(NameAnswers.of_the_tables(repo), Kernel.Result.CAMPAIGN_INVALID, "a raw reason"),
		"This reign cannot begin: a raw reason")
	assert_eq(Words.text(NameAnswers.of_the_tables(repo), CampaignMessages.day_stopped(Msg.make("campaign.no_save"))),
		"The day's resolution stopped: No saved realm found.")


## A developer diagnostic (Msg.diag) is its code and its params as
## they are, never translated: no language's table holds a diag. key.
func test_a_diagnostic_is_its_code_and_never_translated() -> void:
	assert_eq(Words.text(NameAnswers.of_the_tables(repo), Msg.diag("day_resolution.cursor_not_whole", {"field": "substep_count"})),
		"day_resolution.cursor_not_whole: substep_count")
	assert_eq(Words.text(NameAnswers.of_the_tables(repo), Msg.diag("military_bootstrap.no_ledger")), "military_bootstrap.no_ledger")
	assert_eq(_table().keys().filter(func(k: String) -> bool: return k.begins_with(Msg.DIAG)), [],
		"a diagnostic is never a line of " + EN)


## A scene reads its texts in the current language (SceneWords.apply): with a
## table for another locale, a scene's caption takes that table's line, and a
## text the table lacks keeps the scene's.
func test_a_scene_reads_its_texts_in_the_current_language() -> void:
	var path := "res://scenes/hud/bottom_bar.tscn"
	var key := SceneWords.key_of(path, "Bar/Row/Families", "text")
	assert_eq(String(_table().get(key, "")), "FAMILIES", "the scene's caption is a line of the English table")
	var other := Translation.new()
	other.locale = "xx"
	other.add_message(key, "FAMILLES")
	TranslationServer.add_translation(other)
	var was := TranslationServer.get_locale()
	TranslationServer.set_locale("xx")
	var bar := (load(path) as PackedScene).instantiate()
	SceneWords.apply(bar)
	assert_eq((bar.get_node("Bar/Row/Families") as Button).text, "FAMILLES")
	TranslationServer.set_locale(was)
	TranslationServer.remove_translation(other)
	bar.free()


## A choice of Chinese reads its lines, a good, a biome and a date included; a
## count still fills its slot; a language with no table reads in English.
func test_the_chinese_table_reads_its_lines_and_falls_back() -> void:
	assert_has(GameSettings.languages(), "zh", "locale/zh.po is listed and loads")
	var was := TranslationServer.get_locale()
	TranslationServer.set_locale("zh")
	assert_eq(Words.say(null, "ui.settings.language_name"), "中文")
	assert_eq(Words.say(null, "ui.settings.language", {"name": Words.say(null, "ui.settings.language_name")}), "语言：中文")
	assert_eq(Words.text(null, Msg.make("words.days", {"n": 3})), "3 天")
	assert_eq(Words.say(NameAnswers.of_the_tables(repo), "letter.label.good_a_month", {"good": "grain"}), "每月谷物")
	assert_eq(Words.text(NameAnswers.of_the_tables(repo), GoodKind.label_of(repo, "iron")), "铁")
	assert_eq(Words.text(null, Calendar.date_of_day(95)), "第 1 年夏季第 5 日")
	TranslationServer.set_locale("xx")
	assert_eq(Words.text(null, Calendar.date_of_day(95)), "Summer 5, Year 1", "no table: English")
	TranslationServer.set_locale(was)
