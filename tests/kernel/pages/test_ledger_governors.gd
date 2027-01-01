# tests/kernel/pages/test_ledger_governors.gd
extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
## The governor is the reporter.

var data: DataRepository
var s: GameState
var sys: ActionSystem
var cell := -1

func before_each() -> void:
	data = SuiteData.repo()
	s = SuiteData.campaign(data, 42)
	s.tick = 1   # orders are given from the reign's first month on
	sys = ActionSystem.new(data)
	cell = int(s.land.manors_of(MapManors.home_province(data, s))[0])
	ManorBuildings.build(data, s, cell, ManorBuildings.WORKSHOP, "a test workshop")
	s.realm.lord_civil = 100.0
	s.realm.strategic = 1000000.0
	for c in s.force.regiments.keys():
		Regiment.edit_of(s, c).supplies = 0
	# the supply lines are the regiments' own: the first two land
	# regiments run one each
	var codes: Array = s.force.regiments.keys()
	codes.sort()
	var given := 0
	for c in codes:
		if given < 2 and not Units.is_naval(data, String(c)):
			s.march.set_line(c, SupplyLines._new_record(TownStores.realm_towns(data, s)[0], 1000, 1))
			s.march.line_to_write(c).state = SupplyLines.FLOWING
			given += 1

## The picture's first link of `type` (that touches `id`, when one is given), or null.
func _link(g: LedgerPicture, type: String, id: String = "") -> LedgerLink:
	for l in g.links:
		if l.type == type and (id == "" or l.touches(id)):
			return l
	return null

func _marshal(traits: Array) -> Character:
	var m := Character.edit_of(s, String(s.people.council["marshal"]))
	m.skills["sk_admin"] = 16
	m.opinion = 50
	m.traits = traits
	m.attributes["integrity"] = 50
	return m

func test_an_honest_marshal_is_one_strand_with_both_sources() -> void:
	_marshal(["honest"])
	var code := SupplyRoad.months(data, s)[0].code
	var out := _link(Ledger._galaxy(data, s, {}), "supplies_out", "regiment:" + code)
	assert_eq(out.accounts.size(), 1)
	assert_string_contains(Words.text(NameAnswers._of(data, s), out.accounts[0].source), "the regiment's own count")

func test_a_venal_marshal_splits_the_thread() -> void:
	var m := _marshal(["venal"])
	var month := SupplyRoad.months(data, s)[0]
	var out := _link(Ledger._galaxy(data, s, {}), "supplies_out", "regiment:" + month.code)
	assert_eq(out.accounts.size(), 2)
	assert_eq(out.accounts[0].value, month.claimed)
	assert_string_contains(Words.text(NameAnswers._of(data, s), out.accounts[0].source), m.display_name)
	assert_eq(out.accounts[1].value, month.delivered)
	assert_eq(out.flow(), month.claimed, "the thread's flow is the first account's")


## An audit is a snapshot of ITS month: the next month
## it no longer stands as an account.
func test_an_audit_stands_only_for_its_own_month() -> void:
	var st := Character.edit_of(s, String(s.people.council["steward"]))
	st.traits = ["venal"]
	sys.execute(ActionRequest.make("LEDGER_AUDIT", {"flow": "workshop"}), s)
	s.tick += 1
	var out := _link(Ledger._galaxy(data, s, {}), "converts_out", "workshop:%d" % cell)
	assert_eq(out.accounts.size(), 1, "only the steward's word")

