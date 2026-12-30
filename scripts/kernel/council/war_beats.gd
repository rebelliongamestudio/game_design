class_name WarBeats
extends RefCounted
## The war beats the hosts leave behind them, each a branch of
## data/story/chapter_branches.csv that reads the war as it stands and puts one
## variant on the event queue, due at once. No random number.
##
##  LOST_TOWN      as a town of the crown's falls to a host. The branch of its own name says as
##                 it opens which text tells of it, or none. Its scene is about the raider realm,
##                 so a town the rebels take brings none: the letters tell of it;
##  FORAY_BRANCH   once a raiding host has left the crown's land for good
##                 (docs/design/PROLOGUE_ACTS.md §3.5), once a host;
##  SPEARS_BRANCH  once every host of the invasion (RaidHost.INVASION) has
##                 crossed or is kept home, and one has crossed (§4, C0-28);
##  AFTER_BRANCH   in a later month, once every host that crossed is gone, or
##                 `war_aftermath_days` after SPEARS_BRANCH if they are not
##                 (§4.1, C0-29);
##                 What the king had prepared is named in them: WarPreparation;
##  CHEST_BRANCH   opened by the answers to AFTER_BRANCH's beats (§6b, twist 1).
##
## Fields of the host's mind (HostMind, saved), each at rest until it happens:
## `field_lost_day` (the last day the host was beaten: it left the crown a battle's field, with
## enough of its men in it, EnemyAnswer.beaten_by),
## `field_held_by` (who led the crown's units that kept such a field: the ids of
## their commanders),
## `came_on_day` (the first day it fought, besieged or raided).
## The days on which the beats themselves were laid are the story's own: EventState.war_told.

const LOST_TOWN := "war_01"
## What every beat of the war begins with; EventSystem opens a due one after the council's chain beat is
## answered.
const BEAT_PREFIX := "war_"
## The beats of a lost town, the second in the first's place (its branch) (a test holds chapter_events' war_*
## rows to this list and the branches': no dead war beat).
const BEATS := [LOST_TOWN, "war_01b"]
const FORAY_BRANCH := "war_br_foray"
const SPEARS_BRANCH := "war_br_spears"
const AFTER_BRANCH := "war_br_after"
const CHEST_BRANCH := "war_br_chest"
## Every branch whose beats are the war's.
const BRANCHES := [FORAY_BRANCH, SPEARS_BRANCH, AFTER_BRANCH, CHEST_BRANCH]

## The modes in which a host has reached what it came for.
const __AT_WORK := [EnemyHost.MODE_SIEGE, EnemyHost.MODE_RAID, EnemyHost.MODE_HOLD]


## A town of the crown's lost to a host has its scene in the next council, unless one waits already or the same
## loss was paid for today (GameState.town_losses).
static func hear_of_a_town(repo: DataRepository, state: GameState, news: TownFell) -> void:
	if news.from != repo.resolve_realm("player_realm") or EnemyHost.is_rebels(state, news.host) \
			or state.town_losses.any(func(paid: TownTake.Loss) -> bool: return paid.is_loss(news.town, news.host, news.day)) \
			or state.court.event_state.scheduled.any(func(beat: EventState.Beat) -> bool: return beat.event_id == LOST_TOWN):
		return
	state.court.event_state_to_write().schedule(LOST_TOWN, state.tick)


## Once a day, after the day's battles and raids.
static func settle_day(repo: DataRepository, state: GameState) -> void:
	var heard := CouncilListener.of_battles(state)
	__note_what_they_did(state, heard.over)
	__note_lost_fields(repo, state, heard)
	for h: String in EnemyHost.hosts_in(repo, state, RaidHost.ROLE_RAIDER):
		if state.court.event_state.told_of(h) >= 0 or not gone(repo, state, h):
			continue
		state.court.event_state_to_write().tell_of(h, state.absolute_day())
		EventEffects.apply("branch:" + FORAY_BRANCH, state, repo)
	__settle_invasion(repo, state)


## The invasion's two beats: the news that it has come, and what it left.
static func __settle_invasion(repo: DataRepository, state: GameState) -> void:
	var crossed: Array[String] = []
	for h: String in EnemyHost.hosts_in(repo, state, RaidHost.INVASION):
		var record := EnemyHost.of(state, h)
		if record.mode != EnemyHost.MODE_ASSEMBLE or state.enemy.mind_of(h).returns > 0:
			crossed.append(h)
		elif record.kept_home == "":
			return
	if crossed.is_empty():
		return
	var today := state.absolute_day()
	var first := crossed[0]
	var told := state.court.event_state.told_of(first)
	if told < 0:
		state.court.event_state_to_write().tell_of(first, today)
		EventEffects.apply("branch:" + SPEARS_BRANCH, state, repo)
		return
	# the council hears that they have come before it hears how it ended
	if state.court.event_state.told_the_end_of(first) >= 0 or Calendar.absolute_day(state.tick, 1) <= told:
		return
	if today >= told + int(repo.bal("war_aftermath_days")) \
			or crossed.all(func(h: String) -> bool: return gone(repo, state, h)):
		state.court.event_state_to_write().tell_the_end_of(first, today)
		EventEffects.apply("branch:" + AFTER_BRANCH, state, repo)


