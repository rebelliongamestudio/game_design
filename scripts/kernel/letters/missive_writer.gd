class_name MissiveWriter
extends RefCounted
## The letters that gather a day's events for the king: the marshal's supply and conduct dispatches, the
## battle report with its sieges and raids, and the hosts' news. Any other letter is written by its own
## subject (KERNEL_INTERNALS.md §1); MissiveLog files them all.

## The event of a town of the crown's fallen (SiegeSystem.capture).
const FALLEN := "siege_fallen"


## A letter of supply news (ArmyLetters says which events go into one): a fact per event, or one for
## all the regiments that ran low, or out, on the same day at the same town, for a town that runs low or
## empty, and for the roads from one town that the same enemy cuts at one place.
static func supply_dispatch(repo: DataRepository, state: GameState, events: Array[RegimentNews]) -> Missive:
	var facts: Array[Missive.Fact] = []
	var shared := __regiments_by(events.filter(func(e: RegimentNews) -> bool:
		return e.kind in [RegimentNews.LOW, RegimentNews.EMPTY, RegimentNews.TOWN_DRY, RegimentNews.TOWN_LOW]))
	var cuts := __cut_roads(repo, state, events)
	for i in events.size():
		var e := events[i] as RegimentNews.Supply
		var with: Array = shared.get(__sort_of(e), [])
		if with.size() > 1 and with[0] != e.regiment:
			continue
		if with.size() > 1 and e.kind == RegimentNews.TOWN_LOW:
			facts.append(Missive.Said.new("supply_%d" % i, Msg.make("letter.label.supply_town_low"), __town_low(e, with)))
			continue
		if with.size() > 1 and e.kind != RegimentNews.TOWN_DRY:
			facts.append(Missive.Said.new("supply_%d" % i, Msg.make("letter.label.supply_" + e.kind),
				Msg.make("letter.supply.low_all" if e.kind == RegimentNews.LOW else "letter.supply.empty_all", {"regiments": names_of(with),
					"days": int(repo.bal("army_supply_low_days")), "fed": _fed_from(e.town)})))
			continue
		var reg := e.regiment
		if e is RegimentNews.Cut and cuts.has(reg) and Msg.is_blank(cuts[reg]):
			continue
		var words := {"regiment": reg, "town": e.town}
		var text: Variant = ""
		var fact: Variant = Msg.make("letter.label.supply_" + e.kind)
		match e.kind:
			RegimentNews.FRONT, RegimentNews.FRONT_CLEARED:
				# a line whose town lies ahead of its column:
				# order.supply.front_news / front_cleared_news
				var key := "front_news" if e.kind == RegimentNews.FRONT else "front_cleared_news"
				text = Msg.make("letter.supply.sentence", {"line": SupplyLines.event_words(e, key)})
				fact = _data_label(repo, key, fact)
			RegimentNews.SET_OUT:
				# a supply warrant delivered: the wagons leave the town
				text = Msg.make("letter.supply.sentence", {"line": SupplyLines.event_words(e, "set_out_news")})
				fact = _data_label(repo, "set_out_news", fact)
			RegimentNews.CUT:
				if cuts.has(reg):
					text = cuts[reg]
				else:   # the line itself is gone since the morning: only that it was cut can be told
					var cut: RegimentNews.Cut = e
					words["kingdom"] = cut.by
					if cut.at() != Vector2i.ZERO:
						words["place"] = MapManors.place_label(repo, state, MapCoords.metres_to_pack(repo, cut.at()))
					text = Msg.make("letter.supply.cut_near" if cut.at() != Vector2i.ZERO else "letter.supply.cut", words)
			RegimentNews.TOWN_LOW:
				words["days"] = (e as RegimentNews.Lasts).days
				words["fed"] = _fed_from(e.town)
				text = Msg.make("letter.supply.town_low_today" if words["days"] == 0 else "letter.supply.town_low", words)
			RegimentNews.LOW:
				words["days"] = int(repo.bal("army_supply_low_days"))
				words["fed"] = _fed_from(e.town)
				text = Msg.make("letter.supply.low", words)
			RegimentNews.EMPTY:
				words["fed"] = _fed_from(e.town)
				text = Msg.make("letter.supply.empty", words)
			RegimentNews.TOWN_DRY:
				var dry: RegimentNews.Dry = e
				words["from"] = SupplyLines.fed_from_words(repo, "" if dry.realm else dry.depot)
				text = Msg.make("letter.supply.town_dry", words)
			RegimentNews.ORDER_VOID:
				words["town_from"] = (e as RegimentNews.Void).from
				text = Msg.make("letter.supply.order_void", words)
			_:   # opened, restored, cancelled, order_lost
				text = Msg.make("letter.supply." + e.kind, words)
		facts.append(Missive.Said.new("supply_%d" % i, fact, text))
	return __army_letter(repo, state, "truth", events, facts)


## That a town can feed the regiments `with` for only so many days more: by their names, or how many they
## are where that is a long list.
static func __town_low(e: RegimentNews.Lasts, with: Array) -> Dictionary:
	var today := "_today" if e.days == 0 else ""
	if with.size() <= Msg.MOST_NAMES:
		return Msg.make("letter.supply.town_low" + today, {"regiment": names_of(with), "town": e.town, "days": e.days})
	return Msg.make("letter.supply.town_low_many" + today, {"n": with.size(), "town": e.town, "days": e.days})