## The audit day: the letter's figures are the live projection (the
## opinion changes land first), so a skimming marshal's audit equals the
## regiment's own count and merges with it; the month after, it is gone.
func test_a_same_day_audit_agrees_with_the_regiments_count() -> void:
	var m := _marshal(["venal"])
	m.opinion = 0  # at gov_opinion_cooperate: the audit's -3 then costs him efficiency
	sys.execute(ActionRequest.make("LEDGER_AUDIT", {"flow": "supply_line"}), s)
	var month := SupplyRoad.months(data, s)[0]
	var out := _link(Ledger._galaxy(data, s, {}), "supplies_out", "regiment:" + month.code)
	assert_eq(out.accounts.size(), 2, "his word, and the count the audit confirms")
	assert_eq(out.accounts[1].value, month.delivered)
	assert_string_contains(Words.text(NameAnswers._of(data, s), out.accounts[1].source), "the regiment's own count; the audit of ")
	s.tick += 1
	out = _link(Ledger._galaxy(data, s, {}), "supplies_out", "regiment:" + month.code)
	assert_eq(out.accounts.size(), 2)
	assert_false(Words.text(NameAnswers._of(data, s), out.accounts[1].source).contains("audit"), "last month's audit is gone")

## An honest successor's word and the regiment's count agree: one strand.
func test_an_honest_successor_merges_the_thread() -> void:
	_marshal(["venal"])
	var heir := Character.edit_of(s, String(s.people.council["chaplain"]))
	heir.traits = ["honest"]
	sys.execute(ActionRequest.make("GOVERNOR_SET", {"flow": "supply_line", "character": heir.id}), s)
	s.tick += 1
	var code := SupplyRoad.months(data, s)[0].code
	var out := _link(Ledger._galaxy(data, s, {}), "supplies_out", "regiment:" + code)
	assert_eq(out.accounts.size(), 1, "one strand")
	assert_string_contains(Words.text(NameAnswers._of(data, s), out.accounts[0].source), heir.display_name)

## An honest steward's word and the audit agree: one account naming both.
func test_an_audit_that_agrees_merges_into_the_claim() -> void:
	var st := Character.edit_of(s, String(s.people.council["steward"]))
	st.traits = ["honest"]
	sys.execute(ActionRequest.make("LEDGER_AUDIT", {"flow": "workshop"}), s)
	var out := _link(Ledger._galaxy(data, s, {}), "converts_out", "workshop:%d" % cell)
	assert_eq(out.accounts.size(), 1)
	assert_string_contains(Words.text(NameAnswers._of(data, s), out.accounts[0].source), st.display_name)
	assert_string_contains(Words.text(NameAnswers._of(data, s), out.accounts[0].source), "; the audit of ")

func test_skims_are_drawn_only_once_caught() -> void:
	var st := Character.edit_of(s, String(s.people.council["steward"]))
	st.traits = ["venal"]
	WorkshopSystem.settle_month(data, s)
	assert_null(_link(Ledger._galaxy(data, s, {}), "skims"))
	sys.execute(ActionRequest.make("LEDGER_AUDIT", {"flow": "workshop"}), s)
	var skims: Array = Ledger._galaxy(data, s, {}).links.filter(
		func(l: LedgerLink) -> bool: return l.type == "skims")
	assert_eq(skims.size(), 1, "one link to the flow, not one per workshop")
	assert_eq(skims[0].from, "character:" + st.id)
	assert_eq(skims[0].to, "type:workshop")
	assert_eq(skims[0].flow(), s.court.caught[0].amount)

## A skim caught stays his after the flow is given away.
func test_a_caught_skim_survives_a_handover() -> void:
	var st := Character.edit_of(s, String(s.people.council["steward"]))
	st.traits = ["venal"]
	WorkshopSystem.settle_month(data, s)
	sys.execute(ActionRequest.make("LEDGER_AUDIT", {"flow": "workshop"}), s)
	sys.execute(ActionRequest.make("GOVERNOR_SET", {"flow": "workshop", "character": String(s.people.council["marshal"])}), s)
	var skims := _link(Ledger._galaxy(data, s, {}), "skims", "character:" + st.id)
	assert_eq(skims.from, "character:" + st.id)
	assert_eq(skims.flow(), s.court.caught[0].amount)

func test_the_governor_is_drawn() -> void:
	var st := String(s.people.council["steward"])
	var gov := _link(Ledger._galaxy(data, s, {}), "governs", "workshop:%d" % cell)
	assert_eq(gov.from, "character:" + st)

