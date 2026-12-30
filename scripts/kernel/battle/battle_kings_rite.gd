class_name BattleKingsRite
extends RefCounted
## The king's rite before a field battle (docs/design/BATTLE_PARLEY.md §5.3): the one thing done for the
## crown's men once the champions have had their step. The player chooses it, and the commander of the
## crown's side performs it in the king's name. BattleParley offers it and hands the answer on. It draws
## nothing. The rules above `perform` are pure reads.

const STEP := "rite"

## The answers: "raise:<person>" to banneret, to pray with the men, to unfurl the
## royal banner, to strike at once, or none.
const RAISE := "raise:"
const PRAY := "pray"
const BANNER := "banner"
const STRIKE := "strike"
const PASS := "pass"

## What the strength a strike took from the enemy is marked by (Battle.Modifier.token).
const __STRUCK := ":struck"
## The line of a battle lost under the banner, a rite's line by its `rite`.
const _BANNER_LOST := "banner_lost"


## The rite's step of a parley, with the answers the player may give. The enemy has none.
static func _decision(repo: DataRepository, state: GameState, battle: Battle) -> BattleRite.Choice:
	var out := BattleRite.Choice.new()
	out.token = "parley:%d:%d:%s" % [battle.id, state.absolute_day(), STEP]
	out.kind = BattleParley.KIND
	out.battle_id = battle.id
	out.step = STEP
	for man: String in _may_be_raised(repo, state, battle):
		out.choices.append(RAISE + man)
	out.choices.append_array([PRAY, BANNER])
	if Msg.is_ok(strike_refusal(repo, state, battle)):
		out.choices.append(STRIKE)
	out.choices.append(PASS)
	return out


## The crown's men in the battle who may be raised to banneret, sorted by id: a man may once in his life,
## and the commander who performs the rite raises others, never himself.
static func _may_be_raised(repo: DataRepository, state: GameState, battle: Battle) -> Array[String]:
	var crown := BattleParley.crown_side(state, battle)
	var performer := BattleEnvoys.speaker(repo, state, battle, crown)
	return BattleParley.champions(repo, state, battle, crown).filter(
		func(id: String) -> bool: return id != performer and not (state.people.characters[id] as Character).is_banneret())


## Msg.ok() when `man` may be raised to banneret, else why not.
static func _raise_refusal(repo: DataRepository, state: GameState, battle: Battle, man: String) -> Dictionary:
	if man == BattleEnvoys.speaker(repo, state, battle, BattleParley.crown_side(state, battle)):
		return Msg.make("battle.rite.refused.raise_self")
	return Msg.ok() if _may_be_raised(repo, state, battle).has(man) else Msg.make("battle.duel.champion_gone")


## Msg.ok() when the crown may strike at once, else why not: its realm is honour bound, or its laws or
## an agreement bar the attack.
static func strike_refusal(repo: DataRepository, state: GameState, battle: Battle) -> Dictionary:
	if DevelopmentSystem.flag(repo, state, repo.resolve_realm("player_realm"), "honour_bound"):
		return Msg.make("battle.rite.refused.honour_bound")
	if not "attack" in BattleRules.legal_actions(repo, state, battle.id, BattleParley.crown_side(state, battle)):
		return Msg.make("battle.reason.attack_barred")
	return Msg.ok()


## The other noble commanders on the field who mind that `man` is raised: those of as much
## prestige as he has, or more, and not of his house.
static func slighted(repo: DataRepository, state: GameState, battle: Battle, man: String) -> Array[String]:
	var raised: Character = state.people.characters[man]
	return BattleParley.champions(repo, state, battle, BattleParley.crown_side(state, battle)).filter(func(id: String) -> bool:
		var other: Character = state.people.characters[id]
		return id != man and other.family_name != raised.family_name \
			and int(other.attributes.get("prestige", 50)) >= int(raised.attributes.get("prestige", 50)))


## The morale a prayer gives each of the crown's units, with what a pious realm adds to it.
static func prayer_morale(repo: DataRepository, state: GameState) -> int:
	return int(repo.bal("rite_pray_morale")) + pious_morale(repo, state)


## What a prayer's morale gains where the church thinks well of the crown, 0 elsewhere.
static func pious_morale(repo: DataRepository, state: GameState) -> int:
	var pious := float(state.metrics.get("church_opinion", 0.0)) >= repo.bal("rite_pray_pious_min")
	return int(repo.bal("rite_pray_pious_morale")) if pious else 0


