# scripts/kernel/pages/war_room.gd
class_name WarRoom
extends RefCounted
## What the WAR ROOM's plotting table shows. A piece stands where the
## regiment stands: _believed_position is the one place the table reads. The
## crown's OWN hosts are always drawn at their true state (the crown's own
## moves are ground truth); intel's blur — the last ARRIVED report's
## place — is for foreign hosts only: believed_hosts, which names none.
##
## `drawn` (code -> pack px) is where the 3D map DRAWS each regiment — its
## piece walks the kernel's next day by the day's share, so mid-day it stands
## up to a day's march ahead of Units.position_of (measured 6.5 pack px).
## The room's pieces must stand exactly where the map shows them,
## so a drawn spot wins; the screen hands it in (presentation only — the
## kernel never reads it, and a regiment the map does not draw keeps the
## kernel's).


## One unit of the crown's on the table.
class Piece:
	extends RefCounted
	var code := ""
	var at := Vector2.ZERO   ## pack px
	var naval := false
	var sheet := -1          ## the sheet it lies on, or the nearest


## The crown's units, split by the sheet that is laid.
class Split:
	extends RefCounted
	var on: Array[Piece] = []    ## inside its rect, or on no sheet at all and this the nearest
	var off: Array[Piece] = []


## The mark of an order to march, at its end.
class Pennant:
	extends RefCounted
	var at := Vector2.ZERO   ## pack px
	var status := ""         ## riding, countermanded or received
	var issued := 0          ## the absolute day its courier left, 0 once received


## A place where a report told of foreign men.
class Hint:
	extends RefCounted
	var id := ""             ## the same for every report about the place
	var at := Vector2.ZERO   ## pack px


static func _believed_position(repo: DataRepository, state: GameState, reg: Unit,
		drawn: Dictionary = {}) -> Vector2:
	var code := reg.regiment_code
	if drawn.has(code):
		return drawn[code]
	return Units.position_of(repo, state, reg)


## Where the crown KNOWS of foreign men: every spy report that has come in (a
## `spy` missive) whose
## `troops_foreign` span reaches war_intel_hint_min_heads, the newest about a
## place standing for it. Only what a report said, never a force the crown was not told of.
static func _intel_hints(repo: DataRepository, state: GameState) -> Array[Hint]:
	var out: Array[Hint] = []
	var least := int(repo.bal("war_intel_hint_min_heads"))
	var seen: Dictionary = {}
	for m in MissiveLog.newest_first(state, func(one: Missive) -> bool: return one.kind == "spy"):
		var key := m.subject.at
		if seen.has(key):
			continue
		seen[key] = true   # the newest report about a place stands for it
		var men := m.fact("troops_foreign") as Missive.Span
		if men != null and men.hi >= maxi(least, 1):
			var hint := Hint.new()
			hint.id = "h%d_%d" % [key.x, key.y]
			hint.at = Vector2(key)
			out.append(hint)
	return out


## The crown's units as pieces, one a unit, by code.
static func _pieces(repo: DataRepository, state: GameState, drawn: Dictionary = {}) -> Array[Piece]:
	var out: Array[Piece] = []
	for reg: Unit in Units.regiments_of(repo, repo.resolve_realm("player_realm"), state):
		var piece := Piece.new()
		piece.code = reg.regiment_code
		piece.at = _believed_position(repo, state, reg, drawn)
		piece.naval = reg.is_naval
		piece.sheet = WarSheets.sheet_of(repo, piece.at)
		out.append(piece)
	out.sort_custom(func(a: Piece, b: Piece) -> bool: return a.code < b.code)
	return out