## The Marshal's letter of `facts` about `events`, as ArmyLetters titles it, places it and lets it grow.
static func __army_letter(repo: DataRepository, state: GameState, column: String, events: Array[RegimentNews],
		facts: Array[Missive.Fact]) -> Missive:
	var about := ArmyLetters.about(events)
	var letter := Missive.new("supply", column, state.absolute_day(),
		ArmyLetters.subject(repo, state, about), ArmyLetters.title(about), facts)
	letter.supply = Missive.SupplyNews.new()
	letter.supply.about = about
	return letter


## What makes two of a day's events one line: the same kind at the same town.
static func __sort_of(e: RegimentNews) -> String:
	return "%s@%s" % [e.kind, (e as RegimentNews.Supply).town if e is RegimentNews.Supply else ""]


## The regiments of `events`, by `__sort_of`, in the events' order.
static func __regiments_by(events: Array) -> Dictionary:
	var out: Dictionary = {}
	for e: RegimentNews in events:
		(out.get_or_add(__sort_of(e), []) as Array).append(e.regiment)
	return out


## The line of each regiment whose road was cut (RoadCut). Of those told alike the first has the line, which
## names them all, and the others a blank one. A regiment whose supply line is gone since the morning is not in it.
static func __cut_roads(repo: DataRepository, state: GameState, events: Array[RegimentNews]) -> Dictionary[String, Dictionary]:
	var out: Dictionary[String, Dictionary] = {}
	var alike: Dictionary[String, Array] = {}
	var said: Dictionary[String, Dictionary] = {}
	var today: RoadCut.Today = null
	for e in events:
		if not e is RegimentNews.Cut:
			continue
		if today == null:
			today = RoadCut.Today.of(repo, state)
		var cut := RoadCut.of(repo, state, e.regiment, today)
		if cut == null:
			continue
		var words := {"town": (e as RegimentNews.Cut).town, "place": MapManors.place_label(repo, state, cut.at), "who": cut.who(state), "help": cut.help()}
		var key := JSON.stringify(words)
		said[key] = words
		(alike.get_or_add(key, []) as Array).append(e.regiment)
		out[e.regiment] = Msg.ok()
	for key in said:
		said[key]["regiments"] = names_of(alike[key])
		out[alike[key][0]] = Msg.make("letter.supply.cut_by", said[key])
	return out


## "A, B and C" of regiments; one alone is its name.
static func names_of(codes: Array) -> Dictionary:
	return Msg.list(codes.map(func(code: String) -> Dictionary: return Msg.make("words.regiment", {"regiment": code})))


## A conduct event's message key, by its type.
const CONDUCT_KEYS := {"forage_unlawful": "conduct.forage_unlawful", "forage_incident": "conduct.forage_incident",
	"forage_havoc": "conduct.forage_havoc", "stripped_bare": "conduct.stripped_bare",
	"deserting": "conduct.deserting", "deserting_big": "conduct.deserting_big"}


## A letter of the marshal's on desertion or plunder (ArmyLetters says which events go into
## one; each carries its regiment); each fact a message
## (conduct.<type>), the regiments men slipped away from all in one, and after the plunder that
## cost the crown's name, by how much and why (conduct.crown_answers).
static func conduct_dispatch(repo: DataRepository, state: GameState, events: Array[RegimentNews]) -> Missive:
	var facts: Array[Missive.Fact] = []
	var deserted: Array = __regiments_by(events).get("deserting@", [])
	for i in events.size():
		var e := events[i]
		if e is RegimentNews.Deserted and deserted.size() > 1:
			if deserted[0] == e.regiment:
				facts.append(Missive.Said.new("conduct_%d" % i, Msg.make("letter.label.conduct_deserting"),
					Msg.make("conduct.deserting_all", {"regiments": names_of(deserted)})))
			continue
		var plunder := e as RegimentNews.Plunder
		var params := {}
		if plunder != null:
			params = {"regiment": plunder.regiment, "province": plunder.province}
			if plunder.kind == RegimentNews.INCIDENT:
				params["kingdom"] = plunder.kingdom
		elif e is RegimentNews.Conduct:
			params = {"province": (e as RegimentNews.Conduct).province}
		else:
			params = {"regiment": e.regiment}
		facts.append(Missive.Said.new("conduct_%d" % i, Msg.make("letter.label.conduct_" + e.kind),
			Msg.make(CONDUCT_KEYS.get(e.kind, "conduct.deserting"), params)))
		if plunder != null and plunder.legitimacy > 0:
			facts.append(Missive.Said.new("conduct_%d_crown" % i, Msg.make("letter.label.conduct_crown_answers"),
				Msg.make("conduct.crown_answers", {"regiment": plunder.regiment, "legitimacy": plunder.legitimacy})))
	return __army_letter(repo, state, "credible", events, facts)


## A supply event's label: its row's (order.supply.<key>.label).
static func _data_label(_repo: DataRepository, key: String, _fallback: Variant) -> Variant:
	return SupplyLines.words(key, {}, "label")


static func _fed_from(town: String) -> Dictionary:
	return Msg.make("letter.supply.fed_from", {"town": town}) if town != "" else Msg.make("letter.supply.no_point")


## --- The battle report -------------