## Whether the crown struck at once and the enemy has not yet fought the round he is unready for: he
## has no morning left in which to draw off (EnemyAnswer).
static func _struck(state: GameState, battle: Battle) -> bool:
	return battle.happenings.event_modifiers.any(func(m: Battle.Modifier) -> bool:
		return m.token.ends_with(__STRUCK) and m.until_day >= state.absolute_day())


## The player's `choice` in `asked`, carried out: the day's line of it, with what it moved, as the
## battle's report and the letter have it; null when nothing is done.
static func _perform(repo: DataRepository, state: GameState, battle: Battle, asked: BattleRite.Choice, choice: String) -> BattleNews.Rite:
	if choice == PASS:
		return null
	var effects: Array[BattleRite.Moved] = []
	var man := choice.trim_prefix(RAISE) if choice.begins_with(RAISE) else ""
	if man != "":
		__raise(repo, state, battle, man, effects)
	elif choice == PRAY:
		__pray(repo, state, battle, asked.token, effects)
	elif choice == BANNER:
		__unfurl(repo, state, battle, effects)
	elif choice == STRIKE:
		__strike(repo, state, battle, asked.token, effects)
	var done := BattleRite.KingsRite.new()
	done.kind = "raise" if man != "" else choice
	done.man = man
	done.effects = BattleRite.Moved.copies_of(effects)
	battle.talk.rites.king = done
	var line := __line(state, battle, asked.token, done.kind, man, effects)
	BattleReport._note(battle, [line])
	return line


static func __line(state: GameState, battle: Battle, token: String, rite: String, man: String, effects: Array[BattleRite.Moved]) -> BattleNews.Rite:
	var line := BattleNews.Rite.new(STEP, battle.id, BattleNews.Field.of(battle))
	line.token = token
	line.crown_side = BattleParley.crown_side(state, battle)
	line.rite = rite
	line.man = man
	line.effects = effects
	return line


## Whether the royal banner flies over the crown's men in `battle`.
static func _banner_flies(battle: Battle) -> bool:
	return battle.talk.rites != null and battle.talk.rites.king != null and battle.talk.rites.king.kind == BANNER


## What is left of a fall of `code`'s morale in `battle`, per mille: the crown's men lose heart more slowly
## while the royal banner flies.
static func _morale_decay_permille(repo: DataRepository, state: GameState, battle: Battle, code: String) -> int:
	return int(repo.bal("rite_banner_decay_permille")) if _banner_flies(battle) and state.regiments.has(code) else 1000


## The end of `battle`, won by `winner` ("" for nobody): what the king pays for a field lost under his
## banner, as the day's line of it; [] when it did not fly or the field was not lost. The winner's units
## tell whose the field is: a beaten side may have none left.
static func _settle_banner(repo: DataRepository, state: GameState, battle: Battle, winner: String) -> Array[BattleNews]:
	if not _banner_flies(battle) or winner == "" \
			or battle.side(winner).counted().any(func(code: String) -> bool: return state.regiments.has(code)):
		return []
	var effects: Array[BattleRite.Moved] = []
	var token := "banner:%d" % battle.id
	var price := CourtPrice.new()
	price.legitimacy = -int(repo.bal("rite_banner_lost_legitimacy"))
	price.every = -int(repo.bal("rite_banner_lost_opinion"))
	BattleParley._charge_court(repo, state, token, Msg.make("battle.reason.rite_banner_lost"), price, effects)
	var line := __line(state, battle, token, _BANNER_LOST, "", effects)
	line.crown_side = BattleParley.other_side(winner)
	return [line]


## `gone` is folded into `survivor`: the rite done there stands for both, and a banner that flew
## over either flies over the whole line.
static func _fold(survivor: Battle, gone: Battle) -> void:
	if gone.talk.rites == null or gone.talk.rites.king == null:
		return
	if survivor.talk.rites.king == null or _banner_flies(gone):
		survivor.talk.rites.king = gone.talk.rites.king.clone() as BattleRite.KingsRite


## The tails are cut from the man's pennon: his regard and his house's, his prestige, his unit's
## heart, and the envy of those who stand as high.
static func __raise(repo: DataRepository, state: GameState, battle: Battle, man: String, effects: Array[BattleRite.Moved]) -> void:
	var c := Character.edit_of(state, man)
	var crown := BattleParley.crown_side(state, battle)
	var envious := slighted(repo, state, battle, man)
	var raised := Msg.make("battle.reason.rite_raised", {"character": man})
	c.raise_to_banneret()
	BattleParley._move_opinion(state, man, int(repo.bal("rite_raise_opinion")), raised, effects)
	for id: String in FamilyLosses.kin(repo, state, c.family_name):
		if id != man and id != "you":
			BattleParley._move_opinion(state, id, int(repo.bal("rite_raise_house_opinion")), raised, effects)
	var prestige := int(repo.bal("rite_raise_prestige"))
	c.change_attribute("prestige", prestige, raised, state.tick)
	effects.append(BattleRite.Moved.of(BattleRite.Moved.PRESTIGE, man, prestige, raised))
	BattleParley._move_morale(state, [BattleParley.unit_of(state, battle, crown, man)], int(repo.bal("rite_raise_morale")), raised, effects)
	var passed := Msg.make("battle.reason.rite_slighted", {"character": man})
	for id: String in envious:
		BattleParley._move_opinion(state, id, -int(repo.bal("rite_raise_slight_opinion")), passed, effects)


