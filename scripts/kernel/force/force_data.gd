class_name ForceData
extends SubjectData
## The hosts at war with the crown, as whoever stands after the forces may find them: EnemyHost. What a host
## thinks is the enemy's own (EnemyData). The rosters are not here yet.

## A host's code, a garrison's too -> the host.
var hosts: Dictionary[String, EnemyHost] = {}


## `host`, new under `code`. Its mind comes with it (EnemyAi.raise).
func add_host(code: String, host: EnemyHost) -> void:
	_put(hosts, code, host)


func drop_host(code: String) -> void:
	_drop(hosts, code)


func host_to_write(code: String) -> EnemyHost:
	return _edit(hosts, code) as EnemyHost


## The one place that writes what a host is about. The rule and the news of it: HostIntent.turn. One that does not
## `keep_deployment` lets go of the columns that came up before a town.
func turn_host(code: String, mode: String, keep_deployment := true) -> void:
	var host := host_to_write(code)
	host.mode = mode
	if not keep_deployment:
		host.deployment = null