func test_a_given_flow_draws_its_new_governor() -> void:
	var m := String(s.people.council["marshal"])
	sys.execute(ActionRequest.make("GOVERNOR_SET", {"flow": "workshop", "character": m}), s)
	var gov := _link(Ledger._galaxy(data, s, {}), "governs", "workshop:%d" % cell)
	assert_eq(gov.from, "character:" + m)

## A governed flow's thread names the man who governs it now,
## not the seat holder; his word is under HIS OWN seat, "(given …)".
func test_a_given_flows_thread_names_its_new_governor() -> void:
	var odo: Character = s.people.characters[String(s.people.council["chaplain"])]
	sys.execute(ActionRequest.make("GOVERNOR_SET", {"flow": "supply_line", "character": odo.id}), s)
	var code := SupplyRoad.months(data, s)[0].code
	var out := _link(Ledger._galaxy(data, s, {}), "supplies_out", "regiment:" + code)
	assert_eq(out.governor, odo.id)
	assert_has(Array(Words.each(NameAnswers._of(data, s), LedgerCards._thread_entry(data, s, out).lines)), "Governed by " + odo.display_name)
	var chaplain := data.seats["chaplain"].label
	assert_string_contains(Words.text(NameAnswers._of(data, s), out.accounts[0].source),
		"%s: %s (given the supply lines)" % [chaplain, odo.display_name])

func test_cards_say_the_accounts_differ() -> void:
	_marshal(["venal"])
	var code := SupplyRoad.months(data, s)[0].code
	var g := Ledger._galaxy(data, s, {})
	var out := _link(g, "supplies_out", "regiment:" + code)
	var lines: Array = Array(Words.each(NameAnswers._of(data, s), LedgerCards._thread_entry(data, s, out).lines))
	assert_has(lines, "Accounts differ:")
	var card: Array = Array(Words.each(NameAnswers._of(data, s), LedgerCards._entry(data, s, "supply_line:" + code, g).lines))
	var line: String = card.filter(func(t: String) -> bool: return t.contains("accounts differ"))[0]
	assert_string_contains(line, Msg.num(out.accounts[0].value))
	assert_string_contains(line, Msg.num(out.accounts[1].value))

func test_the_governs_card_reads_a_percentage() -> void:
	var st := Character.edit_of(s, String(s.people.council["steward"]))
	st.skills["sk_steward"] = 8
	st.opinion = 50
	var gov := _link(Ledger._galaxy(data, s, {}), "governs", "workshop:%d" % cell)
	var lines: Array = Array(Words.each(NameAnswers._of(data, s), LedgerCards._thread_entry(data, s, gov).lines))
	assert_eq(lines.filter(func(t: String) -> bool: return t.begins_with("Runs it at 85%")).size(), 1)
	for t: String in lines:
		assert_false(t.contains("‰"), "no per-mille on the card: " + t)

## The plans are memoised for ONE picture only.
func test_a_picture_leaves_no_plan_memo_behind() -> void:
	var code := SupplyRoad.months(data, s)[0].code
	var a := Ledger._galaxy(data, s, {})
	assert_false(LedgerResolvers._memo_active())
	s.march.line_to_write(code).rate = 1200   # the line's month moves with its rate
	var b := Ledger._galaxy(data, s, {})
	var line := "supply_line:" + code
	assert_ne(_link(a, "supplies_out", line).flow(), _link(b, "supplies_out", line).flow(), "read afresh")

func test_the_thread_offers_the_audit_and_every_other_councillor() -> void:
	var rows := Ledger._actions_for(data, "converts_out|workshop:%d|type:strategic_goods" % cell, s)
	var codes: Array = rows.map(func(a: LedgerOrder) -> String: return a.action_code)
	assert_has(codes, "LEDGER_AUDIT")
	var gives: Array = rows.filter(func(a: LedgerOrder) -> bool: return a.action_code == "GOVERNOR_SET")
	assert_eq(gives.size(), s.people.council.size() - 1, "every councillor but the steward")
	assert_string_contains(Words.text(NameAnswers._of(data, s), gives[0]._line_on(data, "converts_out|workshop:%d|type:strategic_goods" % cell)), "Give it to ")

