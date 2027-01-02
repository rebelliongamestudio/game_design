extends GutTest
## `kernel.ledger` (LedgerAnswers, docs/architecture/KERNEL_INTERFACE.md §6): the picture, every node's card and
## every order are the ones the ledger's rules make, to the last figure, a foreign realm's among them.

const SuiteData := preload("res://tests/suite_data.gd")

var data: DataRepository
var s: GameState
var ledger: LedgerAnswers


func before_each() -> void:
	data = SuiteData.repo()
	s = SuiteData.campaign(data, 42)
	ledger = LedgerAnswers.new(data, func() -> GameState: return s)


## Everything `value` holds, objects by their fields, to compare two pictures.
static func __held(value: Variant) -> Variant:
	if value is Array:
		return (value as Array).map(__held)
	if value is Dictionary:
		var out := {}
		for key: Variant in value:
			out[key] = __held(value[key])
		return out
	if value is Object:
		var out := {}
		for field: Dictionary in (value as Object).get_property_list():
			if int(field["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
				out[field["name"]] = __held((value as Object).get(field["name"]))
		return out
	return value


func test_the_picture_and_each_node_in_it() -> void:
	for opened: Dictionary in [{}, {MapManors.home_province(data, s): true}]:
		var picture := ledger.galaxy(opened)
		var by_rule := Ledger._galaxy(data, s, opened)
		assert_eq(__held(picture).hash(), __held(by_rule).hash())
		assert_gt(picture.stars.size(), 10)
		var wrong: Array[String] = []
		var offered := 0
		for star in picture.stars:
			var id := star.id
			if ledger.label_of(id) != LedgerResolvers._label_of(data, s, id) \
					or str(ledger.carded(id)) != str(LedgerCards._carded(data, s, id)) \
					or str(ledger.place_of(id)) != str(LedgerCards._place_of(data, s, id)) \
					or __held(ledger.entry(id, picture)) != __held(LedgerCards._entry(data, s, id, by_rule)):
				wrong.append(id)
			for order in ledger.orders_on(id):
				offered += 1
				if ledger.line_of(order, id) != Ledger._line_of(data, s, order, id) or ledger.hint_of(order, id) != Ledger._hint_of(data, s, order, id):
					wrong.append("%s %s" % [id, order.action_code])
		assert_eq(wrong, [] as Array[String])
		assert_gt(offered, 0, "some node offers an order")


## Each thread's accounts with their sources, and a councillor's row on a governed one.
func test_each_thread() -> void:
	var picture := ledger.galaxy({})
	var wrong: Array[String] = []
	var offered := 0
	for link in picture.links:
		if __held(ledger.thread(link)) != __held(LedgerCards._thread_entry(data, s, link)):
			wrong.append(link.id)
		var orders := ledger.orders_on(link.id)
		offered += orders.size()
		if __held(orders) != __held(Ledger._actions_for(data, link.id, s)):
			wrong.append(link.id + " orders")
	assert_eq(wrong, [] as Array[String])
	assert_gt(offered, 0)
