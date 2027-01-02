class_name Governance
extends RefCounted
## Who governs a flow and how:
## the seat holder unless the flow was given to another councillor; his
## skill sets the ceiling, his opinion of the king how much he gives, his
## traits and integrity whether he skims. Pure; no RNG.


static func __flows(repo: DataRepository) -> Array:
	var out: Array = repo.ledger_governance.keys()
	out.sort()
	return out


## The LEDGER type a flow's instances are drawn as (data/ledger/ledger_governance.csv
## `ledger_type`): the flow's own name, but the building works are drawn on
## the artisans who do them.
static func type_of_flow(repo: DataRepository, flow: String) -> String:
	return repo.ledger_governance[flow].ledger_type if repo.ledger_governance.has(flow) else flow


## The governed flow drawn as a LEDGER type, or "" when none is.
static func flow_of_type(repo: DataRepository, type_id: String) -> String:
	for flow: String in __flows(repo):
		if type_of_flow(repo, flow) == type_id:
			return flow
	return ""


## Whether an audit can read the flow's books (`books`; the works keep none).
static func keeps_books(repo: DataRepository, flow: String) -> bool:
	return repo.ledger_governance.has(flow) and repo.ledger_governance[flow].books


static func governor_of(repo: DataRepository, state: GameState, flow: String) -> String:
	var given := String(state.realm.governors.get(flow, ""))
	# A governor given a flow who no longer sits on the council loses
	# it: falls back to the seat holder, same as a governor who never
	# existed.
	if given != "" and state.people.characters.has(given) and given in state.people.council.values():
		return given
	var seat := repo.ledger_governance[flow].seat if repo.ledger_governance.has(flow) else ""
	var holder := String(state.people.council.get(seat, ""))
	# A seat naming no living character governs nothing:
	# every reader of a governor then sees an ungoverned flow, never a
	# missing Character.
	return holder if state.people.characters.has(holder) else ""


static func _skim_of(repo: DataRepository, c: Character) -> int:
	var flags: Array = []
	for code: String in c.traits:
		flags.append(repo.traits[code].special_flag if repo.traits.has(code) else "")
	if "truthful_advice" in flags:
		return 0
	if "skims_treasury" in flags:
		return int(repo.bal("gov_skim_permille"))
	if int(c.attributes.get("integrity", 50)) < int(repo.bal("gov_skim_integrity_below")):
		return int(repo.bal("gov_skim_low_integrity_permille"))
	return 0


## How a flow runs under the one who governs it.
class Run:
	var governor := ""        ## "" when nobody does
	var skill := 0
	var opinion := 0          ## his, of the king
	var efficiency := 0       ## permille
	## His opinion costs the flow something: a man whose skill runs past the ceiling can sulk and still run it in full.
	var held_back := false
	var skim := 0             ## permille of what the flow makes, into his own purse
	var reasons: Array[Dictionary] = []   ## of the efficiency, messages


static func factors(repo: DataRepository, state: GameState, flow: String) -> Run:
	var rule: GovernedFlow = repo.ledger_governance.get(flow)
	var lo := rule.min_permille if rule != null else 1000
	var hi := rule.max_permille if rule != null else 1000
	var gid := governor_of(repo, state, flow)
	var out := Run.new()
	if gid == "":
		out.efficiency = lo
		out.reasons = [Msg.make("ledger.governance.no_governor")]
		return out
	var c: Character = state.people.characters[gid]
	var skill := int(c.skills.get(rule.skill, 0))
	var by_skill := (skill - rule.skill_mid) * rule.skill_step_permille
	out.reasons = [Msg.make("ledger.governance.skill", {"skill": skill, "delta_signed": by_skill})]
	var eff := rule.base_permille + by_skill
	var coop := int(repo.bal("gov_opinion_cooperate"))
	var willing := clampi(eff, lo, hi)
	if c.opinion < coop:
		var cut := (coop - c.opinion) * int(repo.bal("gov_opinion_step_permille"))
		eff -= cut
		out.reasons.append(Msg.make("ledger.governance.opinion", {"opinion": c.opinion, "cut": cut}))
	out.governor = gid
	out.skill = skill
	out.opinion = c.opinion
	out.efficiency = clampi(eff, lo, hi)
	out.held_back = out.efficiency < willing
	out.skim = _skim_of(repo, c)
	return out


## A settled month's skim into each governor's own purse on THAT flow
## (RealmData.skims, whole gold): of every row of a plan its
## `governor` and what he `skimmed` (the workshops', the supply lines', the trade routes').
## Nobody governs "", and a zero skim leaves no entry.
static func add_skims(state: GameState, rows: Array, flow: String) -> void:
	for row: Variant in rows:
		var gid := String(row["governor"])
		var amount := int(row["skimmed"])
		if gid == "" or amount <= 0:
			continue
		state.realm.skims_of(gid).by_flow[flow] = skimmed_on(state, gid, flow) + amount


## What `character` has skimmed on `flow` since an audit of that flow last
## caught him (0 when nothing).
static func skimmed_on(state: GameState, character: String, flow: String) -> int:
	return state.realm.skims[character].by_flow.get(flow, 0) if state.realm.skims.has(character) else 0


## Every man with an uncaught skim on `flow`, sorted by id — the books are
## the FLOW's, so an audit of it finds all of them, governor now or not.
static func skimmers_of(state: GameState, flow: String) -> Array:
	var out: Array = []
	for gid: String in state.realm.skims:
		if skimmed_on(state, gid, flow) > 0:
			out.append(gid)
	out.sort()
	return out


## `who` is given `flow` to govern. The holder of the flow's own seat governs it by right, and needs no giving.
static func appoint(repo: DataRepository, state: GameState, flow: String, who: String) -> void:
	state.realm.give_flow(flow, "" if who == String(state.people.council.get(repo.ledger_governance[flow].seat, "")) else who)


## `character` is caught at what he skimmed on `flow`: his count there starts again.
static func start_again(state: GameState, character: String, flow: String) -> void:
	state.realm.drop_skims(character, flow)
