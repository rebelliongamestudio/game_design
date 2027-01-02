class_name CourtData
extends SubjectData
## What the council keeps of a reign: the event that waits for his answer and what the story remembers of itself, his
## promises, the quarrel that waits for his ruling, the inquiry under way, whom he has heard this month, how the chapter's stories stand, what is
## remembered of his deeds, and who was caught skimming.

## The orders the king has promised, in the order he promised them.
var promises: Array[RoyalPromise] = []
## What the story remembers of itself. Never null.
var event_state := EventState.new()
## The event that waits before the king (EventSystem); null for none.
var pending_event: PendingEvent = null
## Two ministers fallen out over what the king did, until he rules (CouncilDebates); null for none.
var debate: CouncilDebate = null
## The one person the Spymaster is looking into (Inquiries); null for nobody.
var inquiry: Inquiry = null
## Who has been heard on the matters of the last month closed: the ministers one by one, or with `heard_all` the
## whole council.
var heard_ids: Array[String] = []
var heard_all := false
## The chapter's stories (ChapterArcs): arc_id -> ChapterArc. A story none of whose
## endings has begun to hold has no record.
var arcs: Dictionary[String, ChapterArc] = {}
## The phase of the council's help the king keeps whatever the month is (CouncilPhase), "" when it
## follows the months.
var council_phase_kept := ""
## Every time an audit caught a man skimming; their order says something for one man alone.
var caught: Array[CaughtSkim] = []
@export_group(_UNLESS_AT_REST)
## What the king did that no record dates, an arrest, an exile or a fact of the story (Deeds).
var deeds: Array[Change.Entry] = []
## What his councillors have said since of any deed of his (Remarks): a line is about the deed, its `source` who
## spoke, its reason the words.
var remarks: Array[Change.Entry] = []


func _new_part(field: String) -> StateRecord:
	match field:
		"event_state":
			return EventState.new()
		"pending_event":
			return PendingEvent.new()
	return CouncilDebate.new() if field == "debate" else Inquiry.new()


# --- The king's word ---------------------------------------------------------------

## The king promises.
func promise(given: RoyalPromise) -> void:
	_add(promises, given)


## The promise at `at` of the list is settled, kept or broken (RoyalPromise).
func settle_promise(at: int, how: String) -> RoyalPromise:
	var settled := _edit_at(promises, at) as RoyalPromise
	settled.status = how
	return settled


# --- What waits for an answer ------------------------------------------------------

## An event waits before the king.
func open_event(event: PendingEvent) -> void:
	pending_event = _noted(event) as PendingEvent


## None waits any more.
func close_event() -> void:
	touch()
	pending_event = null


## Two ministers fall out.
func open_debate(quarrel: CouncilDebate) -> void:
	debate = _noted(quarrel) as CouncilDebate


## Their quarrel is over.
func close_debate() -> void:
	touch()
	debate = null


## The Spymaster begins to look into somebody.
func begin_inquiry(into: Inquiry) -> void:
	inquiry = _noted(into) as Inquiry


## He looks into nobody any more.
func end_inquiry() -> void:
	touch()
	inquiry = null


# --- The council's month -----------------------------------------------------------

## The ministers `ids` have been heard; with `all`, the whole council.
func hear(ids: Array[String], all := false) -> void:
	touch()
	for id in ids:
		if not id in heard_ids:
			heard_ids.append(id)
	heard_all = heard_all or all


## A new month's matters: nobody has been heard on them.
func hear_anew() -> void:
	touch()
	heard_ids.clear()
	heard_all = false


## The king keeps to `phase`, or with "" to none.
func keep_phase(phase: String) -> void:
	touch()
	council_phase_kept = phase


# --- What is remembered ------------------------------------------------------------

## What the story remembers, to be written.
func event_state_to_write() -> EventState:
	event_state = _to_edit(event_state) as EventState
	return event_state


## The record of the story `arc`, to be written; made with the first.
func story(arc: String) -> ChapterArc:
	if not arcs.has(arc):
		_put(arcs, arc, ChapterArc.new())
	return _edit(arcs, arc) as ChapterArc


## The story `arc` has no record any more: nobody has told of it, and no ending of it has begun.
func forget_story(arc: String) -> void:
	_drop(arcs, arc)


## The king did what no record dates.
func note_deed(entry: Change.Entry) -> void:
	_add(deeds, entry)


## A councillor spoke of a deed of his.
func note_remark(entry: Change.Entry) -> void:
	_add(remarks, entry)


## A man was caught skimming.
func note_caught(once: CaughtSkim) -> void:
	_add(caught, once)


## The last remark was not heard, so it was never made.
func take_back_remark() -> void:
	touch()
	remarks.pop_back()


# --- Saving ------------------------------------------------------------------------

## The save has `{}` for an event, a debate or an inquiry there is none of, its stories plain, and who was caught by man.
func save_into(saved: Dictionary) -> void:
	super(saved)
	for field: String in ["pending_event", "debate", "inquiry"]:
		if get(field) == null:
			saved[field] = {}
	saved["arcs"] = save_table(arcs)
	saved["caught"] = SavedValues.encode_values(CaughtSkim._save(caught))


func load_from(saved: Dictionary) -> void:
	var own := saved.duplicate()
	own.erase("arcs")
	own.erase("caught")
	super(own)
	load_table(SavedValues.whole(saved.get("arcs", {})), arcs)
	CaughtSkim._load_saved(SavedValues.decode_values(saved.get("caught", {})), caught)