func test_a_give_row_reads_and_runs() -> void:
	var id := "converts_out|workshop:%d|type:strategic_goods" % cell
	var give: LedgerOrder = Ledger._actions_for(data, id, s).filter(
		func(a: LedgerOrder) -> bool: return a.action_code == "GOVERNOR_SET")[0]
	var params := give.params_on(id)
	var who: Character = s.people.characters[String(params["character"])]
	assert_eq(Words.text(NameAnswers._of(data, s), give._line_on(data, id)), "Give it to %s  (2 gold)" % who.display_name)
	assert_eq(String(params["flow"]), "workshop")
	assert_true(bool(sys.execute(ActionRequest.make("GOVERNOR_SET", params), s).ok))
	assert_eq(Governance.governor_of(data, s, "workshop"), who.id)

func test_without_a_state_no_give_row_is_offered() -> void:
	var rows := Ledger._actions_for(data, "converts_out|workshop:%d|type:strategic_goods" % cell)
	for a in rows:
		assert_ne(a.action_code, "GOVERNOR_SET")

func test_a_characters_card_carries_his_record() -> void:
	var st: Character = s.people.characters[String(s.people.council["steward"])]
	s.people.add_to_record(st.id, Msg.make("record.caught_skimming", {"flow": "workshop", "season": "spring", "year": 1, "gold": 5}))
	var e := LedgerCards._entry(data, s, "character:" + st.id, Ledger._galaxy(data, s, {}))
	assert_has(Array(Words.each(NameAnswers._of(data, s), e.lines)), "Caught skimming the war workshops, spring of year 1 (5 gold)")


# --- audits and the lord's goods ---------------------------------------------

## An honest steward's audit, then the lord's civil goods move the same
## month — his claim moves with them, the audit no longer speaks to it and
## is dropped: one account, never a false split.
func test_an_audit_of_an_honest_man_drops_once_his_claim_moves() -> void:
	var st := Character.edit_of(s, String(s.people.council["steward"]))
	st.traits = ["honest"]
	s.realm.lord_civil = 20.0
	sys.execute(ActionRequest.make("LEDGER_AUDIT", {"flow": "workshop"}), s)
	var id := "workshop:%d" % cell
	var out := _link(Ledger._galaxy(data, s, {}), "converts_out", id)
	assert_eq(out.accounts.size(), 1)
	assert_string_contains(Words.text(NameAnswers._of(data, s), out.accounts[0].source), "; the audit of ")
	for civil: float in [500.0, 5.0]:
		s.realm.lord_civil = civil
		out = _link(Ledger._galaxy(data, s, {}), "converts_out", id)
		assert_eq(out.accounts.size(), 1, "one account at %d civil goods" % int(civil))
		assert_false(Words.text(NameAnswers._of(data, s), out.accounts[0].source).contains("audit"), "the audit is dropped")

## An honest marshal's audit, then the line's rate moves — one account.
func test_an_audit_of_an_honest_marshal_drops_once_the_line_moves() -> void:
	_marshal(["honest"])
	var code := SupplyRoad.months(data, s)[0].code
	sys.execute(ActionRequest.make("LEDGER_AUDIT", {"flow": "supply_line"}), s)
	s.march.line_to_write(code).rate = 1200
	var out := _link(Ledger._galaxy(data, s, {}), "supplies_out", "regiment:" + code)
	assert_eq(out.accounts.size(), 1, "his word and the count, one account")
	assert_false(Words.text(NameAnswers._of(data, s), out.accounts[0].source).contains("audit"))

