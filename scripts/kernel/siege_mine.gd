class_name SiegeMine
extends RefCounted
## The mine under a besieged town's walls, either side's: the men who dig it, what it costs, and the danger
## in it. At most siege_mine_men_at_once men find room to dig; the work is Siege.mine, in man-days, and the
## walls fall when there is mine_man_days of it (data/battle/siege_tactics.csv: none for an open town, and none
## for a citadel, which no mine brings down). The crown pays for its mine as it is dug; a host, which carries no
## treasury, digs with its men alone. The defenders mend walls, not this. The breach itself is
## SiegeTactics.bombard's to write.
##
## Once a part of the way is dug the timbers may begin to give (EV-36, the row of phase BattleEventRule.SIEGE in
## data/battle/battle_events.csv): the king is asked if he is with the besiegers (`question`), otherwise the
## besiegers' commander answers by the same scores as in a battle. The day of the last look is kept
## (SiegeTunnel.checked), since the phase begins again after an answer.

const EVENT := "ev_36"
## The kind of the day's question to a king whose mine is about to give way.
const KIND := DayResolution.SIEGE_EVENT
## The kinds of the lines a mine's danger leaves in the siege's history (Siege.Line), by the choice's effect.
const LINES: Dictionary[String, String] = {"shore": "tunnel_shored", "reroute": "tunnel_rerouted",
	"continue": "tunnel_held", "stop": "tunnel_stopped"}
const COLLAPSED := "tunnel_collapsed"


# --- Digging -------------------------------------------------------------------------

## The man-days a mine under the works of `town` takes, 0 where none brings them down.
static func work_of(repo: DataRepository, state: GameState, town: String) -> int:
	return TownMilitia.works_rule(repo, state, town).mine_man_days


## Whether the mine of `rec` is under the walls.
static func ready(repo: DataRepository, state: GameState, rec: Siege) -> bool:
	var work := work_of(repo, state, rec.town)
	return work > 0 and rec.mine >= work


## Whether there is anything left to dig before the town of `rec`.
static func wanted(repo: DataRepository, state: GameState, rec: Siege) -> bool:
	return not rec.breach and rec.mine < work_of(repo, state, rec.town)


## How many of `men` find room to dig.
static func diggers(repo: DataRepository, men: int) -> int:
	return clampi(men, 0, int(repo.bal("siege_mine_men_at_once")))


## The days until `men` are under the walls of `rec`'s town; -1 when nobody digs.
static func days_left(repo: DataRepository, state: GameState, rec: Siege, men: int) -> int:
	var at_work := diggers(repo, men)
	return ceili(float(maxi(work_of(repo, state, rec.town) - rec.mine, 0)) / at_work) if at_work > 0 else -1


## How far the mine is, whole per cent.
static func percent(repo: DataRepository, state: GameState, rec: Siege) -> int:
	@warning_ignore("integer_division")
	return mini(rec.mine * 100 / maxi(work_of(repo, state, rec.town), 1), 100)


## Whether the besiegers of `rec` are the crown's, who pay for the mine and answer to the king.
static func __ours(repo: DataRepository, rec: Siege) -> bool:
	return rec.attacker == repo.resolve_realm("player_realm")


## The gold that a day's digging by `men` costs the crown: the mine's price by its share of the work.
static func gold_a_day(repo: DataRepository, state: GameState, rec: Siege, men: int) -> int:
	var to := mini(rec.mine + diggers(repo, men), work_of(repo, state, rec.town))
	return __price(repo, state, rec.town, to) - __price(repo, state, rec.town, rec.mine)


@warning_ignore("integer_division")  # whole gold
static func __price(repo: DataRepository, state: GameState, town: String, dug: int) -> int:
	return int(repo.bal("siege_mine_gold")) * dug / maxi(work_of(repo, state, town), 1)


## An enemy's plan `alloc` with the men who would find nothing to dig, or no room, at the blockade.
static func spare(repo: DataRepository, state: GameState, rec: Siege, alloc: Dictionary) -> Dictionary:
	var out := alloc.duplicate()
	var men := int(alloc.get(SiegeTactics.MINE, 0))
	var given_up: bool = rec.tunnel != null and __effect(repo, rec.tunnel.choice) == "stop"
	var dig := diggers(repo, men) if wanted(repo, state, rec) and not given_up else 0
	out[SiegeTactics.MINE] = dig
	out["blockade"] = int(alloc.get("blockade", 0)) + men - dig
	return out


## A day's digging for record `id` (SiegeSystem.siege_day, before the bombardment); none on the days the
## timbers are shored, and none that the crown cannot pay for.
static func dig(repo: DataRepository, state: GameState, id: String) -> void:
	var rec: Siege = state.sieges[id]
	var men := diggers(repo, SiegeTactics.men_for(repo, state, id, SiegeTactics.MINE))
	if men <= 0 or not wanted(repo, state, rec) or __shoring(repo, state, rec):
		return
	if __ours(repo, rec) and not __pay(repo, state, gold_a_day(repo, state, rec, men), Msg.make("world.reason.siege_mine", {"town": rec.town})):
		return
	rec = Siege.edit_of(state, id)
	rec.set_mine(mini(rec.mine + men, work_of(repo, state, rec.town)))


