class_name HostIntent
extends RefCounted
## What a host of the enemy's is about (EnemyHost.mode). Every change of it is made here, and told on the bus (HostTold).
## It stands with the battles, for they send a host home, as sieges and the enemy's own day do.


## `host` turns to `mode`. A host that leaves a town (SIEGE, DEPLOYING) leaves its siege's record and its deployment;
## SiegeSystem tells the siege lifted. `why`: the kernel's word for it. `left`: the town it goes on from, with a
## garrison in it. `cause`: one of HostNews.Turn's, where one is noted.
static func turn(repo: DataRepository, state: GameState, host: String, mode: String, why: String, left := "", cause := "") -> void:
	var at_a_town := [EnemyHost.MODE_DEPLOYING, EnemyHost.MODE_SIEGE]
	var leaves := EnemyHost.of(state, host).mode in at_a_town and mode not in at_a_town
	if leaves:
		Siege.leave(state, host)
	state.force.turn_host(host, mode, not leaves)
	var news: HostNews.Turn = HostNews.of(HostNews.TURN, host, state.absolute_day())
	news.mode = mode
	news.why = why
	news.left = left
	news.cause = cause
	NewsBus.post(repo, state, HostTold.of(news))