## A venal steward's audit stands beside his word while his word stands.
func test_an_audit_of_a_venal_man_stands_beside_his_word() -> void:
	var st := Character.edit_of(s, String(s.people.council["steward"]))
	st.traits = ["venal"]
	s.realm.lord_civil = 33.0   # a little enough take that both figures are 0.2 carts
	sys.execute(ActionRequest.make("LEDGER_AUDIT", {"flow": "workshop"}), s)
	var row := WorkshopSystem.plan(data, s)[0]
	var out := _link(Ledger._galaxy(data, s, {}), "converts_out", "workshop:%d" % cell)
	assert_eq(out.accounts.size(), 2, "the steward's word and the audit's figure")
	assert_eq(out.accounts[0].value, row.claimed)
	assert_eq(out.accounts[1].value, row.make)
	assert_string_contains(Words.text(NameAnswers._of(data, s), out.accounts[1].source), "audit")
	var m: Missive = s.post.missives[-1]
	var fact := m.fact("workshop:%d" % cell) as Missive.Audited
	assert_eq(fact.claimed, row.claimed, "the letter keeps his word beside the truth")
	# 19 and 23 units are both 0.2 carts, so what was caught is told at its worth
	var names := NameAnswers._of(data, s)
	assert_eq(Words.text(names, fact.told()), "19 gold (he reported 23 gold)")
	var total := m.fact("total") as Missive.Audited
	assert_eq(Words.text(names, total.told()), "19 gold (he reported 23 gold)", "the total too")
	assert_eq(Words.text(names, Missive.from_dict(m.to_dict()).fact("total").told()), "19 gold (he reported 23 gold)", "and in a save")
	assert_eq(Words.text(names, out.accounts[0].text), "23 gold", "his word on the thread")
	assert_eq(Words.text(names, out.accounts[1].text), "19 gold", "and the audit's figure beside it")


## A flow with one account keeps its carts.
func test_a_thread_that_is_not_split_keeps_its_carts() -> void:
	var out := _link(Ledger._galaxy(data, s, {}), "converts_out", "workshop:%d" % cell)
	assert_eq(out.accounts.size(), 1)
	assert_eq(out.accounts[0].text, GoodsFigure.stored("strategic", out.flow()))


## What a thing takes is rounded up, on the LEDGER as in LAWS: a workshop's civil goods and the court's ration.
func test_what_is_taken_is_told_as_a_cost() -> void:
	var g := Ledger._galaxy(data, s, {})
	var row := WorkshopSystem.plan(data, s)[0]
	var taken := g.links.filter(func(l: LedgerLink) -> bool:
		return l.from == "type:civil_goods" and l.to == "workshop:%d" % cell)
	assert_eq(taken.size(), 1)
	assert_eq(taken[0].accounts[0].text, GoodsFigure.cost("civil", row.take), "the workshop's take")
	var parts := LedgerResolvers._ration_parts(data, s)
	var fed := g.links.filter(func(l: LedgerLink) -> bool:
		return l.from == "type:civil_goods" and l.to.begins_with("peasants:"))
	assert_gt(fed.size(), 0)
	for l: LedgerLink in fed:
		var part := int(parts[LedgerLinks._rest(l.to)])
		assert_eq(l.accounts[0].text, GoodsFigure.cost("civil", part), "the court's ration")
		assert_eq(Words.text(NameAnswers._of(data, s), l.accounts[0].text), LawWords.amount(NameAnswers._of(data, s), LawAhead.RATION, part))


## A building's inputs bought from the stores are taken too, and two lines of a cost drawn as one stay one.
func test_what_a_building_consumes_is_told_as_a_cost() -> void:
	ManorBuildings.build(data, s, cell, "smithy", "a test smithy")
	var rows := LedgerFlows._consumes(data, s, "building:%d:smithy" % cell, "strategic_goods")
	assert_eq(rows.size(), 1)
	assert_true(rows[0].cost)
	var one := LedgerLink.Account.figure(12, "", 0, "strategic", true)
	assert_eq(one.text, GoodsFigure.cost("strategic", 12))
	assert_eq(one.plus(one).text, GoodsFigure.cost("strategic", 24))