## Pays `gold` from the crown's treasury for `why`; false, nothing paid, when it holds less.
static func __pay(repo: DataRepository, state: GameState, gold: int, why: Dictionary) -> bool:
	if gold <= 0:
		return true
	return float(WorldFigures.value_of(repo, state, "metrics.treasury")) >= gold \
		and WorldLedger.apply(repo, state, "metrics.treasury", -float(gold), why, "siege_mine").moved()


## The timbers are being shored today, and nobody digs.
static func __shoring(repo: DataRepository, state: GameState, rec: Siege) -> bool:
	if rec.tunnel == null or __effect(repo, rec.tunnel.choice) != "shore":
		return false
	return state.absolute_day() < rec.tunnel.day + __row(repo, rec.tunnel.choice).duration_days


# --- The danger ----------------------------------------------------------------------

## The question the day waits on before its sieges are settled: the first siege, in the order of their ids,
## whose mine begins to give way with the king there. A commander answers for himself. {} for none.
static func question(repo: DataRepository, state: GameState) -> Dictionary:
	var ids := state.sieges.keys()
	ids.sort()
	var today := state.absolute_day()
	for id: String in ids:
		if __may_give(repo, state, id):
			var rec := Siege.edit_of(state, id)
			rec.write_tunnel().look(today)
			if state.rng.randi_range(0, 999) < repo.battle_events[EVENT].chance_permille:
				rec.write_tunnel().ask("siege-event:%s:%d" % [id, today], today)
				if not king_there(repo, state, rec):
					__answer(repo, state, id, commander_choice(repo, state, id))
		var tunnel := state.sieges[id].tunnel
		if tunnel != null and tunnel.waits():
			return {"token": tunnel.token, "kind": KIND, "siege": id, "selected": "",
				"choices": options(repo, state, id).filter(func(o: DecisionView.Option) -> bool: return o.legal)
					.map(func(o: DecisionView.Option) -> String: return o.id)}
	return {}


## Whether the mine of record `id` is looked at today: men dig it, far enough in, it has not been looked at
## yet, and the last alarm is cooldown_days old. Never where the data hold no such event.
static func __may_give(repo: DataRepository, state: GameState, id: String) -> bool:
	if not repo.battle_events.has(EVENT):
		return false
	var rec: Siege = state.sieges[id]
	var rule := repo.battle_events[EVENT]
	if rec.mine <= 0 or not wanted(repo, state, rec) or rec.has_agreed() or percent(repo, state, rec) < rule.threshold \
			or SiegeTactics.men_for(repo, state, id, SiegeTactics.MINE) <= 0 or SiegeOrders.commander(repo, state, rec.town) == "":
		return false
	return rec.tunnel == null or rec.tunnel.checked < state.absolute_day() \
		and (rec.tunnel.day < 0 or state.absolute_day() - rec.tunnel.day >= rule.cooldown_days)


## Whether the king is himself with the besiegers of `rec`, and answers for the mine.
static func king_there(repo: DataRepository, state: GameState, rec: Siege) -> bool:
	var at := MapManors.town_point_m(repo, rec.town)
	return __ours(repo, rec) \
		and KingSystem.attends_event(repo, state, {"att": rec.units, "place_x_m": at.x, "place_y_m": at.y})


static func __rows(repo: DataRepository) -> Array[BattleChoice]:
	var out: Array[BattleChoice] = []
	out.assign(repo.battle_event_choices.filter(func(row: BattleChoice) -> bool: return row.event_id == EVENT))
	return out


## The row of answer `choice`; null for none.
static func __row(repo: DataRepository, choice: String) -> BattleChoice:
	for row in __rows(repo):
		if row.choice_id == choice:
			return row
	return null


static func __effect(repo: DataRepository, choice: String) -> String:
	var row := __row(repo, choice)
	return row.effect if row != null else ""


## The answers to the danger in the mine of record `id`, each with its price and why it cannot be given.
static func options(repo: DataRepository, state: GameState, id: String) -> Array[DecisionView.Option]:
	var out: Array[DecisionView.Option] = []
	for row in __rows(repo):
		var option := DecisionView.Option.new()
		option.id = row.choice_id
		option.label = row.named()
		option.gold = row.gold
		option.effects_text = row.explained()
		option.reason = __unpaid(repo, state, state.sieges[id], row)
		option.legal = Msg.is_ok(option.reason)
		out.append(option)
	return out


## Why the besiegers of `rec` cannot pay for `row`; Msg.ok() when they can. The crown takes the timber from its
## civil goods, whole gold's worth.
static func __unpaid(repo: DataRepository, state: GameState, rec: Siege, row: BattleChoice) -> Dictionary:
	if not __ours(repo, rec):
		return Msg.ok()
	if row.gold > Purses.available_gold(state):
		return Msg.make("battle.choice.no_gold")
	if row.material_units > int(WorldFigures.value_of(repo, state, "metrics.grain")):
		return Msg.make("siege.mine.no_timber")
	return Msg.ok()