## What battles, sieges and raids did in ONE letter, like supply_dispatch (a fact
## per event, in the order they came): where they met, who joined, how the days
## of fighting went and what they cost (`_round_facts`), who broke, who left the
## field and how each battle ended. Which days a battle's letter covers is
## BattleLetters'. Numbers are the events' own; nothing is
## recomputed here. About the first of the player's regiments in the fights.
##
## The day's siege news (LettersOfTheDay: begin, starving, repulsed, fallen,
## lifted, liberated) rides in the same letter, a line each after the
## fighting, the town by name and the figures the events carry
## (`letter.battle.siege_*`); a letter of siege news alone is about the town.
## The day's raid news (RaidSystem.news: raid_begin, raid_spoils) follows the
## same way (`letter.battle.raid_*`, the place and the event's figures); a
## letter of raid news alone is about the first raid's place. A fall's cost
## (DefeatSystem: defeat_*) follows its siege_fallen line (`_defeat_fact`), and then what its land no longer
## pays (MonthLetters.held_land). A
## crown town's militia gone home is siege news too (`_militia_fact`).
static func battle_report(repo: DataRepository, state: GameState, battles: Array[BattleNews], sieges: Array[SiegeNews] = [],
		raids: Array[RaidNews] = []) -> Missive:
	var facts: Array[Missive.Fact] = []
	var gone: Dictionary = {}     # the units whose leaving is told: a round and the end of one day both name them
	var marches: Dictionary = {}  # the units whose march is told
	var fields := __fields_of(state, battles)
	var first_battle := -1
	var first_mine := ""
	for news in __stakes_first(battles):
		if news is BattleNews.Declined:
			facts.append(__declined_fact(repo, state, news))
		else:
			__battle_facts(repo, state, news, battles, battle_place(repo, state, fields[news.battle_id]), gone, marches, facts)
		if first_mine == "":
			first_mine = _first_mine(repo, state, news)
	for siege in sieges:
		__siege_facts(repo, state, siege, facts)
	for raid in raids:
		facts.append(__raid_fact(raid))
	for news in battles:
		if first_battle < 0:
			first_battle = news.battle_id
	var head := __head(repo, fields.get(first_battle), battles, sieges, raids)
	var pack := MapCoords.metres_to_pack(repo, head.at() if head != null else Vector2i.ZERO)
	var subject := MapTarget.regiment(first_mine).placed(pack) if first_mine != "" else MapTarget.point(pack)
	var title := MissiveLog.letter_words("battle_title", {"place": BattleStruggle.name_of_id(repo, state, first_battle, battle_place(repo, state, head))})
	var fallen := sieges.filter(func(news: SiegeNews) -> bool: return news.kind == FALLEN)
	if not fallen.is_empty():
		title = Msg.make("letter.title.town_lost", {"town": fallen[0].town})
	return Missive.new("battle", "credible", state.absolute_day(), subject, title, facts)


## Battle id -> where it is fought: the last news that says so, else the battle itself; null for one that is gone.
static func __fields_of(state: GameState, battles: Array[BattleNews]) -> Dictionary[int, BattleNews.Field]:
	var out: Dictionary[int, BattleNews.Field] = {}
	for news in battles:
		if news is BattleNews.Declined:
			continue
		if not out.has(news.battle_id):
			out[news.battle_id] = BattleSystem.place_of(state, news.battle_id)
		if news.field != null:
			out[news.battle_id] = news.field
	return out


## Where the letter is about: its first battle (`first`, null for none), else its town, its first raid, its
## first declined contact; null when none has a place.
static func __head(repo: DataRepository, first: BattleNews.Field, battles: Array[BattleNews], sieges: Array[SiegeNews],
		raids: Array[RaidNews]) -> BattleNews.Field:
	if first != null:
		return first
	for news in sieges:
		if news.town != "":
			return BattleNews.Field.at_place(news.town, MapManors.target_point_m(repo, HostMind.KIND_TOWN, news.town))
	if not raids.is_empty():
		var at := Vector2i.ZERO
		if raids[0] is RaidNews.Begun:
			at = Vector2i((raids[0] as RaidNews.Begun).place_x_m, (raids[0] as RaidNews.Begun).place_y_m)
		elif raids[0] is RaidNews.Spoils:
			at = Vector2i((raids[0] as RaidNews.Spoils).place_x_m, (raids[0] as RaidNews.Spoils).place_y_m)
		return BattleNews.Field.at_place("", at)
	for news in battles:
		if news is BattleNews.Declined:
			return news.field
	return null


## The lines of a siege's news.
static func __siege_facts(repo: DataRepository, state: GameState, news: SiegeNews, facts: Array[Missive.Fact]) -> void:
	if news is SiegeNews.Cost:
		facts.append(_defeat_fact(repo, news))
		var land := MonthLetters.held_land(repo, state, news.town)
		if not Msg.is_ok(land):
			facts.append(Missive.Said.new("held@" + news.town, Msg.make("letter.label.its_land"), land))
		var term := TownLetters.term(repo, state, news.town)
		if not Msg.is_ok(term):
			facts.append(Missive.Said.new("term@" + news.town, "", term))
	elif news is SiegeNews.MilitiaHome:
		facts.append(_militia_fact(repo, state, news))
	else:
		facts.append(siege_fact(repo, state, news))


static func __raid_fact(e: RaidNews) -> Missive.Fact:
	var said := {"place": "", "spoils": 0, "plunder": 0}
	if e is RaidNews.Begun:
		said["place"] = (e as RaidNews.Begun).place
	elif e is RaidNews.Spoils:
		said = {"place": (e as RaidNews.Spoils).place, "spoils": (e as RaidNews.Spoils).spoils, "plunder": (e as RaidNews.Spoils).plunder}
	return Missive.Said.new("%s@%s.%d" % [e.kind, e.host, e.day], Msg.make("letter.label.raid"), MissiveLog.letter_words(e.kind, said))


static func __declined_fact(repo: DataRepository, state: GameState, news: BattleNews.Declined) -> Missive.Fact:
	var att := news.units_of("att")
	var def := news.units_of("def")
	return Missive.Said.new("declined@%d.%s.%s" % [state.absolute_day(), ",".join(att), ",".join(def)], Msg.make("letter.label.no_battle"),
		MissiveLog.letter_words("battle_declined", {"att": _battle_names(repo, state, news, att), "def": _battle_names(repo, state, news, def),
			"place": battle_place(repo, state, news.field)}))


