extends SceneTree
## How long the harm to an invading host outlasts the regiment that did it: the crown's road cut and left again, against
## its camp burned (CampBurning, HostDepots). One reign of the quiet king is played to the day the main host holds its
## first town, and from that same day several ways are tried, each on a copy. In all of them but "let be" nothing reaches
## the host for CUT_DAYS; then nobody of the crown's stands in its way any more, and
##
##   let be      nothing is done to it at all
##   road        the wagons come again
##   burnt N     the camp has burned that day, and nothing is brought there for N days
##
## Prints one line of JSON a way: the days from the first on, [day, days of food in hand, rung (HostHunger)], and the
## host's modes with the day and the reason.
##
##   Godot --headless --path . -s tools/balance/camp_trial.gd -- [--seeds 1,2,3] [--days 280] [--burnt 90,150]

const KingPlay := preload("res://tools/balance/king_play.gd")
const CUT_DAYS := 10
const LOOKED_FOR: Array[int] = [21, 24]   ## the months played to find the host in a town, the second when the first is too short

var __repo: DataRepository
var __reign: KingPlay
var __found := {}         ## the state on the day it holds a town, {} while that is looked for
var __way := ""
var __began := 0
var __kept := 0           ## what lay in the depot when its wagons stopped
var __days: Array = []


## What the program ends with; a script error on the way leaves it at 1.
var __code := 1


## _initialize has played everything or broken off: either way the program ends here.
func _process(_delta: float) -> bool:
	quit(__code)
	return true


func _initialize() -> void:
	__repo = DataRepository.load_all("res://data")
	if __repo == null:
		push_error("camp_trial: %s" % DataRepository.last_error)
		return
	__reign = KingPlay.new(__repo)
	var ways := ["let be", "road"] + Array(__arg("--burnt", "90,150").split(",", false)).map(func(n: String) -> String: return "burnt " + n)
	for seed_value in __arg("--seeds", "1,2,3").split(",", false):
		__find(int(seed_value))
		if __found.is_empty():
			print("seed %s: the main host holds no town by month %d" % [seed_value, LOOKED_FOR[-1]])
			continue
		for way: String in ways:
			print(JSON.stringify(__try(way).merged({"seed": int(seed_value)})))
	__code = 0


## The quiet king's reign to the day the main host holds a town.
func __find(seed_value: int) -> void:
	__found = {}
	__reign.each_day = __look_for_it
	for months in LOOKED_FOR:
		if __found.is_empty():
			__reign.play("quiet", seed_value, months)


func __look_for_it() -> void:
	var s := __reign.player.state()
	var host := EnemyHost.main_host(__repo, s)
	if __found.is_empty() and host != "" and s.force.hosts[host].mode == EnemyHost.MODE_HOLD:
		__found = s.to_dict()


func __try(way: String) -> Dictionary:
	if way.begins_with("burnt"):
		__repo.balance["host_depot_burnt_days"] = float(way.trim_prefix("burnt "))
	var from := GameState.from_dict(__found)
	__way = way
	__began = from.absolute_day()
	__days = []
	__reign.each_day = __see_to_it
	var went := __reign.go_on("quiet", __found, from.tick + ceili(int(__arg("--days", "280")) / float(Calendar.DAYS_PER_TICK)))
	return {"way": way, "began": __began, "days": __days, "modes": went["hosts"][EnemyHost.hosts_in(__repo, from, RaidHost.ROLE_MAIN)[0]], "error": went["error"]}


func __see_to_it() -> void:
	var s := __reign.player.state()
	var host := EnemyHost.main_host(__repo, s)
	if host == "":
		return
	var day := s.absolute_day() - __began
	if __way != "let be" and day <= CUT_DAYS:
		__reign.player.run(&"fixture", [func(live: GameState) -> void: __keep_from_it(live, host, day)])
	__days.append([day, HostHunger.days_of(__repo, s, host), s.force.hosts[host].hunger])


## Its depot gives nothing until CUT_DAYS have passed; then it does as before, or burns.
func __keep_from_it(live: GameState, host: String, day: int) -> void:
	var record := live.force.host_to_write(host)
	if day == 1:
		__kept = record.units
	record.units = 0 if day < CUT_DAYS else __kept
	if day == CUT_DAYS and __way.begins_with("burnt"):
		HostDepots.burn(live, host)


func __arg(name: String, fallback: String) -> String:
	var args := OS.get_cmdline_user_args()
	var at := args.find(name)
	return args[at + 1] if at >= 0 and at + 1 < args.size() else fallback
