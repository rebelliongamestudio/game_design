class_name LedgerLinks
extends RefCounted
## The LEDGER's links between things as they stand: what a manor works and
## yields, who stands on and holds what, who sits where, the couriers, the
## reports and the court's relations.
## Read only; LedgerResolvers._run dispatches a link type to them.

# --- the links -------------------------------------------------------------

static func _rest(id: String) -> String:
	return id.substr(id.get_slice(":", 0).length() + 1)


## A link type whose links are written down
## (data/ledger/ledger_static_links.csv): the crown's own figure, no Intel
## subject.
static func _static_links(link_id: String, repo: DataRepository, id: String) -> Array[LedgerLink.Reading]:
	var out: Array[LedgerLink.Reading] = []
	for l in repo.ledger_static_links:
		if l.link_id == link_id and (id == l.from or id == l.to):
			out.append(LedgerLink.Reading.between(l.from, l.to, l.flow, "count"))
	return out


## The written-down node `id` (data/ledger/ledger_static_nodes.csv), or null.
static func _static_node(repo: DataRepository, id: String) -> LedgerStaticNode:
	for n in repo.ledger_static_nodes:
		if n.node_id == id:
			return n
	return null


## A manor's Intel subject, from ONE build per cell per memo — a galaxy asks
## for the same manor's subject from several readers (works, yields, holds,
## _stands_on, _part_of), each rebuilding MapCoords.cell_center's vertex
## average afresh; a pure function of repo + cell, safe to cache for the
## length of one memo. Every caller within that memo shares the cached target.
static func _manor_subj(repo: DataRepository, cell: int) -> MapTarget:
	if not LedgerResolvers._memo_active():
		return MapTargets.on_map(repo, MapTarget.manor(cell))
	var subjs: Dictionary = LedgerResolvers._memo_value("manor_subj", {})
	if not subjs.has(cell):
		subjs[cell] = MapTargets.on_map(repo, MapTarget.manor(cell))
		LedgerResolvers._memo_put("manor_subj", subjs)
	return subjs[cell]


## The crown's own intake a month — what reaches its two purses.
static func _intake(repo: DataRepository, state: GameState) -> MonthYield:
	var split := RealmEconomy.purses(repo, state)
	var out := MonthYield.new()
	out.add(split.lord)
	out.add(split.crown)
	return out


static func _controlled_manors(repo: DataRepository, state: GameState) -> Array:
	var out: Array = []
	for code: String in MapManors.controlled_provinces(repo, state):
		out.append_array(state.land.manors_of(code))
	return out


static func _works(repo: DataRepository, state: GameState, id: String) -> Array[LedgerLink.Reading]:
	if id.begins_with("peasants:"):
		var out: Array[LedgerLink.Reading] = []
		for cell: int in state.land.manors_of(_rest(id)):
			var line := RealmEconomy.line_of(repo, state, cell)
			out.append(LedgerLink.Reading.between(id, "manor:%d" % cell, line.people, "people", _manor_subj(repo, cell)))
		return out
	if id.begins_with("manor:"):
		var cell := int(_rest(id))
		var line := RealmEconomy.line_of(repo, state, cell)
		return [LedgerLink.Reading.between("peasants:" + state.land.province_of(cell), id,
			line.people, "people", _manor_subj(repo, cell))]
	return []


static func _part_of(repo: DataRepository, state: GameState, id: String) -> Array[LedgerLink.Reading]:
	if id.begins_with("manor:"):
		var cell := int(_rest(id))
		return [LedgerLink.Reading.tie(id, "province:" + state.land.province_of(cell),
			_manor_subj(repo, cell))]
	if id.begins_with("province:"):
		var out: Array[LedgerLink.Reading] = []
		for cell: int in state.land.manors_of(_rest(id)):
			out.append(LedgerLink.Reading.tie("manor:%d" % cell, id, _manor_subj(repo, cell)))
		return out
	return []


