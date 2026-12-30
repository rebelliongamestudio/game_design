class_name PostData
extends SubjectData
## The king's letters. How they are filed, kept and found again: MissiveLog. What a letter says is written by whoever
## has something to tell.

## The letters the crown has received, the newest last.
var missives: Array[Missive] = []
## The number the newest letter got; one that has left the board gives its number to no other.
var next_missive_id := 0
## The highest number the player has seen: the board shown marks every letter seen. A letter above it is new unless its
## own `seen` is set (a spy's report opened in its dialog).
var missives_seen_id := 0


# --- The letters -------------------------------------------------------------------

## Files `letter` as the newest; its number.
func file(letter: Missive) -> int:
	touch()
	next_missive_id += 1
	letter.id = next_missive_id
	_add(missives, letter)
	return next_missive_id


func drop_letter(letter: Missive) -> void:
	touch()
	missives.erase(letter)


func letter_to_write(id: int) -> Missive:
	return _edit_where(missives, func(letter: Missive) -> bool: return letter.id == id) as Missive


## Every letter so far is seen; none keeps a mark of its own, which the number covers.
func see_all() -> void:
	touch()
	missives_seen_id = next_missive_id
	for i in missives.size():
		if missives[i].seen:
			(_edit_at(missives, i) as Missive).seen = false
