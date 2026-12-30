class_name KernelAnswers
extends RefCounted
## The base of what the kernel answers with (docs/architecture/KERNEL_INTERFACE.md §6): one class for a
## subject, such as UnitAnswers. It holds the tables and finds the state, so that who asks hands in neither.
##
## An answer is worked out when asked. One that costs much and is asked for every frame is kept until the
## next step by `_once`.

var _repo: DataRepository
var __state_fn: Callable
var __revision_fn: Callable
var __laid_for: GameState
var __laid_at := -1
var __laid_in_dev := false
var __kept: Dictionary[StringName, Variant] = {}


## `state_fn` -> GameState, null where no reign runs.
## `revision_fn` -> Kernel.revision; unset, or under 0, for a state no kernel steps: nothing is kept.
func _init(repo: DataRepository, state_fn: Callable, revision_fn := Callable()) -> void:
	_repo = repo
	__state_fn = state_fn
	__revision_fn = revision_fn


func _state() -> GameState:
	return __state_fn.call()


## What `make` answers, worked out on the first question after a step and kept under `name` until the next.
## Everybody is handed the same array or dictionary, so it is read-only; what lies in it is not sealed.
func _once(name: StringName, make: Callable) -> Variant:
	if not __keeps():
		return __sealed(make.call())
	if not __kept.has(name):
		__kept[name] = __sealed(make.call())
	return __kept[name]


## Whether an answer may be kept until the next step; what was kept is gone when the kernel has stepped since
## the last question or holds another state, or DEV MODE was switched, which moves no revision.
func __keeps() -> bool:
	var revision: int = __revision_fn.call() if __revision_fn.is_valid() else -1
	if revision < 0:
		return false
	var state := _state()
	if revision != __laid_at or state != __laid_for or DevMode.on != __laid_in_dev:
		__laid_at = revision
		__laid_for = state
		__laid_in_dev = DevMode.on
		__kept = {}
	return true


## A number that another record in `table` moves, and an edit of one that stands: a record that takes another's
## place may have been edited as often (StateRecord.revision_of sees the edits alone). For a change key.
static func _table_key(table: Dictionary) -> int:
	return hash([table.hash(), StateRecord.revision_of(table)])


static func __sealed(answer: Variant) -> Variant:
	if answer is Array:
		(answer as Array).make_read_only()
	elif answer is Dictionary:
		(answer as Dictionary).make_read_only()
	return answer
