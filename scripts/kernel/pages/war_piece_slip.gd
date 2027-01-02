class_name WarPieceSlip
extends RefCounted
## The slip a pointer resting on a WAR ROOM piece raises: the unit the piece stands for (one piece a
## unit; `lines` still lists several when given them)
## with its arm and heads, its defend and attack on the ground where it stands now (ArmyPower.power),
## its readiness and morale, and its supplies with the days they last ("Supplies 1,240 (≈ 18 days)")
## — and a supply line broken because its town lies ahead of it, its name in rubric
## (`SupplyLines.slip_words`). Pure and read-only; only the player's own regiments are pieces.


## What a regiment is where it stands now.
class Reading:
	extends RefCounted
	var label := ""
	var arm := ""
	var naval := false
	var heads := 0
	var fit := 0
	var defend := 0
	var attack := 0
	var readiness := 0   ## per mille
	var morale := 0
	var supplies := 0
	var days := -1       ## how long they last, -1 for a banner that eats nothing
	var broken := {}     ## the words of its broken supply line (SupplyLines.slip_words), {} while it holds


## One reading per regiment code, in the order given.
static func _reading(repo: DataRepository, state: GameState, codes: Array) -> Array[Reading]:
	var out: Array[Reading] = []
	for c: Variant in codes:
		var code := String(c)
		var reg := Units.row(repo, code, state)
		if reg == null:
			continue
		var st := Units.record_or_start(repo, state, code)
		if st == null:
			st = ArmySystem.starting_state(repo, reg)
		var use := ArmyStores.supply_use(repo, reg, state)
		var one := Reading.new()
		one.label = reg.label
		one.arm = Units.arm_of(repo, reg)
		one.naval = reg.is_naval
		one.heads = ArmySystem.living_count(repo, state, code)
		one.fit = ArmySystem.fit_count(repo, state, code)
		one.defend = ArmyPower.power(repo, state, code, "defend")
		one.attack = ArmyPower.power(repo, state, code, "attack")
		one.readiness = ArmySystem.bars_of(repo, state, code).x
		one.morale = st.morale
		one.supplies = st.supplies
		one.days = ArmyStores.days_in_hand(st.supplies, use) if use > 0 else -1
		one.broken = SupplyLines.slip_words(repo, state, code)
		out.append(one)
	return out


## The slip's lines (WarHoverSlip's kinds). One regiment: its name, then its
## arm and heads, its fighting figures, its readiness and morale, its stores.
## Several (a garrison): the garrison's name, then each regiment briefly.
static func _lines(repo: DataRepository, readings: Array[Reading], town := "") -> Array[SlipLine]:
	var out: Array[SlipLine] = []
	if readings.size() == 1:
		var r := readings[0]
		out.append(SlipLine.new(r.label, "title"))
		out.append(SlipLine.new(_strength(repo, r), "sub"))
		out.append(SlipLine.new(Msg.make("war.slip.fight", {"defend": Msg.num(r.defend), "attack": Msg.num(r.attack)})))
		out.append(SlipLine.new(_readiness(r)))
		out.append(SlipLine.new(_supplies_text(r)))
		var broken := r.broken
		if not broken.is_empty():   # its supply town ahead of it
			out.append(SlipLine.new(broken["title"], "rubric"))
			out.append(SlipLine.new(broken["text"]))
		return out
	var heads := 0
	for r in readings:
		heads += r.heads
	var known := repo.burgs.has(town) and repo.burgs[town].label != ""
	out.append(SlipLine.new(Msg.make("war.slip.garrison_of", {"town": town}) if known else Msg.make("war.slip.garrison"), "title"))
	out.append(SlipLine.new(Msg.make("war.slip.garrison_size", {"n": readings.size(), "men": Msg.num(heads)}), "sub"))
	for r in readings:
		out.append(SlipLine.rule())
		out.append(SlipLine.new(r.label, "rubric"))
		out.append(SlipLine.new(Msg.make("war.slip.strength_fight", {"strength": _strength(repo, r), "defend": Msg.num(r.defend),
			"attack": Msg.num(r.attack)})))
		out.append(SlipLine.new(Msg.make("words.list", {"parts": [_readiness(r), _supplies_text(r)]})))
		var broken := r.broken
		if not broken.is_empty():
			out.append(SlipLine.new(Msg.make("war.slip.broken", {"title": broken["title"], "why": broken["text"]})))
	return out


## "Supplies 1,240 (≈ 18 days)" (the bracket's spaces unbreakable, in the
## words); a banner that eats nothing, the bare figure. A message.
static func _supplies_text(r: Reading) -> Dictionary:
	var days := r.days
	if days >= 0:
		return Msg.make("war.slip.supplies_days", {"supplies": Msg.num(r.supplies), "n": days})
	return Msg.make("war.slip.supplies", {"supplies": Msg.num(r.supplies)})


## "Cavalry · 1,600 men (1,550 fit)"; a fleet counts its ships. A message.
static func _strength(repo: DataRepository, r: Reading) -> Dictionary:
	var arm := r.arm
	var words := {"arm_label": Arm.name_of(repo, arm),
		"heads": Msg.num(r.heads),
		"fit": Msg.make("war.slip.fit", {"fit": Msg.num(r.fit)}) if r.fit < r.heads else ""}
	return Msg.make("war.slip.ships", words) if r.naval else Msg.make("war.slip.men", words)


## "Readiness 81% · Morale 75", a message.
static func _readiness(r: Reading) -> Dictionary:
	@warning_ignore("integer_division")  # whole per cent
	return Msg.make("war.slip.readiness", {"pct": r.readiness / 10, "morale": r.morale})
