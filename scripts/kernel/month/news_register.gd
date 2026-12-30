class_name NewsRegister
extends RefCounted
## Who hears of what in the game, all of it in one table (NewsTable). It stands here because it names every subject.
## To add a thing that can happen: a class of News, and a row. To have a subject hear of it: a word in that row.


## The bus uses the game's table from now on. Asked by whoever begins or goes on with a reign.
static func open() -> void:
	if NewsBus.table() != null:
		return
	var game := table()
	assert(game.faults([]).is_empty(), "the table of news: " + ", ".join(game.faults([])))
	NewsBus.use(game)


static func table() -> NewsTable:
	const ON_TURN := NewsTable.ON_TURN
	return NewsTable.new([RaidListener, StoryNews, LettersNews, OutsideNews, GroupsNews], {
		UnitEmptied: {GroupsNews: ON_TURN},
		UnitLeftService: {GroupsNews: ON_TURN},
		UnitLeft: {RaidListener: ON_TURN, StoryNews: ON_TURN},
		BattleOver: {StoryNews: ON_TURN, LettersNews: ON_TURN, OutsideNews: ON_TURN},
	})
