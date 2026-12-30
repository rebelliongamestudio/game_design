@abstract
class_name News
extends StateRecord
## Something that has happened, as the subjects of the kernel tell it one another on the NewsBus. Each thing that
## can happen is a class of its own that adds its fields: numbers and codes, or a copy of a record, never one that the
## state holds. Posted, it is not written any more, for all who hear it hold the same one.

## The day of the reign it happened on.
var day := 0
## How far that day had come (DayResolution.phase_cursor); -1 between two days.
var step := -1


## What a save calls it: its class.
func kind() -> String:
	return (get_script() as Script).get_global_name()
