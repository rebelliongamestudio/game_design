extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
const WarrantRider := preload("res://tests/fixtures/warrant_rider.gd")

func _fixture() -> Dictionary:
	var repo := SuiteData.repo()
	var state := SuiteData.summoned(repo, SuiteData.campaign(repo, 944))
	var codes := state.regiments.keys()
	codes.sort()
	var enemy := String(state.foes.keys()[0])
	state.battles.assign([Battle.from_dict({"id": 944, "att": {"units": [codes[0], codes[1]]}, "def": {"units": [enemy]}, "rounds": 0})])
	state.metrics.treasury = 100
	return {"repo": repo, "state": state, "a": String(codes[0]), "b": String(codes[1]), "enemy": enemy}

func _request(f: Dictionary, id: String, task := "flank", unit := "") -> ActionRequest:
	return ActionRequest.make("BATTLE_TASK", {"request_id": id, "regiment": f.a if unit == "" else unit,
		"battle_id": 944, "task": task, "target_unit": f.enemy})

## The king is far away: the task arrives at once and costs its filing alone; asked again, a saved
## request changes nothing.
func test_a_task_arrives_at_once_and_a_retry_is_inert() -> void:
	var f := _fixture()
	var actions := ActionSystem.new(f.repo)
	var req := _request(f, "paid")
	assert_eq(actions.validate(req, f.state), Msg.ok())
	var out := actions.execute(req, f.state)
	assert_true(out.ok)
	if not out.ok: return
	assert_eq(int(f.state.metrics.treasury), 99)
	assert_eq(f.state.post.couriers.size(), 0)
	assert_eq(BattleTaskSystem.current(f.state, f.a).request.task, "flank")
	assert_null(BattleTaskSystem.current(f.state, f.b))
	var saved := SuiteData.reloaded(f.state)
	saved.metrics.treasury = 0
	var before: Dictionary = saved.to_dict()
	assert_eq(actions.execute(req, saved).to_dict(), out.to_dict())
	assert_eq(saved.to_dict(), before)
	req.params.task = "defend"
	assert_false(actions.execute(req, saved).ok)
	assert_eq(saved.to_dict(), before)

## A unit on its way off the field obeys no battle task: the player is told so and pays nothing.
func test_a_unit_that_leaves_the_field_is_given_no_task() -> void:
	var f := _fixture()
	Regiment.edit_of(f.state, f.a).tie.battle_retreat = true
	var actions := ActionSystem.new(f.repo)
	for task: String in ["pursue", "retreat"]:
		var request := ActionRequest.make("BATTLE_TASK", {"request_id": task, "regiment": f.a, "battle_id": 944, "task": task, "target_unit": ""})
		assert_eq(Msg.key_of(actions.validate(request, f.state)), "order.refused.unit_task_leaving")
		assert_false(actions.execute(request, f.state).ok)
	assert_eq(int(f.state.metrics.treasury), 100)


func test_invalid_authority_scope_and_unaffordable_requests_are_atomic() -> void:
	var f := _fixture()
	var actions := ActionSystem.new(f.repo)
	for patch: Dictionary in [{"source": "general"}, {"issuer": "king"}, {"formation": "unknown_shape"}, {"formation": 3},
			{"regiment": f.enemy}, {"battle_id": 945}, {"target_unit": f.a}, {"task": "unknown"},
			{"request_id": ""}, {"battle_id": 944.5}]:
		var req := _request(f, "bad")
		req.params.merge(patch, true)
		var before: Dictionary = f.state.to_dict()
		assert_ne(actions.validate(req, f.state), Msg.ok())
		assert_eq(f.state.to_dict(), before)
	f.state.metrics.treasury = 0
	var before: Dictionary = f.state.to_dict()
	assert_ne(actions.validate(_request(f, "poor"), f.state), Msg.ok())
	assert_eq(f.state.to_dict(), before)

