class_name MonthLetters
extends RefCounted
## The letters of the month's close: the houses that began to withhold their dues, the
## Steward's report and the Marshal's. Each opens with sentences that say what happened, whether
## anything needs the king, and what; the figures follow. What needs him is decided by the
## kernel's own lines in data/: the council's concerns (ConcernScanner) for the Steward, the
## days in hand, the state of the lines and the stores of their towns for the Marshal.
## A sentence is a fact with no label: the screens print it alone. MissiveLog files the letters.

## The concerns the Steward writes of, by what each is told as (data/council/concerns.csv).
const STEWARD_MATTERS := {
	"treasury_months": "letter.steward.treasury_months",
	"treasury": "letter.steward.treasury",
	"treasury_bond": "letter.steward.treasury_bond",
	"grain": "letter.steward.grain",
	"grain_bond": "letter.steward.grain_bond",
	"grain_bond_counted": "letter.steward.grain_bond_counted",
}
## Whose house it is, of the king's own family (the roles of KINSFOLK).
const KIN := {"char_princess": "letter.kin.char_princess", "char_queen": "letter.kin.char_queen"}
const KINSFOLK := "family"

## What the Marshal's report says of a regiment in trouble, the gravest first.
const EMPTY := "empty"
const HUNGRY := "hungry"
const CUT := "cut"
const FRONT := "front"
const UNFED := "unfed"
const MARSHAL_MATTERS := {
	EMPTY: "letter.marshal.empty",
	HUNGRY: "letter.marshal.hungry",
	CUT: "letter.marshal.cut",
	FRONT: "letter.marshal.front",
	UNFED: "letter.marshal.unfed",
}


static func __sentence(key: String, said: Dictionary) -> Missive.Fact:
	return Missive.Said.new(key, "", said)


## The report's opening: a sentence for each of `matters` (messages), the first said as `first` says it, or
## `well` when there is none.
static func __opening(matters: Array[Dictionary], first: String, well: Dictionary) -> Array[Missive.Fact]:
	var out: Array[Missive.Fact] = []
	for i in matters.size():
		out.append(__sentence("needs_%d" % i,
			Msg.make(first if i == 0 else "letter.report.needs_too", {"matter": matters[i]})))
	if out.is_empty():
		out.append(__sentence("well", well))
	return out


static func __title(key: String, tick: int) -> Dictionary:
	return Msg.make(key, {"season": Calendar.season_name(tick),
		"month": Calendar.MONTH_ORDINALS[Calendar.month_ordinal_in_season(tick) - 1], "year": Calendar.year_of(tick)})


static func __home(repo: DataRepository, state: GameState) -> MapTarget:
	return MapTargets.on_map(repo, MapTarget.province(MapManors.home_province(repo, state)))


## The houses whose unpaid dues became worth a letter this month (DuesWithheld), one letter:
## for each, what it kept back and why, what it owes in all where that is more, whose house it is when it is the king's family's, what the king can do, and its
## purse, exact (MapCards.purse_known reads it). The orders are the king's two answers.
static func dues_withheld(repo: DataRepository, state: GameState, families: Array) -> Missive:
	var facts: Array[Missive.Fact] = []
	var orders: Array[OrderOffer] = []
	var province := ""
	for family: String in families:
		var kept := __withheld_said(repo, state, family)
		var kin := __kin_of(state, family)
		if kin != "":
			kept = Msg.make("letter.dues.of_kin", {"kept": kept, "kin": Msg.make(String(KIN[kin]), {"character": kin})})
		facts.append(__sentence("withheld@" + family, kept))
		var owed := HouseBook.of(state, family).unpaid
		if owed > __kept_back(state, family):
			facts.append(__sentence("owed@" + family, Msg.make("letter.dues.owed", {"gold": Msg.num(owed)})))
		facts.append(__sentence("choice@" + family, __choice_said(repo, state, family)))
		var voice := HouseVoices.house_voice(repo, state, family)
		if voice in state.people.council.values():
			facts.append(__sentence("talk@" + family, Msg.make("letter.dues.talk", {"character": voice})))
		facts.append(Missive.Exact.new("purse@" + family, Msg.make("letter.label.house_purse", {"house": family}),
			HouseContract.purse_of(state, family)))
		orders.append(OrderOffer.make("DUES_PRESS", {"house": family}, Msg.make("letter.order.dues_press_for", {"house": family, "gold": int(OrderCost.gold_of(repo, "DUES_PRESS"))})))
		orders.append(OrderOffer.make("DUES_FORGIVE", {"house": family}, Msg.make("letter.order.dues_forgive_for", {"house": family, "gold": int(OrderCost.gold_of(repo, "DUES_FORGIVE"))})))
		if province == "":
			province = RealmLetters.house_province(repo, state, family)
	return Missive.new("dues", "truth", state.absolute_day(),
		MapTargets.on_map(repo, MapTarget.province(province)),
		Msg.make("letter.title.dues"), facts, orders)


