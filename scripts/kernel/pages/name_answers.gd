class_name NameAnswers
extends KernelAnswers
## What the kernel calls people and units now (docs/architecture/KERNEL_INTERFACE.md §6): `kernel.names`.
## `Words` asks it as it writes a message out, and learns nothing else of the state. A name the tables hold is
## a message or a label; it is worded in the player's language by who asks.
##
## By the code of a unit the king does not see it still answers its name: the letters and the news that name one
## hold only its code. It says nothing else of it.


## The tables' own names, for who has the tables alone. Where a kernel is at hand its `names` say the same before a
## reign, and are not made anew.
static func of_the_tables(repo: DataRepository) -> NameAnswers:
	return NameAnswers._of(repo, null)


## The answers for a state no kernel holds: a test's.
static func _of(repo: DataRepository, state: GameState) -> NameAnswers:
	return NameAnswers.new(repo, func() -> GameState: return state)


## The tables, for the names that are theirs alone.
func tables() -> DataRepository:
	return _repo


## The name the reign holds for a person, "" for one it does not hold.
func person(id: String) -> String:
	var state := _state()
	var held: Character = state.people.characters.get(id) as Character if state != null else null
	return held.display_name if held != null else ""


## A unit's name: its company's, a message, or its label; the code itself for one with no row.
func unit(code: String) -> Variant:
	var row := Units.row(_repo, code, _state())
	return ServiceTerms.of_unit(_repo, row).named() if row != null else code
