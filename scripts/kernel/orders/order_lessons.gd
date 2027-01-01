class_name OrderLessons
extends RefCounted
## What a minister says of the king's first order of a kind while the council explains
## (COUNCIL_SYSTEM.md, "Scaffolding decay"): what it moved, from the lines that really applied, whom
## it pleased and displeased, and what follows from it (the row's line, which the talk words:
## ConversationBeats.lesson_lines). Nothing is written to the state.

const __LEAST := 0.05  ## a figure that moved by less is not worth a word


class Said:
	extends RefCounted
	var kind := ""      ## OrderLesson.kind
	var speaker := ""   ## the person's id
	var day := 0        ## the day the order was given
	var order: Variant = ""  ## its name (OrderOutcome.notes)
	var changes: Array = []  ## messages: what it moved and whom it pleased; [] when nothing changed yet
	var lesson := ""    ## OrderLesson.lesson: what follows from it
	var months := 0     ## for how long the order cannot be given again


## What is said of `outcome`, null when nothing is: the phase does not explain, the order has no
## row, it was refused, it is not the first of its kind, or nobody sits at the council. `known` is when each kind
## was last given, as it was before this order. The minister who proposed it this month speaks,
## else the row's.
static func of(data: DataRepository, state: GameState, report: TickReport, known: Dictionary, outcome: OrderOutcome) -> Said:
	if not outcome.ok or not CouncilPhase.of(data, state).explains:
		return null
	var row := _row_of(data, outcome.action_code, outcome.params)
	if row == null or known.has(row.kind()):
		return null
	var proposed := SuggestionGenerator._adviser_seat(report, ActionRequest.make(outcome.action_code, outcome.params))
	var seat := EmptySeats.speaker(data, state, proposed if proposed != "" else row.seat)
	if not state.people.council.has(seat):
		return null
	var said := Said.new()
	said.kind = row.kind()
	said.day = state.absolute_day()
	said.order = outcome.notes
	said.speaker = state.people.council[seat]
	said.changes = __moved(data, state, outcome) + __judged(state, outcome, said.speaker)
	said.lesson = row.unfelt if row.unfelt != "" and not __won_regard(outcome) else row.lesson
	said.months = data.actions[row.order].cooldown_ticks
	return said


## The row that explains such an order, null when none does.
static func _row_of(data: DataRepository, action_code: String, params: Dictionary) -> OrderLesson:
	for row in data.order_lessons:
		if row.fits(action_code, params):
			return row
	return null


## Whether the order moved what a house thinks of the crown.
static func __won_regard(outcome: OrderOutcome) -> bool:
	return outcome.effects.any(func(effect: Effect) -> bool:
		return effect is Change.OfMetric and (effect as Change.OfMetric).metric == "regard")


## The realm's figures the order moved, each once and in the order they moved; [] when none did.
static func __moved(data: DataRepository, state: GameState, outcome: OrderOutcome) -> Array:
	var sums: Dictionary[String, float] = {}
	for effect in outcome.effects:
		var change := effect as Change.OfMetric
		if change != null and change.regiment == "" and RealmFigures.has(change.metric):
			sums[change.metric] = sums.get(change.metric, 0.0) + change.delta
	var items: Array = []
	for metric in sums:
		var by := absf(sums[metric])
		if by < __LEAST:
			continue
		var told: Variant = Msg.grouped(roundi(by)) if is_equal_approx(by, roundf(by)) else "%.1f" % by
		if GoodsFigure.pool_of(metric) != "":   # goods are told in carts, a loss rounded up
			told = GoodsFigure.cost(metric, roundi(by)) if sums[metric] < 0.0 else GoodsFigure.stored(metric, roundi(by))
		items.append(Msg.make("court.lesson.up" if sums[metric] > 0.0 else "court.lesson.down",
			{"field_lower": WorldField.label_of(data, "metrics." + metric),
				"num": told}))
	return [] if items.is_empty() else [Msg.make("court.lesson.moved", {"items": items})]


## Whom the order pleased most, and whom it displeased most, beside the one who speaks.
static func __judged(state: GameState, outcome: OrderOutcome, speaker: String) -> Array:
	var sums := outcome.judged()
	var most := ""
	var least := ""
	for id in sums:
		if id == speaker or not state.people.characters.has(id):
			continue
		if sums[id] > (sums[most] if most != "" else 0.0):
			most = id
		if sums[id] < (sums[least] if least != "" else 0.0):
			least = id
	var out: Array = []
	if most != "":
		out.append(Msg.make("court.lesson.pleased", {"character": most}))
	if least != "":
		out.append(Msg.make("court.lesson.displeased", {"character": least}))
	return out
