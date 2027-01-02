class_name ActionRequest
extends RefCounted
## An order as it is asked for: its code, what it is given and whom or what it is about.

var action_code: String = ""
var params: Dictionary = {}
var target: String = ""

static func make(code: String, p: Dictionary = {}, t: String = "") -> ActionRequest:
	var r := ActionRequest.new()
	r.action_code = code; r.params = p; r.target = t
	return r

func to_dict() -> Dictionary:
	return {"action_code": action_code, "params": params.duplicate(), "target": target}

## A hash of what the save holds of it (StateRecord.fingerprint).
func fingerprint() -> int:
	return hash([action_code, params, target])

static func _from_dict(d: Dictionary) -> ActionRequest:
	return make(d.get("action_code", ""), d.get("params", {}), d.get("target", ""))
