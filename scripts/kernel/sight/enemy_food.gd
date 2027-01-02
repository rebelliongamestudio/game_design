class_name EnemyFood
extends RefCounted
## What the crown knows of the enemy's food: how well a host is fed, the road that feeds it and the camp it comes from
## (GAME_RULES.md, "What the king knows of the enemy's food"). A host in sight, or one a spy came near, is news
## (EnemyFoodNews): its food in a word, its road as far as the place it stood that day. Only a spy at the camp counts its
## depot. Read from what was told alone, but for the king's own regiments: where they stand, he knows.

const _AMPLE := "ample"
const _TIGHT := "tight"
const STARVING := "starving"

## The `news` of an event that is no word for its food: its road is found, cut by the crown's `by`, or open again.
const _FOUND := "road_found"
const CUT := "road_cut"
const OPEN := "road_open"

## A spy's count of the depot at a host's camp, in days of what the host eats (data/intel/intel_facts.csv).
const _DAYS_FACT := "foe_food_days"


## A host's road as the crown knows it, PACK px.
class KnownRoad:
	extends RefCounted
	var host := ""
	## How many days old the news is; 0 for a host in sight.
	var age := 0
	## The parts on which its wagons roll, from the camp or the town outward, and those beyond a cut.
	var open: Array[PackedVector2Array] = []
	var beyond: Array[PackedVector2Array] = []
	## The king's regiment that cuts it, "" for none.
	var cut_by := ""


## The word for a host on the rung `hunger` (EnemyHost.HUNGER).
static func __word_of(hunger: String) -> String:
	match hunger:
		"":
			return _AMPLE
		"forage":
			return _TIGHT
	return STARVING


## Turns when the crown is told of a host's food, or forgets what it was told: a change key.
static func news_key(state: GameState) -> int:
	return StateRecord.revision_of_list(state.sight.enemy_food_news)


## What was last told of `host`, null for nothing.
static func news_of(state: GameState, host: String) -> EnemyFoodNews:
	return state.sight.food_of(host)


## The end of a day, once the hosts have eaten and Sight is up to date: every host over the border with a column in sight
## is news of today, and what is told of one that is home again or was not heard of for ghost_keep_days is forgotten.
## Told on the bus (HostNews.Food): _FOUND for a host first heard of, and its food's new word.
static func note_day(repo: DataRepository, state: GameState) -> void:
	state.sight.keep_food_news(func(news: EnemyFoodNews) -> bool: return __stands(repo, state, news))
	var seen := Sight.seen_foes(repo, state)
	for host: String in EnemyHost.host_codes(state):
		__note(repo, state, host, Sighting.SEEN, seen)


## A spy's report has come in from `at` (PACK px): the hosts whose columns he counted there are news, told as
## note_day tells them.
static func _on_spy(repo: DataRepository, state: GameState, at: Vector2) -> void:
	var counted := SpySystem._foe_codes_near(repo, state, at)
	for host: String in EnemyHost.host_codes(state):
		__note(repo, state, host, Sighting.SPY, counted)


## Whether the crown can tell `event` from what it knows: of a road cut or open again, only when the road it knows of
## says the same. A host out of sight may have gone elsewhere.
static func is_known(repo: DataRepository, state: GameState, event: HostNews.Food) -> bool:
	var news := news_of(state, event.host)
	if news == null:
		return false
	if not event.news in [CUT, OPEN]:
		return true
	return __road_of(repo, state, news, HostRoad.blockers(repo, state)).cut_by == (event.by if event.news == CUT else "")


## The roads the crown knows of, in the order of the news.
static func roads(repo: DataRepository, state: GameState) -> Array[KnownRoad]:
	var out: Array[KnownRoad] = []
	var ours: SupplyLines.Foes = null
	for news in state.sight.enemy_food_news:
		if ours == null:
			ours = HostRoad.blockers(repo, state)
		out.append(__road_of(repo, state, news, ours))
	return out


