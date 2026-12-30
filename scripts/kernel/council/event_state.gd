class_name EventState
extends StateRecord
## What the story remembers of itself: the beats that wait for their month, the facts it has set
## down, and what keeps an event from coming back. GameState.event_state, one record. A
## StateRecord (docs/architecture/KERNEL_INTERNALS.md §4).

const ALWAYS: Array[String] = ["cooldowns", "once", "pity", "scheduled", "flags", "last_action_tick"]
const SOMETIMES: Array[String] = ["reckoning", "last_day_beat"]
const NEVER := -99999  ## the month of an order that was never given


## A beat that opens in its month, or in the first after it that is free; or on a day (`due_day`).
class Beat:
	extends StateRecord

	const NO_LAST_DAY := -1

	const ALWAYS: Array[String] = ["event_id", "due_tick"]
	const SOMETIMES: Array[String] = ["note", "due_day"]

	var event_id := ""
	var due_tick := 0
	var note := {}  ## the message said before its scene; {} for none
	## The absolute day it opens on, at the latest where its row waits for something
	## (StoryEvent.awaits); NO_LAST_DAY for one that only waits; 0 for a beat of a month.
	var due_day := 0

	func _init(p_event_id := "", p_due_tick := 0, p_note := {}) -> void:
		event_id = p_event_id
		due_tick = p_due_tick
		note = p_note

	## Whether the council of month `tick` may open it. A beat with a day of its own never waits for a council.
	func is_due(tick: int) -> bool:
		return due_day == 0 and due_tick <= tick

	func _always() -> Array[String]:
		return ALWAYS

	func _sometimes() -> Array[String]:
		return SOMETIMES


## The month (a tick) the council reads the figures of, answered in time or not
## (bond_month, data/story/balance.csv).
class Reckoning extends StateRecord:
	const ALWAYS: Array[String] = ["tick", "figures"]
	var tick := 0
	## metric -> the realm's figure when that month opened.
	var figures: Dictionary[String, float] = {}

	func _always() -> Array[String]:
		return ALWAYS


var cooldowns: Dictionary[String, int] = {}  ## event -> the month until which it stays away
var once: Array[String] = []  ## the events that come once and have come
var pity := 0  ## the months since the last event
var scheduled: Array[Beat] = []  ## in the order they were laid
var flags: Array[String] = []  ## the facts the story has set down
var last_action_tick: Dictionary[String, int] = {}  ## order (or law) -> the month it was last given
var reckoning: Reckoning = null  ## null until its month has opened
var last_day_beat := 0  ## the absolute day on which a beat last opened by its day, 0 for none yet


func _always() -> Array[String]:
	return ALWAYS


func _sometimes() -> Array[String]:
	return SOMETIMES


func _new_part(_field: String) -> StateRecord:
	return Reckoning.new()


## Whether the king has answered the scene of the `once` event `event_id`; one that waits before him, or with
## the councillor who brings it, he has not.
static func has_heard(state: GameState, event_id: String) -> bool:
	return event_id in state.event_state.once and event_id != PendingEvent.id_of(state.pending_event)


func last_action(code: String) -> int:
	return last_action_tick.get(code, NEVER)


func schedule(event_id: String, due_tick: int, note := {}) -> void:
	touch()
	scheduled.append(Beat.new(event_id, due_tick, note))


## Lays a beat that opens `days` days from now, or with Beat.NO_LAST_DAY on the day that what it
## waits for holds.
func schedule_day(event_id: String, today: int, days: int) -> void:
	touch()
	var last := Beat.NO_LAST_DAY if days == Beat.NO_LAST_DAY else today + days
	var beat := Beat.new(event_id, Calendar.tick_of_day(maxi(last, today)))
	beat.due_day = last
	scheduled.append(beat)


func raise_flag(flag: String) -> void:
	touch()
	if not flag in flags:
		flags.append(flag)


func drop_flag(flag: String) -> void:
	touch()
	flags.erase(flag)


func note_action(code: String, tick: int) -> void:
	touch()
	last_action_tick[code] = tick


## The record to write.
static func edit_of(state: GameState) -> EventState:
	state.event_state = state.event_state.to_write() as EventState
	state.event_state.touch()
	return state.event_state
