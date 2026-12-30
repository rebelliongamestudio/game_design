class_name PlanAnswers
extends KernelAnswers
## The WAR ROOM's plans as the views read them (docs/architecture/KERNEL_INTERFACE.md §6): `kernel.plans`.
## What can be asked of them is WarPlans' own.

var __paper: WarPlans
var __copied_at := 0   ## the `key` it was copied at


## The plans as they are now: a copy, laid anew when they change and shared until then, so it is read and never
## edited (WarPlans.clone for one that is). Blank with no reign.
func paper() -> WarPlans:
	if __paper == null or key() != __copied_at:
		__paper = _state().orders.war_plans.clone() if _state() != null else WarPlans.new()
		__copied_at = key()
	return __paper


## The change key of `paper`: it turns with every write to the plans, and with the reign.
func key() -> int:
	return hash([_state().get_instance_id(), _state().orders.war_plans.rev]) if _state() != null else 0
