class_name ArmyLetters
extends RefCounted
## How the Marshal's news reaches the king: what his regiments have to eat, who deserts and who
## plunders. What is urgent (`AT_ONCE`) writes a letter of its own on its day. Everything else is
## gathered, one letter for each title: it stays open for `army_letter_days` and grows a line for each
## piece of news. A title names whom the letter is about, and stands once in those days: urgent news
## that would repeat one grows that letter. What the regiments of a letter need as the king reads it is
## ArmyPlight's; the orders that would help are `offers`.

const SUPPLIES := "letter.title.supply"  ## the title of the supply events that have none of their own
## The events that have a title of their own, in the order in which a day's letters are written.
const TITLES: Dictionary[String, String] = {
	"empty": "letter.title.supply_empty", "cut": "letter.title.supply_cut",
	"deserting_big": "letter.title.deserting_big", "forage_havoc": "letter.title.forage_havoc",
	"deserting": "letter.title.deserting",
	"forage_unlawful": "letter.title.plunder", "forage_incident": "letter.title.plunder",
	"stripped_bare": "letter.title.plunder"}
## The events that wait for no gathered letter.
const AT_ONCE: Array[String] = ["empty", "cut", "deserting_big", "forage_havoc"]
## The events about a place, whichever regiment met them, and the event's field that names it.
const OF_PLACES: Dictionary[String, String] = {"town_dry": "town", "town_low": "town",
	"forage_havoc": "province", "stripped_bare": "province"}
## The message that names a town, a province or a regiment in a title.
const NAMES: Dictionary[String, String] = {"town": "words.town", "province": "words.province",
	"regiment": "words.regiment"}
const PLUNDER: Array[String] = ["forage_unlawful", "forage_incident"]
const MOST_TOWNS := 3  ## named as able to take over from one that runs low
const MOST_DAYS := 999  ## a town's stores are not told as lasting longer


## Writes a day's supply events (SupplyLines) and conduct events (ArmyConduct) to the king.
static func file(repo: DataRepository, state: GameState, events: Array) -> void:
	var by_title: Dictionary[String, Array] = {}
	for title_key: String in TITLES.values() + [SUPPLIES]:
		by_title[title_key] = []
	var havoc: Array = events.filter(func(e: Dictionary) -> bool: return e["type"] == "forage_havoc")
	by_title[TITLES["forage_havoc"]].append_array(havoc)
	for e: Dictionary in events:
		if e["type"] in PLUNDER and havoc.any(func(h: Dictionary) -> bool: return h["regiment"] == e["regiment"]):
			by_title[TITLES["forage_havoc"]].append(e)   # one day's plunder is one letter
		elif e["type"] != "forage_havoc" and not __told(repo, state, e):
			by_title[__title_key(e["type"])].append(e)
	for title_key: String in by_title:
		var news: Array = by_title[title_key]
		if news.is_empty():
			continue
		var letter := MissiveWriter.conduct_dispatch(repo, state, news) if MissiveWriter.CONDUCT_KEYS.has(news[0]["type"]) \
			else MissiveWriter.supply_dispatch(repo, state, news)
		var open := __open_letter(repo, state, letter, news[0]["type"] in AT_ONCE)
		if open == null:
			MissiveLog.add(repo, state, letter)
		else:
			__grow(state, open, letter)


## What the events are about, each once: "<type>@<town, province or regiment>". The letter keeps it as `about`.
static func about(events: Array) -> Array[String]:
	var out: Array[String] = []
	for e: Dictionary in events:
		var of := "%s@%s" % [e["type"], e[OF_PLACES.get(e["type"], "regiment")]]
		if not of in out:
			out.append(of)
	return out


## The title of a letter about `of`: whose trouble it is, of the news that has this title.
static func title(of: Array) -> Dictionary:
	var names: Array = []
	var title_key := __title_key(String(of[0]).get_slice("@", 0))
	for one: String in of:
		if __title_key(one.get_slice("@", 0)) != title_key:
			continue
		var kind := __named(one)
		var name := Msg.make(NAMES[kind], {kind: one.get_slice("@", 1)})
		if not name in names:
			names.append(name)
	return Msg.make(title_key, {"who": Msg.short_list(names)})


