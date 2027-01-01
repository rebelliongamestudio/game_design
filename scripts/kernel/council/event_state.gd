class_name EventState
extends StateRecord
## What the story remembers of itself: the beats that wait for their month, the facts it has set
## down, and what keeps an event from coming back. CourtData.event_state, one record. A
## StateRecord (docs/architecture/KERNEL_INTERNALS.md §4).

const _NEVER := -99999  ## the month of an order that was never given


## A beat that opens in its month, or in the first after it that is free; or on a day (`due_day`).
class Beat:
	extends StateRecord

	const _NO_LAST_DAY := -1


	var event_id := ""
	var due_tick := 0
	@export_group(_UNLESS_AT_REST)
	var note := {}  ## the message said before its scene; {} for none
	## The absolute day it opens on, at the latest where its row waits for something
	## (StoryEvent.awaits); _NO_LAST_DAY for one that only waits; 0 for a beat of a month.
	var due_day := 0

	func _init(p_event_id := "", p_due_tick := 0, p_note := {}) -> void:
		event_id = p_event_id
		due_tick = p_due_tick
		note = p_note

	## Whether the council of month `tick` may open it. A beat with a day of its own never waits for a council.
	func _is_due(tick: int) -> bool:
		return due_day == 0 and due_tick <= tick


## The month (a tick) the council reads the figures of, answered in time or not
## (bond_month, data/story/balance.csv).
class Reckoning extends StateRecord:
	var tick := 0
	## metric -> the realm's figure when that month opened.
	var figures: Dictionary[String, float] = {}

## What the council has been told of a host at war with the crown (WarBeats): the days on which its beats were laid, -1
## until they are. The invasion's stand under the first host of it that crossed.
class WarTold extends StateRecord:
	@export_group(_UNLESS_AT_REST)
	var beat_day := -1   ## that it has come, or of a foray that it has gone
	var after_day := -1  ## how it ended


var cooldowns: Dictionary[String, int] = {}  ## event -> the month until which it stays away
var once: Array[String] = []  ## the events that come once and have come
var pity := 0  ## the months since the last event of the random pool
var scheduled: Array[Beat] = []  ## in the order they were laid
var flags: Array[String] = []  ## the facts the story has set down
var last_action_tick: Dictionary[String, int] = {}  ## order (or law) -> the month it was last given
@export_group(_UNLESS_AT_REST)
var reckoning: Reckoning = null  ## null until its month has opened
var last_day_beat := 0  ## the absolute day on which a beat last opened by its day, 0 for none yet
var war_told: Dictionary[String, WarTold] = {}  ## host -> what the council has been told of it


func _new_part(_field: String) -> StateRecord:
	return Reckoning.new()


## Whether the king has answered the scene of the `once` event `event_id`; one that waits before him, or with
## the councillor who brings it, he has not.
static func has_heard(state: GameState, event_id: String) -> bool:
	return event_id in state.court.event_state.once and event_id != PendingEvent.id_of(state.court.pending_event)


## Whether the story has set down the fact `flag`.
static func has_flag(state: GameState, flag: String) -> bool:
	return flag in state.court.event_state.flags


## The story sets down the fact `flag`.
static func set_down(state: GameState, flag: String) -> void:
	state.court.event_state_to_write()._raise_flag(flag)


## The order `code` was given this month.
static func note_order(state: GameState, code: String) -> void:
	state.court.event_state_to_write()._note_action(code, state.tick)


## When each order was last given: its code -> the month. A copy.
static func orders_given(state: GameState) -> Dictionary[String, int]:
	return state.court.event_state.last_action_tick.duplicate()


## How many beats wait for their month or their day.
static func beats_waiting(state: GameState) -> int:
	return state.court.event_state.scheduled.size()


## The day the beat of `host` was laid, -1 while there has been none.
func told_of(host: String) -> int:
	return war_told[host].beat_day if war_told.has(host) else -1


## The day the beat of how it ended was laid, -1 while there has been none.
func _told_the_end_of(host: String) -> int:
	return war_told[host].after_day if war_told.has(host) else -1


func _tell_of(host: String, day: int) -> void:
	__war_told(host).beat_day = day


func _tell_the_end_of(host: String, day: int) -> void:
	__war_told(host).after_day = day


func __war_told(host: String) -> WarTold:
	touch()
	if not war_told.has(host):
		war_told[host] = WarTold.new()
	war_told[host].touch()
	return war_told[host]


func _last_action(code: String) -> int:
	return last_action_tick.get(code, _NEVER)


func _schedule(event_id: String, due_tick: int, note := {}) -> void:
	touch()
	scheduled.append(Beat.new(event_id, due_tick, note))


## Lays a beat that opens `days` days from now, or with Beat._NO_LAST_DAY on the day that what it
## waits for holds.
func _schedule_day(event_id: String, today: int, days: int) -> void:
	touch()
	var last := Beat._NO_LAST_DAY if days == Beat._NO_LAST_DAY else today + days
	var beat := Beat.new(event_id, Calendar.tick_of_day(maxi(last, today)))
	beat.due_day = last
	scheduled.append(beat)


func _raise_flag(flag: String) -> void:
	touch()
	if not flag in flags:
		flags.append(flag)


func _drop_flag(flag: String) -> void:
	touch()
	flags.erase(flag)


func _note_action(code: String, tick: int) -> void:
	touch()
	last_action_tick[code] = tick

