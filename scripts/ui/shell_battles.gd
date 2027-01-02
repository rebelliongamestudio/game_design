class_name ShellBattles
extends RefCounted
## The battles over the screens: the encounter that asks for a decision, the
## battle's questions, the side's orders at the map's edge, the prisoners' and the reports' panels, a man's record and the slips over the map.
## GameShell makes one (`battles`) and lends it its tree and its overlays
## through `host`.

## The shell these stand in.
var host: GameShell
## The decision over the map (a test hands its double before the overlays are made).
var encounter: BattleEncounterPanel
## The parley's window (BATTLE_PARLEY.md §6): the champion's choice, then its result.
var parley: BattleParleyPanel
## The stand-off's choice of tactics.
var tactics: BattleTacticsPanel
var panel: BattlePanel
## The order for the crown's whole side, at the map's right edge.
var orders: BattleOrderPanel
## The battles' slips at the map's top edge.
var strip: BattleStrip
## Made on first use, as are the reports' panel and the record.
var prisoner_panel: PrisonerPanel
var report_panel: BattleReportPanel
var dossier: Control
## Counts the kernel's revisions seen, so the map takes a new battle snapshot only on a change.
var view_revision := 0
## The token of the decision whose deployment the player is looking at, its notice put away: "" none.
var __reviewed := ""
## The token of the last decision whose deployment he looked at, the notice back or not.
var __looked_at := ""
## The battle whose orders stand open: -1 none. A decision covers them until it is answered.
var __ordering := -1
## Whether a battle's question waits for what the player is reading (__is_reading).
var __put_off := false
## Opens the outcome of the duel or the rite the map acts out; not valid while none waits to be told.
## A method of the window, never a lambda: one that names a member would hold this object, and it would outlive its shell.
var __tell := Callable()
var __watched_s := 0.0  ## how long the show has been waited for
var __rides := false    ## it was seen to begin


func _init(shell: GameShell) -> void:
	host = shell


## The encounter panel that asks for a battle's decision over the map.
func make_encounter() -> void:
	if encounter == null:
		encounter = load("res://scenes/panels/battle_encounter_panel.tscn").instantiate()
	if encounter.is_inside_tree():
		return
	encounter.name = "BattleEncounterPanel"
	encounter.decision_selected.connect(__on_decision_selected)
	encounter.deployment_requested.connect(__on_deployment)
	host.add_child(encounter)
	host.set_switch_rule(encounter, __encounter_on_switch)
	if not host.get_viewport().size_changed.is_connected(__fit_encounter):
		host.get_viewport().size_changed.connect(__fit_encounter)


## The parley's window, made over the encounter's place.
func make_parley() -> void:
	parley = host.new_overlay("res://scenes/panels/battle_parley_panel.tscn", "BattleParleyPanel")
	parley.decision_selected.connect(__on_parley_selected)
	parley.to_battle.connect(__on_parley_read)
	parley.go_on.connect(__on_parley_read)
	# the result holds the clock while it stands; however it closes, the hold goes with it, but not while the
	# outcome has yet to be told
	parley.visibility_changed.connect(func() -> void:
		if not parley.visible and not __tell.is_valid():
			host.session.clock.release("parley_result"))
	host.place_overlay(parley, func(new_state: GameShell.State) -> void: if new_state == GameShell.State.MENU: forget_parley())


## The choice of tactics, made after the parley's window.
func make_tactics() -> void:
	tactics = host.new_overlay("res://scenes/panels/battle_tactics_panel.tscn", "BattleTacticsPanel")
	tactics.decision_selected.connect(__on_tactics_selected)
	tactics.weighed.connect(__on_tactics_weighed)
	tactics.aimed.connect(__on_tactics_aimed)
	host.place_overlay(tactics, func(new_state: GameShell.State) -> void: if new_state == GameShell.State.MENU: tactics.hide())


