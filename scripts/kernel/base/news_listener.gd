@abstract
class_name NewsListener
extends RefCounted
## A subject of the kernel as the NewsBus knows it: the rule that answers when something has happened. It holds
## nothing; what the subject keeps it finds in the state it is handed. The table names its class (NewsTable).

## The subject's name: whose inbox it is, in the save too.
@abstract func subject() -> String


## Something happened after which what the subject keeps would be wrong. It changes its own data alone, at once;
## to have another's changed it posts in its turn. It never stops to ask the player: it notes that down, and asks
## when its turn in the day comes. `state` may be a copy an order is tried on; it need not know.
@abstract func wake(repo: DataRepository, state: GameState, news: News) -> void