func test_shared_courier_replaces_on_receipt_only_and_keeps_unit_b_untouched() -> void:
	var f := _fixture()
	WarrantRider.send(f.repo, f.state, _request(f, "first"))
	WarrantRider.send(f.repo, f.state, _request(f, "second", "defend"))
	assert_eq(f.state.post.couriers.size(), 1)
	var saved := SuiteData.reloaded(f.state)
	assert_eq(CourierArrivals.deliver(f.repo, saved, saved.post.couriers[0]).what, "delivered")
	assert_eq(BattleTaskSystem.current(saved, f.a).request.id, "second")
	assert_null(BattleTaskSystem.current(saved, f.b))
	assert_eq(saved.battle.unit_tasks[f.a].orders.first.status, "replaced")
	var before: Dictionary = saved.to_dict()
	BattleTaskSystem.deliver_task(f.repo, saved, "first")
	assert_eq(saved.to_dict(), before)

func test_receipt_rechecks_law_and_missing_unit_and_deadline_lapse_pending_task() -> void:
	for problem: String in ["law", "missing", "deadline"]:
		var f := _fixture()
		var courier := WarrantRider.send(f.repo, f.state, _request(f, problem))
		if problem == "law":
			f.state.battles[0].talk.parley = ParleyTerms.from_dict({"agreed": {"ceasefire": {"policy": "protect"}}, "parties": Battle.members_of(f.state.battles[0]).to_dict()})
			assert_eq(CourierArrivals.deliver(f.repo, f.state, courier).what, "lapsed")
		else:
			if problem == "missing":
				f.state.regiments.erase(f.a)
			else:
				courier.days = int(f.repo.bal("courier_max_days"))
			var events: Array[CourierRide] = []
			CourierArrivals.ride_one(f.repo, f.state, courier, f.state.absolute_day(), events)
		assert_eq(f.state.battle.unit_tasks[f.a].orders[problem].status, "invalid")
		assert_null(BattleTaskSystem.current(f.state, f.a))

func test_reserved_gold_and_foreign_realm_cannot_fund_or_receive_task() -> void:
	var f := _fixture()
	var actions := ActionSystem.new(f.repo)
	f.state.metrics.treasury = 1
	f.state.battle_orders.append(BattleOrder.new(BattleOrder.Request.new("promise")))
	BattleOrder.find(f.state, "promise").reserved_gold = 1
	assert_ne(actions.validate(_request(f, "reserved"), f.state), Msg.ok())
	f.state.battle_orders.clear()
	f.state.metrics.treasury = 100
	Unit.edit_of(f.state, f.a).kingdom_code = f.repo.resolve_realm("raider_realm")
	assert_ne(actions.validate(_request(f, "foreign"), f.state), Msg.ok())

func test_delivery_rejects_changed_realm_or_wrong_courier_recipient() -> void:
	var f := _fixture()
	var courier := WarrantRider.send(f.repo, f.state, _request(f, "sent"))
	var wrong := courier.clone()
	wrong.target = f.b
	assert_eq(CourierArrivals.deliver(f.repo, f.state, wrong).what, "lapsed")
	assert_eq(f.state.battle.unit_tasks[f.a].orders.sent.status, "pending")
	Unit.edit_of(f.state, f.a).kingdom_code = f.repo.resolve_realm("raider_realm")
	assert_eq(CourierArrivals.deliver(f.repo, f.state, courier).what, "lapsed")
	assert_eq(f.state.battle.unit_tasks[f.a].orders.sent.status, "invalid")

func test_non_text_request_ids_are_refused_without_mutation() -> void:
	var f := _fixture()
	var actions := ActionSystem.new(f.repo)
	for id: Variant in [42, null, [], {}]:
		var req := _request(f, "malformed")
		req.params.request_id = id
		var before: Dictionary = f.state.to_dict()
		assert_ne(actions.validate(req, f.state), Msg.ok())
		assert_false(actions.execute(req, f.state).ok)
		assert_eq(f.state.to_dict(), before)

func _cancel(f: Dictionary, id: String) -> ActionRequest:
	return ActionRequest.make("BATTLE_TASK_CANCEL", {"request_id": id, "regiment": f.a, "battle_id": 944})

