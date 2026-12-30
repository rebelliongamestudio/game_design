class_name HappeningRule
extends RefCounted
## When a thing that may happen at court is asked about: a row of data/realm/happenings.csv. The turn of the month is
## always one of its days: what is counted by months is counted there.

const MONTH_END := "month_end"
const TWICE := "twice_a_month"
const ANY_DAY := "any_day"
## What a cell of `when` may say -> every how many days the thing may come, counted from the month's first: a part of the
## month, so that its last day is among them. One more way to say it is one more entry here.
const EVERY: Dictionary[String, int] = {MONTH_END: Calendar.DAYS_PER_TICK, TWICE: 15, ANY_DAY: 1}

## Those that come at the turn of the month alone, and why.
const BOUND: Dictionary[String, String] = {
	"concern": "it is judged by the accounts of the month that has closed",
	"proposal": "it answers the month's concerns, and is weighed against the month's income",
	"capital_warning": "it is said as a concern of the month",
	"dues_withheld": "it follows from the dues of the month that has closed",
	"foreign_regard": "it moves by the month, with the month's trade and tribute",
	"promise_broken": "a promise is given for whole months, and runs out as the last of them closes",
	"hazard": "it begins and ends with a month",
}

var happening := ""
var when := MONTH_END


static func of(line: CsvLine) -> HappeningRule:
	var out := HappeningRule.new()
	out.happening = line.text("happening")
	out.when = line.text("when")
	if not EVERY.has(out.when):
		line.wrong("when", "\"%s\" is none of %s" % [out.when, ", ".join(EVERY.keys())])
		out.when = MONTH_END
	elif out.when != MONTH_END and BOUND.has(out.happening):
		line.wrong("when", "%s comes at the turn of the month alone: %s" % [out.happening, BOUND[out.happening]])
	return out


## Whether it may come as the day `day` of a month ends.
func comes_on(day: int) -> bool:
	return day % EVERY[when] == 0


## How many times a month it is asked about.
func askings() -> int:
	@warning_ignore("integer_division")  # EVERY holds parts of the month
	return Calendar.DAYS_PER_TICK / EVERY[when]
