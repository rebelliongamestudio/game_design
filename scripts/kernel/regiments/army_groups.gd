class_name ArmyGroups
extends RefCounted
## Armies as SELECTION GROUPS:
## a named set of the crown's land regiments selected together.
## Not a merged force — every regiment keeps its own march, supply and battle;
## no rule reads a group. A regiment is in at most one group, and a group of
## fewer than `army_group_min_members` live members dissolves.


## A group formed, and the id it stands under.
class Formed:
	extends Answer

	var id := ""


	static func none(why: Dictionary) -> Formed:
		var formed := Formed.new()
		formed.error = why
		return formed


## Whether `code` may stand in a group: a live land regiment of the player's
## realm that takes the king's orders (HouseMen.is_kings).
static func eligible(repo: DataRepository, state: GameState, code: String) -> bool:
	var r := Units.row(repo, code, state)
	return r != null and state.regiments.has(code) \
		and not r.is_naval \
		and r.kingdom_code == repo.resolve_realm("player_realm") \
		and ArmySystem.living_count(repo, state, code) > 0 \
		and HouseMen.is_kings(repo, state, code)


## The group `code` stands in, "" for none.
static func group_of(state: GameState, code: String) -> String:
	for group in state.army_groups:
		if code in group.members:
			return group.id
	return ""


## A new group of `codes` (the eligible ones, in the order given). Each leaves
## its old group first.
static func form(repo: DataRepository, state: GameState, codes: Array, reason: Variant) -> Formed:
	var members: Array[String] = []
	for c: Variant in codes:
		if eligible(repo, state, String(c)) and not members.has(String(c)):
			members.append(String(c))
	if members.size() < int(repo.bal("army_group_min_members")):
		return Formed.none(Msg.make("order.refused.army_too_small", {"need": int(repo.bal("army_group_min_members"))}))
	var used: Array = []
	for other in state.army_groups:
		used.append(other.name)
	var name := ""
	for n: String in repo.army_group_names:
		if not used.has(n):
			name = n
			break
	if name == "":
		return Formed.none(Msg.make("order.refused.army_names_used"))
	for c: String in members:
		leave(repo, state, c, Msg.make("army.group.reason.joined", {"army": name}))
	state.army_group_next_id += 1
	var formed := Formed.new()
	formed.id = str(state.army_group_next_id)
	var group := ArmyGroup.new()
	group.id = formed.id
	group.name = name
	group.members = members
	group.formed_tick = state.tick
	group.formed_day = state.day
	state.army_groups.append(group)
	_log(repo, state, formed.id, "formed", ",".join(members), reason)
	return formed


## Remove group `id` (its regiments stand alone again).
static func disband(repo: DataRepository, state: GameState, id: String, reason: Variant) -> bool:
	var group := ArmyGroup.find(state, id)
	if group == null:
		return false
	state.army_groups.erase(group)
	_log(repo, state, id, "disbanded", "", reason)
	return true


## `code` leaves its group, which dissolves when too few remain.
static func leave(repo: DataRepository, state: GameState, code: String, reason: Variant) -> void:
	var id := group_of(state, code)
	if id == "":
		return
	ArmyGroup.edit_of(state, id).lose(code)
	_log(repo, state, id, "left", code, reason)
	_dissolve_if_small(repo, state, id)


## As a day begins and as it is over: whoever was emptied or left the king's service since (GroupsNews) and may
## stand in a group no longer leaves his, in id and member order; the groups left too small dissolve.
static func let_go(repo: DataRepository, state: GameState) -> void:
	var gone := GroupsNews.gone(state)
	if not gone.is_empty():
		__drop(repo, state, func(code: String) -> bool: return code in gone and not eligible(repo, state, code))


## The same for a save that is loaded, whoever they are: an earlier one has no news of them. Those of whom there is
## news leave in their turn, as in the reign that was saved.
static func reconcile(repo: DataRepository, state: GameState) -> void:
	var to_come := GroupsNews.to_come(state)
	__drop(repo, state, func(code: String) -> bool: return not code in to_come and not eligible(repo, state, code))


static func __drop(repo: DataRepository, state: GameState, leaves: Callable) -> void:
	for group in state.army_groups.duplicate():   # one that is too small now leaves the list
		for c in group.members.duplicate():
			if leaves.call(c):
				ArmyGroup.edit_of(state, group.id).lose(c)
				_log(repo, state, group.id, "left", c, Msg.make("army.group.reason.not_under_arms"))
		_dissolve_if_small(repo, state, group.id)


## What a card shows of group `id`; null for none.
static func summary(repo: DataRepository, state: GameState, id: String) -> FactCard.Group:
	var group := ArmyGroup.find(state, id)
	if group == null:
		return null
	var out := FactCard.Group.new()
	out.id = id
	out.name = group.name
	out.codes.assign(group.members)
	var slowest := -1.0
	for c in out.codes:
		out.labels.append(Units.label_of(repo, c, state, c))
		out.men += ArmySystem.living_count(repo, state, c)
		var km := ArmyRoute.speed_km_per_day(repo, state, c)
		slowest = km if slowest < 0.0 else minf(slowest, km)
	out.slowest_km = maxf(slowest, 0.0)
	return out


static func _dissolve_if_small(repo: DataRepository, state: GameState, id: String) -> void:
	var group := ArmyGroup.find(state, id)
	if group.members.size() < int(repo.bal("army_group_min_members")):
		state.army_groups.erase(group)
		_log(repo, state, id, "dissolved", "", Msg.make("army.group.reason.too_few"))


static func _log(repo: DataRepository, state: GameState, id: String, change: String, codes: String, reason: Variant) -> void:
	ChangeLog.add(state.army_group_log, Change.Entry.of(state.tick, id, change, reason).between("", codes),
		int(repo.bal("army_group_log_keep")))