func test_a_cancellation_on_the_road_blocks_the_older_warrant_after_json() -> void:
	var f := _fixture()
	WarrantRider.send(f.repo, f.state, _request(f, "active"))
	BattleTaskSystem.deliver_task(f.repo, f.state, "active")
	WarrantRider.send(f.repo, f.state, _request(f, "late", "defend"))
	WarrantRider.send(f.repo, f.state, _cancel(f, "cancel"))
	assert_eq(BattleTaskSystem.current(f.state, f.a).request.id, "active", "not before it is received")
	var saved := SuiteData.reloaded(f.state)
	var courier: Courier = saved.post.couriers[0].clone()
	courier.orders = [CourierOrder.UnitWarrant.new("cancel")]
	assert_eq(CourierArrivals.deliver(f.repo, saved, courier).what, "delivered")
	assert_null(BattleTaskSystem.current(saved, f.a))
	assert_eq(saved.battle.unit_tasks[f.a].orders.active.status, "cancelled")
	assert_false(Msg.is_blank(saved.battle.unit_tasks[f.a].orders.active.reason))
	assert_eq(BattleTaskSystem.deliver_task(f.repo, saved, "late").status, "superseded")
	var before: Dictionary = saved.to_dict()
	assert_eq(BattleTaskSystem.deliver_task(f.repo, saved, "cancel").status, "received")
	assert_eq(saved.to_dict(), before)
	assert_null(BattleTaskSystem.current(saved, f.b))

func test_a_cancellation_is_paid_for_and_a_later_task_arrives() -> void:
	var f := _fixture()
	var actions := ActionSystem.new(f.repo)
	assert_eq(actions.validate(_cancel(f, "empty"), f.state), Msg.ok())
	if not Msg.is_ok(actions.validate(_cancel(f, "empty"), f.state)): return
	assert_true(actions.execute(_cancel(f, "empty"), f.state).ok)
	assert_eq(int(f.state.metrics.treasury), 99)
	assert_eq(f.state.post.couriers.size(), 0)
	assert_null(BattleTaskSystem.current(f.state, f.a))
	var before: Dictionary = f.state.to_dict()
	var conflicting := _cancel(f, "empty")
	conflicting.action_code = "BATTLE_TASK"
	assert_false(actions.execute(conflicting, f.state).ok)
	assert_eq(f.state.to_dict(), before)
	assert_true(actions.execute(_request(f, "new"), f.state).ok)
	assert_eq(BattleTaskSystem.current(f.state, f.a).request.id, "new")

func test_cancellation_refusals_and_cross_action_reuse_are_atomic() -> void:
	var f := _fixture()
	var actions := ActionSystem.new(f.repo)
	for patch: Dictionary in [{"regiment": f.enemy}, {"battle_id": 945}, {"task": "flank"},
			{"source": "general"}, {"request_id": 42}, {"battle_id": 944.5}]:
		var req := _cancel(f, "bad")
		req.params.merge(patch, true)
		var before: Dictionary = f.state.to_dict()
		assert_false(actions.execute(req, f.state).ok)
		assert_eq(f.state.to_dict(), before)
	assert_true(actions.execute(_request(f, "used"), f.state).ok)
	var before: Dictionary = f.state.to_dict()
	assert_false(actions.execute(_cancel(f, "used"), f.state).ok)
	assert_eq(f.state.to_dict(), before)
	f.state.metrics.treasury = 0
	before = f.state.to_dict()
	assert_false(actions.execute(_cancel(f, "poor"), f.state).ok)
	assert_eq(f.state.to_dict(), before)

