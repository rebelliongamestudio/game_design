class_name CourierNews
extends RefCounted
## The news bar's lines of the couriers' errands (CourierRide), and whom a courier rides to in words.


## The news bar's lines for a batch of courier events (setting_out's, or a
## day's ride_day), in order. A decree's couriers are said as the DECREE, not
## one by one: their setting out is ONE line per decree ("The decree on <law>
## is sent: N couriers."), their deliveries and weather nothing, and the
## event that closes the decree (`reach`, LawDecrees.close_rides) ONE line —
## "is in force everywhere" when it reached every place, else how many it
## reached. A decree's couriers set aside, lost or out of time in the batch
## are ONE counted line ("N couriers of the decree on <law> were set aside"),
## a lone one its `headline`, and one that a house lays aside is said by its place — so an event that overrides a riding decree is
## no flood. The regiments that couriers of one batch leave for, reach or are held up on the way to
## alike are ONE line too (_TOGETHER). Every other courier is said by `headline`. The lines are messages.
static func news(repo: DataRepository, events: Array[CourierRide]) -> Array:
	var alike := __alike(repo, events)
	var counts := {}
	var missed := {}  # law#decree_id -> [set aside, lost or out of time]
	for ride in events:
		var e := ride as CourierRide.Decree
		if e == null:
			continue
		var k := "%s#%d" % [e.law, e.decree_id]
		if e.what == CourierRide.SET_OUT:
			counts[k] = int(counts.get(k, 0)) + 1
		elif e.what in _MISSED:
			var m: Array = missed.get(k, [0, 0])
			m[0 if e.what == CourierRide.STALE else 1] += 1
			missed[k] = m
	var out: Array = []
	var said := {}
	for ride in events:
		var e := ride as CourierRide.Decree
		if e == null:
			var line: Variant = _headline(repo, ride)
			if Msg.is_blank(line):
				continue
			var names: Array = alike.get(__but_for_whom(line), [])
			if names.size() < 2:
				out.append(line)
			elif names[0] == line["params"]["regiment"]:
				out.append(__together(line, names))
			continue
		var law := e.law
		var k := "%s#%d" % [e.law, e.decree_id]
		if e.what == CourierRide.SET_OUT:
			if not said.has(k):
				said[k] = true
				var n := int(counts[k])
				out.append(Msg.make("news.decree.sent", {"law_label": law, "n": n}))
		elif e.what == CourierRide.LAID_ASIDE:
			out.append(_headline(repo, e))
		elif e.what in _MISSED:
			var m: Array = missed[k]
			if int(m[0]) + int(m[1]) == 1:
				out.append(_headline(repo, e))
			elif not said.has("missed " + k):
				said["missed " + k] = true
				var words := {"count": int(m[0]) + int(m[1]), "law_label": law}
				out.append(Msg.make("news.decree.set_aside", words) if int(m[1]) == 0
					else (Msg.make("news.decree.lost", words) if int(m[0]) == 0
					else Msg.make("news.decree.set_aside_or_lost", words)))
		if e.reach != null and e.reach.total > 0:
			var words := {"law_label": law, "reached": e.reach.reached, "total": e.reach.total, "n": e.reach.days}
			if e.reach.reached >= e.reach.total:
				out.append(Msg.make("news.decree.in_force_everywhere", words))
			else:
				out.append(Msg.make("news.decree.reached", words))
	return out.filter(func(l: Variant) -> bool: return not Msg.is_blank(l))


## The ends of a decree's errand that did not bring it to its place.
const _MISSED: Array[String] = [CourierRide.STALE, CourierRide.LOST, CourierRide.FUSE]

## The lines that several regiments share, by the key of one regiment's: the same with {who} for {regiment}.
const _TOGETHER: Dictionary[String, String] = {
	"news.courier.leaves_capital": "news.courier.many_leave_capital", "news.courier.rides": "news.courier.many_ride",
	"news.courier.delivered": "news.courier.many_delivered", "news.courier.stale": "news.courier.many_stale",
	"news.courier.slow": "news.courier.many_slow",
	"news.courier.supply_leaves_capital": "news.courier.many_supply_leave_capital",
	"news.courier.supply_rides": "news.courier.many_supply_ride",
	"news.courier.supply_delivered": "news.courier.many_supply_delivered"}