## A manor's yield of `key` (tax, civil, strategic). The tax thread asks
## Intel by the fact key a spy files it under ("tax", SpySystem._report), so
## a report's estimate reaches it; the goods keep "gold" (no report carries
## them yet). It is what the realm gets of it (HeldLand.gives_the_realm): a manor a foe holds has no thread. A house's dues have their own thread (LedgerFlows._dues).
static func _yields(repo: DataRepository, state: GameState, id: String, key: String,
		to_t: String) -> Array[LedgerLink.Reading]:
	var fact := "tax" if key == "tax" else "gold"
	if id.begins_with("manor:"):
		var cell := int(_rest(id))
		if MapManors.foe_town_of(repo, state, cell) != "":
			return []
		return [LedgerLink.Reading.between(id, "type:" + to_t, HeldLand.gives_the_realm(repo, state, cell).of(key), fact, _manor_subj(repo, cell)) \
			.of_goods(GoodsFigure.pool_of(key))]
	return []


static func _stands_on(repo: DataRepository, state: GameState, id: String) -> Array[LedgerLink.Reading]:
	if id.begins_with("manor:"):
		var cell := int(_rest(id))
		var out: Array[LedgerLink.Reading] = []
		for code in ManorBuildings.buildings_of(state, cell):
			out.append(LedgerLink.Reading.tie("building:%d:%s" % [cell, code], id, _manor_subj(repo, cell)))
		return out
	if id.begins_with("building:"):
		var cell := int(_rest(id).get_slice(":", 0))
		# a work still in hand stands on nothing yet (the artisans raise it)
		if not ManorBuildings.has_building(state, cell, _rest(id).get_slice(":", 1)):
			return []
		return [LedgerLink.Reading.tie(id, "manor:%d" % cell, _manor_subj(repo, cell))]
	return []


static func _holds(repo: DataRepository, state: GameState, id: String) -> Array[LedgerLink.Reading]:
	if id.begins_with("house:"):
		var out: Array[LedgerLink.Reading] = []
		for cell: int in LedgerResolvers._manors_of_house(repo, state, _rest(id)):
			out.append(LedgerLink.Reading.tie(id, "manor:%d" % cell, _manor_subj(repo, cell)))
		return out
	if id.begins_with("manor:"):
		var cell := int(_rest(id))
		var owner := String(MapManors.owner_of(repo, state, cell))
		if owner == "":
			return []
		return [LedgerLink.Reading.tie("house:" + owner, id, _manor_subj(repo, cell))]
	return []


## House membership is indexed once per read, retaining sorted character ids.
static func _member(state: GameState, id: String) -> Array[LedgerLink.Reading]:
	if id.begins_with("character:"):
		var c: Character = state.people.characters.get(_rest(id))
		if c == null or c.family_name == "":
			return []
		return [LedgerLink.Reading.tie(id, "house:" + c.family_name)]
	if id.begins_with("house:"):
		var out: Array[LedgerLink.Reading] = []
		var families := LedgerResolvers._memo_bucket("family_members") if LedgerResolvers._memo_active() else {}
		if families.is_empty():
			var ids: Array = state.people.characters.keys()
			ids.sort()
			for cid: String in ids:
				var family := (state.people.characters[cid] as Character).family_name
				(families.get_or_add(family, []) as Array).append(cid)
		for cid: String in families.get(_rest(id), []):
			out.append(LedgerLink.Reading.tie("character:" + cid, id))
		return out
	return []


static func _sits(state: GameState, id: String) -> Array[LedgerLink.Reading]:
	if id.begins_with("character:"):
		var out: Array[LedgerLink.Reading] = []
		for seat: String in state.people.council:
			if String(state.people.council[seat]) == _rest(id):
				out.append(LedgerLink.Reading.tie(id, "seat:" + seat))
		return out
	if id.begins_with("seat:"):
		var cid := String(state.people.council.get(_rest(id), ""))
		if cid == "":
			return []
		return [LedgerLink.Reading.tie("character:" + cid, id)]
	return []


## A regiment and the province it is in now.
class _Based:
	extends RefCounted
	var province := ""
	var reg: Unit = null


