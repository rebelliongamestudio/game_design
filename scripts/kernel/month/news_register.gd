class_name NewsRegister
extends RefCounted
## Who hears of what in the game, all of it in one table (NewsTable). It stands here because it names every subject.
## To add a thing that can happen: a class of News, and a row. To have a subject hear of it: a word in that row.
##
## A class is called by what has happened, never by who hears it, and tells of one thing, so that the row says who hears
## of that. RegimentTold is the one exception: some twenty kinds of news in one class, for the king's letters alone. A
## kind of these on which a subject has to change its own data gets a class of its own, as UnitEmptied has.


## The bus uses the game's table from now on. Asked by whoever begins or goes on with a reign.
static func open() -> void:
	if NewsBus.table() != null:
		return
	var game := table()
	assert(game.faults([]).is_empty(), "the table of news: " + ", ".join(game.faults([])))
	NewsBus.use(game)


static func table() -> NewsTable:
	const ON_TURN := NewsTable.ON_TURN
	const WAKE := NewsTable.WAKE
	return NewsTable.new([SupplyListener, BattleTasksListener, AreaTasksListener,
			RaidListener, StoryNews, LettersNews, OutsideNews, GroupsNews], {
		# Two of these write in the regiment too, which is not theirs, until it has data of its own (#2207, the last step):
		# the line folds its month's figures into it, and the tasks halt it where it was travelling for one.
		OrdersLapsed: {SupplyListener: WAKE, BattleTasksListener: WAKE, AreaTasksListener: WAKE},
		UnitEmptied: {GroupsNews: ON_TURN},
		UnitLeftService: {GroupsNews: ON_TURN},
		UnitLeft: {RaidListener: ON_TURN, StoryNews: ON_TURN},
		RegimentTold: {LettersNews: ON_TURN},
		HostTold: {LettersNews: ON_TURN},
		BattleOver: {StoryNews: ON_TURN, LettersNews: ON_TURN, OutsideNews: ON_TURN},
	})