## What the house kept back this month, whole gold.
static func __kept_back(state: GameState, family: String) -> int:
	var gold := 0
	for entry in HouseBook.of(state, family).log:
		if entry.kind == HouseBook.DUES:
			gold = int(entry.delta)
	return gold


## What the house kept back of its month's dues, and why: its regard, or its faction.
static func __withheld_said(repo: DataRepository, state: GameState, family: String) -> Dictionary:
	var gold := __kept_back(state, family)
	var for_party := false
	for entry in HouseBook.of(state, family).log:
		if entry.kind == HouseBook.DUES:
			for_party = Msg.key_of(entry.reason) == "house.reason.withheld_for_party"
	var month: HouseContract.Month = RealmEconomy.purses(repo, state).houses.get(family)
	var words := {"house": family, "gold": Msg.num(gold),
		"dues": Msg.num(maxi(month.dues if month != null else 0, gold))}
	if for_party:
		return Msg.make("letter.dues.party", words)
	words["regard_signed"] = HouseContract.regard(repo, state, family)
	return Msg.make("letter.dues.regard", words)


## The king's two answers and what each brings, as the kernel would settle them today.
static func __choice_said(repo: DataRepository, state: GameState, family: String) -> Dictionary:
	var book := HouseBook.of(state, family)
	var press := Msg.make("letter.dues.press_empty")
	if book.purse > 0:
		press = Msg.make("letter.dues.press", {"gold": Msg.num(mini(book.unpaid, book.purse)),
			"lost": absi(int(repo.bal("house_memory_press")))})
	var worth := HouseContract.forgive_worth(repo, state, family)
	return Msg.make("letter.dues.choice", {"press": press,
		"forgive": Msg.make("letter.dues.forgive", {"worth": worth}) if worth > 0 else Msg.make("letter.dues.forgive_small")})


## The living member of the king's own family born to the house, "" for none.
static func __kin_of(state: GameState, family: String) -> String:
	for who: String in KIN:
		var one: Character = state.people.characters.get(who)
		if one != null and one.category == KINSFOLK and one.family_name == family and not MilitaryIndex.is_dead(state, who):
			return who
	return ""


## The Steward's figures of the settled month: the tax of the provinces the crown controls and
## the change against the last report, the dues the houses still owe, a line a province, and one for each
## town the crown has taken abroad. What a foe holds of a province is not in its figures.
## What he says of them comes with the council's concerns (steward_judges).
static func steward(repo: DataRepository, state: GameState, tick: int) -> Missive:
	var facts: Array[Missive.Fact] = []
	var total := 0
	for code: String in MapManors.controlled_provinces(repo, state):
		var p := RealmEconomy.realm_province(repo, state, code)
		var people := WorldFigures.whole(repo, state, "economy.provinces.%s.rural_population" % code) \
			+ WorldFigures.whole(repo, state, "economy.provinces.%s.urban_population" % code)
		total += p.tax
		facts.append(Missive.Said.new("province@" + code, Msg.make("letter.label.province", {"province": code}),
			Msg.make("letter.steward.province", {"tax": Msg.num(p.tax), "strategic_as_strategic_carts": p.strategic,
				"civil_as_civil_carts": p.civil, "people": Msg.num(people)})))
	for town in HeldLand.crowns_towns(repo, state):
		var month := HeldLand.month_of(repo, state, town)
		total += month.tax
		facts.append(Missive.Said.new("held@" + town, Msg.make("letter.label.held_town", {"town": town}),
			Msg.make("letter.steward.held_town", __goods_words(month).merged({"share": __percent(HeldLand.share_of(repo, state, town))}))))
	var owed := 0
	for family: String in state.realm.houses:
		owed += HouseBook.of(state, family).unpaid
	if owed > 0:
		facts.push_front(Missive.Exact.new("dues_owed", Msg.make("letter.label.dues_owed"), owed))
	var uncounted := RealmEconomy.purses(repo, state).lord_uncounted
	if uncounted > 0:
		facts.push_front(Missive.Exact.new("tax_uncounted", Msg.make("letter.label.tax_uncounted"), uncounted))
	var last := MissiveLog.newest_with(state, "tax_total")
	if last != null:
		facts.push_front(Missive.Said.new("tax_change", Msg.make("letter.label.tax_change"),
			Msg.make("letter.gold_change", {"gold_signed": total - (last.fact as Missive.Exact).exact})))
	facts.push_front(Missive.Exact.new("tax_total", Msg.make("letter.label.tax_total"), total))
	return Missive.new("monthly", "truth", state.absolute_day(), __home(repo, state),
		# Titled by the MONTH, not just the season —
		# three months a season would share "Steward's report — Spring, Year 1".
		__title("letter.title.monthly", tick), facts)


