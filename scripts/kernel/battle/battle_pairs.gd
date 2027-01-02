class_name BattlePairs
extends RefCounted
## Block against block: who fights whom in a day, and what each fight costs. Every front unit fights
## the one it is set to face, or the one opposite; one with nobody to face strikes the nearest fight on the flank; the second
## line's shooters support the fight before them. Each fight has a draw of its own, so one part of
## the line never thins another's losses. Arithmetic only: BattleSystem draws, applies and reports.


## The day's fights in file order.
## `ready`: the units standing in their cells and free to fight. `attacking`: those of them on the
## attack, or who bring on the fight of their file (BattleTacticUse._closes_in); a fight with none of
## them in it is not fought. `shooting`: those that can shoot from
## the second line. `flanking`: code -> the foe it is ordered to strike on the flank, which waits
## while a foe stands opposite it or the target's sides are covered. `held`: those kept in reserve,
## who fight only a foe opposite, or one who finds nobody else before him.
static func _plan(battle: Battle, ready: Array[String], attacking: Array[String],
		shooting: Array[String], flanking := {}, held: Array[String] = []) -> Array[LinePair]:
	var att := __front(battle, "att", ready)
	var def := __front(battle, "def", ready)
	var aims := __aims(battle, att, def, held)
	var pairs := __facing(att, def, aims, aims.keys().filter(func(code: String) -> bool:
		return not code in held and BattleTacticUse._aim(battle, code) == aims[code]))
	if pairs.is_empty():
		var met := __nearest_two(__but(att, held), __but(def, held))
		if met == null:
			return pairs
		pairs.append(met)
	var used := {}
	for pair in pairs:
		for code in pair.members():
			used[code] = true
	for side: String in Battle.SIDES:
		for code: String in __in_cell_order(battle, side, ready):
			if used.has(code) or code in held:
				continue
			var cell := BattleLines.cell_of(battle, code)
			var file := cell.file
			var joined: LinePair = null
			var on_flank := true
			if flanking.has(code) and BattleLines.opposite(battle, code) == "":
				joined = __pair_of(pairs, side, String(flanking[code]))
				if joined != null and not BattleLines._open_side(battle, String(flanking[code])):
					joined = null
			elif cell.line == BattleCells.FRONT:
				joined = __nearest(pairs, file)
			elif code in shooting:
				joined = __fight_of(pairs, BattleTacticUse._aim(battle, code))
				if joined == null:
					joined = __nearest(pairs, file)
				on_flank = false
			if joined != null:
				(joined._flank(side) if on_flank else joined.shots(side)).append(code)
				used[code] = true
	return pairs.filter(func(pair: LinePair) -> bool:
		return pair.members().any(func(code: String) -> bool: return code in attacking))


## Whom each unit of the two fronts goes for, code -> foe: the one it is set to face, else the one opposite.
## A unit kept in reserve fights only the one opposite.
static func __aims(battle: Battle, att: Dictionary, def: Dictionary, held: Array[String]) -> Dictionary:
	var out := {}
	for own: Dictionary in [att, def]:
		var foes := def if is_same(own, att) else att
		for file: int in own:
			var code: String = own[file]
			var foe := "" if code in held else BattleTacticUse._aim(battle, code)
			if foe == "" or not foe in foes.values():
				foe = foes.get(file, "")
			if foe != "":
				out[code] = foe
	return out


## The fights of two fronts whose units go for `aims`: first any two that go for each other, then those of
## the `sent`, who are set to face a foe, then the others. Each fights the foe it goes for, or strikes him on
## the flank where he has a fight already.
static func __facing(att: Dictionary, def: Dictionary, aims: Dictionary, sent: Array) -> Array[LinePair]:
	var out: Array[LinePair] = []
	var ranked: Array = []
	for file: int in __files():
		for side: String in Battle.SIDES:
			var code := String((att if side == "att" else def).get(file, ""))
			if aims.has(code):
				ranked.append([0 if aims.get(aims[code], "") == code else (1 if code in sent else 2), ranked.size(), code, side, file])
	ranked.sort()
	for row: Array in ranked:
		var code: String = row[2]
		var foe: String = aims[code]
		if __fight_of(out, code) != null:
			continue
		var fight := __fight_of(out, foe)
		if fight != null:
			fight._flank(row[3]).append(code)
		else:
			out.append(LinePair._make(row[4], code if row[3] == "att" else foe, foe if row[3] == "att" else code))
	out.sort_custom(func(a: LinePair, b: LinePair) -> bool: return a.file < b.file)
	return out


## The fight `code` is in, null for none.
static func __fight_of(pairs: Array[LinePair], code: String) -> LinePair:
	for pair in pairs:
		if code in pair.fighters("att") or code in pair.fighters("def"):
			return pair
	return null


## The fights outside a line: each unit of `target_side` that is struck, by code, against all who
## strike it. `kind`: "storm" or "pursuit". `strikes`: nearest first; the first who is no
## shooter is the main foe, the others stand beside him, the shooters behind. `file` only numbers them.
static func _struck(kind: String, target_side: String, strikes: Array[BattleNews.Strike], shooters: Array[String]) -> Array[LinePair]:
	var side := "def" if target_side == "att" else "att"
	var by := {}
	for strike in strikes:
		(by.get_or_add(strike.on, []) as Array).append(strike.by)
	var targets: Array = by.keys()
	targets.sort()
	var out: Array[LinePair] = []
	for target: String in targets:
		var foes: Array = by[target]
		var hand: Array = foes.filter(func(code: String) -> bool: return not code in shooters)
		var main: String = foes[0] if hand.is_empty() else hand[0]
		var pair := LinePair._make(out.size(), main, target) if side == "att" else LinePair._make(out.size(), target, main)
		pair.kind = kind
		for code: String in foes:
			if code != main:
				(pair.shots(side) if code in shooters else pair._flank(side)).append(code)
		out.append(pair)
	return out