## The battle's questions and its orders, made with the last overlays: a question opens by itself,
## the orders from the map.
func make_panel() -> void:
	panel = host.new_overlay("res://scenes/panels/battle_panel.tscn")
	host.add_child(panel)
	host.set_switch_rule(panel, __panel_on_switch)
	panel.decision_selected.connect(__on_decision_selected)
	orders = host.new_overlay("res://scenes/panels/battle_order_panel.tscn")
	host.place_overlay(orders, func(_s: GameShell.State) -> void: __end_orders())
	orders.order_requested.connect(on_order)
	orders.closed.connect(__end_orders)
	host.session.battle_view_requested.connect(open_for)
	host.session.on(&"revision", refresh_panel)


## The battles' slips over the map of whichever screen shows.
func make_strip() -> void:
	strip = host.new_overlay("res://scenes/hud/battle_strip.tscn", "BattleStrip", true)
	strip.battle_chosen.connect(__look_at)
	strip.notice_requested.connect(__end_review)
	host.place_overlay(strip, func(new_state: GameShell.State) -> void:
		strip.visible = new_state != GameShell.State.MENU
		__fit_encounter())


## The battles the crown knows, whenever the map takes a new snapshot of them (ShellDay).
func show_fields(fields: Array[BattleMapView.Site]) -> void:
	if strip != null:
		strip.show_fields(fields)
		__fit_encounter()


## Turns the camera to a battle; the orders, when they stand open, turn to it too.
func __look_at(battle_id: int) -> void:
	if __ordering >= 0:
		__ordering = battle_id
		__show_orders()
	var screen := host.reign_screen()
	if screen != null and screen.map3d_view() != null:
		screen.map3d_view().look_at_battle(battle_id)


## The encounter, the parley, the tactics, the slips and the orders stand over the active map: fitted to its bounds.
func __fit_encounter() -> void:
	if encounter == null or host.reign_screen() == null:
		return
	var map: Control = host.reign_screen().map_panel()
	if not map.item_rect_changed.is_connected(__fit_encounter):
		map.item_rect_changed.connect(__fit_encounter)
	if encounter.visible:
		encounter.center_on(map.get_global_rect())
	if parley != null and parley.visible:
		parley.fit_to(map.get_global_rect())
	if tactics != null and tactics.visible:
		tactics.fit_to(map.get_global_rect())
	if strip != null:
		strip.place_over(map.get_global_rect())
	if orders != null and orders.visible:
		orders.place_over(map.get_global_rect())


## "Review deployment": the notice and the talk are put away and the camera frames both lines. The decision
## still waits, so the clock stays held; the strip's button brings the notice back, the council's handle the talk.
func __on_deployment() -> void:
	var decision: KingQuestion = host.session.kernel.query(&"pending_decision")
	if decision == null:
		return
	__reviewed = decision.token
	encounter.hide()
	strip.review(true)
	__show_the_field(__reviewed, decision.battle_id)


## The talk is put away and the camera frames the battle `battle_id`, whose decision `token` waits: its
## first day will run slowly.
func __show_the_field(token: String, battle_id: int) -> void:
	__looked_at = token
	host.reign_screen().leave_council()
	var stage := host.current_screen as ConversationScene
	if stage != null:
		stage.put_talk_away()
	__look_at(battle_id)


func __end_review() -> void:
	__reviewed = ""
	strip.review(false)
	refresh_encounter()


func show_decision(pending: KingQuestion) -> void:
	if host.state == GameShell.State.MENU or encounter == null or not host.session.kernel.has_reign():
		return
	__put_off = __is_reading()
	if __put_off:
		encounter.hide()
		return
	# the session hands the raw pending decision; each window words what it shows
	var decision := host.session.kernel.battles.decision(pending)
	var view := __battle_view()
	if orders != null:
		orders.hide()
	if decision.kind != BattleTacticChoice.KIND:
		tactics.hide()
	if decision is DecisionView.Tactics:
		encounter.hide()
		panel.hide()
		parley.hide()
		__open_tactics(decision)
	elif decision is DecisionView.Called:
		encounter.hide()
		panel.hide()
		__open_parley(decision)
	elif decision is DecisionView.Event:
		encounter.hide()
		parley.hide()
		panel.show_view(view)
	elif view.field_of(decision.battle_id) != null:
		panel.hide()
		parley.hide()
		encounter.open(decision)
		__fit_encounter()
	host.raise_overlays()


