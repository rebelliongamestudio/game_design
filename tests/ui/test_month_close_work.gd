extends SessionTest
## What the screens do as a month closes falls into one frame, the one the day ends in. So the work is
## counted: no offer is priced before it can be seen or its hint is shown, and each view fills itself once.

## Counts the prices asked for.
class CountingKernel extends Kernel:
	var priced := 0

	func query(kind: StringName, args: Array = []) -> Variant:
		priced += int(kind == &"order_cost")
		return super(kind, args)


class CountingSeal extends WaxSeal:
	var filled := 0

	func refresh() -> void:
		filled += 1
		super()


class CountingTopBar extends TopBar:
	var filled := 0

	func refresh() -> void:
		filled += 1
		super()


var _kernel: CountingKernel


func before_each() -> void:
	var maker := session.kernel.campaign_maker
	_kernel = CountingKernel.new(session.kernel.data)
	_kernel.campaign_maker = maker
	session.kernel = _kernel
	session.run(&"start_campaign", [42])


func _close_a_month() -> void:
	session.run(&"next_tick")
	assert_not_null(session.kernel.current_report, "the month closed")
	if session.kernel.state.court.pending_event != null:
		session.run(&"apply_event_choice", [session.kernel.state.court.pending_event.choices[0].choice_id])


func _court() -> CourtScreen:
	var court: CourtScreen = load("res://scenes/screens/court.tscn").instantiate()
	add_child_autofree(court)
	return court


func test_the_order_bar_asks_no_price_until_a_hint_is_shown() -> void:
	var court := _court()
	await wait_process_frames(1)
	_kernel.priced = 0
	_close_a_month()
	var offers := court.suggestion_buttons()
	assert_gt(offers.size(), 1, "the month's offers stand in the bar")
	assert_eq(_kernel.priced, 0, "and none was priced")
	court.reword()
	assert_eq(_kernel.priced, 0, "nor for another language")
	var hint := (offers[0] as OfferButton).get_tooltip()
	assert_ne(hint, "")
	assert_eq(_kernel.priced, 1, "a hint prices its own offer alone")
	assert_eq((offers[0] as OfferButton).get_tooltip(Vector2(3, 3)), hint)
	assert_eq(_kernel.priced, 1, "once, however the mouse moves over it")


## Read without the pointer: who advises it, the whole price and the effect, the price asked for once.
func test_an_open_council_tells_under_each_advice_who_gives_it_and_what_it_costs() -> void:
	var court := _court()
	_close_a_month()
	_kernel.priced = 0
	court.enter_council()
	var offers := court.suggestion_buttons()
	var last := offers[offers.size() - 1] as OfferButton
	await wait_until(func() -> bool: return last.is_visible_in_tree(), 3.0)
	assert_eq(_kernel.priced, offers.size(), "each once")
	for offer: OfferButton in offers:
		var who := session.kernel.court.spokesman_for(String(offer.offer["seat"]))
		assert_true(offer.under.is_visible_in_tree())
		assert_true(offer.under.text.begins_with(Words.text(session.kernel.names, Msg.person(who))), offer.under.text)
		for told in offer.get_tooltip().split("\n"):
			assert_string_contains(offer.under.text, told)
	assert_eq(_kernel.priced, offers.size(), "and the hint asks for none again")


## The order runs on another day than the one its offer was made on: the hint tells that day's price.
func test_a_hint_prices_the_offer_again_once_the_state_has_moved() -> void:
	var court := _court()
	_close_a_month()
	var offer := court.suggestion_buttons()[0] as OfferButton
	offer.get_tooltip()
	session.fixture(func(s: GameState) -> void: s.realm.treasury += 5000.0)
	_kernel.priced = 0
	var hint := offer.get_tooltip()
	assert_eq(_kernel.priced, 1, "the state moved")
	var had: float = session.kernel.state.realm.treasury
	assert_true((session.run(&"try_execute", [offer.offer["request"]]) as OrderOutcome).ok)
	var took := roundi(had - session.kernel.state.realm.treasury)
	if took > 0:
		assert_string_contains(hint, "Costs %d gold" % took)


func test_the_seal_and_the_top_bar_fill_themselves_once() -> void:
	var seal: CountingSeal = autofree(CountingSeal.new())
	add_child(seal)
	var bar: Node = load("res://scenes/hud/top_bar.tscn").instantiate()
	bar.set_script(CountingTopBar)
	add_child_autofree(bar)
	seal.filled = 0
	(bar as CountingTopBar).filled = 0
	session.run(&"next_tick")
	assert_eq(seal.filled, 1)
	assert_eq((bar as CountingTopBar).filled, 1)
	assert_ne((bar as CountingTopBar).delta_text("treasury"), "", "with the month that closed in it")


## A day that moved the state leaves the seal's row and the bar's month to what is left of the next frames.
func test_the_seal_and_the_months_figures_wait_for_a_share_of_a_frame() -> void:
	var seal: CountingSeal = autofree(CountingSeal.new())
	add_child(seal)
	var bar: TopBar = load("res://scenes/hud/top_bar.tscn").instantiate()
	add_child_autofree(bar)
	LookTables.numbers["frame_share_ms"] = 6.0
	session.frame_share = autofree(FrameShare.new())
	session.frame_share.steps_a_frame = 1
	seal.filled = 0
	assert_true(RealmEconomy.is_warm(session.kernel.data, session.kernel.state), "what costs is not the realm alone")
	var before := bar.monthly_text("treasury")
	session.fixture(func(s: GameState) -> void: Purses.move(s, "treasury", 100.0, "a toll"))
	assert_eq(seal.filled, 0, "nothing in the frame of the day's end")
	assert_eq(bar.monthly_text("treasury"), before)
	seal.nudge()
	for i in 80:   # the month ahead is told over some tens of frames, a step a frame here
		session.frame_share.share_out()
	assert_eq(seal.filled, 1)
	assert_eq(bar.monthly_text("treasury"), "%+d" % (before.to_int() + 100))
	LookTables.numbers["frame_share_ms"] = 0.0
	session.frame_share = null
