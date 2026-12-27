class_name WarPreparation
extends RefCounted
## What the king had prepared that told in the invasion: the one preparation a councillor names once it
## is over, before the king answers (docs/design/PROLOGUE_ACTS.md §4.1, C0-29). Of what is true of that
## war the first counts, in the order of `of`. Read from what the state keeps (the records of its battles, the towns
## lost, the letters of its sieges); nothing is written. What the state no longer shows is not named.

const WALL := "wall"            ## a wall the crown paid for, which a host came to: {town}
const WALL_FELL := "wall_fell"  ## the same, and the town fell all the same: {town}
const REGIMENT := "regiment"    ## one the crown raised held a field: {regiment, place}
const COMPANY := "company"      ## a hired one did: {company, place}
const HOUSE := "house"          ## a house called before the first host crossed fought: {house, place}
const ARTICLES := "articles"    ## the articles of war stood, and were read to men who fought: {}
## The article every version of them holds.
const __ARTICLE := "obey_command"


class Named:
	extends RefCounted
	var kind := ""     ## one of the above
	var params := {}   ## what its line may name

	func _init(p_kind: String, p_params := {}) -> void:
		kind = p_kind
		params = p_params


## A battle of that war, from its record, and the side the crown was on.
class __Fight:
	extends RefCounted
	var record: BattleRecord
	var side := ""

	func _init(p_record: BattleRecord, p_side: String) -> void:
		record = p_record
		side = p_side

	## The crown's units in it.
	func ours() -> Array[BattleRecord.Participant]:
		return record.participants.filter(func(unit: BattleRecord.Participant) -> bool: return unit.side == side)

	func cost_them() -> int:
		var men := record.personnel.side("def" if side == "att" else "att")
		return men.dead + men.wounded + men.captured


## The preparation to name, null when nothing the king prepared told.
static func of(repo: DataRepository, state: GameState) -> Named:
	var hosts := HostMind.hosts_in(repo, state, RaidHost.INVASION).filter(func(host: String) -> bool:
		return state.ai_hosts[host].mode != HostMind.MODE_ASSEMBLE or state.ai_hosts[host].returns > 0)
	if hosts.is_empty():
		return null
	var came := hosts.reduce(func(day: int, host: String) -> int:
		return mini(day, HostMind.row_of(repo, state, host).appear_day), state.absolute_day()) as int
	var fights := __fights(repo, state, hosts, came)
	for found: Named in [__wall(state, hosts, came, fights), __raised(repo, state, fights),
			__house(repo, state, came, fights), __articles(repo, state, fights)]:
		if found != null:
			return found
	return null


## The battles the crown's units fought with `hosts` from the day `came`, the one that cost them most first.
static func __fights(repo: DataRepository, state: GameState, hosts: Array, came: int) -> Array[__Fight]:
	var crown := repo.resolve_realm("player_realm")
	var out: Array[__Fight] = []
	for record: BattleRecord in state.battle_records.values():
		if record.rounds == 0 or record.start_day < came:
			continue
		var theirs := record.participants.filter(func(unit: BattleRecord.Participant) -> bool:
			return state.foes.has(unit.code) and state.foes[unit.code].host in hosts)
		if theirs.is_empty():
			continue
		var fight := __Fight.new(record, "def" if theirs[0].side == "att" else "att")
		if fight.ours().any(func(unit: BattleRecord.Participant) -> bool: return unit.realm == crown):
			out.append(fight)
	out.sort_custom(func(a: __Fight, b: __Fight) -> bool:
		return a.record.battle_id < b.record.battle_id if a.cost_them() == b.cost_them() else a.cost_them() > b.cost_them())
	return out


## One that kept its town before one that did not, each in the towns' code order.
static func __wall(state: GameState, hosts: Array, came: int, fights: Array[__Fight]) -> Named:
	var fell := ""
	for town in TownWalls.standing(state):
		var since := maxi(state.town_walls[town].built, came)
		if state.town_losses.any(func(loss: TownTake.Loss) -> bool:
				return loss.town == town and loss.host in hosts and loss.day >= since):
			fell = town if fell == "" else fell
		elif __came_to(state, hosts, town, since, fights):
			return Named.new(WALL, {"town": town})
	return Named.new(WALL_FELL, {"town": fell}) if fell != "" else null