## Marks the first day a host fought a battle ended today, besieged or raided.
static func __note_what_they_did(state: GameState, over: Array[BattleNews.Over]) -> void:
	var busy := {}
	for h: String in state.force.hosts:
		if state.force.hosts[h].mode in __AT_WORK:
			busy[h] = true
	for e in over:
		if e.rounds == 0:
			continue
		for side: String in Battle.SIDES:
			for code in e.units_of(side):
				busy[__host_of(state, code)] = true
	for h: String in busy:
		if state.force.hosts.has(h) and state.enemy.minds[h].came_on_day < 0:
			state.enemy.mind_to_write(h).came(state.absolute_day())


## Marks every host that lost a battle ended today: a column of it left the
## battle, routed or withdrawing, and the other side kept the field (__field_kept_by). Who kept it is
## noted for any such field, `field_lost_day` only for one the host was beaten on.
static func __note_lost_fields(repo: DataRepository, state: GameState, heard: CouncilListener.Heard) -> void:
	var ends: Dictionary[int, BattleNews.Over] = {}
	for e in heard.over:
		ends[e.battle_id] = e
	var lost := {}   # battle id -> host -> its columns that left it
	for gone in heard.left:
		var id := gone.battle_id
		var winner := __field_kept_by(ends[id]) if ends.has(id) else ""
		var h := __host_of(state, gone.code)
		if winner != "" and gone.side != winner and state.force.hosts.has(h):
			(lost.get_or_add(id, {}).get_or_add(h, []) as Array).append(gone.code)
	for id: int in lost:
		var leaders := __leaders(state, ends[id], __field_kept_by(ends[id]))
		var town_held: bool = ends[id].field.town != "" and __field_kept_by(ends[id]) == "def"
		for h: String in lost[id]:
			var mind := state.enemy.mind_to_write(h)
			mind.field_was_held_by(leaders)
			if EnemyAnswer.beaten_by(repo, state, h, id, lost[id][h]):
				mind.lost_field(state.absolute_day())
				if not town_held:   # a storm thrown back: the walls did that, not the king
					RevoltClock.lose_heart(repo, state, h)


## Who led the units of `side` that kept the field of the battle `end` closes:
## their commanders, in code order.
static func __leaders(state: GameState, end: BattleNews.Over, side: String) -> Array[String]:
	var out: Array[String] = []
	var left: Array = end.left.map(func(one: BattleNews.Leaver) -> String: return one.code)
	var codes := end.units_of(side).duplicate()
	codes.sort()
	for code in codes:
		var person := UnitRoster.commander_of(state, code)
		if not code in left and state.regiments.has(code) and person != "" and not person in out:
			out.append(person)
	return out


## The host the foe's unit `code` marches with, "" for any other unit.
static func __host_of(state: GameState, code: String) -> String:
	var foe: Regiment = state.foes.get(code)
	return foe.host if foe != null else ""


## The side that kept the field of the battle `end` closes (BattleRecord.side_that_kept), "" for neither.
static func __field_kept_by(end: BattleNews.Over) -> String:
	return BattleRecord.side_that_kept(end.rounds, end.winner, end.why == "withdrawn",
		BattleRecord.sides_that_stood(end))


## Whether a host that crossed the border is over: it has no man left to fight,
## or it is going home and no column of it fights or stands on the crown's land, or it is home and gathers
## to come again (EnemyMuster).
static func gone(repo: DataRepository, state: GameState, host: String) -> bool:
	var mode: String = state.force.hosts[host].mode
	if mode == EnemyHost.MODE_ASSEMBLE:
		return state.enemy.minds[host].returns > 0
	var live := ArmySystem.live_regiments(repo, state, host)
	if live.is_empty():
		return true
	if not mode in EnemyHost.HOMEWARD:
		return false
	var player := repo.resolve_realm("player_realm")
	for c: String in live:
		if Battle.of(state, c) != null or state.land.realm_of(ArmyTerrain.province_of(repo, state, Units.row(repo, c, state))) == player:
			return false
	return true