## An audit of the other flow never lends its figures to this one.
func test_an_audit_speaks_only_for_its_own_flow() -> void:
	var st := Character.edit_of(s, String(s.people.council["steward"]))
	st.traits = ["venal"]
	sys.execute(ActionRequest.make("LEDGER_AUDIT", {"flow": "supply_line"}), s)
	var out := _link(Ledger._galaxy(data, s, {}), "converts_out", "workshop:%d" % cell)
	assert_eq(out.accounts.size(), 1, "the supply lines' audit is not the workshops'")

## A governor's card folds his ties into one line per flow, with his factors.
func test_a_governors_card_has_one_line_per_flow() -> void:
	var st := Character.edit_of(s, String(s.people.council["steward"]))
	st.skills["sk_steward"] = 8
	st.opinion = 50
	sys.execute(ActionRequest.make("GOVERNOR_SET", {"flow": "supply_line", "character": st.id}), s)
	var g := Ledger._galaxy(data, s, {})
	var n := g.links.filter(func(l: LedgerLink) -> bool:
		return l.type == "governs_supply").size()
	assert_gt(n, 1, "a tie per supply line")
	var lines: Array = Array(Words.each(NameAnswers._of(data, s), LedgerCards._entry(data, s, "character:" + st.id, g).lines))
	var gov: Array = lines.filter(func(t: String) -> bool: return t.begins_with("governs "))
	# the steward governs the war workshops and the trade tolls too
	assert_eq(gov.size(), 3, "one line per flow: " + str(gov))
	assert_has(lines, "governs the trade tolls (%d) — %s" % [MarketSystem.routes(data, s).size(),
		Words.text(NameAnswers._of(data, s), LedgerCards._factors_text(data, s, "trade_route"))])
	assert_has(lines, "governs the supply lines (%d) — %s" % [n,
		Words.text(NameAnswers._of(data, s), LedgerCards._factors_text(data, s, "supply_line"))])
	assert_has(lines, "governs the war workshops (1) — runs it at 85% of what it could — skill 8")

## The governs tie carries the flow's audit and give orders.
func test_the_governs_tie_offers_audit_and_give() -> void:
	for pair: Array in [["governs", "workshop:%d" % cell, "workshop"], ["governs_supply", "", "supply_line"]]:
		var rows := Ledger._actions_for(data, "%s|character:%s|%s" % [pair[0], String(s.people.council["steward"]), pair[1]], s)
		var audit: Array = rows.filter(func(a: LedgerOrder) -> bool: return a.action_code == "LEDGER_AUDIT")
		assert_eq(audit.size(), 1)
		assert_eq(String(audit[0].params_on("x")["flow"]), String(pair[2]))
		assert_gt(rows.filter(func(a: LedgerOrder) -> bool: return a.action_code == "GOVERNOR_SET").size(), 0)

## An empty seat's flow is tied to nobody.
func test_an_empty_seat_ties_its_flow_to_nobody() -> void:
	var workshop := "workshop:%d" % cell
	assert_not_null(_link(Ledger._galaxy(data, s, {}), "governs", workshop))
	s.people.fill_seat("steward", "")
	assert_null(_link(Ledger._galaxy(data, s, {}), "governs", workshop))

## An unknown flow has no instances and no books, and says so.
func test_an_unknown_flow_has_no_instances_and_no_books() -> void:
	assert_eq(LedgerFlows._instances_of_flow(data, s, "moat"), [])
	assert_eq(AuditWriter._facts(data, s, "moat"), [])

## A fresh picture never reads a plan memoised before it began.
func test_begin_memo_clears_a_stale_memo() -> void:
	LedgerResolvers._begin_memo()
	var stale := LedgerResolvers._workshop_plan(data, s)
	s.realm.lord_civil = 5.0
	LedgerResolvers._begin_memo()
	assert_ne(LedgerResolvers._workshop_plan(data, s), stale, "begin threw the stale plan away")
	LedgerResolvers._end_memo()