## The lines of `news`, one of `battles`, fought at `place`. `gone` and `marches` gather whose leaving and whose
## march a line has told.
static func __battle_facts(repo: DataRepository, state: GameState, news: BattleNews, battles: Array[BattleNews], place: Variant,
		gone: Dictionary, marches: Dictionary, facts: Array[Missive.Fact]) -> void:
	var id := news.battle_id
	var today := state.absolute_day()
	match news.kind:
		BattleNews.DECISION:
			facts.append(__decision_fact(repo, news))
		BattleNews.START:
			facts.append(Missive.Said.new("start@%d" % id, Msg.make("letter.label.contact"), MissiveLog.letter_words("battle_start",
				{"att": _battle_names(repo, state, news, news.units_of("att")), "def": _battle_names(repo, state, news, news.units_of("def")),
					"place": place})))
		BattleNews.JOIN:
			var joined: BattleNews.Joined = news
			facts.append(Missive.Said.new("join@%d.%s" % [id, joined.code], Msg.make("letter.label.joined"),
				MissiveLog.letter_words("battle_join_" + joined.side, {"unit": _fighter_label(repo, state, news, joined.code), "place": place})))
		BattleNews.ENVOYS:
			facts.append(Missive.Said.new("envoys@%d.%d" % [id, today], Msg.make("letter.label.envoys"), BattleEnvoysView.letter(news, place)))
		BattleNews.RITE:
			facts.append(Missive.Said.new("rite@%d.%d" % [id, today], Msg.make("letter.label.rite"),
				BattleStakes.letter(news, BattleRiteView.letter(news, place))))
		BattleNews.SMALL_FORCE:
			facts.append(Missive.Said.new("force@%d.%d.%s" % [id, today, BattleStakes.of_force(news)], Msg.make("letter.label.small_force"),
				BattleStakes.force_letter(news, place)))
		BattleNews.DUEL:
			facts.append(Missive.Said.new("duel@%d.%d" % [id, today], Msg.make("letter.label.duel"),
				BattleStakes.letter(news, _duel_words(news, place))))
		BattleNews.ROUND:
			_round_facts(repo, state, news, place, facts)
			__left_facts(repo, state, news, (news as BattleNews.Round).round, gone, facts)
		BattleNews.BREAK:
			var codes := (news as BattleNews.Broke).codes
			for code in codes:
				if gone.has(code):
					continue
				gone[code] = true
				facts.append(Missive.Said.new("break@%d.%s" % [id, code], Msg.make("letter.label.broke"),
					MissiveLog.letter_words("battle_left_rout", {"unit": _fighter_label(repo, state, news, code)})))
			__march_facts(repo, state, id, codes, marches, facts)
		BattleNews.PURSUIT:
			__pursuit_facts(repo, state, news, facts)
		BattleNews.WITHDRAWAL:
			__left_facts(repo, state, news, (news as BattleNews.Withdrawal).day, gone, facts)
		BattleNews.END:
			var over: BattleNews.Over = news
			__left_facts(repo, state, over, over.rounds, gone, facts)
			facts.append(Missive.Said.new("end@%d" % id, Msg.make("letter.label.result"),
				MissiveLog.letter_words(_end_key(repo, state, over, __last_round(battles, id)), {"place": place, "rounds": over.rounds})))
			__march_facts(repo, state, id, over.units_of("att") + over.units_of("def"), marches, facts)
	__march_facts(repo, state, id, news.leavers().map(func(left: BattleNews.Leaver) -> String: return left.code), marches, facts)


## The last round of battle `id` among `battles`, null for none.
static func __last_round(battles: Array[BattleNews], id: int) -> BattleNews.Round:
	var out: BattleNews.Round = null
	for news in battles:
		if news is BattleNews.Round and news.battle_id == id:
			out = news
	return out


## A choice the king made in the battle: its reason, then each metric it moved, nested in turn.
static func __decision_fact(repo: DataRepository, news: BattleNews.Decision) -> Missive.Fact:
	var text: Variant = news.receipt.reason if news.receipt != null else ""
	if news.receipt != null:
		for deed in news.receipt.effects:
			if deed.metric != "" and deed.delta != null and int(deed.delta) != 0:
				text = Msg.make("letter.battle_event.metric", {"text": text, "metric": __metric_word(repo, deed.metric), "delta_signed": int(deed.delta)})
	return Missive.Said.new(news.token, StorySource.title_of(repo, news.event_id, Msg.make("letter.label.battlefield_decision")), text)


## Whether `letter` tells that a town of the crown's has fallen.
static func tells_a_town_lost(letter: Missive) -> bool:
	return Msg.key_of(letter.title) == "letter.title.town_lost"


## `battles` with what the king staked before the lines met, and what came of it, told first, the duel before
## the rite that follows it: only a battle's beginning stands before them.
static func __stakes_first(battles: Array[BattleNews]) -> Array[BattleNews]:
	var begun := battles.filter(func(news: BattleNews) -> bool: return news.kind == BattleNews.START)
	var duels := battles.filter(func(news: BattleNews) -> bool: return news is BattleNews.Duel)
	var rites := battles.filter(func(news: BattleNews) -> bool: return BattleStakes.is_stake(news) and not news is BattleNews.Duel)
	return begun + duels + rites + battles.filter(func(news: BattleNews) -> bool:
		return news.kind != BattleNews.START and not BattleStakes.is_stake(news))