## What the besiegers' commander would do about the mine of record `id`.
static func commander_choice(repo: DataRepository, state: GameState, id: String) -> String:
	var lead := SiegeOrders.commander(repo, state, state.sieges[id].town)
	var character: Character = state.characters.get(UnitRoster.commander_of(state, lead)) as Character
	var morale := Units.record(state, lead).morale
	var best: BattleChoice = null
	for option in options(repo, state, id):
		var row := __row(repo, option.id)
		if option.legal and (best == null or BattleEvents.weight_of(row, character, morale) > BattleEvents.weight_of(best, character, morale)):
			best = row
	return best.choice_id


## The king's answer to `pending`.
static func choose(repo: DataRepository, state: GameState, pending: Dictionary, choice: String) -> DecisionReply:
	var id := String(pending.get("siege", ""))
	var rec: Siege = state.sieges.get(id)
	if rec == null or rec.tunnel == null or not rec.tunnel.waits() or rec.tunnel.token != pending.get("token", ""):
		return DecisionReply.new(DecisionReply.STALE)
	for option in options(repo, state, id):
		if option.id == choice:
			if not option.legal:
				return DecisionReply.new(DecisionReply.INVALID, option.reason)
			__answer(repo, state, id, choice)
			return DecisionReply.new()
	return DecisionReply.new(DecisionReply.INVALID)


## Does what `choice` says and writes it in the siege's history.
@warning_ignore("integer_division")  # whole man-days
static func __answer(repo: DataRepository, state: GameState, id: String, choice: String) -> void:
	var row := __row(repo, choice)
	var rec := Siege.edit_of(state, id)
	rec.write_tunnel().answer(choice)
	var kind := LINES[row.effect]
	var about := {"town": rec.town}
	match row.effect:
		"shore":
			__pay_shoring(repo, state, rec, row)
			about["days"] = row.duration_days
		"reroute":
			rec.set_mine(rec.mine - rec.mine * row.progress_loss / 100)
		"stop":
			__give_up(rec)
		"continue":
			if state.rng.randi_range(0, 999) < row.risk_permille:
				kind = COLLAPSED
				about["dead"] = __bury(repo, state, id)
				rec = Siege.edit_of(state, id)
				rec.set_mine(0)
	rec.add_lines([Siege.Line.of_tunnel(state.absolute_day(), kind, Msg.make(__told(kind), about))])


## What a line of a mine's danger says.
static func __told(kind: String) -> String:
	return {"tunnel_shored": "siege.history.tunnel_shored", "tunnel_rerouted": "siege.history.tunnel_rerouted",
		"tunnel_held": "siege.history.tunnel_held", "tunnel_stopped": "siege.history.tunnel_stopped",
		COLLAPSED: "siege.history.tunnel_collapsed"}[kind]


static func __pay_shoring(repo: DataRepository, state: GameState, rec: Siege, row: BattleChoice) -> void:
	var why := Msg.make("world.reason.siege_shoring", {"town": rec.town})
	if not __ours(repo, rec):
		return
	__pay(repo, state, row.gold, why)
	WorldLedger.apply(repo, state, "metrics.grain", -float(row.material_units), why, "siege_mine", true)


## The mine is left, and its men go to the blockade: the crown's by its standing plan, a host's as it plans.
static func __give_up(rec: Siege) -> void:
	rec.set_mine(0)
	var men := int(rec.alloc.get(SiegeTactics.MINE, 0))
	var plan := rec.alloc.duplicate()
	plan[SiegeTactics.MINE] = 0
	plan["blockade"] = int(plan.get("blockade", 0)) + men
	rec.set_plan(plan)


## The mine of record `id` falls in on the men in it, of the commander's own unit; how many it killed.
static func __bury(repo: DataRepository, state: GameState, id: String) -> int:
	var town: String = state.sieges[id].town
	var lead := SiegeOrders.commander(repo, state, town)
	var dead := mini(int(repo.bal("siege_mine_collapse_dead")), mini(ArmySystem.fit_count(repo, state, lead),
		diggers(repo, SiegeTactics.men_for(repo, state, id, SiegeTactics.MINE))))
	var moves: Array[MenMove.OfUnit] = [MenMove.OfUnit.new(lead, "fit", "dead", dead)]
	var out := MilitaryRoster.transfer_units(repo, state, "siege_mine:%s:%d" % [id, state.absolute_day()], moves,
		Msg.make("army.personnel.siege_mine", {"town": town}))
	return dead if out.is_ok() else 0


## The lines the danger left in the history of `rec` today, for the letters.
static func told_today(state: GameState, rec: Siege) -> Array[Siege.Line]:
	var out: Array[Siege.Line] = []
	out.assign(rec.history.filter(func(line: Siege.Line) -> bool:
		return line.day == state.absolute_day() and line.kind.begins_with("tunnel_")))
	return out
