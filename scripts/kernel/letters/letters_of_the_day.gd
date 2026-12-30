class_name LettersOfTheDay
extends RefCounted
## The letters written as a day ends, all through one door: who writes in what order, and which letter tells of a
## thing. A letter's number is its place in that order, and the board, the windows that open by themselves and
## "the newest" all go by it. What of one day goes into one letter is each writer's own business.

## The letters a siege's news can be told in; NOBODY for what none tells, or another thing tells already.
enum Teller { NOBODY, BATTLE, CAPITAL, SIEGE, TOWN }


## Writes the letters of the day. `hosts` is what the enemy's hosts did and what was learnt of their food, `battles`,
## `sieges` and `raids` the day's lists in the order things came, `army` its supply and its conduct. The rest is in
## the letters' inbox, which is read here and nowhere else.
static func write(repo: DataRepository, state: GameState, hosts: Array[HostNews], battles: Array[BattleNews],
		sieges: Array[WarNews], raids: Array[WarNews], army: Array[RegimentNews]) -> void:
	var heard := NewsBus.collect(state, LettersNews.NAME)
	var word := MissiveWriter.host_news(repo, state, hosts)
	if word != null:
		MissiveLog.add(repo, state, word)
	CapitalLetters.route(repo, state, told_in(repo, sieges, Teller.CAPITAL))
	BattleLetters.route(repo, state, battles + LettersNews.battles_called_off(heard), told_in(repo, sieges, Teller.BATTLE),
		RaidSystem.news(raids))
	SiegeLetters.route(repo, state, told_in(repo, sieges, Teller.SIEGE))
	TownLetters.route(repo, state, told_in(repo, sieges, Teller.TOWN))
	ArmyLetters.file(repo, state, army)


## Those of the sieges' `news` that `teller` tells, in their order.
static func told_in(repo: DataRepository, news: Array[WarNews], teller: Teller) -> Array[SiegeNews]:
	var out: Array[SiegeNews] = []
	for one in news:
		var siege := one as SiegeNews   # what a host did in the sieges' day is the hosts'
		if siege != null and teller_of(repo, siege) == teller:
			out.append(siege)
	return out


## Which letter tells of `news`.
static func teller_of(repo: DataRepository, news: SiegeNews) -> Teller:
	if news.kind.begins_with(SiegeSystem.OURS):
		return Teller.SIEGE   # the king's own siege: its commander writes
	if CapitalLetters.tells(repo, news):
		return Teller.CAPITAL
	if news is SiegeNews.Nears or news is SiegeNews.Passed:
		return Teller.TOWN
	if news is SiegeNews.MilitiaHome:
		return Teller.BATTLE if (news as SiegeNews.MilitiaHome).ours else Teller.NOBODY
	if news.kind == "siege_day":
		return Teller.NOBODY
	if news.kind == "siege_terms_agreed" and (news as SiegeNews.Terms).days == 0:
		return Teller.NOBODY   # its fall is told the same day
	return Teller.BATTLE
