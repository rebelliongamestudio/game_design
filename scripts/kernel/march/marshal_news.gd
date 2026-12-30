class_name MarshalNews
extends RefCounted
## How what the Marshal hears of the regiments goes out on the bus: who feeds them and who marches them finds a list
## of it in a step of the day, and tells it as that step is done.


## Tells each of `news` in `state`, in their order. What the towns on the way feed a column (FED) is no news: it
## happens every day, and only the map shows it.
static func tell(repo: DataRepository, state: GameState, news: Array[RegimentNews]) -> void:
	for one in news:
		if one.kind != RegimentNews.FED:
			NewsBus.post(repo, state, RegimentTold.of(one))
