class_name MarshalNews
extends RefCounted
## How what the Marshal hears of the regiments goes out on the bus: who feeds them and who marches them finds a list
## of it in a step of the day, and tells it as that step is done.


## Tells each of `news` in `state`, in their order. What others than the letters hear of too is news of a class of its
## own; the letters make of it what they write (LettersListener).
static func tell(repo: DataRepository, state: GameState, news: Array[RegimentNews]) -> void:
	for one in news:
		NewsBus.post(repo, state, __as_told(one))


static func __as_told(one: RegimentNews) -> News:
	match one.kind:
		RegimentNews.FRONT: return LineBarred._of(one.regiment, (one as RegimentNews.Supply).town)
		RegimentNews.FRONT_CLEARED: return LineOpenAgain._of(one.regiment, (one as RegimentNews.Supply).town)
	return RegimentTold.of(one)
