class_name NewsDate
extends RefCounted
## The date a headline carries: what a
## day's END brings is dated the day that ended while ShellDay tells of it
## (it pins Session.news_day, then sets it back to -1); anything else is dated
## the day running. A screen concern: the kernel holds none of it, and the pin
## is the session's, not the process's.

## The absolute day a headline published now is dated: `pinned` when it is a
## day (> 0), else `today` (TimeAnswers.today).
static func day(today: int, pinned := -1) -> int:
	return pinned if pinned > 0 else today
