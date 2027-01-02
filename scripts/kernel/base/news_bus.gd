class_name NewsBus
extends RefCounted
## How the subjects of the kernel tell each other what has happened. Who posts knows nobody who listens (NewsTable).
## When he posts goes by what he tells:
##
##     something has happened     when his own change is done: who hears it finds the state as it is now (UnitEmptied)
##     what was no longer holds   before he sets down what takes its place, for who hears it clears away the old, and
##                                would clear the new with it (OrdersLapsed). Its class says so
##
## Before `post` returns
##
## 1. the news lies in the inbox (NewsBox) of each subject that hears it when its turn comes (`collect`);
## 2. each that must know at once has been woken, in the day's order;
## 3. what those posted in their turn has gone the same way, first come first served, until nothing is left.
##
## A chain that goes on too long is an error that says how it came about, and what is left of it is dropped.
##
## The bus keeps nothing of a reign: an order that is only tried posts into the copy it is tried on, and is told
## there alone.

## As many posts may follow from one another.
const __MAX_CHAIN := 12

## Who hears of what: the same for every reign, and classes only (`use`).
static var __table: NewsTable = null
## Told instead of push_error of what goes wrong; for a test.
static var on_fault: Callable


## A post on its way, and what it was posted because of.
class Posted:
	extends RefCounted
	var news: News
	var cause: Posted
	var depth := 0


	func _init(p_news: News, p_cause: Posted) -> void:
		news = p_news
		cause = p_cause
		depth = 0 if cause == null else cause.depth + 1


	## How it came about: "TownLost > LineCut > …".
	func chain() -> String:
		return news.kind() if cause == null else "%s > %s" % [cause.chain(), news.kind()]


## What is being told in one state just now: the post whose listeners are being woken, and those that wait.
class __UnderWay:
	extends RefCounted
	var now: Posted = null
	var waiting: Array[Posted] = []


## The table from now on. It is handed over by a module that stands above all the subjects.
static func use(table: NewsTable) -> void:
	__table = table


static func table() -> NewsTable:
	return __table


## Tells `news` in `state`. Who posts may count on it that all that follows is done when this returns, but only if
## nobody was telling anything in this state already: posted by one who has just been woken, it waits until those
## before it are done, and nothing has come of it yet when this returns.
static func post(repo: DataRepository, state: GameState, news: News) -> void:
	if __table == null or not __table._knows(news.kind()):
		__fault("%s is posted and %s" % [news.kind(), "no table of news is in use" if __table == null else "is in no row of the table of news"])
		return
	state.news_posts += 1
	news.day = state.absolute_day()
	news.step = state.day_resolution.phase_cursor if state.day_resolution != null else -1
	# by the state itself: a transaction's work shares the cache of the state it was begun on
	var running := StateCache.of(state, &"news_under_way")
	var here: __UnderWay = running.get(state.get_instance_id())
	if here != null:
		here.waiting.append(Posted.new(news, here.now))
		return
	here = __UnderWay.new()
	here.waiting.append(Posted.new(news, null))
	running[state.get_instance_id()] = here
	__work_off(repo, state, here)
	running.erase(state.get_instance_id())


static func __work_off(repo: DataRepository, state: GameState, here: __UnderWay) -> void:
	while not here.waiting.is_empty():
		here.now = here.waiting.pop_front()
		if here.now.depth >= __MAX_CHAIN:
			__fault("news goes round in a circle: %s" % here.now.chain())
			return
		var news := here.now.news
		for listener in __table.who(news.kind(), NewsTable.ON_TURN):
			__box(state).put(__table.name_of(listener), {"kind": news.kind()}.merged(news.to_dict()))
		for listener in __table.who(news.kind(), NewsTable.WAKE):
			(listener.new() as NewsListener).wake(repo, state, news)


## What has come for `subject` since it last asked, the oldest first; its inbox is empty then.
static func collect(state: GameState, subject: String) -> Array[News]:
	if not state.news_box.rows.has(subject):
		return []
	return __read(subject, __box(state).empty(subject))


## The same, and it stays in the inbox: for a look at what waits before the subject's turn has come.
static func _waiting(state: GameState, subject: String) -> Array[News]:
	return __read(subject, state.news_box.rows.get(subject, []))


static func __read(subject: String, rows: Array) -> Array[News]:
	var out: Array[News] = []
	for row: Dictionary in rows:
		var news := __table._of_saved(row) if __table != null else null
		if news == null:
			__fault("%s has news of a kind that nobody knows any more: %s" % [subject, row.get("kind", "")])
		else:
			out.append(news)
	return out


## `subject` has read `news` and has no use for it: a row gives it a kind it was never taught. The inbox is empty by
## now, so without a word the news would be lost.
static func not_expected(subject: String, news: News) -> void:
	__fault("%s is given %s and does nothing with it" % [subject, news.kind()])


## The inboxes of `state`, to be written.
static func __box(state: GameState) -> NewsBox:
	state.news_box = state.news_box.to_write() as NewsBox
	return state.news_box


static func __fault(what: String) -> void:
	if on_fault.is_valid():
		on_fault.call(what)
	else:
		push_error("NewsBus: " + what)
