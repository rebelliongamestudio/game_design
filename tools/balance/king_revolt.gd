extends RefCounted
## The revolt of a trial reign (tools/balance/king_play.gd): one that begins in a month of the trial's choosing,
## and what is written down of any.

const REBELS: Array[String] = ["char_lady_corina", "char_lord_edgar"]   ## each the lord of a landed house
const FAR := 65   ## how far each who rises goes (commitment)
const KingPlay := preload("res://tools/balance/king_play.gd")


## The Duke's party takes up arms today with the lords of REBELS in it, whatever the story has made of it.
## `nudge` moves its host as it moves the invader's (KingPlay.nudge). Who stands on which side that day:
## {rebels, crown: men fit to fight, invaders: host -> its men, lost: see `lost`}; {} where nobody rose.
static func rise(repo: DataRepository, state: GameState, nudge: int) -> Dictionary:
	if state.realm.revolt != null:
		return {}
	var faction: String = repo.factions.keys()[0]
	if not FactionSystem.stands(state, faction):
		state.realm.factions.erase(faction)   # the story has ended it, and with it the Duke's own story, which goes on now
		state.court.forget_story(faction)
		FactionSystem.found(repo, state, faction, "conspiracy", FAR, [])
	for who in REBELS:
		FactionSystem.join(state, faction, who, FAR, Msg.make("faction.reason.stronger"))
	if not Revolts._open(repo, state, faction):
		return {}
	if nudge > 0:
		KingPlay.move_columns(repo, state, state.realm.revolt.host, nudge)
	var invaders := {}
	for host in EnemyHost.host_codes(state):
		if host != state.realm.revolt.host:
			invaders[host] = __fit(repo, state, ArmySystem.live_regiments(repo, state, host))
	return {"rebels": __fit(repo, state, ArmySystem.live_regiments(repo, state, state.realm.revolt.host)),
		"crown": __fit(repo, state, state.force.regiments.keys()), "invaders": invaders, "lost": lost(repo, state)}


## The crown's towns a foe holds today and the crown's gold: {day, gold, towns: town -> its garrison's fit men}.
static func lost(repo: DataRepository, state: GameState) -> Dictionary:
	var player := repo.resolve_realm("player_realm")
	var towns := {}
	for town: String in state.land.occupied_towns():
		if state.land.occupation_of(town).from == player:
			towns[town] = SiegeSystem.garrison_fit(repo, state, town)
	return {"day": state.absolute_day(), "gold": int(state.realm.treasury), "towns": towns}


## The reign's revolt, whoever began it: {day, seat, houses: in arms still, verdict ("" while it is fought), why: the code of
## the reason, ended: the day, left: the days the realm still waits for the king}; {} for none.
static func record(repo: DataRepository, state: GameState) -> Dictionary:
	var war := state.realm.revolt
	if war == null:
		return {}
	var open := war.is_open()
	return {"day": war.day, "seat": war.seat, "houses": war.houses.size(), "verdict": war.verdict,
		"why": "" if open else Msg.key_of(war.reason), "ended": 0 if open else war.ended_day,
		"left": RevoltClock._days_left(repo, state) if open else 0}


static func __fit(repo: DataRepository, state: GameState, codes: Array) -> int:
	return codes.reduce(func(sum: int, code: String) -> int: return sum + ArmySystem.fit_count(repo, state, code), 0)
