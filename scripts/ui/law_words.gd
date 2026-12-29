class_name LawWords
extends RefCounted
## What the LAWS page writes about a figure of a law's (LawAhead.Figure). Every number is the kernel's.

## What is counted in whole gold or grain and stands as an amount, not as a gain or a loss.
const __AMOUNTS: Array[String] = [LawAhead.DUES, LawAhead.OWN_TAX, LawAhead.HOUSES, LawAhead.RATION]


## What a figure is of: "Dues to the treasury", "Unrest".
static func named(what: String) -> String:
	return Words.say(null, null, "law.figure." + what)


static func amount(what: String, worth: float) -> String:
	if what in __AMOUNTS:
		return Msg.grouped(roundi(worth))
	if what == LawAhead.DESERTERS:
		return "%d%%" % roundi(worth / 10.0)
	if is_zero_approx(worth):
		return "0"
	if what == LawEffect.PACE:
		return "%s%%" % Words.say(null, null, "law.amount", {"amount_figure_tenths": roundi(worth)})
	if what in LawEffects.WHOLE_POOLS:
		return points(roundi(worth))
	return Words.say(null, null, "law.amount", {"amount_figure_tenths": roundi(worth * 10.0)})


## A whole gain or loss: "+2", "−1,200".
static func points(by: int) -> String:
	return ("−" if by < 0 else "+") + Msg.grouped(absi(by))


## What the law settles, in a sentence, where its figures do not say it; "" for the others.
static func does(law: String) -> String:
	var key := "law.does." + law
	var said := String(TranslationServer.translate(key))
	return "" if said == key else said


## Which of the people's contentment and the crown's legitimacy a law leaves as it is; "" when it moves both.
static func untouched(ahead: LawAhead) -> String:
	var people := ahead.touches("peasant_contentment")
	var crown := ahead.touches("legitimacy")
	if people and crown:
		return ""
	return Words.say(null, null, "law.untouched." + ("both" if not people and not crown else "legitimacy" if people else "contentment"))


## The price of a decree and how long its couriers ride: "20 couriers · 41 gold · 9 days at most".
static func price(quote: LawDecrees.Quote) -> String:
	return Words.text(null, null, price_message(quote))


## The same as a message, for a line that has it inside.
static func price_message(quote: LawDecrees.Quote) -> Dictionary:
	return Msg.make("law.price", {"couriers": Msg.make("law.price_couriers", {"n": quote.couriers}),
		"gold": Msg.grouped(quote.fee + quote.gold), "days": Msg.make("words.days", {"n": quote.max_days})})


## A preview's refusal in the screen's words (law.refusal_<key>, a
## cooldown's days filled in); the refusal's own message for a key the screen
## has no words for (invalid).
static func refusal(data: DataRepository, state: GameState, no: LawDecrees.Refusal) -> String:
	var key := "law.refusal_" + no.key
	if String(TranslationServer.translate(key)) == key:
		return Words.text(data, state, no.error)
	# only the cooldown counts days (its plural form reads n)
	return Words.text(data, state, Msg.make(key, {"n": no.days} if key == "law.refusal_cooldown" else {}))


## Why a decree moved somebody, a line a reason: "−2 re-cutting the tax rolls".
static func reasons(data: DataRepository, state: GameState, lines: Array[Change.OfOpinion]) -> String:
	var out: PackedStringArray = []
	for line in lines:
		out.append("%s %s" % [points(roundi(line.delta)), Words.text(data, state, line.reason)])
	return "\n".join(out)
