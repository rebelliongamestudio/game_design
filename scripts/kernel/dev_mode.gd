class_name DevMode
extends RefCounted
## The developer's view: with it on, whatever the king does not know is shown as well, beside what he was
## told where the two differ (DevTruth). GameRoot sets it from the settings. It changes what is told, never
## what happens: a rule, a letter and anything else a save keeps ask what the king knows without it
## (Intel.known_level, Hazards.known, FactionCourse.known_log); a card or a view asks Intel.level,
## Hazards.shown or DevTruth. What it may do to a reign is three orders of the kernel's (DevOrders).

static var on := false
