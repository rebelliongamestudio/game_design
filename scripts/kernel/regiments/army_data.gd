class_name ArmyData
extends SubjectData
## What the regiments' days leave behind: the king's area tasks, the levies, the companies for hire, the ransoms, the
## army groups, and what is told of the troops' conduct. The regiments are GameState.regiments, whose name this
## field cannot have; their people are the force's.

## Each company for hire the crown ever paid for, by its code: its last service (Companies).
var companies: Dictionary[String, CompanyService] = {}
## The area tasks in the order they were given (ArmyTasks).
var army_tasks: Array[ArmyTask] = []
var army_task_next_id := 0
var prisoner_proposals: Array[PrisonerProposal] = []
## Whole gold earned by the actual capturing unit, separate from crown funds.
var unit_prize_gold: Dictionary[String, int] = {}
var recruitment_projects: Array[RecruitmentProject] = []
## The crown's armies as SELECTION GROUPS (ArmyGroups), in the order they were formed; every change with its reason in
## army_group_log. No rule reads them.
var army_groups: Array[ArmyGroup] = []
var army_group_next_id := 0
var army_group_log: Array[Change.Entry] = []
## Kingdom code -> grievance points the crown's foraging has stored there.
var grievance: Dictionary[String, int] = {}
## What was told or done once this month, by its key -> the month (ArmyConduct.mark_once).
var conduct_marks: Dictionary[String, int] = {}


func hire(company: String, service: CompanyService) -> void:
	_put(companies, company, service)


func service_to_write(company: String) -> CompanyService:
	return _edit(companies, company) as CompanyService


## The id of the next task.
func new_task_id() -> String:
	touch()
	army_task_next_id += 1
	return "AT%d" % army_task_next_id


func add_task(task: ArmyTask) -> void:
	_add(army_tasks, task)


## The task `id` to write (there is one), its own change key moved.
func task_to_write(id: String) -> ArmyTask:
	var task := _edit_where(army_tasks, func(given: ArmyTask) -> bool: return given.id == id) as ArmyTask
	task.touch()
	return task


func add_proposal(proposal: PrisonerProposal) -> void:
	_add(prisoner_proposals, proposal)


## The proposal `id` to write (there is one), its own change key moved.
func proposal_to_write(id: String) -> PrisonerProposal:
	var proposal := _edit_where(prisoner_proposals, func(made: PrisonerProposal) -> bool: return made.request.id == id) as PrisonerProposal
	proposal.touch()
	return proposal


func set_prize(unit: String, gold: int) -> void:
	touch()
	unit_prize_gold[unit] = gold


func add_project(project: RecruitmentProject) -> void:
	_add(recruitment_projects, project)


## The levy that the order `id` paid for, to write; null for none.
func project_to_write(id: String) -> RecruitmentProject:
	return _edit_where(recruitment_projects, func(levy: RecruitmentProject) -> bool: return levy.request.request_id == id) as RecruitmentProject


## Takes `group` in under the next id, which it gives it.
func form_group(group: ArmyGroup) -> void:
	army_group_next_id += 1
	group.id = str(army_group_next_id)
	_add(army_groups, group)


func group_to_write(id: String) -> ArmyGroup:
	return _edit_where(army_groups, func(group: ArmyGroup) -> bool: return group.id == id) as ArmyGroup


func drop_group(group: ArmyGroup) -> void:
	touch()
	army_groups.erase(group)


## Writes `entry` at the end of the groups' log, whose newest `keep` lines stay.
func log_group(entry: Change.Entry, keep: int) -> void:
	ChangeLog.add(army_group_log, _noted(entry) as Change.Entry, keep)


func add_grievance(kingdom: String, points: int) -> void:
	touch()
	grievance[kingdom] = grievance.get(kingdom, 0) + points


func is_marked(key: String, month: int) -> bool:
	return conduct_marks.get(key, -1) == month


func mark(key: String, month: int) -> void:
	touch()
	conduct_marks[key] = month


## Drops the marks of every month but `month`.
func forget_marks(month: int) -> void:
	for key: String in conduct_marks.keys():
		if conduct_marks[key] != month:
			touch()
			conduct_marks.erase(key)