## `pair` fought out with its `roll` (0..999) and each member's strength (`powers`): a copy with
## its outcome.
## A unit of a line struck on the flank fights at its share in `flanked` (code -> per mille), or at
## `battle_flanked_permille` with none there; a shooter counts at
## `battle_reserve_permille`; everyone but the shooters loses at his side's rate of the tier.
static func _resolve(repo: DataRepository, pair: LinePair, powers: Dictionary, roll: int, flanked := {}) -> LinePair:
	var out := pair.clone() as LinePair
	var came := LinePair.Outcome.new()
	came.att_power = __power(repo, pair, "att", powers, flanked)
	came.def_power = __power(repo, pair, "def", powers, flanked)
	came.odds = BattleRounds.odds_permille(came.att_power, came.def_power)
	came.roll = roll
	came.eff = BattleRounds._eff_permille(came.odds, roll, int(repo.bal("battle_variance_permille")))
	var tier := BattleRounds._tier_of(repo, came.eff)
	for side: String in Battle.SIDES:
		for code: String in pair.fighters(side):
			came.loss_permille[code] = tier.loss_permille(side)
			came.morale[code] = tier.morale(side)
	came.tier = tier.tier
	came.wounded_share_permille = tier.wounded_share_permille
	out.outcome = came
	return out


static func __power(repo: DataRepository, pair: LinePair, side: String, powers: Dictionary, flanked: Dictionary) -> int:
	var other := "def" if side == "att" else "att"
	var total := int(powers.get(pair.main(side), 0))
	if pair.kind == "line" and not pair._flank(other).is_empty():
		@warning_ignore("integer_division")
		total = total * int(flanked.get(pair.main(side), int(repo.bal("battle_flanked_permille")))) / 1000
	for code in pair._flank(side):
		total += int(powers.get(code, 0))
	for code in pair.shots(side):
		@warning_ignore("integer_division")
		total += int(powers.get(code, 0)) * int(repo.bal("battle_reserve_permille")) / 1000
	return total


## The day's one outcome for the reports and the siege: the fights' `eff` and `odds`, each weighed
## by the fit men hand to hand in it, and the tier of that `eff`.
class __Verdict:
	var eff := 0
	var odds := 0
	var tier := ""


## `fit`: code -> men. Null with no fight, or with nobody fit in one.
static func _verdict(repo: DataRepository, resolved: Array[LinePair], fit: Dictionary) -> __Verdict:
	if resolved.is_empty():
		return null
	var out := __Verdict.new()
	var men := 0
	for pair in resolved:
		var here := 0
		for side: String in Battle.SIDES:
			for code in pair.fighters(side):
				here += int(fit.get(code, 0))
		out.eff += pair.outcome.eff * here
		out.odds += pair.outcome.odds * here
		men += here
	if men == 0:
		return null
	@warning_ignore("integer_division")
	out.eff /= men
	@warning_ignore("integer_division")
	out.odds /= men
	out.tier = BattleRounds._tier_of(repo, out.eff).tier
	return out


## The files from one end of the line to the other: the order fights are drawn in.
static func __files() -> Array[int]:
	var out := BattleCells._FILES.duplicate()
	out.sort()
	return out


## `side`'s ready front, file -> code.
static func __front(battle: Battle, side: String, ready: Array[String]) -> Dictionary:
	var out := {}
	for file: int in __files():
		var code := BattleLines.holder(battle, side, BattleCells.FRONT, file)
		if code in ready:
			out[file] = code
	return out


## `side`'s ready holders of a cell, front line first, each line by file.
static func __in_cell_order(battle: Battle, side: String, ready: Array[String]) -> Array[String]:
	var out: Array[String] = []
	for line: int in [BattleCells.FRONT, BattleCells.SECOND]:
		for file: int in __files():
			var code := BattleLines.holder(battle, side, line, file)
			if code in ready:
				out.append(code)
	return out


## The fight of two fronts no file of which is held by both: the two units nearest by file, so
## what is left of two lines never stands past one another. null when a front is empty.
static func __nearest_two(att: Dictionary, def: Dictionary) -> LinePair:
	var best: LinePair = null
	var least := 0
	for a: int in att:
		for d: int in def:
			if best == null or absi(a - d) < least:
				least = absi(a - d)
				best = LinePair._make(a, att[a], def[d])
	return best


## `front` without the units of `held`, or the whole of it when it has no others.
static func __but(front: Dictionary, held: Array[String]) -> Dictionary:
	var rest := {}
	for file: int in front:
		if not front[file] in held:
			rest[file] = front[file]
	return front if rest.is_empty() else rest


## The fight nearest to `file`, of two as near the lower.
static func __nearest(pairs: Array[LinePair], file: int) -> LinePair:
	var best := pairs[0]
	for pair in pairs:
		if absi(pair.file - file) < absi(best.file - file):
			best = pair
	return best


## The fight whose block opposite `side` is `target`, null when it stands in none.
static func __pair_of(pairs: Array[LinePair], side: String, target: String) -> LinePair:
	for pair in pairs:
		if pair._faced(side) == target:
			return pair
	return null
