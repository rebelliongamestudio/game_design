class_name TimeAnswers
extends KernelAnswers
## What the kernel answers about the time of the reign (docs/architecture/KERNEL_INTERFACE.md §6): `kernel.time`.
## Calendar does the sums. With no reign every number is 0, and the date is its first spring's.


## Which reign it is, 0 for none: another one, a loaded one too, has another number. Only to tell them apart.
func reign() -> int:
	return _state().get_instance_id() if _state() != null else 0


## The reign's month, counted from 1.
func tick() -> int:
	return _state().tick if _state() != null else 0


## The reign's day, counted from 1 through all its months (Calendar.absolute_day).
func today() -> int:
	return _state().absolute_day() if _state() != null else 0


## The day of the month, 1 to Calendar.DAYS_PER_TICK.
func day_of_month() -> int:
	return _state().day if _state() != null else 0


## Today's date, a message, and the date the month closes on.
func date() -> Dictionary:
	return Calendar.date(tick(), day_of_month())


func month_ends() -> Dictionary:
	return Calendar.date(tick())


## The month's name, a message.
func month() -> Dictionary:
	return Calendar.month(tick())


func day_of_season() -> int:
	return Calendar.day_of_season(tick(), day_of_month())


## The season's code, one of Calendar.__SEASONS.
func season() -> String:
	return Calendar.season_name(tick())


func year() -> int:
	return Calendar.year_of(tick())


## Whether it is still the day the reign began.
func is_first_day() -> bool:
	return tick() == 1 and day_of_month() == 1


## Whether a day has begun and not ended: the kernel is part-way through it, or it waits for the king's decision.
func is_day_under_way() -> bool:
	return _state() != null and _state().day_resolution != null


## The clock's speed as the reign was saved with it, 0 with none.
func saved_speed() -> int:
	return _state().resume_speed if _state() != null else 0
