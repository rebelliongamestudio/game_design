class_name NewsRegister
extends RefCounted
## Who hears of what in the game, all of it in one table (NewsTable). It stands here because it names every subject.
## To add a thing that can happen: a class of News, and a row. To have a subject hear of it: a word in that row.
##
## A class is called by what has happened, never by who hears it, and tells of one thing, so that the row says who hears
## of that. RegimentTold, HostTold, SiegeTold and CourierTold are the exceptions: each has several kinds of news in one class, for
## those who hear them all, the king's letters or the screens. A kind of these that another hears too gets a class
## of its own, as UnitEmptied and LineBarred have.


## The bus uses the game's table from now on. Asked by whoever begins or goes on with a reign.
static func open() -> void:
	if NewsBus.table() != null:
		return
	var game := _table()
	assert(game.faults([]).is_empty(), "the table of news: " + ", ".join(game.faults([])))
	NewsBus.use(game)


static func _table() -> NewsTable:
	const ON_TURN := NewsTable.ON_TURN
	const WAKE := NewsTable.WAKE
	return NewsTable.new([MarchListener, PostListener, BattleListener, RegimentsListener, SiegeListener, EnemyListener, CouncilListener, LettersListener,
			OutsideListener], {
		OrdersLapsed: {MarchListener: WAKE, BattleListener: WAKE, RegimentsListener: WAKE},
		DevelopmentTierMoved: {CouncilListener: WAKE},
		TownFell: {CouncilListener: WAKE},
		PersonGone: {CouncilListener: WAKE},
		ThingMastered: {CouncilListener: WAKE, LettersListener: WAKE},
		LearningOpens: {LettersListener: WAKE},
		WallStands: {PostListener: WAKE},
		BuildingStands: {OutsideListener: ON_TURN},
		BuildingIdles: {OutsideListener: ON_TURN},
		HazardTold: {OutsideListener: ON_TURN},
		LoanComesDue: {PostListener: WAKE},
		LoanDefaulted: {PostListener: WAKE},
		PlotFound: {PostListener: WAKE},
		UnitEmptied: {RegimentsListener: ON_TURN},
		UnitLeftService: {RegimentsListener: ON_TURN},
		UnitLeft: {EnemyListener: ON_TURN, CouncilListener: ON_TURN},
		RegimentTold: {LettersListener: ON_TURN},
		LineBarred: {LettersListener: ON_TURN, OutsideListener: ON_TURN},
		LineOpenAgain: {LettersListener: ON_TURN, OutsideListener: ON_TURN},
		FedOnTheWay: {OutsideListener: ON_TURN},
		CourierTold: {OutsideListener: ON_TURN},
		RegimentArrived: {OutsideListener: ON_TURN},
		AttackOver: {LettersListener: WAKE, OutsideListener: ON_TURN},
		CampBurningOver: {LettersListener: WAKE, OutsideListener: ON_TURN},
		NoRoomForCamp: {LettersListener: WAKE},
		HostGathers: {LettersListener: WAKE},
		DuesWithheld: {LettersListener: WAKE},
		HostTold: {LettersListener: ON_TURN},
		SiegeTold: {LettersListener: ON_TURN, OutsideListener: ON_TURN},
		RaidBegun: {LettersListener: ON_TURN, OutsideListener: ON_TURN},
		SpoilsPaid: {LettersListener: ON_TURN, OutsideListener: ON_TURN},
		FoughtAtTown: {SiegeListener: ON_TURN},
		BattleOver: {CouncilListener: ON_TURN, LettersListener: ON_TURN, OutsideListener: ON_TURN},
	})
