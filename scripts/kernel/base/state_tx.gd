class_name StateTx
extends RefCounted
## The one way to change GameState all-or-nothing
## (docs/architecture/KERNEL_INTERNALS.md §5).
##
##     var tx := StateTx.begin(state)
##     var work := tx.work            # change this, never `state`
##     if refused: return refusal     # not committed: `state` is as it was
##     tx.commit(["military_events", "metrics"])
##
## `work` is GameState.copy: its own dictionaries, and its own tables of the records it shares
## with the live state. A shared record is never written: a writer takes its own through
## StateRecord.edit. So letting `work` go undoes everything, and a commit puts work's fields
## in the live state's place. `work` also shares the live state's StateCache: every bucket is
## keyed by what it reads (or by the state object), so what `work` built is right or
## unreachable whatever the end. A transaction may begin on another's `work` (nesting): its
## commit changes that work alone.
##
## A what-if run that is never meant to commit takes trial().

var live: GameState
var work: GameState
var __done := false
## The live state's `commits` as this one began.
var __at := 0
## The `revision` of each of its subjects then.
var __subjects_at: Array[int] = []
## With StateRecord.on_shared_write: each shared record -> its fingerprint as the transaction began.
var __began: Dictionary = {}


static func begin(state: GameState) -> StateTx:
	var tx := StateTx.new()
	tx.live = state
	tx.__at = state.commits
	tx.work = state.copy()
	for subject in tx.work.subjects():
		tx.__subjects_at.append(subject.revision)
	tx.work.cache = state.cache   # warm reads; kept whatever the end (StateCache)
	if StateRecord.on_shared_write.is_valid():
		for record: StateRecord in state.held_records():
			tx.__began[record] = record.fingerprint()
	return tx


## An independent copy for a what-if run that is never committed.
static func trial(state: GameState) -> GameState:
	return state.copy()


## Put `fields` of `work`, every record it wrote, and whole each subject (SubjectData) it wrote, into the
## live state. A transaction commits once. Where news was posted in `work`, whoever it woke may have written fields that
## `fields` does not name: then everything that changed is brought (changed_fields).
## `by_hand`: fields the caller carries over himself, and why. With StateRecord.on_shared_write set
## (the test suite) any other that changed and is not named is reported: it would be lost.
func commit(fields: Array, by_hand: Array = []) -> void:
	assert(not __done, "StateTx: committed twice")
	__end()
	if live.commits != __at:
		# its work was copied before the other's writes and would undo them
		push_error("StateTx: another transaction on the same state was committed since this one began")
	live.commits += 1
	if work.news_posts > 0:
		fields = fields + changed_fields().filter(func(field: String) -> bool: return not field in fields)
		live.news_posts += work.news_posts   # it may be the work of another transaction itself
		if not by_hand.is_empty() and StateRecord.on_shared_write.is_valid():
			StateRecord.report_shared_write("StateTx: news was posted in a work whose %s the caller carries over by hand: " % ", ".join(by_hand)
				+ "whoever is woken may write there too, so settle first who brings it back")
	elif StateRecord.on_shared_write.is_valid():
		for field in changed_fields():
			if not field in fields and not field in by_hand:
				StateRecord.report_shared_write("StateTx: %s was written in the work and is not named in the commit: it is lost" % field)
	for field: String in fields:
		assert(not live.get(field) is SubjectData, "StateTx: %s is a subject, brought below without its being named" % field)
		live.set(field, work.get(field))
	for field in GameState.RECORDS:
		if work.get(field) != live.get(field):   # compared record by record, by identity
			live.set(field, work.get(field))
			if field == "military_cohorts":
				live.military_index = work.military_index   # built on the table that moved
			elif field == "hazards":
				live.hazards_rev += maxi(work.hazards_rev, 1)   # what is kept by cell was made of the table before
	var into := live.subjects()
	var of := work.subjects()
	for i in into.size():
		if of[i].revision != __subjects_at[i]:   # what was written in the live one meanwhile stays, where the work wrote nothing
			into[i].take_over(of[i])


## The saved fields, tables of records and subjects aside, that stand otherwise in `work` than in the live state, found by looking
## and not by anybody's word. Compares the whole state, a few milliseconds: asked where news was posted.
func changed_fields() -> Array[String]:
	var out: Array[String] = []
	for p: Dictionary in live.get_property_list():
		var name: String = p["name"]
		if not (p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE) or name in GameState.UNSAVED or name in GameState.RECORDS \
				or live.get(name) is SubjectData:   # what a subject keeps is brought whole
			continue
		if name in GameState.OBJECTS:
			if __print_of(live.get(name)) != __print_of(work.get(name)):
				out.append(name)
		elif live.get(name) != work.get(name):
			out.append(name)
	return out


## A field of objects that are no records (GameState.OBJECTS), as one value.
static func __print_of(held: Variant) -> Variant:
	if held is Dictionary:
		var out := {}
		for key: Variant in held:
			out[key] = held[key].fingerprint()
		return out
	return held.fingerprint() if held != null else 0


## Let the work go. Dropping an uncommitted transaction does the same.
func rollback() -> void:
	if not __done:
		__end()


func __end() -> void:
	__done = true
	for name in changed(__began):
		StateRecord.report_shared_write("StateTx: a %s that the live state shares was written (StateRecord.edit)" % name)


## The classes of the records in `began` (record -> its fingerprint then) that have changed.
static func changed(began: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for record: StateRecord in began:
		if record.fingerprint() != began[record]:
			out.append(String((record.get_script() as Script).get_global_name()))
	return out