## Each frame: what the map has acted out is told, and a battle's question that waited for the player opens
## once he has closed what he was reading.
## The clock is held for it all the while.
func bring_decision() -> void:
	__watch_on()
	if __put_off and not __is_reading():
		__put_off = false
		refresh_encounter()


## Whether the player still has before him something to answer or to read: a scene of the talk with its
## outcome, a card of the chapter, or a report.
func __is_reading() -> bool:
	var stage := host.current_screen as ConversationScene
	if stage != null and stage.authored_scene_on() and not stage.is_put_off():
		return true
	return host.cards.stands() or [report_panel, host.report_popup()].any(
		func(o: Control) -> bool: return o != null and o.visible)


## The kind of the decision that waits before the player, "" for none. One that waits for what he is
## reading is not before him yet (`bring_decision`).
func asked_kind() -> String:
	if __put_off:
		return ""
	var pending: KingQuestion = host.session.kernel.query(&"pending_decision")
	return pending.kind if pending != null else ""


## What an open page says of the battle's question behind it; Msg.ok() while none waits there.
func waits_behind() -> Dictionary:
	var pending: KingQuestion = host.session.kernel.query(&"pending_decision")
	if pending == null or __put_off or pending.token == __reviewed:
		return Msg.ok()
	var place: Variant = host.session.kernel.battles.name_of(pending.battle_id)
	return Msg.make("ui.shell.waits_behind_unnamed") if Msg.is_blank(place) \
		else Msg.make("ui.shell.battle_waits_behind", {"place": place})


func __battle_view() -> BattleView:
	return host.session.kernel.query(&"battle_view")


## A new parley turns the camera to the field between the lines (the player may move it
## after: showing the same parley again, or its next step, leaves the camera
## where he put it).
func __open_parley(decision: DecisionView.Called) -> void:
	if __parley_of(parley.token()) != __parley_of(decision.token):
		__look_at_field(decision.place_pack, "map3d_parley_camera_m")
	parley.show_parley(decision)
	__fit_encounter()


## The parley a step's token belongs to: the token without the step's name.
static func __parley_of(token: String) -> String:
	return token.trim_suffix(":" + BattleEnvoys.STEP).trim_suffix(":" + BattleKingsRite.STEP)


## A new choice of tactics turns the camera as a new parley does, with the field beside the panel.
func __open_tactics(decision: DecisionView.Tactics) -> void:
	var is_new := tactics.token() != decision.token
	var view := __map3d()
	tactics.show_choice(decision, view != null and view.is_loaded())
	__fit_encounter()
	if is_new:
		__look_at_field(decision.place_pack, "map3d_tactics_camera_m", Vector2(tactics.aside(), 0))


func __look_at_field(place_pack: Vector2, distance_key: String, aside := Vector2.ZERO) -> void:
	var view := __map3d()
	if view != null:
		view.look_at_pack(place_pack, LookTables.number(distance_key), aside)


func __map3d() -> Map3DView:
	var screen := host.reign_screen()
	return screen.map3d_view() if screen != null else null


func __on_tactics_weighed(weighed: Dictionary, pointed: Dictionary) -> void:
	var view := __map3d()
	if view != null:
		view.weigh_tactics(weighed, pointed)


func __on_tactics_aimed(foes: Array[String], chosen: String) -> void:
	var view := __map3d()
	if view == null:
		return
	if not view.foe_clicked.is_connected(tactics.pick_foe):
		view.foe_clicked.connect(tactics.pick_foe)
	view.aim_foes(foes, chosen)