## The regiments of the headlines of `events` that are alike but for the regiment (__but_for_whom), in order.
static func __alike(repo: DataRepository, events: Array[CourierRide]) -> Dictionary[Dictionary, Array]:
	var out: Dictionary[Dictionary, Array] = {}
	for e in events:
		var line: Variant = _headline(repo, e) if not e is CourierRide.Decree else ""
		if _TOGETHER.has(Msg.key_of(line)):
			var of: Array = out.get_or_add(__but_for_whom(line), [])
			if not line["params"]["regiment"] in of:
				of.append(line["params"]["regiment"])
	return out


static func __but_for_whom(line: Variant) -> Dictionary:
	var rest: Dictionary = (line as Dictionary).duplicate(true) if Msg.is_message(line) else {}
	if not rest.is_empty():
		rest["params"].erase("regiment")
	return rest


## `line` said of all the regiments `codes`.
static func __together(line: Dictionary, codes: Array) -> Dictionary:
	var said: Dictionary = __but_for_whom(line)["params"]
	said["who"] = Msg.short_list(codes.map(func(code: String) -> Dictionary: return Msg.make("words.regiment", {"regiment": code})))
	return Msg.make(_TOGETHER[line["key"]], said)


## The news bar's line for one ride, a message ("" for none).
static func _headline(repo: DataRepository, ride: CourierRide) -> Variant:
	if ride is CourierRide.Decree:
		return __law_headline(repo, ride)
	if ride is CourierRide.Summons:
		return __line(_SUMMONS, ride.what, {"house": (ride as CourierRide.Summons).house})
	if ride is CourierRide.Waste:
		return __line(_WASTE, ride.what, {"province": (ride as CourierRide.Waste).province})
	if ride is CourierRide.Report:
		return __line(_REPORT, ride.what, __with_weather(repo, ride, {"place": (ride as CourierRide.Report).battle_place}))
	if ride is CourierRide.Spy:
		if ride.what == CourierRide.SET_OUT and ride.from_capital:
			return Msg.make("news.courier.spy_leaves_capital", {"place": (ride as CourierRide.Spy).place})
		return __line(_SPY, ride.what, __with_weather(repo, ride, {"place": (ride as CourierRide.Spy).place}))
	return __order_headline(repo, ride)


## The lines of an errand, by its turn; a turn that is not there is not news.
const _SUMMONS: Dictionary[String, String] = {CourierRide.SET_OUT: "news.courier.summons_rides",
	CourierRide.DELIVERED: "news.courier.summons_delivered", CourierRide.FUSE: "news.courier.summons_fuse"}
const _WASTE: Dictionary[String, String] = {CourierRide.SET_OUT: "news.courier.waste_rides",
	CourierRide.DELIVERED: "news.courier.waste_delivered", CourierRide.LOST: "news.courier.waste_lost",
	CourierRide.LAID_ASIDE: "news.courier.waste_laid_aside", CourierRide.FUSE: "news.courier.waste_fuse"}
const _REPORT: Dictionary[String, String] = {CourierRide.SET_OUT: "news.courier.report_rides",
	CourierRide.DELIVERED: "news.courier.report_delivered", CourierRide.FUSE: "news.courier.report_fuse",
	CourierRide.SLOW: "news.courier.report_slow"}
const _SPY: Dictionary[String, String] = {CourierRide.SET_OUT: "news.courier.spy_rides",
	CourierRide.SPY_REPORT: "news.courier.spy_reports", CourierRide.FUSE: "news.courier.spy_fuse",
	CourierRide.SLOW: "news.courier.spy_slow"}


static func __line(lines: Dictionary[String, String], what: String, words: Dictionary) -> Variant:
	return Msg.make(lines[what], words) if lines.has(what) else ""


