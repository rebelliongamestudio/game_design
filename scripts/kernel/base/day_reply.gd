class_name DayReply
extends Progress
## How a day went (the command `advance_day`): under way, waiting, over or failed. What happened in it comes
## as events (KernelEvent). `ended` is the day it was asked for.

## The day was its month's last, and the month is settled.
var ticked := false
## The day that ended, counted from the reign's first.
var ended := 0
## Where the day began.
var day_start: DayStart = null
