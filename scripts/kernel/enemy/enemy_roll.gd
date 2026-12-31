class_name EnemyRoll
extends RefCounted
## How a host comes into the war and goes out of it: what it is (EnemyHost) and its mind (HostMind) together.


## `host`, new under `code`, with a mind that remembers nothing. Every host comes here and goes by `dismiss`, so that
## none is without its mind, and no mind without its host.
static func raise(state: GameState, code: String, host: EnemyHost) -> void:
	state.force.add_host(code, host)
	state.enemy.add_mind(code, HostMind.new())


## The host `code` is no more.
static func dismiss(state: GameState, code: String) -> void:
	state.force.drop_host(code)
	state.enemy.drop_mind(code)
