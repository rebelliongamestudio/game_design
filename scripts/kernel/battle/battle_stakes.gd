class_name BattleStakes
extends RefCounted
## What the king staked before the lines of a battle met, as its result and its letter tell it: his
## champion's duel (BattleParley), his rite (BattleKingsRite), the choice of a small force
## (SmallForce) with what came of it, and the price of a field lost under his banner. Read from the lines the rules wrote of them (BattleReport._note), with what each moved of the
## crown's; nothing is reckoned anew. Pure reads.

## The effects told one group at a time: all who moved alike.
const __SHARED: Array[String] = [BattleRite.Moved.MORALE, BattleRite.Moved.OPINION]
## The effects told of one man or of the realm. A champion's fate is no figure: the sentence says it.
const __SINGLE: Array[String] = [BattleRite.Moved.PRESTIGE, BattleRite.Moved.LEGITIMACY, BattleRite.Moved.CHURCH,
	BattleRite.Moved.CHIVALRY, BattleRite.Moved.TRAINING]
## The rites whose price every man on the council pays in regard (BattleParley._charge_court).
const __COURT: Array[String] = [BattleKingsRite.STRIKE, BattleKingsRite._BANNER_LOST]


## Whether `news` tells of a stake. The envoys' talk is none.
static func is_stake(news: BattleNews) -> bool:
	return news.kind in [BattleNews.DUEL, BattleNews.RITE, BattleNews.SMALL_FORCE]


## The stakes of the battle `record` tells of, in the order they fell; none for a record that is gone.
static func of_record(record: BattleRecord) -> Array[BattleView.Stake]:
	var out: Array[BattleView.Stake] = []
	if record != null:
		for news in record.news:
			if is_stake(news):
				out.append(__of_news(news))
	return out


## `text`, the letter's sentence of `news`, with what it moved after it.
static func letter(news: BattleNews, text: Dictionary) -> Dictionary:
	var moved := __moved(news)
	return text if moved.is_empty() else MissiveLog.letter_words("staked", {"text": text, "clauses": moved})


## How the choice of a small force is told, by what came of it: harry, last_stand or last_stand_held,
## night_raid_won, _failed or _held, break_out_won or _failed.
static func of_force(news: BattleNews.SmallForceNews) -> String:
	if news.held:
		return news.choice + "_held"
	if news.choice in [SmallForce._HARRY, SmallForce._LAST_STAND]:
		return news.choice
	return news.choice + ("_won" if news.won else "_failed")


## The letter's sentence of what became of a small force, with what it moved.
static func force_letter(news: BattleNews.SmallForceNews, place: Variant) -> Dictionary:
	return letter(news, MissiveLog.letter_words("small_force_" + of_force(news), {"place": place}))


static func __of_news(news: BattleNews) -> BattleView.Stake:
	var out := BattleView.Stake.new()
	out.moved = __moved(news)
	if news is BattleNews.SmallForceNews:
		out.kind = of_force(news)
		return out
	if news is BattleNews.Rite:
		out.kind = (news as BattleNews.Rite).rite
		out.man = (news as BattleNews.Rite).man
		return out
	var duel: BattleNews.Duel = news
	out.man = duel.ride.crown
	out.enemy = duel.ride.enemy
	if duel.ride.refused_by != "":
		out.kind = "duel_refused" if duel.ride.refused_by == duel.crown_side else "duel_declined"
	else:
		out.kind = "duel_won" if duel.ride.winner == duel.crown_side else "duel_lost"
		out.fate = duel.ride.fate
	return out


## What `news` moved of the crown's, a message for each figure: a man or a regiment by name, those who
## moved alike by their number.
static func __moved(news: BattleNews) -> Array:
	var at_court := news is BattleNews.Rite and (news as BattleNews.Rite).rite in __COURT
	var sums: Dictionary = {}   # kind -> {who: how much in all}
	for e in news.moved():
		var kind: String = e.kind
		if (kind in __SHARED or kind in __SINGLE) and __is_ours(news, e):
			var of_kind: Dictionary = sums.get_or_add(kind, {})
			of_kind[e.who] = int(of_kind.get(e.who, 0)) + e.delta
	var out: Array = []
	for kind: String in sums:
		var alike: Dictionary = {}   # how much -> who
		for who: String in sums[kind]:
			(alike.get_or_add(sums[kind][who], []) as Array).append(who)
		for delta: int in alike:
			if delta == 0:
				continue
			if kind in __SINGLE:
				for who: String in alike[delta]:
					out.append(Msg.make("battle.moved." + kind, {"character": who, "delta_signed": delta} if kind == BattleRite.Moved.PRESTIGE \
						else {"regiment": who, "delta_signed": delta} if kind == BattleRite.Moved.TRAINING else {"delta_signed": delta}))
			else:
				out.append(__shared(kind, alike[delta], delta, at_court))
	return out


static func __shared(kind: String, who: Array, delta: int, at_court: bool) -> Dictionary:
	if who.size() == 1:
		return Msg.make("battle.moved." + kind, {"regiment" if kind == BattleRite.Moved.MORALE else "character": who[0], "delta_signed": delta})
	return Msg.make("battle.moved.%s" % ("councillors" if kind == BattleRite.Moved.OPINION and at_court else kind + "_many"),
		{"n": who.size(), "delta_signed": delta})


## Whether effect `e` of `news` fell on the crown. A rite's all do, and a small force's but for the heart a
## night raid takes from the enemy. Of a duel's, the enemy has his champion's
## prestige and his own side's morale: a won fight lifts the winner's men and a lost one, like a call
## refused, lowers the loser's.
static func __is_ours(news: BattleNews, e: BattleRite.Moved) -> bool:
	if news is BattleNews.SmallForceNews:
		return e.kind != BattleRite.Moved.MORALE or not (news as BattleNews.SmallForceNews).won
	if not news is BattleNews.Duel:
		return true
	var duel: BattleNews.Duel = news
	if e.kind == BattleRite.Moved.MORALE:
		var beaten := duel.ride.refused_by == duel.crown_side or (duel.ride.refused_by == "" and duel.ride.winner != duel.crown_side)
		return (e.delta < 0) == beaten
	return e.who != duel.ride.enemy
