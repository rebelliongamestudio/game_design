class_name PostData
extends SubjectData
## The couriers on the road and the king's letters. How a courier rides: CourierSystem. How the letters are filed, kept
## and found again: MissiveLog; what a letter says is written by whoever has something to tell.

## The couriers on the road, walked in the order of their numbers (CourierSystem.in_order).
var couriers: Array[Courier] = []
## The number the newest courier got, or the newest order the king gave himself.
var next_courier_id := 0

## The letters the crown has received, the newest last.
var missives: Array[Missive] = []
## The number the newest letter got; one that has left the board gives its number to no other.
var next_missive_id := 0
## The highest number the player has seen: the board shown marks every letter seen. A letter above it is new unless its
## own `seen` is set (a spy's report opened in its dialog).
var missives_seen_id := 0


# --- The couriers ------------------------------------------------------------------

## A new number, for a courier or for an order that needs none.
func number_an_order() -> int:
	touch()
	next_courier_id += 1
	return next_courier_id


## `rider` sets out, with the number he was made with.
func send_out(rider: Courier) -> void:
	_add(couriers, rider)


## The courier numbered `id`, to be written; null for none.
func courier_to_write(id: int) -> Courier:
	return _edit_where(couriers, func(rider: Courier) -> bool: return rider.id == id) as Courier


## Takes every courier to be written: each rides a day.
func take_couriers_to_write() -> void:
	touch()
	for i in couriers.size():
		_edit_at(couriers, i)


## Those of `riders` are on the road and nobody else, in that order.
func keep_couriers(riders: Array[Courier]) -> void:
	touch()
	couriers.assign(riders)


# --- The letters -------------------------------------------------------------------

## Files `letter` as the newest; its number.
func file(letter: Missive) -> int:
	touch()
	next_missive_id += 1
	letter.id = next_missive_id
	_add(missives, letter)
	return next_missive_id


## `letter` leaves the board.
func drop_letter(letter: Missive) -> void:
	touch()
	missives.erase(letter)


## The letter numbered `id`, to be written; null for none.
func letter_to_write(id: int) -> Missive:
	return _edit_where(missives, func(letter: Missive) -> bool: return letter.id == id) as Missive


## Every letter so far is seen; none keeps a mark of its own, which the number covers.
func see_all() -> void:
	touch()
	missives_seen_id = next_missive_id
	for i in missives.size():
		if missives[i].seen:
			(_edit_at(missives, i) as Missive).seen = false
