class_name ArmyLetters
extends RefCounted
## How the Marshal's news reaches the king: what his regiments have to eat, who deserts and who
## plunders. What is urgent (`AT_ONCE`) writes a letter of its own on its day. Everything else is
## gathered, one letter for each title: it stays open for `army_letter_days` and grows a line for each
## piece of news. A title names whom the letter is about, and stands once in those days: urgent news
## that would repeat one grows that letter. What a letter about supplies says and offers when the king
## reads it: SupplyReading.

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
## The events no letter tells: the map shows them.
const UNWRITTEN: Array[String] = [TownsOnTheWay.FED]
const PLUNDER: Array[String] = ["forage_unlawful", "forage_incident"]


## Writes a day's supply events (SupplyLines) and conduct events (ArmyConduct) to the king.
static func file(repo: DataRepository, state: GameState, day_events: Array) -> void:
	var events := day_events.filter(func(e: Dictionary) -> bool: return not e["type"] in UNWRITTEN)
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
