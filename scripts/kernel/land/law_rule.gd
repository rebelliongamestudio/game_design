class_name LawRule
extends WordedRow
## A law the crown may decree: a row of data/realm/laws.csv. What was decreed and what each place
## follows are the state's (LawSystem). A value is always a String, a range's in digits.

const _RANGE := "range"
const TOGGLE := "toggle"
const _CHOICE := "choice"

var law_code := ""
var label := ""
var tab := ""                       ## the page of the laws' screen: economy, politics or military
var group := ""                     ## the title it stands under on its page, or ""
var kind := ""                      ## _RANGE, TOGGLE or _CHOICE
var options: Array[String] = []     ## a toggle's or a choice's values, in order; none for a range
var lowest := 0                     ## a range's ends
var highest := 0
var default_value := ""             ## what a place no decree has reached follows
var for_camps := false              ## it binds camps and units in the field, else provinces
var gold_cost := 0
var cooldown_ticks := 0
var cost_ops := ""                  ## EventEffects ops, paid with a decree that changes the law


static func of(line: CsvLine) -> LawRule:
	var out := LawRule.new()
	out.law_code = line.text("law_code")
	out.label = line.text("label")
	out.tab = line.text("tab")
	out.group = line.text("group")
	out.kind = line.text("kind")
	out.default_value = line.text("default")
	out.for_camps = line.text("scope") == "camp"
	out.gold_cost = line.whole("gold_cost")
	out.cooldown_ticks = line.whole("cooldown_ticks")
	out.cost_ops = line.text("cost_ops")
	var values := line.parts("values")
	if out.kind == _RANGE and values.size() == 2 and values[0].is_valid_int() and values[1].is_valid_int():
		out.lowest = int(values[0])
		out.highest = int(values[1])
	elif out.kind == TOGGLE or out.kind == _CHOICE:
		out.options = values
	else:
		line.wrong("kind", "a law is a range of two whole numbers, a toggle or a choice")
	if not out.for_camps and line.text("scope") != "province":
		line.wrong("scope", "a law binds a province or a camp")
	if not out._allows(out.default_value):
		line.wrong("default", "\"%s\" is no value of the law" % out.default_value)
	return out


func named() -> Variant:
	return said("label", label)


func is_range() -> bool:
	return kind == _RANGE


func _allows(value: String) -> bool:
	if is_range():
		return value.is_valid_int() and int(value) >= lowest and int(value) <= highest
	return value in options


## A range's value nearest to `level`.
func nearest(level: int) -> String:
	return str(clampi(level, lowest, highest))


## Every value the law can have, in order.
func values() -> Array[String]:
	if not is_range():
		return options
	var out: Array[String] = []
	for level in range(lowest, highest + 1):
		out.append(str(level))
	return out


## A law; null for a code that is none.
static func def(repo: DataRepository, law: String) -> LawRule:
	return repo.laws.get(law)


## The laws on one page (economy | politics | military), in file order.
static func codes_on(repo: DataRepository, tab: String) -> Array:
	var out: Array = []
	for code in repo.laws:
		if repo.laws[code].tab == tab:
			out.append(code)
	return out


## A param as the law's own value: its digits or its text, and a range's whole number
## in its plain digits ("06" and "+6" are "6"), so the stored value is one
## spelling and an unchanged value reads as unchanged.
static func canonical(repo: DataRepository, law: String, raw: Variant) -> String:
	var text := __text_of(raw)
	var d := def(repo, law)
	if d != null and d.is_range() and text.is_valid_int():
		return str(int(text))
	return text


## A value as the law's String: a whole number (or a float that is one) its
## digits, anything else its text.
static func __text_of(raw: Variant) -> String:
	if raw is int:
		return str(raw)
	if raw is float and is_equal_approx(float(raw), roundf(float(raw))):
		return str(int(roundf(float(raw))))
	return str(raw).strip_edges()


## A law at a value, for a reason line: a message whose `law_phrase` param
## ("<law>:<value>") the screen words (Words: locale law.phrase_<law>_<value>
## when it has one, else from the law's label).
static func phrase(law: String, value: String) -> Dictionary:
	return Msg.make("law.phrase", {"law_phrase": "%s:%s" % [law, value]})


## The points a decree of `law` = `value` brings `axis` a month: the monthly drift amounts of that value's
## rows together (a range law's blank-value row counts amount x (value - default)).
static func decree_points(repo: DataRepository, law: String, value: String, axis: String) -> int:
	var d := def(repo, law)
	if d == null:
		return 0
	var sum := 0.0
	for row in repo.law_effects:
		if row.law_code != law or not row.on_axis(axis) or row.once:
			continue
		var amount := row.worth(repo)
		if row.value == "" and d.is_range():
			sum += amount * float(int(value) - int(d.default_value))
		elif row.value == value:
			sum += amount
	return roundi(sum)
