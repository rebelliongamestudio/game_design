class_name BattleStakes
extends RefCounted
## What the king staked before the lines of a battle met, as its result and its letter tell it: his
## champion's duel (BattleParley), his rite (BattleKingsRite), the choice of a small force
## (SmallForce) with what came of it, and the price of a field lost under his banner. Read from the lines the rules wrote of them (BattleReport.note), with what each moved of the
## crown's; nothing is reckoned anew. Pure reads.

const DUEL := "duel"
## The effects told one group at a time: all who moved alike.
const __SHARED: Array[String] = ["morale", "opinion"]
## The effects told of one man or of the realm. A champion's fate is no figure: the sentence says it.
const __SINGLE: Array[String] = ["prestige", "legitimacy", "church", "chivalry", "training"]
## The rites whose price every man on the council pays in regard (BattleParley.charge_court).
const __COURT: Array[String] = [BattleKingsRite.STRIKE, BattleKingsRite.BANNER_LOST]


## Whether `line`, an event of a battle, tells of a stake.
static func is_stake(line: Dictionary) -> bool:
	return String(line.get("kind", "")) in [DUEL, BattleKingsRite.STEP, SmallForceFate.KIND]


## The stakes of the battle `record` tells of, in the order they fell; none for a record that is gone.
static func of_record(record: BattleRecord) -> Array[BattleView.Stake]:
	var out: Array[BattleView.Stake] = []
	if record != null:
		for line: Dictionary in record.events:
			if is_stake(line):
				out.append(__of_line(line))
	return out


## `text`, the letter's sentence of `line`, with what it moved after it.
static func letter(line: Dictionary, text: Dictionary) -> Dictionary:
	var moved := __moved(line)
	return text if moved.is_empty() else MissiveLog.letter_words("staked", {"text": text, "clauses": moved})


## How the choice of a small force is told, by what came of it: harry, last_stand or last_stand_held,
## night_raid_won, _failed or _held, break_out_won or _failed.
static func of_force(line: Dictionary) -> String:
	var choice := String(line["choice"])
	if line["held"]:
		return choice + "_held"
	if choice in [SmallForce.HARRY, SmallForce.LAST_STAND]:
		return choice
	return choice + ("_won" if line["won"] else "_failed")


## The letter's sentence of a small force's `line`, with what it moved.
static func force_letter(line: Dictionary, place: Variant) -> Dictionary:
	return letter(line, MissiveLog.letter_words("small_force_" + of_force(line), {"place": place}))


static func __of_line(line: Dictionary) -> BattleView.Stake:
	var out := BattleView.Stake.new()
	out.moved = __moved(line)
	if line["kind"] == SmallForceFate.KIND:
		out.kind = of_force(line)
		return out
	if line["kind"] == BattleKingsRite.STEP:
		out.kind = String(line["rite"])
		out.man = String(line["man"])
		return out
	out.man = String(line["crown"])
	out.enemy = String(line["enemy"])
	if String(line["refused_by"]) != "":
		out.kind = "duel_refused" if line["refused_by"] == line["crown_side"] else "duel_declined"
	else:
		out.kind = "duel_won" if line["winner"] == line["crown_side"] else "duel_lost"
		out.fate = String(line["fate"])
	return out


## What `line` moved of the crown's, a message for each figure: a man or a regiment by name, those who
## moved alike by their number.
static func __moved(line: Dictionary) -> Array:
	var sums: Dictionary = {}   # kind -> {who: how much in all}
	for e: Dictionary in line["effects"]:
		var kind := String(e["kind"])
		if (kind in __SHARED or kind in __SINGLE) and __is_ours(line, e):
			var of_kind: Dictionary = sums.get_or_add(kind, {})
			of_kind[e["who"]] = int(of_kind.get(e["who"], 0)) + int(e["delta"])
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
					out.append(Msg.make("battle.moved." + kind, {"character": who, "delta_signed": delta} if kind == "prestige" \
						else {"regiment": who, "delta_signed": delta} if kind == "training" else {"delta_signed": delta}))
			else:
				out.append(__shared(kind, alike[delta], delta, String(line.get("rite", "")) in __COURT))
	return out


static func __shared(kind: String, who: Array, delta: int, at_court: bool) -> Dictionary:
	if who.size() == 1:
		return Msg.make("battle.moved." + kind, {"regiment" if kind == "morale" else "character": who[0], "delta_signed": delta})
	return Msg.make("battle.moved.%s" % ("councillors" if kind == "opinion" and at_court else kind + "_many"),
		{"n": who.size(), "delta_signed": delta})


## Whether effect `e` of `line` fell on the crown. A rite's all do, and a small force's but for the heart a
## night raid takes from the enemy. Of a duel's, the enemy has his champion's
## prestige and his own side's morale: a won fight lifts the winner's men and a lost one, like a call
## refused, lowers the loser's.
static func __is_ours(line: Dictionary, e: Dictionary) -> bool:
	if line["kind"] == SmallForceFate.KIND:
		return e["kind"] != "morale" or not line["won"]
	if line["kind"] != DUEL:
		return true
	if e["kind"] == "morale":
		var beaten: bool = line["refused_by"] == line["crown_side"] or (String(line["refused_by"]) == "" and line["winner"] != line["crown_side"])
		return (int(e["delta"]) < 0) == beaten
	return e["who"] != line["enemy"]
