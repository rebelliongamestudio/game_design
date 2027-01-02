class_name WarBeats
extends RefCounted
## The war beats the hosts leave behind them, each a branch of
## data/story/chapter_branches.csv that reads the war as it stands and puts one
## variant on the event queue, due at once. No random number.
##
##  _LOST_TOWN      as a town of the crown's falls to a host. The branch of its own name says as
##                 it opens which text tells of it, or none. Its scene is about the raider realm,
##                 so a town the rebels take brings none: the letters tell of it;
##  __FORAY_BRANCH   once a raiding host has left the crown's land for good
##                 (docs/design/PROLOGUE_ACTS.md §3.5), once a host;
##  __SPEARS_BRANCH  once every host of the invasion (RaidHost.INVASION) has
##                 crossed or is kept home, and one has crossed (§4, C0-28);
##  AFTER_BRANCH   in a later month, once every host that crossed is gone, or
##                 `war_aftermath_days` after __SPEARS_BRANCH if they are not
##                 (§4.1, C0-29);
##                 What the king had prepared is named in them: WarPreparation;
##  __CHEST_BRANCH   opened by the answers to AFTER_BRANCH's beats (§6b, twist 1).
##
## What the hosts did and lost is their own to remember (HostMemory).
## The days on which the beats themselves were laid are the story's own: EventState.war_told.

const _LOST_TOWN := "war_01"
## What every beat of the war begins with; EventSystem opens a due one after the council's chain beat is
## answered.
const _BEAT_PREFIX := "war_"
## The beats of a lost town, the second in the first's place (its branch) (a test holds chapter_events' war_*
## rows to this list and the branches': no dead war beat).
const _BEATS := [_LOST_TOWN, "war_01b"]
const __FORAY_BRANCH := "war_br_foray"
const __SPEARS_BRANCH := "war_br_spears"
const AFTER_BRANCH := "war_br_after"
const __CHEST_BRANCH := "war_br_chest"
## Every branch whose beats are the war's.
const _BRANCHES := [__FORAY_BRANCH, __SPEARS_BRANCH, AFTER_BRANCH, __CHEST_BRANCH]


## A town of the crown's lost to a host has its scene in the next council, unless one waits already or the same
## loss was paid for today (SiegeData.town_losses).
static func _hear_of_a_town(repo: DataRepository, state: GameState, news: TownFell) -> void:
	var ours := repo.resolve_realm("player_realm")
	if news.from != ours or state.land.realm_of_town(news.town) != ours or EnemyHost.is_rebels(state, news.host) \
			or TownTake.losses(state).any(func(paid: TownTake.Loss) -> bool: return paid.is_loss(news.town, news.host, news.day)) \
			or state.court.event_state.scheduled.any(func(beat: EventState.Beat) -> bool: return beat.event_id == _LOST_TOWN):
		return
	state.court.event_state_to_write()._schedule(_LOST_TOWN, state.tick)


## Once a day, after the day's battles and raids.
static func settle_day(repo: DataRepository, state: GameState) -> void:
	var heard := CouncilListener._of_battles(state)
	for h in HostMemory.note_battles(repo, state, heard.over, heard.left):
		RevoltClock._lose_heart(repo, state, h)
	for h: String in EnemyHost.hosts_in(repo, state, RaidHost.ROLE_RAIDER):
		if state.court.event_state.told_of(h) >= 0 or not _gone(repo, state, h):
			continue
		state.court.event_state_to_write()._tell_of(h, state.absolute_day())
		EventEffects.apply("branch:" + __FORAY_BRANCH, state, repo)
	__settle_invasion(repo, state)


## The invasion's two beats: the news that it has come, and what it left.
static func __settle_invasion(repo: DataRepository, state: GameState) -> void:
	var crossed: Array[String] = []
	for h: String in EnemyHost.hosts_in(repo, state, RaidHost.INVASION):
		if HostMemory.has_set_out(state, h):
			crossed.append(h)
		elif EnemyHost.of(state, h).kept_home == "":
			return
	if crossed.is_empty():
		return
	var today := state.absolute_day()
	var first := crossed[0]
	var told := state.court.event_state.told_of(first)
	if told < 0:
		state.court.event_state_to_write()._tell_of(first, today)
		EventEffects.apply("branch:" + __SPEARS_BRANCH, state, repo)
		return
	# the council hears that they have come before it hears how it ended
	if state.court.event_state._told_the_end_of(first) >= 0 or Calendar.absolute_day(state.tick, 1) <= told:
		return
	if today >= told + int(repo.bal("war_aftermath_days")) \
			or crossed.all(func(h: String) -> bool: return _gone(repo, state, h)):
		state.court.event_state_to_write()._tell_the_end_of(first, today)
		EventEffects.apply("branch:" + AFTER_BRANCH, state, repo)


## Whether a host that crossed the border is over: it has no man left to fight,
## or it is going home and no column of it fights or stands on the crown's land, or it is home and gathers
## to come again (EnemyMuster).
static func _gone(repo: DataRepository, state: GameState, host: String) -> bool:
	var mode: String = state.force.hosts[host].mode
	if mode == EnemyHost.MODE_ASSEMBLE:
		return HostMemory.has_set_out(state, host)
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