## Whether one of `hosts` lay before `town` or stormed it from the day `since`.
static func __came_to(state: GameState, hosts: Array, town: String, since: int, fights: Array[__Fight]) -> bool:
	var siege := Siege.at_town(state, town)
	return (siege != null and siege.opened_day >= since and siege.hosts.any(func(host: String) -> bool: return host in hosts)) \
		or fights.any(func(fight: __Fight) -> bool:
			return fight.record.town == town and fight.side == "def" and fight.record.start_day >= since) \
		or __is_told_of(state, town, since)


## Whether a letter that is still kept tells of a siege of `town` by a host of the raider realm on the day `since` or
## later: not of the crown's own siege of it, nor of one by the rebels (MissiveLog.told_of).
static func __is_told_of(state: GameState, town: String, since: int) -> bool:
	for letter in state.missives:
		if letter.day < since:
			continue
		for fact in letter.facts:
			var kind := fact.key.get_slice("@", 0)
			if kind.begins_with("siege_") and not kind.begins_with(SiegeSystem.OURS) \
					and fact.key == MissiveLog.SIEGE_LINE % [kind, town, letter.day] \
					and Msg.key_of(fact.told()) == "letter.battle." + kind:
				return true
	return false


## The raised regiment or the hired company that held a field, a regiment first.
static func __raised(repo: DataRepository, state: GameState, fights: Array[__Fight]) -> Named:
	var raised: Array[String] = []
	for levy: RecruitmentProject in state.recruitment_projects.values():
		if levy.request.is_new() and levy.status == RecruitmentProject.COMPLETE:
			raised.append_array(levy.units())
	var hired: Dictionary[String, String] = {}   # its regiment -> the company
	for company in state.companies:
		hired[Companies.unit_of(state, company)] = company
	for fight in fights:
		if fight.record.kept_by() != fight.side:
			continue
		var place: Variant = Deeds.field_of(repo, fight.record)
		var stood := fight.ours().filter(func(unit: BattleRecord.Participant) -> bool: return unit.stayed())
		for unit: BattleRecord.Participant in stood:
			if unit.code in raised:
				return Named.new(REGIMENT, {"regiment": unit.code, "place": place})
		for unit: BattleRecord.Participant in stood:
			if hired.has(unit.code):
				return Named.new(COMPANY, {"company": repo.companies[hired[unit.code]].named(), "place": place})
	return null


## A house whose men were in a battle on the service its summons began, sent before the day `came`. One that
## has gone home since is not found: its service is over.
static func __house(repo: DataRepository, state: GameState, came: int, fights: Array[__Fight]) -> Named:
	for fight in fights:
		for unit in fight.ours():
			if not state.regiments.has(unit.code) or state.regiments[unit.code].house_service.service == null:
				continue
			var family := HouseMen.house_of(repo, state, unit.code)
			var summons := HouseBook.of(state, family).summons
			var from_day := state.regiments[unit.code].house_service.service.from_day
			if summons != null and summons.is_answered() and summons.sent_day < came \
					and from_day >= summons.answered_day and from_day <= maxi(unit.day, fight.record.start_day):
				return Named.new(HOUSE, {"house": family, "place": Deeds.field_of(repo, fight.record)})
	return null


## The articles of war, where a unit that follows them fought after the last of their couriers could have come.
static func __articles(repo: DataRepository, state: GameState, fights: Array[__Fight]) -> Named:
	var decree := LawDecree.of(state, __ARTICLE)
	if decree == null or LawSystem.decreed(repo, state, __ARTICLE) != "on":
		return null
	var read_by := decree.day + (int(repo.bal("courier_max_days")) if not decree.sent.is_empty() else 0)
	for fight in fights:
		if fight.record.start_day >= read_by and fight.ours().any(func(unit: BattleRecord.Participant) -> bool:
				return state.regiments.has(unit.code) and CampLaws.value(repo, state, __ARTICLE, unit.code) == "on"):
			return Named.new(ARTICLES)
	return null
