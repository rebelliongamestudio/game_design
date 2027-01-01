class_name TownLetters
extends RefCounted
## The letters of a town taken by arms that changes realm (TownPasses): one while the king still has the time to win a
## town of his back, one the day it is lost to him for good, and one the day a conquest of his is his. The first two
## stop him and open by themselves (MissiveBoard.opens_itself). The rebels' towns write none.

## A letter's kind (Missive.kind); its subject is the town.
const _KIND := "town_passes"
const __GAINED := "letter.title.town_ours_for_good"


## Files the letters of the day's siege `events`, in their order.
static func _route(repo: DataRepository, state: GameState, events: Array[SiegeNews]) -> void:
	var ours := repo.resolve_realm("player_realm")
	for e in events:
		if e is SiegeNews.Nears:
			var soon: SiegeNews.Nears = e
			if soon.from == ours:
				__file(repo, state, soon.town, "letter.title.town_passes_soon", __warning(repo, state, soon.town))
		elif e is SiegeNews.Passed:
			var passed: SiegeNews.Passed = e
			if ours in [passed.from, passed.to]:
				__file(repo, state, passed.town, __GAINED if passed.to == ours else "letter.title.town_gone_for_good", __passed(repo, passed))


## Whether `letter` is of a town lost, or about to be.
static func opens_itself(letter: Missive) -> bool:
	return letter.kind == _KIND and Msg.key_of(letter.title) != __GAINED


## The line of the letter of the day `town` falls that names the term; Msg.ok() where its days do not count.
static func _term(repo: DataRepository, state: GameState, town: String) -> Dictionary:
	if not TownPasses.counts(repo, state, town):
		return Msg.ok()
	var ours := state.land.occupation_of(town).occupier == repo.resolve_realm("player_realm")
	return Msg.make("letter.held.term_ours" if ours else "letter.held.term_theirs", {"town": town, "days": int(repo.bal("town_passes_days"))})


static func __warning(repo: DataRepository, state: GameState, town: String) -> Array[Missive.Fact]:
	var words := {"town": town, "days": TownPasses.days_left(repo, state, town), "n": TownPasses.land_of(repo, state, town).size()}
	return [__say("left", "letter.town.days_left" if TownPasses.goes_to(repo, state, town) != "" else "letter.town.days_left_inland", words),
		__say("way", "letter.town.how_to_stop_it", {})]


static func __passed(repo: DataRepository, e: SiegeNews.Passed) -> Array[Missive.Fact]:
	var ours: bool = e.to == repo.resolve_realm("player_realm")
	var out: Array[Missive.Fact] = [__say("passed", "letter.town.ours_now" if ours else "letter.town.theirs_now",
		{"town": e.town, "n": e.manors, "kingdom": e.from if ours else e.to, "province": e.into})]
	if not ours:
		out.append(__say("way", "letter.town.win_it_again", {"town": e.town, "days": int(repo.bal("town_passes_days"))}))
	return out


static func __file(repo: DataRepository, state: GameState, town: String, title: String, facts: Array[Missive.Fact]) -> void:
	MissiveLog.add(repo, state, Missive.new(_KIND, "truth", state.absolute_day(), MapTargets.on_map(repo, MapTarget.burg(town)),
		Msg.make(title, {"town": town}), facts))


static func __say(key: String, line: String, vars: Dictionary) -> Missive.Fact:
	return Missive.Said.new(key, "", Msg.make(line, vars))