## What the holder of a town that fell by arms gets of its land, a line for the letter of that day: the land
## that no longer pays the crown, or the land that now does; Msg.ok() when no land went with it.
static func held_land(repo: DataRepository, state: GameState, town: String) -> Dictionary:
	if HeldLand.cells_of(repo, state, town).is_empty():
		return Msg.ok()
	var ours := state.land.occupation_of(town).occupier == repo.resolve_realm("player_realm")
	var shares := repo.held_shares
	var words := __goods_words(HeldLand.makes(repo, state, town))
	words.merge({"town": town, "share": __percent(shares[0].share_permille), "last": __percent(shares[-1].share_permille),
		"months": shares[-1].from_month - 1})
	return Msg.make("letter.held.ours" if ours else "letter.held.theirs", words)


static func __goods_words(month: MonthYield) -> Dictionary:
	return {"tax": Msg.num(month.tax), "strategic_as_strategic_carts": month.strategic, "civil_as_civil_carts": month.civil}


static func __percent(permille: int) -> int:
	@warning_ignore("integer_division")  # the shares are whole per cents
	return permille / 10


## A concern's figure and its line as its matter takes them: goods under their pool's cart ending, any other grouped.
static func __against(concern: Concern) -> Dictionary:
	var metric := concern.metric
	var out := {}
	var figures: Dictionary[String, int] = {}
	figures["value"] = int(concern.value)
	figures["line"] = int(concern.line)
	for name: String in figures:
		var units := figures[name]
		out[GoodsFigure.param(metric, name)] = Msg.num(units) if GoodsFigure.pool_of(metric) == "" else units
	return out


## Opens the Steward's report, not yet filed, with what he says: the matters of his among the
## month's `concerns` (ConcernScanner._scan, the gravest first), or that nothing needs the king. They are
## figures to be minded: what to do about one is the council's to propose, not his letter's.
static func steward_judges(state: GameState, letter: Missive, concerns: Array[Concern]) -> void:
	var matters: Array[Dictionary] = []
	for concern: Concern in concerns:
		if STEWARD_MATTERS.has(concern.told):
			matters.append(Msg.make(String(STEWARD_MATTERS[concern.told]), {"day": concern.day} if not Msg.is_blank(concern.day) \
				else __against(concern)))
	var facts := __opening(matters, "letter.report.mind", Msg.make("letter.steward.well",
		{"gold": Msg.num(int(state.realm.treasury)), "grain_as_civil_carts": int(state.realm.grain)}))
	facts.append_array(letter.facts)
	letter.facts = facts


