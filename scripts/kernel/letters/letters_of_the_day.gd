class_name LettersOfTheDay
extends RefCounted
## The letters written as a day ends, all through one door: who writes in what order, and which letter tells of a
## thing. A letter's number is its place in that order, and the board, the windows that open by themselves and
## "the newest" all go by it. What of one day goes into one letter is each writer's own business.

## The letters a siege's news can be told in; NOBODY for what none tells, or another thing tells already.
enum _Teller { NOBODY, BATTLE, CAPITAL, SIEGE, TOWN }


## Writes the letters of the day. `battles` is the day's list in the order things came. The rest is
## in the letters' inbox, which is read here and nowhere else. Returns what was in it.
static func write(repo: DataRepository, state: GameState, battles: Array[BattleNews]) -> LettersListener.Heard:
	var heard := LettersListener._of_the_day(state)
	var word := MissiveWriter._host_news(repo, state, heard.of_hosts)
	if word != null:
		MissiveLog.add(repo, state, word)
	CapitalLetters._route(repo, state, _told_in(repo, heard.sieges, _Teller.CAPITAL))
	BattleLetters._route(repo, state, battles + heard.called_off, _told_in(repo, heard.sieges, _Teller.BATTLE), heard.raids)
	SiegeLetters._route(repo, state, _told_in(repo, heard.sieges, _Teller.SIEGE))
	TownLetters._route(repo, state, _told_in(repo, heard.sieges, _Teller.TOWN))
	ArmyLetters._file(repo, state, heard.of_regiments)
	return heard


## Those of the sieges' `news` that `teller` tells, in their order.
static func _told_in(repo: DataRepository, news: Array[SiegeNews], teller: _Teller) -> Array[SiegeNews]:
	var out: Array[SiegeNews] = []
	for one in news:
		if _teller_of(repo, one) == teller:
			out.append(one)
	return out


## Which letter tells of `news`.
static func _teller_of(repo: DataRepository, news: SiegeNews) -> _Teller:
	if news.kind.begins_with(SiegeSystem.OURS):
		return _Teller.SIEGE   # the king's own siege: its commander writes
	if CapitalLetters._tells(repo, news):
		return _Teller.CAPITAL
	if news is SiegeNews.Nears or news is SiegeNews.Passed:
		return _Teller.TOWN
	if news is SiegeNews.MilitiaHome:
		return _Teller.BATTLE if (news as SiegeNews.MilitiaHome).ours else _Teller.NOBODY
	if news.kind == "siege_day":
		return _Teller.NOBODY
	if news.kind == "siege_terms_agreed" and (news as SiegeNews.Terms).days == 0:
		return _Teller.NOBODY   # its fall is told the same day
	return _Teller.BATTLE