## The pieces split by a sheet, computed once. `sheet` is a
## sheet's index or a laid union (WarSheets.union: its rect, its indices).
static func _partition(repo: DataRepository, state: GameState, sheet: Variant,
		drawn: Dictionary = {}) -> Split:
	var out := Split.new()
	var all := WarSheets.series(repo)
	var laid: WarSheets.Sheet = WarSheets.union(repo, [int(sheet)]) if sheet is int else sheet
	for p in _pieces(repo, state, drawn):
		# the sheet of a point that lies on any holds it (WarSheets.sheet_of)
		if laid != null and (laid.rect.has_point(p.at) or (laid.indices.has(p.sheet) and not all[p.sheet].rect.has_point(p.at))):
			out.on.append(p)
		else:
			out.off.append(p)
	return out


static func _on_sheet(repo: DataRepository, state: GameState, sheet: Variant,
		drawn: Dictionary = {}) -> Array[Piece]:
	return _partition(repo, state, sheet, drawn).on


static func _off_sheet(repo: DataRepository, state: GameState, sheet: Variant,
		drawn: Dictionary = {}) -> Array[Piece]:
	return _partition(repo, state, sheet, drawn).off


## The clip a frozen piece is posed in.
static func pose_action(order: String) -> String:
	match order:
		ArmySystem.ORDER_MARCH:
			return "MARCH"
		ArmySystem.ORDER_GARRISON:
			return "GARRISON"
	return "STANDBY"


## The pennant over a march order: where the newest ARMY_MARCH courier still
## riding for the regiment carries it ("riding"; one the regiment has since
## been ordered past — a newer order delivered — is set aside and plants
## nothing), else the march the column is under ("received"); null when neither.
## A garrison courier NEWER than the march's countermands it: the pennant
## stands with status "countermanded" (its `issued` the garrison courier's day)
## until he arrives, so Cancel march visibly lands on it. `issued` is the
## absolute day the courier left (riding / countermanded).
static func _pennant_of(repo: DataRepository, state: GameState, code: String) -> Pennant:
	var record := Units.record_or_start(repo, state, code)
	var delivered := record.order_given() if record != null else 0
	# each order ranked by its courier's id, then its place among his orders
	# (one courier may carry a march and the halt after it)
	var march: CourierOrder.March = null
	var issued := 0
	var halted := 0
	var march_k := -1
	var halt_k := -1
	for c in CourierSystem.riders(state):
		if c.target != code or c.id < delivered:
			continue
		for i in c.orders.size():
			var k := c.id * 1000 + i
			if c.orders[i] is CourierOrder.March and k > march_k:
				march = c.orders[i]
				issued = c.issued
				march_k = k
			elif c.orders[i].action_code == "ARMY_GARRISON" and k > halt_k:
				halted = c.issued
				halt_k = k
	var at := Vector2(-1, -1)
	var status := ""
	if march != null:
		at = march.dest_px(repo)
		status = "riding"
	elif ArmyRoute.order_of(repo, state, code) == ArmySystem.ORDER_MARCH:
		at = ArmyRoute.destination_of(repo, state, code)
		status = "received"
	else:
		return null
	if halt_k > march_k:
		status = "countermanded"
		issued = halted
	var out := Pennant.new()
	out.at = at
	out.status = status
	out.issued = issued
	return out


## The slip pinned beside a piece: heads under arms and whole months of stores
## (the bare figure, or a message the pieces word).
static func _tag_text(repo: DataRepository, state: GameState, code: String) -> Variant:
	var reg := Units.row(repo, code, state)
	var st := Units.record_or_start(repo, state, code)
	var heads := group(ArmySystem.under_arms(ArmySystem.headcount(repo, reg), st.to_dict() if st != null else {}))
	var use := ArmyStores.supply_use(repo, reg, state)
	if st == null or use <= 0:
		return heads
	@warning_ignore("integer_division")  # whole months in hand
	return Msg.make("war.tag.stores", {"heads": heads, "months": st.supplies / use})


static func group(n: int) -> String:
	var digits := str(absi(n))
	var out := ""
	while digits.length() > 3:
		out = "," + digits.substr(digits.length() - 3) + out
		digits = digits.substr(0, digits.length() - 3)
	return ("-" if n < 0 else "") + digits + out