## The Marshal's month, of SupplyLines.settle_month's `rows`: what he says of the regiments'
## food and of the towns that run low, what the lines cost, and a line for each land regiment in trouble, in the field or on a
## supply line — his CLAIM of what arrived, beside days in hand, load, point, rate, road and
## cartage. The regiments their own town feeds well are one line a town. `gear_short`: the units of gear that were
## not made good this month (ArmyGear), 0 for none.
static func marshal(repo: DataRepository, state: GameState, tick: int, rows: Array, gear_short := 0) -> Missive:
	var in_trouble := {}
	for matter: String in MARSHAL_MATTERS:
		in_trouble[matter] = []
	var others: Array = []
	for row: Dictionary in rows:
		(in_trouble.get(__trouble_of(repo, state, row), others) as Array).append(row)
	var matters: Array[Dictionary] = []
	var sorted: Array = []
	for matter: String in MARSHAL_MATTERS:
		var of_it: Array = in_trouble[matter]
		if of_it.is_empty():
			continue
		sorted.append_array(of_it)
		matters.append(Msg.make(String(MARSHAL_MATTERS[matter]), {
			"regiments": MissiveWriter.names_of(of_it.map(func(row: Dictionary) -> String: return row["code"])),
			"days": int(repo.bal("army_supply_low_days")) if matter == HUNGRY else __fewest_days(of_it)}))
	matters.append_array(__towns_run_low(state, rows))
	if gear_short > 0:
		matters.append(Msg.make("letter.marshal.gear_short", {"goods_as_strategic_carts": gear_short}))
	sorted.append_array(others.filter(func(row: Dictionary) -> bool: return __fed_well_at(repo, state, row) == ""))
	var fewest := __fewest_days(rows)
	var facts := __opening(matters, "letter.report.needs", Msg.make("letter.marshal.no_mouths") if fewest == ArmyStores.NO_ONE_EATS \
		else Msg.make("letter.marshal.well", {"days": fewest}))
	facts.append_array(__supply_costs(rows))
	for row: Dictionary in sorted:
		facts.append(Missive.Said.new("days@" + String(row["code"]), Msg.make("letter.label.regiment", {"regiment": String(row["code"])}),
			__regiment_said(repo, state, row)))
	facts.append_array(__towns_that_feed(repo, state, others))
	return Missive.new("supply_month", "truth", state.absolute_day(), __home(repo, state),
		__title("letter.title.supply_month", tick), facts)


## One of the Marshal's matters for each town that runs low under the regiments of `rows` it feeds by wagon, those
## already ordered to another town left out. A town counts from its warning until its stores have recovered
## (SupplyLine.warned): the month's goods, just come in, do not hide that they ran out.
static func __towns_run_low(state: GameState, rows: Array) -> Array[Dictionary]:
	var fed: Dictionary[String, Array] = {}
	for row: Dictionary in rows:
		var line := SupplyLines.line(state, String(row["code"]))
		if line != null and line.state == SupplyLines.FLOWING and line.warned == "town_low" and line.pending == null:
			(fed.get_or_add(line.town, []) as Array).append(row["code"])
	var out: Array[Dictionary] = []
	for town in fed:
		out.append(Msg.make("letter.marshal.town_low", {"town": town, "regiments": MissiveWriter.names_of(fed[town])}))
	return out


## The town of ours that feeds a regiment in quarters, no wagon sent to it this month; "" for one
## on a line, in the field or with nobody left.
static func __fed_well_at(repo: DataRepository, state: GameState, row: Dictionary) -> String:
	if row["town"] != "" or int(row["claimed"]) > 0 or int(row["fee"]) > 0 or int(row["days"]) == ArmyStores.NO_ONE_EATS:
		return ""
	return SupplyLines.home_town(repo, state, String(row["code"]))


## A line a town that feeds the regiments of `rows` in quarters: how many, and the fewest days one has.
static func __towns_that_feed(repo: DataRepository, state: GameState, rows: Array) -> Array[Missive.Fact]:
	var quartered := {}
	for row: Dictionary in rows:
		var town := __fed_well_at(repo, state, row)
		if town != "":
			(quartered.get_or_add(town, []) as Array).append(row)
	var facts: Array[Missive.Fact] = []
	for town: String in quartered:
		facts.append(Missive.Said.new("fed@" + town, Msg.make("letter.label.fed_town", {"town": town}),
			Msg.make("letter.marshal.town_feeds", {"count": Msg.make("words.regiments", {"n": quartered[town].size()}),
				"days": __fewest_days(quartered[town])})))
	return facts


static func __fewest_days(rows: Array) -> int:
	return rows.reduce(func(least: int, row: Dictionary) -> int: return mini(least, int(row["days"])), ArmyStores.NO_ONE_EATS)


## What is wrong with a regiment's food, one of MARSHAL_MATTERS, or "": nothing left, or under
## army_supply_low_days in hand (ArmyStores.hunger_day takes morale for both, unless its ration is brought); its line stopped; or it stands where no town feeds it, on no line, with less than
## lasts to the next report.
static func __trouble_of(repo: DataRepository, state: GameState, row: Dictionary) -> String:
	var code := String(row["code"])
	var days := int(row["days"])
	if days == ArmyStores.NO_ONE_EATS:
		return ""
	var entry := Regiment.of(state, code)
	if entry.supplies <= 0:
		return EMPTY
	if days < int(repo.bal("army_supply_low_days")):
		return HUNGRY
	match SupplyLines.state_of(state, code):
		SupplyLines.CUT:
			return CUT
		SupplyLines.FRONT:
			return FRONT
	if row["town"] == "" and days < Calendar.DAYS_PER_TICK and SupplyLines.home_town(repo, state, code) == "" \
			and entry.order != ArmySystem.ORDER_MARCH and not entry.tie.captured:
		return UNFED
	return ""