## The courier carries the authored battle facts, not a second empty report.
static func king_report_payload(repo: DataRepository, state: GameState, battles: Array[BattleNews], sieges: Array[SiegeNews] = [],
		raids: Array[RaidNews] = []) -> KingReport:
	var letter := battle_report(repo, state, battles, sieges, raids)
	var payload := KingReport.new()
	payload.title = letter.title
	for fact in letter.facts:
		payload.facts.append(fact.clone() as Missive.Fact)
	for news in battles:
		if news.battle_id < 0:
			continue
		var over := BattleRecord.find(state, news.battle_id)
		if news is BattleNews.Over and over != null:
			payload.details = BattleReport.for_realm(repo, over, repo.resolve_realm("player_realm"))
		__read_units(repo, state, news.battle_id, payload)
	for raid in raids:
		var paid := raid as RaidNews.Spoils
		if paid == null or paid.battle_id < 0:
			continue
		var spoils := KingReport.Settlement.new()
		spoils.battle_id = paid.battle_id
		spoils.kind = "spoils"
		spoils.strategic = paid.spoils
		spoils.keep("strategic")
		spoils.reason = Msg.make("letter.battle_spoils_at", {"place": paid.place})
		payload.settlements.append(spoils)
		__read_units(repo, state, paid.battle_id, payload)
	return payload


## Writes in `payload` what the crown reads today of its units of battle `id` and of the captives it made.
static func __read_units(repo: DataRepository, state: GameState, id: int, payload: KingReport) -> void:
	var realm := repo.resolve_realm("player_realm")
	var over := BattleRecord.find(state, id)
	var active := Battle.by_id(state, id)
	var codes := {}
	var participants: Array = []
	if active != null and not active.book.unit_entries.is_empty():
		participants = active.book.unit_entries.values()
	elif over != null:
		participants = over.participants
	for row: BattleRecord.UnitEntry in participants:
		codes[row.code] = true
	for code: String in codes:
		if ArmySystem.realm_of(repo, code, state) != realm: continue
		var unit := Units.record_or_start(repo, state, code)
		var reading := KingReport.UnitReading.new()
		reading.fit = MilitaryRoster.fit(state, code)
		reading.wounded = MilitaryRoster.living(state, code) - reading.fit
		reading.morale = unit.morale if unit != null else 0
		reading.supplies = unit.supplies if unit != null else 0
		reading.day = state.absolute_day()
		payload.unit_readings[code] = reading
	payload.custody = BattlePresentation.custody_observations(repo, state, realm, id)


## One line of a fall's cost (DefeatSystem.on_town_lost):
## `letter.battle.<kind>` (defeat_town_lost) with the town's name and the event's own
## figures: the gold the treasury lost and the contentment's points. A figure
## of 0 has no clause: `_gold` (only gold lost), `_people` (only contentment),
## `_bare` (neither).
static func _defeat_fact(repo: DataRepository, e: SiegeNews.Cost) -> Missive.Fact:
	var key := e.kind if e.gold > 0 and e.morale > 0 else e.kind + ("_gold" if e.gold > 0 else ("_people" if e.morale > 0 else "_bare"))
	return Missive.Said.new("%s@%s.%d" % [e.kind, e.town, e.day], Msg.make("letter.label.cost"),
		MissiveLog.letter_words(key, {"town": repo.burg_label(e.town), "gold": e.gold, "morale": e.morale}))


## A town's militia gone home (TownMilitia.stand_down): `letter.battle.militia_home`, and with
## prisoners on its hands who took them over (`_handed`), that they were let go (`_freed`) or that
## the enemy freed them (`_lost`). Of a town the crown has lost only the prisoners are told
## (`letter.battle.militia_fallen_*`): the fall has its own line.
static func _militia_fact(repo: DataRepository, state: GameState, e: SiegeNews.MilitiaHome) -> Missive.Fact:
	var crown := repo.resolve_realm("player_realm")
	var key := "militia_home" if MapOwnership.town_holder(repo, state, e.town) == crown else "militia_fallen"
	if e.prisoners > 0:
		key += "_freed" if e.to == "" else ("_handed" if ArmySystem.realm_of(repo, e.to, state) == crown else "_lost")
	return Missive.Said.new("%s@%s.%d" % [e.kind, e.town, e.day], Msg.make("letter.label.siege"),
		MissiveLog.letter_words(key, {"town": repo.burg_label(e.town), "prisoners": e.prisoners, "unit": _unit_label(repo, state, e.to)}))


## One line of siege news: `letter.battle.<kind>` (siege_begin as siege_sat_down, siege_starving,
## siege_breached (siege_mined when a mine did it), siege_mining, siege_mine_fell, siege_ladders, siege_repulsed (siege_repulsed_ladders when
## the besiegers lost theirs in it), siege_terms_agreed, siege_terms_refused, siege_terms_off, siege_fallen
## (siege_fallen_slain when no one of the garrison marched out, siege_fallen_terms when the town opened
## its gates on terms), siege_lifted, siege_liberated), the enemy's as told of his host
## (MissiveLog.told_of), with the town's name and the event's own figures.
static func siege_fact(repo: DataRepository, state: GameState, e: SiegeNews.Before) -> Missive.Fact:
	var kind := e.kind
	var vars := {"town": repo.burg_label(e.town), "defend": 0, "days": 0, "ways": 0, "closed": 0, "reason": ""}
	if e is SiegeNews.Fall:
		var fell: SiegeNews.Fall = e
		vars.merge({"days": fell.days, "reason": fell.reason}, true)
		if kind == FALLEN and fell.terms != "":
			kind = "siege_fallen_terms"
		elif kind == FALLEN and fell.garrison_out == 0:
			kind = "siege_fallen_slain"     # no one of the garrison left to march out
	elif e is SiegeNews.Breached and kind == "siege_breached" and (e as SiegeNews.Breached).mined:
		kind = "siege_mined"
	elif e is SiegeNews.Repulsed and kind == "siege_repulsed" and (e as SiegeNews.Repulsed).ladders:
		kind = "siege_repulsed_ladders"
	elif e is SiegeNews.Day:
		var day: SiegeNews.Day = e
		vars.merge({"defend": day.defend, "ways": day.ways, "closed": day.closed}, true)
		if kind == "siege_begin":
			kind = "siege_sat_down"
	elif e is SiegeNews.Terms:
		vars.merge({"days": (e as SiegeNews.Terms).days, "reason": (e as SiegeNews.Terms).reason}, true)
	elif e is SiegeNews.Reasoned:
		vars["reason"] = (e as SiegeNews.Reasoned).reason
	return Missive.Said.new(MissiveLog.SIEGE_LINE % [kind, e.town, e.day], Msg.make("letter.label.siege"),
		MissiveLog.letter_words(kind if kind.begins_with(SiegeSystem.OURS) else MissiveLog.told_of(state, e.host, kind), vars))