## Every regiment's province NOW (province_now) plus its own row, from ONE pass — a galaxy asks `_based_in` once per province
## AND once per regiment, and each call scanned every regiment's position afresh (the costliest reader after `holds`'s house
## index). Built once regardless of the memo (no duplicated loop) and cached only while a memo is on, so `_based_in` never has
## to call `Units.regiments_of` a second time to get at the regiment rows.
static func _regiment_provinces(repo: DataRepository, state: GameState) -> Dictionary[String, _Based]:
	if LedgerResolvers._memo_active() and LedgerResolvers._memo_has("regiment_provinces"):
		return LedgerResolvers._memo_value("regiment_provinces")
	var idx: Dictionary[String, _Based] = {}
	for reg: Unit in Units.regiments_of(repo, repo.resolve_realm("player_realm"), state):
		var based := _Based.new()
		based.province = Units.province_now(repo, state, reg)
		based.reg = reg
		idx[reg.regiment_code] = based
	if LedgerResolvers._memo_active():
		LedgerResolvers._memo_put("regiment_provinces", idx)
	return idx


static func _based_in(repo: DataRepository, state: GameState, id: String) -> Array[LedgerLink.Reading]:
	var here_of := _regiment_provinces(repo, state)
	var out: Array[LedgerLink.Reading] = []
	var codes: Array = here_of.keys()
	codes.sort()
	for code: String in codes:
		var here := here_of[code].province
		if here == "":
			continue
		if id == "regiment:" + code or id == "province:" + here:
			out.append(LedgerLink.Reading.between("regiment:" + code, "province:" + here, ArmySystem.headcount(repo, here_of[code].reg), "heads",
				MapTargets.on_map(repo, MapTarget.regiment(code), state)))
	return out


static func _aim_province(repo: DataRepository, state: GameState, c: Courier) -> String:
	var px := MapCoords.metres_to_pack(repo, c.aim())
	return MapManors.province_at(repo, MapTarget.point(px), state)


static func _couriers(repo: DataRepository, state: GameState, id: String, spy: bool) -> Array[LedgerLink.Reading]:
	var out: Array[LedgerLink.Reading] = []
	for c in CourierSystem.riders(state):
		# a decree riding to a province or a camp carries no orders to a regiment
		if c.is_spy() != spy or c.place_bound():
			continue
		var cid := "courier:%d" % c.id
		var to := ("province:" + _aim_province(repo, state, c)) if spy else ("regiment:" + c.target)
		if to.ends_with(":"):
			continue
		if id == cid or id == to:
			out.append(LedgerLink.Reading.tie(cid, to))
	return out


static func _describes(state: GameState, id: String, link_id: String) -> Array[LedgerLink.Reading]:
	var kind: int = LedgerResolvers._REPORT_KINDS.get(link_id, -1)
	var out: Array[LedgerLink.Reading] = []
	var letters := MissiveLog.letters(state)
	for i in range(letters.size() - 1, -1, -1):  # newest first
		var m := letters[i]
		if m.subject.kind != kind:
			continue
		var rid := "report:%d" % m.id
		var node := m.subject.ledger_node()
		if id == rid or id == node:
			out.append(LedgerLink.Reading.tie(rid, node))
	return out


## Adjacency retains stored edge order and expires with the picture's memo.
static func _relations(state: GameState, id: String, rel_type: String) -> Array[LedgerLink.Reading]:
	var ties: Array = state.people.relationships
	if LedgerResolvers._memo_active():
		var touching := LedgerResolvers._memo_bucket("character_relations")
		if touching.is_empty():
			for tie in state.people.relationships:
				var from := "character:" + tie.from
				var to := "character:" + tie.to
				(touching.get_or_add(from, []) as Array).append(tie)
				if to != from:
					(touching.get_or_add(to, []) as Array).append(tie)
		ties = touching.get(id, [])
	var out: Array[LedgerLink.Reading] = []
	for tie: Tie in ties:
		if tie.type != rel_type:
			continue
		var from := "character:" + tie.from
		var to := "character:" + tie.to
		if id == from or id == to:
			var r := LedgerLink.Reading.between(from, to, absi(int(tie.sentiment)), "sentiment")
			r.sentiment = int(tie.sentiment)
			out.append(r)
	return out
