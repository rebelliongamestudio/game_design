class_name MusterAnswers
extends KernelAnswers
## What the kernel answers about raising units and filling them up (docs/architecture/KERNEL_INTERFACE.md §6):
## `kernel.muster`. The order itself is a command. Worked out when asked.


## The towns where the crown can assemble a unit: those it holds, by code.
func towns() -> Array[String]:
	var out: Array[String] = []
	var realm := _repo.resolve_realm("player_realm")
	for town: String in _repo.burgs:
		if ArmySeats.holds(_repo, _state(), realm, town):
			out.append(town)
	out.sort()
	return out


## The crown's units that recruits may join, in code order.
func units_to_fill() -> Array[Unit]:
	var out: Array[Unit] = []
	for unit in Units.regiments_of(_repo, _repo.resolve_realm("player_realm"), _state()):
		if ServiceTerms.of_unit(_repo, unit).takes_recruits():
			out.append(unit)
	return out


## Whether `id` can name a new order: no levy was paid for by it, and no unit came of it.
func is_free(id: String) -> bool:
	return RecruitmentProject.find(_state(), id) == null and not _state().force.army_roster.has("recruited:" + id)


## The levies that were paid for, copies, the oldest first.
func projects() -> Array[RecruitmentProject]:
	var out: Array[RecruitmentProject] = []
	for project in RecruitmentSystem.projects(_state()):
		out.append(project.clone() as RecruitmentProject)
	return out


## The name of the unit that `project` fills up, "" for one that is still to be raised.
func unit_filled_by(project: RecruitmentProject) -> String:
	var unit: Unit = _state().force.army_roster.get(project.quote.unit_code)
	return unit.label if unit != null else ""


## Who may command a new unit of `arm`, or the unit `code`, by id.
func commanders(arm: String, code := "") -> Array[String]:
	return RecruitmentSystem.available_commanders(_repo, _state(), arm, code)


## The price of the levy, or why it is refused.
func quote(form: RecruitmentProject.Request) -> RecruitmentProject.Quote:
	return RecruitmentSystem.quote(_repo, _state(), form)


## Why the crown cannot hire `company` now, a message; Msg.ok() when it can.
func hire_refusal(company: String) -> Dictionary:
	return CrownOrders.of(_repo, _state(), ActionRequest.make(Companies.HIRE, {"company": company})).refusal(0.0)