## --- Scouts and contact ---


## --- Word of the enemy ---------------


## The hosts' day (EnemyAi.step_day / think_day events) in ONE letter, a line
## per host that crossed the border (`host_advance`) or changed its mode
## (`host_mode`: SIEGE, RAID, WITHDRAW, RETREAT — `letter.battle.host_news_*`),
## one for a host that goes on from the town it holds (`left`, moves_on), and one for each thing new of a host's food
## (HostNews.Food) or a host the crown knew to starve that goes home (`starved`); behind the rebels' setting out,
## the way they march (SightLetters.way_of);
## null when none of them is news. Where: a siege's or a raid's target, else the
## host's first column. No figure and no kernel reason (the enemy's morale and
## stores are not the crown's to read). Column `credible` when a siege or a raid
## is in it (the crown's own people see it), else `rumour`.
static func host_news(repo: DataRepository, state: GameState, events: Array[HostNews]) -> Missive:
	var facts: Array[Missive.Fact] = []
	var seen_close := false
	var first_at := Vector2.ZERO
	for e in events:
		var host := e.host
		if e is HostNews.Food:
			var food := __food_fact(repo, state, e)
			if food != null:
				if facts.is_empty():
					first_at = MapCoords.metres_to_pack(repo, __known_at_m(state, host))
				facts.append(food)
				seen_close = true
			continue
		var turn := e as HostNews.Turn
		var mode := turn.mode if turn != null else "ADVANCE"
		if turn != null and mode == "ADVANCE":
			if turn.left == "":
				continue                # setting out again from a stripped manor is no crossing
			mode = "MOVES_ON"
		if not mode in ["ADVANCE", "DEPLOYING", "SIEGE", "RAID", "WITHDRAW", "RETREAT", "MOVES_ON"]:
			continue
		var mind := HostMind.of(state, host)
		var at_m := _host_at_m(repo, state, host)
		if mode in ["DEPLOYING", "SIEGE", "RAID"] and mind != null and mind.target_id != "":
			at_m = MapManors.target_point_m(repo, mind.target_kind, mind.target_id)
			seen_close = true
		elif mode == "MOVES_ON":
			at_m = MapManors.target_point_m(repo, HostMind.KIND_TOWN, turn.left)
			seen_close = true
		elif mode == "RETREAT" and turn.why == EnemyAi.STARVED and __is_known_to_starve(state, host):
			mode = "STARVED"
			seen_close = true
		var at := MapCoords.metres_to_pack(repo, at_m)
		if facts.is_empty():
			first_at = at
		facts.append(Missive.Said.new("host@%s.%s" % [host, mode.to_lower()], Msg.make("letter.label.enemy"),
			MissiveLog.letter_words(MissiveLog.told_of(state, host, "host_news_" + mode.to_lower()), {"place": MapManors.place_label(repo, state, at)})))
		if mode == "ADVANCE" and HostMind.is_rebels(state, host):
			var way := SightLetters.way_of(repo, state, host)
			if not Msg.is_ok(way):
				facts.append(Missive.Said.new("way@" + host, Msg.make("letter.label.enemy"), way))
	if facts.is_empty():
		return null
	return Missive.new("host_news", "credible" if seen_close else "rumour", state.absolute_day(),
		MapTarget.point(first_at), MissiveLog.letter_words("host_news_title", {}), facts)


## What the day brought of a host's food (HostNews.Food); null for what the crown cannot know (EnemyFood.is_known).
static func __food_fact(repo: DataRepository, state: GameState, e: HostNews.Food) -> Missive.Fact:
	var host := e.host
	if not EnemyFood.is_known(repo, state, e):
		return null
	var place: Variant = MapManors.place_label(repo, state, MapCoords.metres_to_pack(repo, __known_at_m(state, host)))
	return Missive.Said.new("food@%s.%s" % [host, e.news], Msg.make("letter.label.enemy_food"),
		MissiveLog.letter_words(MissiveLog.told_of(state, host, "host_food_" + e.news), {"place": place, "regiment": e.by}))


static func __known_at_m(state: GameState, host: String) -> Vector2i:
	var news := EnemyFood.news_of(state, host)
	return Vector2i(news.x_m, news.y_m) if news != null else Vector2i.ZERO


static func __is_known_to_starve(state: GameState, host: String) -> bool:
	var news := EnemyFood.news_of(state, host)
	return news != null and news.word == EnemyFood.STARVING


