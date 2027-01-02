extends RefCounted
## How a trial king (tools/balance/king_play.gd, `heeds`) heeds what he is told of his capital: whom he sends there, and
## for how long they are kept from his other wars.
##
##   guard   the Marshal says that the capital stands empty (CapitalGuard), or it does once they have risen, whose
##           letter says that he loses with it: the regiment that is there soonest goes in and stays; another when that
##           one is gone
##   way     the letter of the rebels breaking camp says that they march the capital's way, to within a compass
##           point: the regiments that are there within IN_TIME days, NEAREST at the most, none of those that besiege a town
##   siege   the letter of the capital's siege (CapitalLetters): the regiments it offers that are there within IN_TIME days
##
## Those of the last two are the king's again when no siege lies before the capital and IDLE_DAYS have passed.

const IN_TIME := 10    ## days: the letter says that the town may fall within days
const NEAREST := 4
const IDLE_DAYS := 10
const WAY := "way@"    ## how the fact of the rebels' way begins (MissiveWriter._host_news)
const POINT := 45       ## degrees between their way and the way to the capital, at the most

## What he did: [day, "guard", "way" or "siege", the regiment].
var done: Array = []

var __repo: DataRepository
var __town := ""
var __wants_guard := false
var __guard := ""
var __called := {}     ## regiment -> the day it was called
var __read_to := 0     ## the day of the last letter he read


func _init(data: DataRepository) -> void:
	__repo = data
	__town = CapitalGuard.capital(data)


## The regiments that are kept for the capital today.
func kept() -> Array:
	return __called.keys() + ([__guard] if __guard != "" else [])


## What he orders today, each [why, the order]: `able` are the regiments that take his orders.
func orders(state: GameState, able: Array) -> Array:
	__let_go(state)
	var out: Array = []
	if CapitalGuard._warned_of(__repo, state) != "" or state.realm.revolt != null and state.realm.revolt.is_open() \
			and CapitalGuard._stands_empty(__repo, state):
		__wants_guard = true
	if __wants_guard and __guard == "":
		for code: String in __soonest(state, able).slice(0, 1):
			out.append(["guard", __march(code)])
	for letter: Missive in state.post.missives.filter(func(m: Missive) -> bool: return m.day > __read_to):
		if letter.kind == CapitalLetters.KIND:
			for offer in MissiveBoard._orders_of(__repo, state, letter):
				if Msg.is_ok(offer.error) and int(offer.label["params"]["days"]) <= IN_TIME:
					out.append(["siege", offer.request])
		elif __leads_to_the_capital(state, letter):
			for code: String in __soonest(state, able).slice(0, NEAREST):
				if __days(state, code) <= IN_TIME:
					out.append(["way", __march(code)])
	for letter in state.post.missives:
		__read_to = maxi(__read_to, letter.day)
	return out


## `code` was sent, for `why`.
func sent(state: GameState, why: String, code: String) -> void:
	done.append([state.absolute_day(), why, code])
	if why == "guard":
		__guard = code
	elif code != __guard:
		__called[code] = state.absolute_day()


func __let_go(state: GameState) -> void:
	if __guard != "" and not Units.can_fight(__repo, state, __guard):
		__guard = ""
	for code: String in __called.keys():
		if not Units.can_fight(__repo, state, code) \
				or Siege.at_town(state, __town) == null and state.absolute_day() - int(__called[code]) >= IDLE_DAYS:
			__called.erase(code)


## Whether `letter` says that the rebels march toward the capital, seen from where it tells of them.
func __leads_to_the_capital(state: GameState, letter: Missive) -> bool:
	if letter.kind != "host_news" or state.realm.revolt == null:
		return false
	var there := Burg.px_of(__repo, __town)
	var to := int(MapCoords.compass_words(MapCoords.facing_deg(there - Vector2(letter.subject.at)))["params"]["bearing"])
	return letter.facts.any(func(fact: Missive.Fact) -> bool:
		if fact.key != WAY + state.realm.revolt.host or not fact.told()["params"].has("compass"):
			return false
		var way := int(fact.told()["params"]["compass"]["params"]["bearing"])
		return absi(posmod(way - to + 180, 360) - 180) <= POINT)


## Those of `able` that can march to the capital and besiege no town, whoever is there first at the head.
func __soonest(state: GameState, able: Array) -> Array:
	var days := {}
	for code: String in able:
		var here := ArmyGround.garrison_town(__repo, state, code) == __town
		if ArmyTasks._besieging(state, code) == "" and not code in kept() and (here or __days(state, code) > 0):
			days[code] = 0 if here else __days(state, code)
	var out := days.keys()
	out.sort_custom(func(a: String, b: String) -> bool: return days[a] < days[b] if days[a] != days[b] else a < b)
	return out


func __days(state: GameState, code: String) -> int:
	return MarchForecast.arrival_days(__repo, state, code, Burg.px_of(__repo, __town))


func __march(code: String) -> ActionRequest:
	var to := Burg.px_of(__repo, __town)
	return ActionRequest.make("ARMY_MARCH", {"regiment": code, "x": to.x, "y": to.y})