## "To battle": an accepted answer closes the window and the clock runs on at the speed the player
## had; a refused one says why.
func __on_tactics_selected(token: String, choice: String) -> void:
	var result := await __on_decision_selected(token, choice)
	if result.status == DecisionReply.INVALID:
		tactics.show_status(Words.text(host.session.kernel.names, result.error))
	elif result.is_ok():
		tactics.hide()
		host.session.clock.set_speed(host.session.clock.resume_speed)


## The parley answered: an accepted answer (or one already given) keeps the window, shows
## how the envoys' talk, the duel or the rite ended and holds the clock until it is read; the envoys sent
## back with no terms bring the champions at once, and a step passed over the next; a refused answer says why.
func __on_parley_selected(token: String, choice: String) -> void:
	var battle_id := parley.battle_id()
	var result := await __on_decision_selected(token, choice)
	if result.status == DecisionReply.INVALID:
		parley.show_status(Words.text(host.session.kernel.names, result.error))
		return
	if not result.is_ok():
		return
	var parley_reply := result as BattleParley.Reply
	if parley_reply != null and parley_reply.talk != null:
		if choice == BattleEnvoys.REFUSE:   # nothing was asked, so there is nothing to read
			__on_parley_read()
			return
		parley.show_talk(parley_reply.talk)
		host.session.clock.hold("parley_result")
		__fit_encounter()
		return
	if parley_reply != null and choice == BattleKingsRite.PASS and parley_reply.duel == null:
		__on_parley_read()   # the king did nothing: there is nothing to read
		return
	if parley_reply != null and parley_reply.rite != null:
		__watch(parley.show_rite.bind(parley_reply.rite))
		return
	var field := __battle_view().field_of(battle_id)
	if field != null:
		if field.duel != null and field.duel.rite_waits and choice == BattleKingsRite.PASS:
			__on_parley_read()   # no champion rode, and the king's own step comes next
			return
		if field.duel == null or field.duel.winner == "":   # nobody rode: there is nothing to watch
			host.session.clock.hold("parley_result")
			parley.show_result(field.duel)
			__fit_encounter()
		else:
			__watch(parley.show_result.bind(field.duel))


## The duel or the rite is watched first and read afterwards: the window folds to one line, the camera goes
## to the riders as they set out, and `tell` opens the outcome once the map has shown it, or a click on the
## map has ended the show. Where no map stands to act it out it is told at once.
func __watch(tell: Callable) -> void:
	host.session.clock.hold("parley_result")
	__tell = tell
	__watched_s = 0.0
	__rides = false
	var view := __map3d()
	if view == null or not view.is_loaded() or not view.is_visible_in_tree():
		__tell_outcome()
		return
	parley.show_watching()
	__fit_encounter()


## The parley's window of a reign that is left or replaced closes, and what it had still to tell is dropped.
func forget_parley() -> void:
	__tell = Callable()
	parley.hide()
	host.session.clock.release("parley_result")   # it may have been closed already, over an outcome not told


## DEV MODE has run the reign on and answered what was asked: those questions and outcomes go, for nobody can answer
## them any more, and what waits now opens its own window.
func catch_up() -> void:
	forget_parley()
	panel.hide()
	refresh_encounter()


## Each frame while an outcome waits to be told. The WAR ROOM closes the window over the show: the clock stays
## held, and the show goes on as the room is left. On a screen without a map the outcome opens at once.
func __watch_on() -> void:
	if not __tell.is_valid() or host.war_room_is_open():
		return
	var view := __map3d()
	if view == null:
		__tell_outcome()
		return
	if not parley.visible:
		parley.show_watching()
		__fit_encounter()
	var data := host.session.kernel.data
	if view.is_showing_untold():
		if not __rides:
			view.look_at_show(LookTables.number("map3d_show_camera_m"))
		__rides = true
		return
	__watched_s += minf(host.get_process_delta_time(), 0.1)   # a slow frame is no reason to give up on the show
	if __rides or __watched_s >= LookTables.number("map3d_show_wait_s"):
		__tell_outcome()