## A host's first foe's place in whole metres (code order); its home with none.
static func _host_at_m(repo: DataRepository, state: GameState, host: String) -> Vector2i:
	for c: String in HostMind.regiments_of(state, host):
		return state.foes[c].at()
	return HostMind.home_m(repo, state, host)


## Where a battle was fought, in words ("" with no field to ask).
static func battle_place(repo: DataRepository, state: GameState, field: BattleNews.Field) -> Variant:
	return "" if field == null else BattleSystem.place_label(repo, state, field)


## The days a battle was fought, one or several made one (BattleLetters.fold), told through the fog:
## how the last of them went, OUR side's dead and wounded exactly, the enemy's together as our men
## count them (KnownStrength.fallen); no side's strength and no odds (they would give the enemy's
## strength away). Then a line for each regiment of OURS that lost men or changed its morale, never a
## foe's.
static func _round_facts(repo: DataRepository, state: GameState, e: BattleNews.Round, place: Variant,
		facts: Array[Missive.Fact]) -> void:
	var id := e.battle_id
	var n := e.round
	var from := e.begins()
	var own := [0, 0]
	var foe_men := 0
	var ours: Array = []
	for code in e.results:
		var r := e.results[code]
		if _is_theirs(repo, state, e, code):
			foe_men += r.dead + r.wounded
			continue
		ours.append(code)
		own[0] += r.dead
		own[1] += r.wounded
	var fallen := KnownStrength.fallen(repo, foe_men)
	var told := {"round": n, "place": place, "tier": BattleSystem.outcome_word(repo, e.tier),
		"own_dead": own[0], "own_wounded": own[1], "foe_lo": int(fallen["lo"]), "foe_hi": int(fallen["hi"])}
	if from == n:
		facts.append(Missive.Said.new("round@%d.%d" % [id, n], Msg.make("letter.label.battle_day", {"day": n}), MissiveLog.letter_words("battle_round", told)))
	else:
		told["from"] = from
		facts.append(Missive.Said.new("round@%d.%d-%d" % [id, from, n], Msg.make("letter.label.battle_days", {"from": from, "to": n}),
			MissiveLog.letter_words("battle_rounds", told)))
	ours.sort()
	for code: String in ours:
		var r := e.results[code]
		var morale := r.morale
		if r.dead + r.wounded == 0 and morale == 0:
			continue
		facts.append(Missive.Said.new("loss@%d.%d.%s" % [id, n, code], Msg.make("letter.label.losses"), MissiveLog.letter_words("battle_loss", {
			"unit": _fighter_label(repo, state, e, code), "dead": r.dead, "wounded": r.wounded,
			"morale": ("%+d" % morale).replace("-", "−") if morale != 0 else "0"})))


## What the foe took of those who left as they went (BattlePursuit): a line for each regiment of ours that
## lost men, and one for the enemy's together, as our men count them.
static func __pursuit_facts(repo: DataRepository, state: GameState, e: BattleNews.Pursuit, facts: Array[Missive.Fact]) -> void:
	var codes := e.results.keys()
	codes.sort()
	var foe_men := 0
	var foes_struck := false
	for code: String in codes:
		var dead := e.results[code].dead
		var wounded := e.results[code].wounded
		if _is_theirs(repo, state, e, code):
			foes_struck = true
			foe_men += dead + wounded
		elif dead + wounded > 0:
			facts.append(Missive.Said.new("pursuit@%d.%d.%s" % [e.battle_id, e.day, code], Msg.make("letter.label.pursuit"),
				MissiveLog.letter_words("battle_pursuit_ours", {"unit": _fighter_label(repo, state, e, code), "dead": dead, "wounded": wounded})))
	if foes_struck and foe_men > 0:
		var fallen := KnownStrength.fallen(repo, foe_men)
		facts.append(Missive.Said.new("pursuit@%d.%d.foe" % [e.battle_id, e.day], Msg.make("letter.label.pursuit"),
			MissiveLog.letter_words("battle_pursuit_foe", {"foe_lo": int(fallen["lo"]), "foe_hi": int(fallen["hi"])})))


## A line for each unit that left the field in event `e` and is not in `gone` yet. One that broke
## here was told on the day it broke.
static func __left_facts(repo: DataRepository, state: GameState, e: BattleNews, on: int, gone: Dictionary, facts: Array[Missive.Fact]) -> void:
	for departure in e.leavers():
		var code := departure.code
		if gone.has(code) or (departure.broke and departure.why == "rout"):
			continue
		gone[code] = true
		facts.append(Missive.Said.new("left@%d.%d.%s" % [e.battle_id, on, code], Msg.make("letter.label.left_field"),
			MissiveLog.letter_words("battle_left_" + departure.why, {"unit": _fighter_label(repo, state, e, code)})))


## A line for each regiment of the crown's among `codes` whose march the battle stopped, and which is not in
## `told` yet: it goes on, or it has given the march up (BattleMarch). The line keeps where it was bound, for
## the order that sends it there again (BattleLetters.offers).
static func __march_facts(repo: DataRepository, state: GameState, id: int, codes: Array, told: Dictionary, facts: Array[Missive.Fact]) -> void:
	for code: String in codes:
		var on := BattleMarch.goes_on_to(repo, state, code)
		var bound := on if on != CampSlots.NONE else BattleMarch.given_up(repo, state, code)
		if bound == CampSlots.NONE or told.has(code):
			continue
		told[code] = true
		var town := ArmyTerrain.town_at(repo, MapCoords.metres_to_pack(repo, bound))
		facts.append(Missive.Said.new("march@%d.%s" % [id, code], Msg.make("letter.label.march"),
			MissiveLog.letter_words("march_goes_on" if on != CampSlots.NONE else "march_given_up", {"regiment": code,
				"place": MapManors.field_label(repo, state, town, bound), "x_m": bound.x, "y_m": bound.y})))


