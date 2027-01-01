class_name LawSystem
extends RefCounted
## The laws: data-driven rules the crown decrees and each place follows. This file holds what a law is,
## what the crown has decreed, what a province follows and the state's seeding. What a camp or a unit
## follows is CampLaws'; the order LAW_SET, its couriers and their arrival, LawDecrees'.
##
## A law's value is always a String ("on", a choice's name, a range's digits),
## stored that way in every state map; `number` gives a range's int.
## State, in `CountryData`: `law_decree` (what the crown decreed), `law_in_force` (what
## each place or unit follows), `law_cooldown`. A place with no entry follows
## the law's default.


## The laws whose decreed value is a figure of the realm's too, by the same name (WorldFigures.of_realm): the rates as
## they are, the grain ration 1 where it is `ration`. What a province pays goes by `value`, never by these.
const FIGURES: Array[String] = ["tax_rate", "tariff_rate", "grain_ration"]


## The figure that the decree of `law`, one of FIGURES, stands for.
static func figure(repo: DataRepository, state: GameState, law: String) -> float:
	var stands := decreed(repo, state, law)
	return float(int(stands)) if law != "grain_ration" else 1.0 if stands == "ration" else 0.0


## What the crown has decreed; a law with no decree reads its default.
static func decreed(repo: DataRepository, state: GameState, law: String) -> String:
	var d := LawRule.def(repo, law)
	if d == null:
		return ""
	if state.country.law_decree.has(law):
		return state.country.law_decree[law].value
	return d.default_value


## The value of a province's law in force there: the place's own entry, else what `standing` gives.
## A camp law is read by CampLaws.value.
static func value(repo: DataRepository, state: GameState, law: String, province: String) -> String:
	return standing(repo, state, law, LawsHeld.at(state, LawsHeld.PROVINCE_PREFIX + province, law))


## What a place follows whose own entry is `entry`: the entry's value; with none (a province annexed
## after the start, a unit no courier has reached) the law's default, "" for a law the repository has not.
static func standing(repo: DataRepository, state: GameState, law: String, entry: LawVersion) -> String:
	if entry != null:
		return entry.value
	var d := LawRule.def(repo, law)
	return d.default_value if d != null else ""


## A value as a number: a range's own int; a toggle 0 or 1 (its second name is
## "on"); a choice its index among the allowed names. With no such law
## (a hand-built repository) whole digits are their int, anything else 0.
static func as_number(repo: DataRepository, law: String, text: String) -> int:
	var d := LawRule.def(repo, law)
	if d == null:
		return int(text) if text.is_valid_int() else 0
	if d.is_range():
		return int(text)
	return maxi(d.options.find(text), 0)

## `value` as a number.
static func number(repo: DataRepository, state: GameState, law: String, scope_code: String) -> int:
	return as_number(repo, law, value(repo, state, law, scope_code))


## The laws of a new reign: every law decreed at its default, or as `opening` (law -> value) has it, and every province the
## realm holds following the decree. A camp's law starts with no entry; every unit reads the default.
static func begin(repo: DataRepository, state: GameState, opening: Dictionary[String, String]) -> void:
	state.country.begin_laws()
	for law in repo.laws:
		state.country.decree(law, LawDecree.new(opening.get(law, repo.laws[law].default_value)))
	for code: String in state.land.provinces_of(repo.resolve_realm("player_realm")):
		var entry: Dictionary[String, LawVersion] = {}
		for law in repo.laws:
			if not repo.laws[law].for_camps:
				entry[law] = LawVersion.new(state.country.law_decree[law].value)
		state.country.hold(LawsHeld.PROVINCE_PREFIX + code, LawsHeld.new(entry))

## The crown decrees `law` to `val` from today: a new decree in place of the one that stood.
## Returns its number. Nobody follows it yet (LawsHeld.follow), and no courier rides (LawDecrees).
static func decree_anew(state: GameState, law: String, val: String) -> int:
	var id := LawDecree.id_of(state, law) + 1
	state.country.decree(law, LawDecree.new(val, id, state.absolute_day()))
	return id


## `law` cannot be decreed anew for its row's months.
static func rest(repo: DataRepository, state: GameState, law: String) -> void:
	var d := LawRule.def(repo, law)
	if d != null and d.cooldown_ticks > 0:
		state.country.rest_law(law, state.tick + d.cooldown_ticks)


## Whether `text` is one of the law's values: a range's whole number inside
## its bounds, a toggle's or a choice's name.
static func allowed(repo: DataRepository, law: String, text: String) -> bool:
	var d := LawRule.def(repo, law)
	return d != null and d._allows(text)