## Where the letter leads on the map: the first place it is about, else its first regiment.
static func subject(repo: DataRepository, state: GameState, of: Array) -> MapTarget:
	for one: String in of:
		var code := one.get_slice("@", 1)
		match __named(one):
			"town":
				return MapTarget.burg(code)
			"province":
				return MapTargets.on_map(repo, MapTarget.province(code))
	return MapTargets.on_map(repo, MapTarget.regiment(String(of[0]).get_slice("@", 1)), state)


## The towns of a letter of `news` that run low as the king reads it: those it names, and those its hungry
## regiments draw on.
static func low_towns(repo: DataRepository, state: GameState, news: Missive.SupplyNews) -> Array[String]:
	var out: Array[String] = []
	for one in news.about:
		var kind := one.get_slice("@", 0)
		var town := one.get_slice("@", 1) if kind == "town_low" else ""
		if kind in ArmyPlight.HUNGER and SupplyLines.state_of(state, one.get_slice("@", 1)) == SupplyLines.FLOWING:
			town = SupplyLines.town_of(state, one.get_slice("@", 1))
		if town != "" and not town in out and SupplyRelief.runs_low(repo, state, town):
			out.append(town)
	return out


## The towns that can take over from each low one of a letter of `news`, and last those that can feed its
## regiments that no town feeds (SupplyRelief.UNFED), as things stand now. The dear part of the letter: its reader
## works them out once, for `now_facts` and `offers` both (MissiveBoard.page_of).
static func reliefs(repo: DataRepository, state: GameState, news: Missive.SupplyNews) -> Array[SupplyRelief.Plan]:
	var out: Array[SupplyRelief.Plan] = []
	for low in low_towns(repo, state, news):
		out.append(SupplyRelief.plan(repo, state, low))
	var unfed := ArmyPlight.unfed(repo, state, news)
	if not unfed.is_empty():
		out.append(SupplyRelief.plan_unfed(repo, state, unfed))
	return out


## What the letter says of today, below its news: how its regiments stand (ArmyPlight) and who takes over from a
## low town. `plans` are its `reliefs`.
static func now_facts(repo: DataRepository, state: GameState, news: Missive.SupplyNews, plans: Array[SupplyRelief.Plan]) -> Array[Missive.Fact]:
	return ArmyPlight.facts(repo, state, news, plans) + relief_facts(plans)


## What the letter says of the towns that can take over from a low one, `plans` (`reliefs`).
static func relief_facts(plans: Array[SupplyRelief.Plan]) -> Array[Missive.Fact]:
	var out: Array[Missive.Fact] = []
	for plan in plans:
		if plan.from == SupplyRelief.UNFED:
			continue   # each regiment's own line says it
		for share: SupplyRelief.Share in plan.shares.slice(0, MOST_TOWNS):
			var n := share.regiments.size()
			var holds := {"town": share.town, "days": mini(share.days, MOST_DAYS)}
			var said := Msg.make("letter.supply.next_town_some", holds.merged({"n": n}))
			if plan.left.is_empty() and plan.shares.size() == 1:
				said = Msg.make("letter.supply.next_town_one" if n == 1 else "letter.supply.next_town_all", holds)
			out.append(Missive.Said.new("next_%d" % out.size(), Msg.make("letter.label.next_town"), said))
		if not plan.left.is_empty():
			var label := Msg.make("letter.label.next_town")
			if not plan.shares.is_empty():
				label = Msg.make("letter.label.next_town_rest", {"n": plan.left.size()})
			out.append(Missive.Said.new("next_%d" % out.size(), label, plan.why))
	return out


