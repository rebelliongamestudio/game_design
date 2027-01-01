extends GutTest
## The letters' one door (LettersOfTheDay): which letter tells of a siege's news, and in what order a day's letters
## are written.

const SuiteData := preload("res://tests/suite_data.gd")
const Teller := LettersOfTheDay._Teller

var repo: DataRepository
var s: GameState
var capital := ""
var town := ""


func before_each() -> void:
	repo = SuiteData.repo()
	s = SuiteData.campaign(repo, 7)
	capital = CapitalGuard.capital(repo)
	town = TownStores.realm_towns(repo, s).filter(func(code: String) -> bool: return code != capital)[0]


func __news(kind: String, at := town, more := {}) -> SiegeNews:
	var row := {"kind": kind, "town": at, "day": 1}
	row.merge(more)
	return SiegeNews.of_rows([row])[0]


func test_each_thing_has_one_teller() -> void:
	for case: Array in [
			[__news("siege_begin"), Teller.BATTLE], [__news("siege_begin", capital), Teller.CAPITAL],
			[__news("siege_fallen", capital), Teller.BATTLE], [__news(SiegeNews.COST), Teller.BATTLE],
			[__news("siege_day"), Teller.NOBODY], [__news("siege_ours_day"), Teller.SIEGE],
			[__news("siege_ours_begin", capital), Teller.SIEGE], [__news("siege_ours_taken"), Teller.SIEGE],
			[__news("siege_terms_agreed", town, {"days": 0}), Teller.NOBODY], [__news("siege_terms_agreed", town, {"days": 3}), Teller.BATTLE],
			[__news(SiegeNews.MILITIA_HOME, town, {"ours": true}), Teller.BATTLE],
			[__news(SiegeNews.MILITIA_HOME, town, {"ours": false}), Teller.NOBODY],
			[__news(SiegeNews.NEAR), Teller.TOWN], [__news(SiegeNews.PASSED), Teller.TOWN]]:
		assert_eq(LettersOfTheDay._teller_of(repo, case[0]), case[1], "%s at %s" % [case[0].kind, case[0].town])


## The board, the windows and "the newest" go by the letters' numbers.
func test_a_days_letters_are_written_in_their_order() -> void:
	var host := String(s.force.hosts.keys()[0])
	var code := String(s.force.regiments.keys()[0])
	var before := s.post.next_missive_id
	var day := s.absolute_day()
	s.siege.put("s1", Siege.new())
	s.siege.siege_to_write("s1").town = capital
	s.siege.siege_to_write("s1").defender = repo.resolve_realm("player_realm")
	s.land.occupy(Occupation.make(town, repo.resolve_realm("raider_realm"), repo.resolve_realm("player_realm"), "", "", "a test", day, {}))
	MarshalNews.tell(repo, s, [RegimentNews.of_supply(RegimentNews.LOW, code, town)])
	NewsBus.post(repo, s, HostTold.of(HostNews.of(HostNews._ADVANCE, host, day)))
	for news in SiegeNews.of_rows([{"kind": "siege_begin", "host": host, "town": capital, "day": day},
			{"kind": "siege_repulsed", "host": host, "town": town, "day": day},
			{"kind": SiegeNews.NEAR, "town": town, "day": day, "from": repo.resolve_realm("player_realm")}]):
		NewsBus.post(repo, s, SiegeTold.of(news))
	LettersOfTheDay.write(repo, s, [])
	var written := s.post.missives.filter(func(m: Missive) -> bool: return m.id > before)
	assert_eq(written.map(func(m: Missive) -> String: return m.kind),
		["host_news", CapitalLetters.KIND, "battle", TownLetters._KIND, "supply"])


func test_the_inbox_is_read_once_a_day() -> void:
	s.day_resolution = DayResolution.begin(s.day, false, s.absolute_day(), 10)
	NewsBus.post(repo, s, BattleOver._of(BattleNews.of_kind(BattleNews.END) as BattleNews.Over))
	LettersOfTheDay.write(repo, s, [])
	assert_eq(NewsBus.collect(s, LettersListener._NAME), [] as Array[News])