## How a battle ended, from the player's side: the template key.
static func _end_key(repo: DataRepository, state: GameState, e: BattleNews.Over, last: BattleNews.Round) -> String:
	var winner := e.winner
	if e.why == "rounds":
		return "battle_end_draw"
	if e.rounds == 0 and e.why in ["emptied", "rout_attacker", "rout_defender"] and winner != "" and not e.units_of(winner).is_empty():
		# nobody won it (BattleRecord.side_that_kept): the side that is gone left before the lines met
		return "battle_end_unfought_ours" if _is_theirs(repo, state, e, e.units_of(winner)[0]) else "battle_end_unfought"
	if e.why == "withdrawn":
		return _withdrawn_key(repo, state, e)
	if e.why in BattleEnvoys.ENDS.values():
		return "battle_end_" + e.why
	if e.why in [BattleSystem.NO_FOOD, SmallForceFate.BROKE_OUT, SmallForceFate.WIPED_OUT]:
		return "battle_end_" + e.why
	if winner == "":
		return "battle_end_none"
	# who held the field: the winning side's regiments, as they fought (the
	# round's list) or, with no round today, as they stood at the end
	var codes := (last if last != null else e).units_of(winner)
	if codes.is_empty():
		return "battle_end_none"
	return __told_of_foe(repo, state, e, "battle_end_lost") if _is_theirs(repo, state, e, codes[0]) else "battle_end_won"


## `key` as it is told of the enemy in the battle `e` ends (MissiveLog.told_of).
static func __told_of_foe(repo: DataRepository, state: GameState, e: BattleNews, key: String) -> String:
	var rebels := repo.resolve_realm("rebel_realm")
	return MissiveLog.told_of(state, rebels, key) if (e.units_of("att") + e.units_of("def")).any(func(code: String) -> bool:
		return String(_fighter(repo, state, e, code)["realm"]) == rebels) else key


## The duel line as a message: who called and was refused, or who bested whom and the loser's fate.
static func _duel_words(e: BattleNews.Duel, place: Variant) -> Dictionary:
	var ride := e.ride
	if ride.refused_by != "":
		return MissiveLog.letter_words("duel_refused_crown" if ride.refused_by == e.crown_side else "duel_refused_foe",
			{"character": ride.enemy, "character_to": ride.crown, "place": place})
	var crown_won := ride.winner == e.crown_side
	return MissiveLog.letter_words("duel_fought", {"character": ride.crown if crown_won else ride.enemy,
		"character_to": ride.enemy if crown_won else ride.crown, "fate": ride.fate, "place": place})


## A battle ended "withdrawn" (BattleSystem's quiet end) by who drew off,
## from the units that left it: the enemy, held not won; the king's men, the
## enemy left holding the field; both, broken off. Where one side alone still
## has a unit on the field, the other drew off, whoever of its own fell back too.
static func _withdrawn_key(repo: DataRepository, state: GameState, e: BattleNews.Over) -> String:
	var ours := false
	var theirs := false
	for departure in e.left:
		if _is_theirs(repo, state, e, departure.code):
			theirs = true
		else:
			ours = true
	var stood := BattleRecord.sides_that_stood(e)
	if stood.size() == 1:
		ours = _is_theirs(repo, state, e, e.units_of(stood[0])[0])
	elif ours and theirs:
		return "battle_end_draw"
	return __told_of_foe(repo, state, e, "battle_end_withdrawn_ours" if ours else "battle_end_withdrawn")


static func _first_mine(repo: DataRepository, state: GameState, e: BattleNews) -> String:
	for code in e.named():
		if not _is_theirs(repo, state, e, code):
			return code
	return ""


static func _unit_label(repo: DataRepository, state: GameState, code: String) -> String:
	return Units.label_of(repo, code, state, code)


## Who a unit in the battle news `e` is, {label, realm}: it may be off the roster since.
static func _fighter(repo: DataRepository, state: GameState, e: BattleNews, code: String) -> Dictionary:
	var told: Dictionary = (e as BattleNews.Declined).fighters if e is BattleNews.Declined else {}
	return told[code] if told.has(code) else BattleReport.fighter(repo, state, e.battle_id, code)


static func _fighter_label(repo: DataRepository, state: GameState, e: BattleNews, code: String) -> String:
	return String(_fighter(repo, state, e, code)["label"])


## Whether a unit in the battle news `e` is the enemy's: in the field against us now, or
## off the roster since and another realm's when it fought.
static func _is_theirs(repo: DataRepository, state: GameState, e: BattleNews, code: String) -> bool:
	if Units.is_foe(state, code):
		return true
	if Units.row(repo, code, state) != null:
		return false
	return not String(_fighter(repo, state, e, code)["realm"]) in ["", repo.resolve_realm("player_realm")]


## "A", "A and B", "A, B and C", in code order.
static func _battle_names(repo: DataRepository, state: GameState, e: BattleNews, codes: Array) -> Variant:
	var sorted: Array = codes.duplicate()
	sorted.sort()
	var labels: Array = sorted.map(func(c: Variant) -> String: return _fighter_label(repo, state, e, String(c)))
	return "" if labels.is_empty() else Msg.list(labels)


## What a battle choice moved: a regiment's morale or supplies, or a metric of the realm.
static func __metric_word(repo: DataRepository, metric: String) -> Variant:
	if metric in ["morale", "supplies"]:
		return Msg.make("letter.label." + metric)
	return WorldField.label_of(repo, "metrics." + metric)
