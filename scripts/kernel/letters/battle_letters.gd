class_name BattleLetters
extends RefCounted
## When a battle writes to the player, and what each letter covers. It writes on the day it begins, a
## day one of its units breaks or leaves it with its march given up, and the day it ends. What happens between is held in
## `LettersData.battle_untold` (battle id -> the news of those days) and told in the next letter, so
## nothing is lost and nothing is told twice.
## The report of each day is filed all the same (`LettersData.battle_reports`, what he knows of his
## units): only the letter waits.

## The news that makes no letter by itself. Any other does: a battle's start and end, a unit that breaks.
const __QUIET: Array[String] = [BattleNews.JOIN, BattleNews.MERGE, BattleNews.DUEL, BattleNews.ENVOYS, BattleNews.RITE,
	BattleNews.SMALL_FORCE, BattleNews.DECISION, BattleNews.ROUND, BattleNews.WITHDRAWAL, BattleNews.PURSUIT]


## What a letter tells besides its battles.
class __Besides:
	extends RefCounted
	var sieges: Array[SiegeNews] = []
	var raids: Array[RaidTold] = []

	func is_empty() -> bool:
		return sieges.is_empty() and raids.is_empty()


## Files the letters of the day: `battles`, `sieges` and `raids`, wherever they are fought. Each
## battle has its own, with the raid that came of it. News of no battle goes in
## one letter of its own, but a militia that goes home as the battle at its town ends is told of in that battle's.
static func _route(repo: DataRepository, state: GameState, battles: Array[BattleNews], sieges: Array[SiegeNews],
		raids: Array[RaidTold]) -> void:
	var fought: Dictionary[int, Array] = {}
	var besides: Dictionary[int, __Besides] = {}
	var elsewhere: Array[BattleNews] = []
	var other := __Besides.new()
	for news in battles:
		if news.battle_id < 0:
			elsewhere.append(news)
		else:
			# a battle merged into another during the day is told with it
			(fought.get_or_add(Battle.canonical(state, news.battle_id), []) as Array).append(news)
	for news in sieges:
		var of := __ended_at(battles, news.town) if news is SiegeNews.MilitiaHome else -1
		(other if of < 0 else besides.get_or_add(Battle.canonical(state, of), __Besides.new()) as __Besides).sieges.append(news)
	for raid in raids:
		var of := (raid as SpoilsPaid).battle_id if raid is SpoilsPaid else -1
		(other if of < 0 else besides.get_or_add(Battle.canonical(state, of), __Besides.new()) as __Besides).raids.append(raid)
	var ids := fought.keys()
	ids.append_array(besides.keys().filter(func(id: int) -> bool: return not fought.has(id)))
	ids.sort()
	for id: int in ids:
		var today: Array[BattleNews] = []
		today.assign(fought.get(id, []))
		__file_battle(repo, state, id, today, besides.get(id, __Besides.new()))
	__forget_ended(state)
	if not elsewhere.is_empty() or not other.is_empty():
		MissiveLog.add(repo, state, MissiveWriter._battle_report(repo, state, elsewhere, other.sieges, other.raids))


## The battle at `town` that ended today, -1 for none.
static func __ended_at(battles: Array[BattleNews], town: String) -> int:
	for news in battles:
		if news is BattleNews.Over and news.field.town == town:
			return news.battle_id
	return -1


static func __file_battle(repo: DataRepository, state: GameState, id: int, today: Array[BattleNews], others: __Besides) -> void:
	var held := __take_held(state, id)
	var report := __report(repo, state, id, today, others)
	if not others.is_empty() or today.any(_tells) or today.any(__march_lost.bind(repo, state)):
		var told := _fold(held + today)
		report.event_tokens.assign(__tokens(told))
		var letter := MissiveWriter._battle_report(repo, state, told, others.sieges, others.raids)
		letter.battle = Missive.Fought.of_report(report)
		MissiveLog.add(repo, state, letter)
	else:
		state.letters.hold_news(id, held + _fold(today))
	BattleReports._receive(state, report)


static func __report(repo: DataRepository, state: GameState, id: int, battles: Array[BattleNews], others: __Besides) -> KingReport:
	var report := MissiveWriter._king_report_payload(repo, state, battles, others.sieges, others.raids)
	report.battle_id = id
	report.day = state.absolute_day()
	report.event_tokens.assign(__tokens(battles))
	return report


static func __tokens(battles: Array[BattleNews]) -> Array[String]:
	var out: Array[String] = []
	for news in battles:
		if news is BattleNews.Decision:
			out.append(news.token_of())
	return out