## The road of `news`: from the camp, through the town it had taken, to where the host stood that day. Nothing rolls on
## the part from a camp that is burned, and only a cut behind the town still stops anything.
static func __road_of(repo: DataRepository, state: GameState, news: EnemyFoodNews, ours: SupplyLines.Foes) -> KnownRoad:
	var out := KnownRoad.new()
	out.host = news.host
	out.age = __age(repo, state, news)
	var road := HostRoad.along(repo, state, news.host, news.town, MapCoords.metres_to_pack(repo, Vector2i(news.x_m, news.y_m)), ours)
	if road == null:
		return out
	var burnt := HostDepots.is_burnt(repo, state, news.host)
	out.cut_by = road.cut.unit if road.cut != null and not (burnt and road.cut_leg == HostRoad.CAMP) else ""
	if out.cut_by == "" and not burnt:
		out.open.append(road.route())
		return out
	for leg: Array in [[HostRoad.CAMP, road.camp_leg], [HostRoad.TOWN, road.town_leg]]:
		var way: PackedVector2Array = leg[1]
		if burnt and leg[0] == HostRoad.CAMP:
			out.beyond.append(way)
			continue
		if road.cut_leg != leg[0]:
			out.open.append(way)
			continue
		out.open.append(MapGeometry.stopped_at(way, road.cut.at))
		var back := way.duplicate()
		back.reverse()
		back = MapGeometry.stopped_at(back, road.cut.at)
		back.reverse()
		out.beyond.append(back)
	out.open.assign(out.open.filter(func(way: PackedVector2Array) -> bool: return way.size() >= 2))
	out.beyond.assign(out.beyond.filter(func(way: PackedVector2Array) -> bool: return way.size() >= 2))
	return out


## The hosts whose camp over the border the crown knows of: from news of their food, a rumour of their gathering, or a
## spy's count of their depot, or because the king's men burned it.
static func known_camps(repo: DataRepository, state: GameState) -> Array[String]:
	var out: Array[String] = []
	for host: String in EnemyHost.host_codes(state):
		if EnemyHost.of(state, host).parent == "" and HostDepots.has_one(repo, state, host) and HostRoad.lead_of(repo, state, host) != "" \
				and (news_of(state, host) != null or state.sight.sightings.has(Sighting.HOST_KEY + host) or __count(repo, state, host) != null \
					or HostDepots.is_burnt(repo, state, host)):
			out.append(host)
	return out


## The facts a spy at `at` (PACK px) reports of the depots he can see from there, an estimate as all his figures are.
static func _depot_facts(repo: DataRepository, state: GameState, at: Vector2, q: int, bias: int) -> Array[Missive.Fact]:
	var out: Array[Missive.Fact] = []
	var known := SpySystem._fact_of(repo, _DAYS_FACT)
	for host: String in EnemyHost.host_codes(state):
		if EnemyHost.of(state, host).parent == "" and HostDepots.has_one(repo, state, host) and __near_camp(repo, state, host, at):
			var days := SpySystem._estimate(repo, HostDepots.days_left(repo, state, host), q, bias, known.round_to)
			out.append(Missive.Span.new("%s@%s" % [_DAYS_FACT, host], known.named(), int(days[0]), int(days[1])))
	return out


## The rows of what the crown knows of `host`'s food on the card of it or of one of its columns; none with no news, so none
## for a garrison it left in a town.
static func say_on(card: FactCard, repo: DataRepository, state: GameState, host: String) -> void:
	var news := news_of(state, host)
	if news == null:
		return
	if news.word == STARVING and __age(repo, state, news) == 0:
		card.say("foe_doing", Msg.make("card.foe_food.stands"))
	card.say("foe_food", Msg.make("card.foe_food." + news.word))
	var road := __road_of(repo, state, news, HostRoad.blockers(repo, state))
	if HostDepots.is_burnt(repo, state, host):   # whoever burned it was the king's: he knows
		card.say("foe_road", Msg.make("card.foe_food.camp_burnt") if news.town == "" \
			else Msg.make("card.foe_food.road_cut", {"regiment": road.cut_by}) if road.cut_by != "" \
			else Msg.make("card.foe_food.camp_burnt_town", {"town": news.town}))
		card.say("foe_food_news", __told(news.source, __age(repo, state, news)))
		card.say("foe_judgement", Msg.make("card.foe_food.judge_%s_burnt" % news.word))
		return
	card.say("foe_road", Msg.make("card.foe_food.road_open") if road.cut_by == "" \
		else Msg.make("card.foe_food.road_cut", {"regiment": road.cut_by}))
	card.say("foe_food_news", __told(news.source, __age(repo, state, news)))
	card.say("foe_judgement", Msg.make("card.foe_food.judge_%s_%s" % [news.word, "open" if road.cut_by == "" else "cut"]))


