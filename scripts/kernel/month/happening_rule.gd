class_name HappeningRule
extends RefCounted
## When a thing that may happen at court is asked about: a row of data/realm/happenings.csv. The turn of the month is
## always one of its days: what is counted by months is counted there.

const _MONTH_END := "month_end"
const _TWICE := "twice_a_month"
const _ANY_DAY := "any_day"
## What a cell of `when` may say -> every how many days the thing may come, counted from the month's first: a part of the
## month, so that its last day is among them. One more way to say it is one more entry here.
const _EVERY: Dictionary[String, int] = {_MONTH_END: Calendar.DAYS_PER_TICK, _TWICE: 15, _ANY_DAY: 1}

## Those that come at the turn of the month alone, and why.
const _BOUND: Dictionary[String, String] = {
	"concern": "it is judged by the accounts of the month that has closed",
	"proposal": "it answers the month's concerns, and is weighed against the month's income",
	"capital_warning": "it is said as a concern of the month",
	"dues_withheld": "it follows from the dues of the month that has closed",
	"foreign_regard": "it moves by the month, with the month's trade and tribute",
	"promise_broken": "a promise is given for whole months, and runs out as the last of them closes",
	"hazard": "it begins and ends with a month",
}

var happening := ""
var when := _MONTH_END


static func of(line: CsvLine) -> HappeningRule:
	var out := HappeningRule.new()
	out.happening = line.text("happening")
	out.when = line.text("when")
	if not _EVERY.has(out.when):
		line.wrong("when", "\"%s\" is none of %s" % [out.when, ", ".join(_EVERY.keys())])
		out.when = _MONTH_END
	elif out.when != _MONTH_END and _BOUND.has(out.happening):
		line.wrong("when", "%s comes at the turn of the month alone: %s" % [out.happening, _BOUND[out.happening]])
	return out


## Whether it may come as the day `day` of a month ends.
func _comes_on(day: int) -> bool:
	return day % _EVERY[when] == 0


## How many times a month it is asked about.
func askings() -> int:
	@warning_ignore("integer_division")  # _EVERY holds parts of the month
	return Calendar.DAYS_PER_TICK / _EVERY[when]