## The men kneel and pray: they and the church take heart from it, and the enemy has the first blow.
static func __pray(repo: DataRepository, state: GameState, battle: Battle, token: String, effects: Array[BattleRite.Moved]) -> void:
	var crown := BattleParley.crown_side(state, battle)
	var prayed := Msg.make("battle.reason.rite_prayed")
	BattleParley._move_morale(state, battle.side(crown).codes(), prayer_morale(repo, state), prayed, effects)
	var church := WorldLedger.apply(repo, state, "metrics.church_opinion", repo.bal("rite_pray_church"), prayed, token)
	if church.moved():
		effects.append(BattleRite.Moved.of(BattleRite.Moved.CHURCH, repo.resolve_realm("player_realm"), roundi(church.delta), prayed))
	__first_round(repo, state, battle, token, int(repo.bal("rite_pray_foe_permille")), Msg.make("battle.reason.rite_first_blow"))


## The royal banner goes up: every man takes heart, and loses it more slowly to the end
## of the battle (_morale_decay_permille). The price is due if the field is lost (_settle_banner).
static func __unfurl(repo: DataRepository, state: GameState, battle: Battle, effects: Array[BattleRite.Moved]) -> void:
	BattleParley._move_morale(state, battle.side(BattleParley.crown_side(state, battle)).codes(),
		int(repo.bal("rite_banner_morale")), Msg.make("battle.reason.rite_banner"), effects)


## The word is given before the heralds are back: the enemy is unready, his hosts never talk
## with the crown again, and the honour of it is the crown's to lose.
static func __strike(repo: DataRepository, state: GameState, battle: Battle, token: String, effects: Array[BattleRite.Moved]) -> void:
	var crown := BattleParley.crown_side(state, battle)
	var reason := Msg.make("battle.reason.rite_struck")
	battle.side(crown).order = Battle.Order.new("attack", reason)
	__first_round(repo, state, battle, token + __STRUCK, int(repo.bal("rite_strike_foe_permille")), reason)
	var price := CourtPrice.new()
	price.legitimacy = -int(repo.bal("rite_strike_legitimacy"))
	price.upright = -int(repo.bal("rite_strike_upright_opinion"))
	BattleParley._charge_court(repo, state, token, reason, price, effects)
	var realm := repo.resolve_realm("player_realm")
	var chivalry := DevelopmentSystem.move(repo, state, realm, "chivalry", -int(repo.bal("rite_strike_chivalry")), reason)
	if chivalry != null:
		effects.append(BattleRite.Moved.of(BattleRite.Moved.CHIVALRY, realm, int(chivalry.delta), reason))
	for code: String in battle.side(BattleParley.other_side(crown)).units:
		var row: Regiment = state.foes.get(code)
		if row != null and state.force.hosts.has(row.host):
			state.force.host_to_write(row.host).hold_talks_until(EnemyHost.FOR_GOOD)


## Each enemy unit on the field fights the first round at `permille` of its strength: that round is
## fought on the day the lines close, and each day they wait beyond it moves the effect (_still_to_fight).
static func __first_round(repo: DataRepository, state: GameState, battle: Battle, token: String, permille: int, reason: Dictionary) -> void:
	for code: String in battle.side(BattleParley.other_side(BattleParley.crown_side(state, battle))).codes():
		var modifier := Battle.Modifier.new()
		modifier.token = token
		modifier.unit = code
		modifier.until_day = state.absolute_day() + int(repo.bal("battle_standoff_days"))
		modifier.permille = permille
		modifier.reason = reason
		battle.happenings.event_modifiers.append(modifier)


## A day of `battle` ends without a fight: what a rite did to the first round lasts to the next day,
## as long as that round is still to come.
static func _still_to_fight(state: GameState, battle: Battle) -> void:
	if battle.rounds > 0:
		return
	for modifier in battle.happenings.event_modifiers:
		if modifier.token.trim_suffix(__STRUCK).ends_with(":" + STEP):
			modifier.until_day = maxi(modifier.until_day, state.absolute_day() + 1)
