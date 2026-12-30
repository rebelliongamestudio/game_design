class_name SiegeNews
extends WarNews
## Something that happened at a town under siege or taken by arms (HostSieges.settle_day): of the enemy's sieges
## (`siege_*`), the crown's (`siege_ours_*`, SiegeSystem.OURS), what a fall costs, a militia sent home, a town that
## changes realm. What a kind has beside its town and day stands in a class of its own below.

const COST := "defeat_town_lost"
const MILITIA_HOME := "militia_stood_down"
const NEAR := "town_passes_soon"
const PASSED := "town_passed"

const ALWAYS: Array[String] = ["kind", "town", "day"]

var kind := ""
var town := ""
var day := 0


func _always() -> Array[String]:
	return ALWAYS


func _as_saved(row: Dictionary) -> StateRecord:
	return of_kind(String(row.get("kind", "")))


## A new one of `p_kind`, of the kind's class.
static func of_kind(p_kind: String) -> SiegeNews:
	var news: SiegeNews
	match p_kind:
		COST: news = Cost.new()
		MILITIA_HOME: news = MilitiaHome.new()
		NEAR: news = Nears.new()
		PASSED: news = Passed.new()
		_: news = __before(p_kind.trim_prefix("siege_").trim_prefix("ours_"))
	news.kind = p_kind
	return news


static func __before(what: String) -> Before:
	match what:
		"begin", "day": return Day.new()
		"breached": return Breached.new()
		"repulsed": return Repulsed.new()
		"storm_off": return StormOff.new()
		"tunnel", "guns_left": return Reasoned.new()
		"terms_agreed", "terms_refused", "terms_off": return Terms.new()
		"fallen", "taken": return Fall.new()
		"lifted", "liberated": return Ended.new()
	return Before.new()


## The news of `p_kind` at `p_town` on `p_day`, led by `p_host`, "" for the crown's own siege.
static func of(p_kind: String, p_host: String, p_town: String, p_day: int) -> Before:
	var news: Before = of_kind(p_kind)
	news.host = p_host
	news.town = p_town
	news.day = p_day
	return news


static func of_rows(rows: Array) -> Array[SiegeNews]:
	var out: Array[SiegeNews] = []
	for row: Dictionary in rows:
		var news := of_kind(String(row.get("kind", "")))
		news.read(row)
		out.append(news)
	return out


## News of the besiegers before a town. By itself: the garrison starves, the ladders are ready, a mine is
## begun or has fallen in.
class Before:
	extends SiegeNews
	const __ALWAYS: Array[String] = ["kind", "town", "day", "host"]
	var host := ""   ## the host that leads them; "" for the crown's

	func _always() -> Array[String]:
		return __ALWAYS


## A day of the siege, and its first, which is told besides: both sides' power, the ways into the town and how many
## are shut, the permille of its trade that still comes in, what its stores hold (0 for a town of the crown's).
class Day:
	extends Before
	const __DAY: Array[String] = ["kind", "town", "day", "host", "attack", "defend", "starving", "ways", "closed",
		"open_share", "stores"]
	var attack := 0
	var defend := 0
	var starving := false
	var ways := 0
	var closed := 0
	var open_share := 1000
	var stores := 0

	func _always() -> Array[String]:
		return __DAY


class Breached:
	extends Before
	const __BREACHED: Array[String] = ["kind", "town", "day", "host", "mined"]
	var mined := false   ## by a mine, not by the guns

	func _always() -> Array[String]:
		return __BREACHED


## A storm thrown back.
class Repulsed:
	extends Before
	const __REPULSED: Array[String] = ["kind", "town", "day", "host", "ladders"]
	var ladders := false   ## some were lost in it

	func _always() -> Array[String]:
		return __REPULSED


## The crown's storm is off for want of food.
class StormOff:
	extends Before
	const __STORM_OFF: Array[String] = ["kind", "town", "day", "host", "fought"]
	var fought := false   ## it had begun

	func _always() -> Array[String]:
		return __STORM_OFF


## What became of the crown's mine, or why its guns were left behind.
class Reasoned:
	extends Before
	const __REASONED: Array[String] = ["kind", "town", "day", "host", "reason"]
	var reason: Variant = ""

	func _always() -> Array[String]:
		return __REASONED


## Terms agreed, refused or off (SiegeTerms.day).
class Terms:
	extends Before
	const __TERMS: Array[String] = ["kind", "town", "day", "host", "garrison", "days", "reason"]
	var garrison := ""   ## how it may leave (SiegeOffer)
	var days := 0        ## until the gates open
	var reason: Variant = ""

	func _always() -> Array[String]:
		return __TERMS


## The town has fallen: to the enemy, or to the crown.
class Fall:
	extends Before
	const __FALL: Array[String] = ["kind", "town", "day", "host", "days", "reason", "garrison_out", "opinion", "sack"]
	const __IF_YIELDED: Array[String] = ["terms", "yielded"]
	var days := 0           ## of siege
	var reason: Variant = ""
	var garrison_out := 0   ## the units that marched out
	var opinion: Array = []   ## what the council made of it: {character_id, delta, reason}
	var sack := 0           ## gold
	var terms := ""         ## how the garrison left when it opened the gates on terms; "" for none
	var yielded := 0        ## 1 when hunger opened them

	func _always() -> Array[String]:
		return __FALL

	func _sometimes() -> Array[String]:
		return __IF_YIELDED


## A siege is lifted, or a taken town is free again.
class Ended:
	extends Before
	const __ENDED: Array[String] = ["kind", "town", "day", "host", "why"]
	var why := ""

	func _always() -> Array[String]:
		return __ENDED


## What a fall costs the crown (DefeatSystem.on_town_lost).
class Cost:
	extends Before
	const __COST: Array[String] = ["kind", "town", "day", "host", "gold", "morale", "opinion", "event_id"]
	var gold := 0
	var morale := 0
	var opinion: Array = []   ## {character_id, delta, reason}
	var event_id := ""        ## the beat scheduled; "" for none

	func _always() -> Array[String]:
		return __COST


## A town's militia has gone home (TownMilitia.stand_down).
class MilitiaHome:
	extends SiegeNews
	const __ALWAYS: Array[String] = ["kind", "town", "day", "unit", "released", "ours", "prisoners", "to"]
	var unit := ""
	var released := 0
	var ours := false    ## the crown's, with news for the king
	var prisoners := 0   ## it held
	var to := ""         ## who took them from it

	func _always() -> Array[String]:
		return __ALWAYS


## A held town will soon change realm (TownPasses).
class Nears:
	extends SiegeNews
	const __ALWAYS: Array[String] = ["kind", "town", "day", "from"]
	var from := ""   ## the realm that loses it

	func _always() -> Array[String]:
		return __ALWAYS


## A held town has changed realm.
class Passed:
	extends SiegeNews
	const __ALWAYS: Array[String] = ["kind", "town", "day", "from", "to", "province", "into", "whole", "manors"]
	var from := ""
	var to := ""
	var province := ""   ## it lay in
	var into := ""       ## its land joined
	var whole := false   ## the province went with it
	var manors := 0

	func _always() -> Array[String]:
		return __ALWAYS
