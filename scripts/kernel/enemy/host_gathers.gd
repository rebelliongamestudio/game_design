class_name HostGathers
extends News
## Word comes over the border that an enemy's host gathers there (EnemyAi.tell_of_gathering). Once a wave.

var host := ""


static func _of(p_host: String) -> HostGathers:
	var out := HostGathers.new()
	out.host = p_host
	return out