func __tell_outcome() -> void:
	var tell := __tell
	__tell = Callable()
	tell.call()
	__fit_encounter()


## The result is read ("Go on", "To battle"): the window closes (letting the result's hold go)
## and the clock runs on at the speed the player had; the parley's next step stops it again.
func __on_parley_read() -> void:
	parley.hide()
	var view := __map3d()
	if view != null:
		view.look_back()
	host.session.clock.set_speed(host.session.clock.resume_speed)


## An answer to a decision. A battle whose deployment he looked at begins before him: its first day runs
## slowly. The crown's own storm does so whether he looked first or not.
func __on_decision_selected(token: String, choice: String) -> DecisionReply:
	var asked: KingQuestion = host.session.kernel.query(&"pending_decision")
	if token != __looked_at and asked != null and asked.token == token:
		var storm := host.session.kernel.battles.decision(asked) as DecisionView.Encounter
		if storm != null and storm.ours:
			__show_the_field(token, storm.battle_id)
	var result: DecisionReply = await host.session.ask(&"resolve_battle_decision", [token, choice])
	if token == __looked_at and result.is_ok():
		__looked_at = ""
		host.session.clock.watch_a_day()
	if host.session.kernel.query(&"pending_decision") != null:
		show_decision(host.session.kernel.query(&"pending_decision"))
		if result.status == DecisionReply.INVALID and panel.visible: panel.show_refusal(result.error)
	else:
		encounter.hide()
		panel.hide()
	return result


## The orders for the side the regiment `code` fights on.
func open_for(code: String) -> void:
	for field in __battle_view().battles:
		for unit in field.units:
			if unit.code == code:
				__ordering = field.id
				__show_orders()
				return


## The orders as they stand: away while a decision waits, shut when their battle is over.
func __show_orders() -> void:
	var view := __battle_view()
	if view.decision != null:
		orders.hide()
		return
	var field := view.field_of(__ordering)
	if field == null:
		__end_orders()
		return
	orders.show_battle(field)
	host.raise_overlays()
	__fit_encounter()


func __end_orders() -> void:
	__ordering = -1
	orders.hide()


func refresh_panel() -> void:
	view_revision += 1
	if host.session.kernel.has_reign():
		if prisoner_panel != null and prisoner_panel.visible:
			prisoner_panel.show_view(__battle_view().prisoners)
		if report_panel != null and report_panel.visible:
			report_panel.show_view(host.session.kernel.query(&"battle_view"), report_panel.battle_id())
	if panel != null and panel.visible and host.session.kernel.has_reign():
		panel.show_view(host.session.kernel.query(&"battle_view"))
	if __ordering >= 0 and host.session.kernel.has_reign():
		__show_orders()


func open_prisoners() -> void:
	if prisoner_panel == null:
		prisoner_panel = host.new_overlay("res://scenes/panels/prisoner_panel.tscn")
		host.add_child(prisoner_panel)
		host.set_switch_rule(prisoner_panel, func(_s: GameShell.State) -> void: prisoner_panel.hide())
		prisoner_panel.action_requested.connect(__on_prisoner_action)
		prisoner_panel.character_selected.connect(open_character_record)
	prisoner_panel.show_view(__battle_view().prisoners)
	host.raise_overlays()


## Every battle's result the king has had, the last one open.
func open_reports() -> void:
	__make_report_panel()
	report_panel.show_view(host.session.kernel.query(&"battle_view"))
	host.raise_overlays()


## The result of battle `battle_id`, from its letter.
func open_result(battle_id: int) -> void:
	__make_report_panel()
	report_panel.show_view(host.session.kernel.query(&"battle_view"), battle_id)
	host.raise_overlays()