static func __with_weather(repo: DataRepository, ride: CourierRide, words: Dictionary) -> Dictionary:
	if ride.what == CourierRide.SLOW:
		words["weather_lower"] = WeatherKind.label_of(repo, ride.weather)
	return words


## The line of one who takes orders to a regiment, or a letter.
static func __order_headline(repo: DataRepository, ride: CourierRide) -> Variant:
	var regiment: Variant = _recipient(ride.regiment)
	var orders := ride as CourierRide.Orders
	var town := orders.town if orders != null else ""
	match ride.what:
		CourierRide.SET_OUT:
			if town != "":
				if ride.from_capital:
					return Msg.make("news.courier.supply_leaves_capital", {"town": town, "regiment": regiment})
				return Msg.make("news.courier.supply_rides", {"town": town, "regiment": regiment})
			if ride.from_capital:
				return Msg.make("news.courier.leaves_capital", {"regiment": regiment})
			return Msg.make("news.courier.rides", {"regiment": regiment})
		CourierRide.DELIVERED:
			if town != "":
				return Msg.make("news.courier.supply_delivered", {"regiment": regiment, "town": town})
			if Msg.is_message(regiment):
				return Msg.make("news.courier.letter_delivered", {"recipient": regiment})
			return Msg.make("news.courier.delivered", {"regiment": regiment})
		CourierRide.STALE:
			return Msg.make("news.courier.stale", {"regiment": regiment})
		CourierRide.LAPSED:
			if orders == null or Msg.is_blank(orders.why):
				return Msg.make("news.courier.seat_lapsed", {"regiment": regiment})
			return Msg.make("news.courier.lapsed", {"regiment": regiment, "why": orders.why})
		CourierRide.LOST:
			return Msg.make("news.courier.lost", {"regiment": regiment})
		CourierRide.FUSE:
			if Msg.is_message(regiment):
				return Msg.make("news.courier.letter_fuse", {"recipient": regiment})
			return Msg.make("news.courier.fuse", {"regiment": regiment})
		CourierRide.SLOW:
			return Msg.make("news.courier.slow", {"regiment": regiment, "weather_lower": WeatherKind.label_of(repo, ride.weather)})
	return ""


## A decree's courier in the news (headline): the law by its label, the
## place by its name.
static func __law_headline(repo: DataRepository, e: CourierRide.Decree) -> Variant:
	var target := e.regiment
	var words := __with_weather(repo, e, {"law_label": e.law, "place": LawDecrees.place_label(repo, null, target)})
	match e.what:
		CourierRide.SET_OUT:
			return Msg.make("news.decree.courier_leaves_capital" if e.from_capital else "news.decree.courier_rides", words)
		CourierRide.DELIVERED:
			return Msg.make("news.decree.in_force_at", words)
		CourierRide.STALE:
			return Msg.make("news.decree.stale", words)
		CourierRide.LAID_ASIDE:
			return Msg.make("news.decree.laid_aside", words)
		CourierRide.LOST:
			if target.begins_with(LawsHeld.PROVINCE_PREFIX):
				return Msg.make("news.decree.province_lost", words)
			return Msg.make("news.decree.no_host" if target.begins_with(LawsHeld.TOWN_PREFIX) else "news.decree.unit_gone", words)
		CourierRide.FUSE:
			return Msg.make("news.decree.fuse", words)
		CourierRide.SLOW:
			return Msg.make("news.decree.slow", words)
	return ""


## Whom a courier's `target` names, for a line's {regiment}: the king ("" for a
## battle report, "king" for a prisoner letter's answer) and a foreign court
## ("realm:<kingdom>") as messages, else the regiment's code.
static func _recipient(target: String) -> Variant:
	if target in ["", Courier.TO_KING]:
		return Msg.make("courier.to_king")
	if target.begins_with(Courier.TO_REALM):
		return Msg.make("courier.to_court", {"kingdom": target.trim_prefix(Courier.TO_REALM)})
	return target
