class_name LedgerOrder
extends WordedRow
## An order a star or a thread of the LEDGER offers: a row of data/ledger/ledger_actions.csv.

const __NO_SALE := -1

var target := ""        ## a type or a link type
var action_code := ""
var label := ""
var params := ""        ## "name=value" joined by |; @id is the star it is given on
var needs_map := false  ## its place is picked on the map
var hint := ""
var character := ""     ## the councillor it names, on a copy of a row for each of them


static func of(line: CsvLine) -> LedgerOrder:
	var out := LedgerOrder.new()
	out.target = line.text("target")
	out.action_code = line.text("action_code")
	out.label = line.text("label")
	out.params = line.text("params")
	out.needs_map = line.flag("needs_map")
	out.hint = line.text("hint")
	return out


func named() -> Variant:
	return said("label", label)


func explained() -> Variant:
	return said("hint", hint)


## Whether the row stands for one order to each councillor.
func _for_each_councillor() -> bool:
	return params.contains("=@council")


## The row's order that names `who`.
func _to_councillor(who: String) -> LedgerOrder:
	var out := __with(params.replace("=@council", "=" + who))
	out.character = who
	return out


## The row's order at the market of the province `code`, where the row names the pack's market it stands on
## ("market=@id"): the crown trades at provinces' markets (CrownTrade).
func _at_province(code: String) -> LedgerOrder:
	return __with(params.replace("market=@id", "market=" + code))


func __with(named_params: String) -> LedgerOrder:
	var out := LedgerOrder.new()
	out.words_key = words_key
	out.target = target
	out.action_code = action_code
	out.label = label
	out.params = named_params
	out.needs_map = needs_map
	out.hint = hint
	return out


## The order's params as it is given on `node_id`.
func params_on(node_id: String) -> Dictionary:
	var out := {}
	var own := node_id.substr(node_id.get_slice(":", 0).length() + 1)
	for pair: String in params.split("|", false):
		var k := pair.get_slice("=", 0)
		var v := pair.get_slice("=", 1)
		if v == "@id":
			out[k] = (int(own) as Variant) if own.is_valid_int() else own  # a manor's cell is a number
		elif v.is_valid_int():
			out[k] = int(v)
		else:
			out[k] = v
	return out


## Its line in the menu, as a message: its label with the params filled
## in ("Give {gold} gold" -> "Give 50 gold", and for goods "{goods_as_civil_carts}" -> "2.5 carts") and with
## the `names` only the state knows (the king's house: Ledger._line_of), the
## councillor it names when it is one of a per-councillor set, then what
## order_costs.csv charges. An order that spends a sum of its own names that
## sum in its label, so the charge is written as the fee beside it; any other
## order writes its charge as its cost. A sale says what it brings instead, the fee taken off: `brings`,
## which the caller works out (Ledger._line_of).
func _line_on(repo: DataRepository, node_id: String, names: Dictionary = {}, brings := __NO_SALE) -> Variant:
	var words := params_on(node_id).merged(names)
	if action_code.begins_with("GOODS_"):   # a label counts the goods in carts of its pool
		var units := int(words.get("gold", 0))
		words.merge({"goods_as_civil_carts": units, "goods_as_strategic_carts": units})
	var called: Variant = named()
	var text: Variant = Msg.make(String(called["key"]), words) if Msg.is_message(called) else String(called).format(words)
	if character != "":
		text = Msg.make("ledger.order.for_character", {"order": text, "character": character})
	if brings != __NO_SALE:
		return Msg.make("ledger.order.brings", {"order": text, "gold": brings})
	var fee := absi(int(OrderCost.gold_of(repo, action_code)))
	if fee == 0:
		return text
	return Msg.make("ledger.order.fee" if words.has("gold") else "ledger.order.cost", {"order": text, "gold": fee})
