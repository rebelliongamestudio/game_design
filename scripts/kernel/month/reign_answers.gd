class_name ReignAnswers
extends RefCounted
## All that is answered about one reign, an object for each subject (docs/architecture/KERNEL_INTERFACE.md §6). The
## Kernel is one, of the reign it runs; the title is handed one of the reign to come (Kernel.preview_campaign). A view
## is given this and never the state behind it.

## The units.
var units: UnitAnswers
## What a person and a unit are called: what the player's words ask.
var names: NameAnswers
## The land, its month and its realm, its laws, what it learns, and the crown's sieges.
var land: LandAnswers
var realm: RealmAnswers
var laws: LawAnswers
var learning: LearningAnswers
var sieges: SiegeAnswers
## The markets of the provinces.
var market: MarketAnswers
## The people at court, who is where and who hears.
var people: PeopleAnswers
## The couriers and the decrees they carry.
var couriers: CourierAnswers
## What the king knows.
var sight: SightAnswers
## The supply lines.
var supply: SupplyAnswers
## The battles.
var battles: BattleAnswers
## The letters.
var letters: LetterAnswers
## The council and the story before the crown.
var court: CourtAnswers
## Orders before they are given, the WAR ROOM's drafts among them.
var orders: OrderAnswers
## The WAR ROOM's plans.
var plans: PlanAnswers
## Raising units.
var muster: MusterAnswers
## What the WAR ROOM's table asks: its pieces, pennants and hints.
var war_room: WarRoomAnswers
## The cards of the LEFT column.
var cards: CardAnswers
## The time of the reign, and which reign it is.
var time: TimeAnswers
## The month under way.
var month: MonthAnswers
## What the LEDGER asks.
var ledger: LedgerAnswers
## The numbers DEV MODE may set.
var dev: DevAnswers

var __state_fn: Callable


## `state_fn` and `revision_fn` as KernelAnswers takes them.
func _init(repo: DataRepository, state_fn: Callable, revision_fn := Callable()) -> void:
	__state_fn = state_fn
	sight = SightAnswers.new(repo, state_fn, revision_fn)
	units = UnitAnswers.new(repo, state_fn, revision_fn, sight)
	names = NameAnswers.new(repo, state_fn)
	land = LandAnswers.new(repo, state_fn)
	market = MarketAnswers.new(repo, state_fn)
	realm = RealmAnswers.new(repo, state_fn)
	laws = LawAnswers.new(repo, state_fn)
	learning = LearningAnswers.new(repo, state_fn)
	sieges = SiegeAnswers.new(repo, state_fn)
	people = PeopleAnswers.new(repo, state_fn)
	couriers = CourierAnswers.new(repo, state_fn, revision_fn)
	supply = SupplyAnswers.new(repo, state_fn, revision_fn)
	battles = BattleAnswers.new(repo, state_fn, revision_fn)
	letters = LetterAnswers.new(repo, state_fn)
	court = CourtAnswers.new(repo, state_fn)
	orders = OrderAnswers.new(repo, state_fn)
	plans = PlanAnswers.new(repo, state_fn)
	muster = MusterAnswers.new(repo, state_fn)
	war_room = WarRoomAnswers.new(repo, state_fn)
	cards = CardAnswers.new(repo, state_fn)
	time = TimeAnswers.new(repo, state_fn)
	dev = DevAnswers.new(repo, state_fn)
	month = MonthAnswers.new(repo, state_fn)
	ledger = LedgerAnswers.new(repo, state_fn)


## The answers about `state`, which no kernel steps; about no reign at all with null.
static func of(repo: DataRepository, state: GameState) -> ReignAnswers:
	return ReignAnswers.new(repo, func() -> GameState: return state)


## The answers about the land as the pack lays it, before anybody has reigned: what an editor's preview draws.
static func of_blank_land(repo: DataRepository) -> ReignAnswers:
	var blank := GameState.new()
	blank.land.lay(LandMap.of(repo))
	return of(repo, blank)


## Whether there is a reign to answer about: none before the first begins and after a restart.
func has_reign() -> bool:
	return _state() != null


func _state() -> GameState:
	return __state_fn.call()