## The card of the camp of `host`; null for one the crown does not know of.
static func camp_card(repo: DataRepository, state: GameState, host: String) -> FactCard:
	if not host in known_camps(repo, state):
		return null
	var realm := repo.resolve_realm("raider_realm")
	var card := FactCard.new("camp", host, Msg.make("card.camp.title"), realm, repo.realm_label(realm))
	card.subtitle = Msg.make("card.camp.over_the_border")
	if HostDepots.is_burnt(repo, state, host):
		var day := EnemyHost.of(state, host).burnt_day
		card.say("camp_days", Msg.make("card.camp.burnt"))
		card.say("camp_refill", Msg.make("card.camp.refill_after", {"date": Calendar.date_of_day(day + int(repo.bal("host_depot_burnt_days")))}))
		card.say("camp_news", Msg.make("card.camp.burnt_on", {"date": Calendar.date_of_day(day)}))
		return card
	var count := __count(repo, state, host)
	card.say("camp_days", (count.fact as Missive.Fact).told() if count != null else Intel._unclear())
	card.say("camp_refill", Msg.make("card.camp.refill"))
	var news := news_of(state, host)
	if count != null and (news == null or count.letter.day >= news.day):
		card.say("camp_news", __told(Sighting.SPY, state.absolute_day() - count.letter.day))
	elif news != null:
		card.say("camp_news", __told(news.source, __age(repo, state, news)))
	else:
		var rumour: Sighting = state.sight.sightings[Sighting.HOST_KEY + host]
		card.say("camp_news", __told(rumour.source, state.absolute_day() - rumour.day))
	card.say("camp_help", Msg.make("card.camp.help"))
	return card


## Where the camp of `host` lies, PACK px.
static func camp_px(repo: DataRepository, state: GameState, host: String) -> Vector2:
	return EnemyHost.row_of(repo, state, host).start_px


# --- inside ----------------------------------------------------------------------

## Whether a row is still worth keeping: its host is in the field, with men left.
static func __stands(repo: DataRepository, state: GameState, news: EnemyFoodNews) -> bool:
	var record := EnemyHost.of(state, news.host)
	return record != null and record.mode != EnemyHost.MODE_ASSEMBLE and HostRoad.lead_of(repo, state, news.host) != "" \
		and state.absolute_day() - news.day <= int(repo.bal("ghost_keep_days"))


## `host` is news today where one of its columns is among `seen`; the day's events of it.
static func __note(repo: DataRepository, state: GameState, host: String, source: String, seen: Array) -> void:
	var record := EnemyHost.of(state, host)
	if record.parent != "" or record.mode == EnemyHost.MODE_ASSEMBLE or not HostRoad.has_one(repo, state, host):
		return
	var column := HostRoad.lead_of(repo, state, host)
	if not column in seen:
		var others := EnemyHost.regiments_of(state, host).filter(func(code: String) -> bool: return code in seen)
		if others.is_empty():
			return
		column = others[0]
	var taken := Occupation.behind(state, host)
	var word := __word_of(record.hunger)
	var news := EnemyFoodNews._make(host, state.absolute_day(), source, word, state.force.foes[column].at(), taken.town if taken != null else "")
	var last := news_of(state, host)
	state.sight.hear_of_food(news)
	if last == null and HostDepots.has_one(repo, state, host):
		__tell(repo, state, host, _FOUND)
	if word != (last.word if last != null else _AMPLE):
		__tell(repo, state, host, word)


static func __tell(repo: DataRepository, state: GameState, host: String, word: String) -> void:
	var food: HostNews.Food = HostNews.of(HostNews.FOOD, host, state.absolute_day())
	food.news = word
	NewsBus.post(repo, state, HostTold.of(food))


static func __near_camp(repo: DataRepository, state: GameState, host: String, at: Vector2) -> bool:
	return MapCoords.within_m(MapCoords.pack_to_metres(repo, at), MapCoords.pack_to_metres(repo, camp_px(repo, state, host)),
		int(round(repo.bal("spy_radius_km") * 1000.0)))


## The newest letter in which a spy counted the depot of `host`, null for none; none from before it was burned.
static func __count(repo: DataRepository, state: GameState, host: String) -> Missive.Found:
	var key := "%s@%s" % [_DAYS_FACT, host]
	var found := MissiveLog.newest_with(state, key, func(_letter: Missive, _fact: Missive.Fact) -> bool: return true)
	return found if found != null and state.absolute_day() - found.letter.day <= int(repo.bal("foe_count_keep_days")) \
		and found.letter.day > EnemyHost.of(state, host).burnt_day else null


## The days since `news` was noted. It is noted at a day's end, so that of a host still in sight is today's.
static func __age(repo: DataRepository, state: GameState, news: EnemyFoodNews) -> int:
	var seen := Sight.seen_foes(repo, state)
	return 0 if EnemyHost.regiments_of(state, news.host).any(func(code: String) -> bool: return code in seen) \
		else maxi(0, state.absolute_day() - news.day)


## Who told it and how many days ago.
static func __told(source: String, age: int) -> Dictionary:
	return Msg.make("card.foe_food.told_" + source, {"ago": Msg.make("sighting.ago_today") if age == 0 else Msg.make("sighting.ago", {"n": age})})