## The result of a battle, as the day that ended it closes: the clock is held
## while it stands, and closing it sends its letter to the MISSIVE tab (ShellReports).
func open_result_of_the_day(battle_id: int) -> void:
	open_result(battle_id)
	host.session.clock.hold("battle_result")


## Whether a result opened by the day stands.
func result_of_the_day_stands() -> bool:
	return report_panel != null and report_panel.visible and host.session.clock.is_holding("battle_result")


## How the battle whose result stands before the player went (BattleReportPanel.told_end), "" for none.
func told_end() -> String:
	return report_panel.told_end() if report_panel != null else ""


func __make_report_panel() -> void:
	if report_panel != null:
		return
	report_panel = host.new_overlay("res://scenes/panels/battle_report_panel.tscn")
	host.add_child(report_panel)
	# as a spy's report, a result opened by the day stays over the event that same day may bring
	host.set_switch_rule(report_panel, func(new_state: GameShell.State) -> void:
		if new_state == GameShell.State.MENU or not result_of_the_day_stands():
			report_panel.hide())
	report_panel.closed.connect(func(from: Rect2) -> void:
		if host.session.clock.is_holding("battle_result"):
			host.session.clock.release("battle_result")
			host.reports.on_sealed(from))
	report_panel.visibility_changed.connect(func() -> void:
		if not report_panel.visible:
			host.session.clock.release("battle_result"))


func open_character_record(id: String) -> void:
	if dossier == null:
		dossier = host.new_overlay("res://scenes/panels/character_dossier.tscn")
		host.add_child(dossier)
		host.set_switch_rule(dossier, func(_s: GameShell.State) -> void: dossier.hide())
	InterfaceSounds.play(dossier, "person")
	dossier.show_character(id)
	host.raise_overlays()


func __on_prisoner_action(code: String, params: Dictionary) -> void:
	var outcome: OrderOutcome = await host.session.ask(&"try_execute", [ActionRequest.make(code, params)])
	prisoner_panel.show_view(__battle_view().prisoners)
	prisoner_panel.show_result(outcome)


func on_order(code: String, id: int, kind: String) -> void:
	var request_id := "battle-ui:%d:%d:%s" % [id, host.session.kernel.couriers.sent() + 1, kind]
	var outcome: OrderOutcome = await host.session.ask(&"try_execute", [ActionRequest.make("BATTLE_ORDER", {"regiment": code, "battle_id": id, "kind": kind, "request_id": request_id})])
	refresh_panel()
	orders.show_result(outcome)
	__fit_encounter()


## The kernel's `decision` event: the clock has already stopped for it (the session
## holds it, and a hold forgets the banked time); the encounter is redrawn.
func on_decision_changed(_decision: KingQuestion = null) -> void:   # an event with nothing to tell hands nothing over
	refresh_encounter()


func refresh_encounter() -> void:
	if encounter == null:
		return
	var decision: KingQuestion = host.session.kernel.query(&"pending_decision")
	if strip != null and (decision == null or decision.token != __reviewed):
		__reviewed = ""
		strip.review(false)
	if host.state == GameShell.State.MENU or decision == null \
			or host.war_room_is_open() \
			or decision.token == __reviewed:
		encounter.hide()
		if decision != null and parley != null:
			parley.hide()
		if tactics != null:
			tactics.hide()
		return
	show_decision(decision)


## A battle's question stays over a switch while a decision is pending.
func __panel_on_switch(new_state: GameShell.State) -> void:
	if new_state == GameShell.State.MENU or __battle_view().decision == null:
		panel.hide()


## The encounter closes with the old screen and reopens over the new one
## (not the title) while a decision is still pending.
func __encounter_on_switch(new_state: GameShell.State) -> void:
	encounter.hide()
	__reviewed = ""
	if strip != null:
		strip.review(false)
	if new_state != GameShell.State.MENU and host.session.kernel.query(&"pending_decision") != null:
		show_decision(host.session.kernel.query(&"pending_decision"))