func test_cancellation_receipt_rechecks_control_and_lapses_with_courier() -> void:
	for problem: String in ["foreign", "missing", "battle", "deadline"]:
		var f := _fixture()
		var courier := WarrantRider.send(f.repo, f.state, _cancel(f, problem))
		match problem:
			"foreign": Unit.edit_of(f.state, f.a).kingdom_code = f.repo.resolve_realm("raider_realm")
			"missing": f.state.regiments.erase(f.a)
			"battle": f.state.battles.clear()
			"deadline": courier.days = int(f.repo.bal("courier_max_days"))
		if problem in ["missing", "deadline"]:
			var events: Array[CourierRide] = []
			CourierArrivals.ride_one(f.repo, f.state, courier, f.state.absolute_day(), events)
		else:
			assert_eq(CourierArrivals.deliver(f.repo, f.state, courier).what, "lapsed")
		assert_eq(f.state.battle.unit_tasks[f.a].orders[problem].status, "invalid")

func test_cancel_can_arrive_under_ceasefire_without_executing_old_attack() -> void:
	var f := _fixture()
	var actions := ActionSystem.new(f.repo)
	assert_true(actions.execute(_request(f, "attack"), f.state).ok)
	f.state.battles[0].talk.parley = ParleyTerms.from_dict({"agreed": {"ceasefire": {"policy": "protect"}}, "parties": Battle.members_of(f.state.battles[0]).to_dict()})
	assert_eq(actions.validate(_cancel(f, "stop"), f.state), Msg.ok())
	if not Msg.is_ok(actions.validate(_cancel(f, "stop"), f.state)): return
	assert_true(actions.execute(_cancel(f, "stop"), f.state).ok)
	assert_null(BattleTaskSystem.current(f.state, f.a))
	assert_eq(f.state.battle.unit_tasks[f.a].orders.attack.status, "cancelled")

func test_cancel_respects_reserved_gold_and_rejects_assignment_alias() -> void:
	var f := _fixture()
	var actions := ActionSystem.new(f.repo)
	f.state.metrics.treasury = 1
	f.state.battle_orders.append(BattleOrder.new(BattleOrder.Request.new("reserved")))
	BattleOrder.find(f.state, "reserved").reserved_gold = 1
	var before: Dictionary = f.state.to_dict()
	assert_false(actions.execute(_cancel(f, "reserved"), f.state).ok)
	assert_eq(f.state.to_dict(), before)
	assert_false(actions.execute(_request(f, "alias", "cancel"), f.state).ok)
	assert_eq(f.state.to_dict(), before)

func test_cancellation_is_received_when_the_actual_courier_finishes_riding() -> void:
	var f := _fixture()
	WarrantRider.send(f.repo, f.state, _request(f, "old"))
	BattleTaskSystem.deliver_task(f.repo, f.state, "old")
	WarrantRider.send(f.repo, f.state, _cancel(f, "riding"))
	var saved := SuiteData.reloaded(f.state)
	var courier: Courier = saved.post.couriers[0]
	# Resume the saved rider at the recipient after his final road segment.
	courier.x_m = courier.aim_x_m
	courier.y_m = courier.aim_y_m
	courier.path = []
	assert_eq(BattleTaskSystem.current(saved, f.a).request.id, "old")
	var events := CourierArrivals.ride_day(f.repo, saved)
	assert_eq(events.size(), 1)
	assert_eq(events[0].what, "delivered")
	assert_eq(saved.post.couriers.size(), 0)
	assert_null(BattleTaskSystem.current(saved, f.a))
	assert_eq(saved.battle.unit_tasks[f.a].orders.old.status, "cancelled")

func _with_formation(f: Dictionary, id: String, formation: String) -> ActionRequest:
	var req := _request(f, id)
	req.params["formation"] = formation
	return req

func test_a_task_with_any_formation_is_refused_without_mutation() -> void:
	var f := _fixture()
	f.state.battles[0].spot = Battle.Spot.new()
	var actions := ActionSystem.new(f.repo)
	var before: Dictionary = f.state.to_dict()
	for formation: String in f.repo.battle_formations:
		var req := _with_formation(f, "shaped:" + formation, formation)
		assert_eq(actions.validate(req, f.state), Msg.make(BattleFormation.RETIRED), "formations are retired (R-H)")
		assert_false(actions.execute(req, f.state).ok)
	assert_eq(f.state.to_dict(), before, "no fee, courier or deployment")