## The orders that would help the regiments of a letter of `news` as they stand now, unchecked (MissiveBoard
## checks them): one for each town of `plans` (`reliefs`), more from a regiment's own town, and what is left when
## no town can feed it (ArmyPlight.offers). None for one that a town feeds, whose order is on its way, that is
## not the king's to command or that is no more.
static func offers(repo: DataRepository, state: GameState, news: Missive.SupplyNews,
		plans: Array[SupplyRelief.Plan]) -> Array[OrderOffer]:
	var out: Array[OrderOffer] = []
	for plan in plans:
		for share in plan.shares:
			out.append(__change_of(repo, state, plan, share))
	for one in news.about:
		var more := __more_for(repo, state, one.get_slice("@", 1)) if one.get_slice("@", 0) in ArmyPlight.HUNGER else null
		if more != null and not out.any(func(o: OrderOffer) -> bool: return o.label == more.label):
			out.append(more)
	return out + ArmyPlight.offers(repo, state, news, plans)


## More for `code` from its own town while that line flows and the town has it to give; null for any other.
static func __more_for(repo: DataRepository, state: GameState, code: String) -> OrderOffer:
	var line := SupplyLines.line(state, code)
	var most := int(SupplyLines.RATES.max())
	if line == null or line.state != SupplyLines.FLOWING or line.pending != null or line.rate >= most \
			or SupplyLines.home_town(repo, state, code) != "" or not HouseMen.is_kings(repo, state, code) \
			or ArmySystem.fit_count(repo, state, code) <= 0 or SupplyRelief.runs_low(repo, state, line.town):
		return null
	return OrderOffer.make("SUPPLY_POINT_SET", {"regiment": code, "town": line.town, "rate": most},
		Msg.make("letter.order.supply_more", {"regiment": code, "town": line.town}))


## The order that sends the regiments of `share` to its town, with what it costs.
static func __change_of(repo: DataRepository, state: GameState, plan: SupplyRelief.Plan, share: SupplyRelief.Share) -> OrderOffer:
	var n := share.regiments.size()
	var label := Msg.make("letter.order.supply_some", {"n": n, "town": share.town})
	if n == 1:
		label = Msg.make("letter.order.supply_regiment", {"regiment": share.regiments[0], "town": share.town})
	elif plan.left.is_empty() and plan.shares.size() == 1:
		label = Msg.make("letter.order.supply_all", {"n": n, "town": share.town})
	var request := SupplyRelief.order_of(plan.from, share)
	var offer := OrderOffer.make(request.action_code, request.params, label)
	offer.hint = Msg.make("letter.order.supply_hint", {"gold": SupplyRelief.gold_of(repo, state, share.regiments)})
	return offer


## Whether the king was told lately that this town's stores are empty. They fill at the month's end and
## are empty again days later, while the realm feeds its regiments all the time.
static func __told(repo: DataRepository, state: GameState, e: Dictionary) -> bool:
	var since := state.absolute_day() - int(repo.bal("supply_told_days"))
	return e["type"] == "town_dry" and state.missives.any(func(m: Missive) -> bool:
		return m.supply != null and m.day > since and "town_dry@%s" % e["town"] in m.supply.about)


## The letter that `news` goes into, null for none: one of the last days with the same title, whole for a
## letter that is `urgent`, by its key alone for one that gathers.
static func __open_letter(repo: DataRepository, state: GameState, news: Missive, urgent: bool) -> Missive:
	var since := state.absolute_day() - int(repo.bal("army_letter_days"))
	for m in state.missives:
		if m.day > since and m.supply != null \
				and (m.title == news.title if urgent else m.title["key"] == news.title["key"]):
			return m
	return null


## Adds a later day's news to the open letter, each line with its date, and marks it unread.
static func __grow(state: GameState, open: Missive, news: Missive) -> void:
	var letter := Missive.edit_of(state, open.id)
	for fact in news.facts:
		var line := fact.clone() as Missive.Fact
		line.key = "%s_%d" % [fact.key.get_slice("_", 0), letter.facts.size()]
		line.label = Msg.make("letter.label.on_date", {"date": Calendar.date_of_day(news.day), "label": fact.label})
		letter.facts.append(line)
	for one in news.supply.about:
		if not one in letter.supply.about:
			letter.supply.about.append(one)
	letter.title = title(letter.supply.about)
	letter.opened = false


static func __title_key(type: String) -> String:
	return TITLES.get(type, SUPPLIES)


## What `one` of a letter's `about` names: "town", "province" or "regiment".
static func __named(one: String) -> String:
	return OF_PLACES.get(one.get_slice("@", 0), "regiment")