## Whether `news` makes a letter the day it happens. A unit with no fit man left leaves without
## breaking, and is told as one that broke. Of a small force's choices only the night raid is news the day it
## is made; a break-out ends the battle, which tells it.
static func _tells(news: BattleNews) -> bool:
	return not news.kind in __QUIET \
		or (news is BattleNews.SmallForceNews and (news as BattleNews.SmallForceNews).choice == SmallForce.NIGHT_RAID) \
		or news.leavers().any(func(gone: BattleNews.Leaver) -> bool: return gone.why == "broken")


## Whether a unit left in `news` that will not go on with its march: the player may want to send it again.
static func __march_lost(news: BattleNews, repo: DataRepository, state: GameState) -> bool:
	return news.leavers().any(func(gone: BattleNews.Leaver) -> bool:
		return BattleMarch.given_up(repo, state, gone.code) != CampSlots.NONE)


## The talk as one line of the day's letter: what was asked, then how it ended.
static func _envoys_line(talk: BattleNews.Talk, place: Variant) -> Dictionary:
	var text := opening_words("letter.battle.envoys_opening_", talk.opening, talk.enemy, place)
	if talk.agreed != "":
		return Msg.make("letter.battle.envoys_agreed_" + talk.agreed, {"text": text, "gold": talk.gold})
	return parted("letter.battle.envoys_parted_", talk, {"text": text})


## What the enemy opened with, under `prefix` ("…pay", "…truce", "…leave", "…defiance").
static func opening_words(prefix: String, opened: String, enemy: String, place: Variant = "") -> Dictionary:
	var gold := BattleEnvoys.gold_of(opened)
	return Msg.make(prefix + ("pay" if gold > 0 else opened), {"character": enemy, "gold": gold, "place": place})


## The talk ended in nothing: the king gave no terms, or the enemy would not have his.
static func parted(prefix: String, talk: BattleNews.Talk, params: Dictionary) -> Dictionary:
	var choice := talk.choice
	if not choice.begins_with(BattleEnvoys.OFFER):
		return Msg.make(prefix + "refused", params)
	var term := choice.trim_prefix(BattleEnvoys.OFFER)
	var gold := BattleEnvoys.gold_of(term)
	return Msg.make(prefix + ("pay" if gold > 0 else term), params.merged({"gold": gold}))


## The rite as one line of the day's letter.
static func rite_line(done: BattleNews.Rite, place: Variant) -> Dictionary:
	return MissiveLog.letter_words("rite_" + done.rite, {"character": done.man, "place": place})


## What was held for battle `id` and for the battles merged into it, oldest battle first; it is no
## longer held.
static func __take_held(state: GameState, id: int) -> Array[BattleNews]:
	var held := state.letters.battle_untold
	var keys: Array = held.keys().filter(func(key: String) -> bool: return Battle.canonical(state, int(key)) == id)
	keys.sort_custom(func(a: String, b: String) -> bool: return int(a) < int(b))
	var out: Array[BattleNews] = []
	for key: String in keys:
		out.append_array(held[key].news)
		state.letters.drop_news(int(key))
	return out


## A battle that is gone writes no more.
static func __forget_ended(state: GameState) -> void:
	for key: String in state.letters.battle_untold.keys():
		if Battle.by_id(state, Battle.canonical(state, int(key))) == null:
			state.letters.drop_news(int(key))


## Copies of `battles` with their rounds made one: the days from `from_round` to `round`, each unit's dead,
## wounded and morale summed, who fought in any of them, and how the last one went. It stands where
## the last round stood. The other news stays as it is, in order.
static func _fold(battles: Array[BattleNews]) -> Array[BattleNews]:
	var out: Array[BattleNews] = []
	var sum: BattleNews.Round = null
	for news in battles:
		var day := news as BattleNews.Round
		if day == null:
			out.append(news.clone() as BattleNews)
			continue
		if sum != null:
			out.erase(sum)
		sum = __add_round(sum, day)
		out.append(sum)
	return out


## `sum`, the days so far (null for none), with `day` after them. How a day was drawn is not told.
static func __add_round(sum: BattleNews.Round, day: BattleNews.Round) -> BattleNews.Round:
	var out := BattleNews.Round.new(BattleNews.ROUND, day.battle_id, BattleNews.Field.at_place(day.field.town, day.field.at()))
	out.from_round = sum.from_round if sum != null else day.begins()
	out.round = day.round
	out.tier = day.tier
	for part: BattleNews.Round in ([sum, day] if sum != null else [day]):
		out.left.append_array(BattleNews.copies(part.left))
		for side: String in Battle.SIDES:
			for code in part.units_of(side):
				if not code in out.units_of(side):
					out.units_of(side).append(code)
		for code in part.results:
			var toll: UnitToll = out.results.get_or_add(code, UnitToll.new())
			toll.dead += part.results[code].dead
			toll.wounded += part.results[code].wounded
			toll.morale += part.results[code].morale
	return out