## The month's cartage and purchases, each only when gold was spent or goods bought: the sums, then
## what each house's stock gave.
static func __supply_costs(rows: Array) -> Array[Missive.Fact]:
	var fee := 0
	var buy := 0
	var houses: Dictionary = {}
	for row: Dictionary in rows:
		fee += int(row["fee"])
		buy += int(row["buy"])
		SupplyLines.add_houses(houses, row["bought"])
	var facts: Array[Missive.Fact] = []
	if fee > 0:
		facts.append(Missive.Exact.new("supply_fee", Msg.make("letter.label.supply_fee"), fee))
	if buy > 0:
		facts.append(Missive.Exact.new("supply_buy", Msg.make("letter.label.supply_buy"), buy))
	var names: Array = houses.keys()
	names.sort()
	for house: String in names:
		facts.append(Missive.Exact.new("bought@" + house, Msg.make("letter.label.bought_unheld") if house == "" \
			else Msg.make("letter.label.bought_from_house", {"house": house}), int(houses[house])))
	return facts


## A regiment's line: its days in hand and where its food comes from; with a supply point, or when
## wagons came or were paid this month, also the road's loss, what arrived and the cartage.
static func __regiment_said(repo: DataRepository, state: GameState, row: Dictionary) -> Dictionary:
	var town := String(row["town"]) if repo.burgs.has(String(row["town"])) else ""
	var home := SupplyLines.home_town(repo, state, String(row["code"]))
	var unmanned := int(row["days"]) == ArmyStores.NO_ONE_EATS
	var words := {"days": int(row["days"]), "carry": int(row["carry"]), "where": Msg.make("letter.supply.no_point")}
	if town != "":
		words["where"] = Msg.make("letter.marshal.where", {"town": town, "times": "%.1f" % (float(int(row["rate"])) / 1000.0), "km": int(row["km"])})
	elif home != "":
		words["where"] = Msg.make("letter.marshal.fed_in", {"town": home})
	if town == "" and int(row["claimed"]) == 0 and int(row["fee"]) == 0:
		return Msg.make("letter.marshal.row_none") if unmanned else Msg.make("letter.marshal.row_kept", words)
	@warning_ignore("integer_division")  # whole per cent of the permille
	var lost := int(row.get("loss_permille", RoadLoss.of_length(repo, int(row["km"])))) / 10
	var robbers: Array = row.get("robbers", [])
	words["loss"] = "" if town == "" else (Msg.make("letter.marshal.loss", {"lost": lost}) if robbers.is_empty() \
		else Msg.make("letter.marshal.loss_robbed", {"lost": lost, "items": robbers}))
	words["arrived"] = int(row["claimed"])
	words["fee"] = int(row["fee"])
	return Msg.make("letter.marshal.row_unmanned" if unmanned else "letter.marshal.row", words)


## The letter on the day the king may choose what his realm learns at the tier of `rule` (Learnings).
static func learning_open(repo: DataRepository, state: GameState, rule: LearningRule) -> Missive:
	var things := LearningRule.at_tier(repo, rule.axis, rule.tier)
	var said := Msg.make("letter.text.learning_open", {"dev_axis": rule.axis, "score": DevelopmentTier.score_for(repo, rule.axis, rule.tier),
		"things": Msg.list(things.map(func(thing: LearningRule) -> Dictionary: return thing.named()))})
	return Missive.new(MissiveLog.LEARNING_OPEN, "truth", state.absolute_day(), MapManors.home_target(repo, state),
		Msg.make("letter.title.learning_open", {"dev_axis": rule.axis}),
		[Missive.Said.new("learning_open", Msg.make("letter.label.learning_open"), said)])


## The letter on the day the realm has mastered `thing` (Learnings).
static func mastered(repo: DataRepository, state: GameState, thing: LearningRule) -> Missive:
	var facts: Array[Missive.Fact] = [
		Missive.Said.new("learned", Msg.make("letter.label.learned"), Msg.make("letter.text.learned", {"thing": thing.named()}))]
	return Missive.new(MissiveLog.LEARNED, "truth", state.absolute_day(), MapManors.home_target(repo, state),
		Msg.make("letter.title.learned", {"thing": thing.named()}), facts)
