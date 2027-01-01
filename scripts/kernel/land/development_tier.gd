class_name DevelopmentTier
extends RefCounted
## A step of a development axis: a row of data/realm/development_axes.csv. A realm rises to it at
## `min_score` and falls from it once its score is `hysteresis` below that.

const AXES: Array = ["renaissance", "chivalry"]
const SCORE_MAX := 1000

var axis := ""
var tier := 0
var min_score := 0
var hysteresis := 0


static func of(line: CsvLine) -> DevelopmentTier:
	var out := DevelopmentTier.new()
	out.axis = line.text("axis")
	out.tier = line.whole("tier")
	out.min_score = line.whole("min_score")
	out.hysteresis = line.whole("hysteresis")
	return out


## What `development_log` calls a realm's score on an axis.
static func _path_of(realm: String, on_axis: String) -> String:
	return realm + "." + on_axis


## The score `axis` must come to for its `tier`.
static func score_for(repo: DataRepository, axis: String, tier: int) -> int:
	for step in repo.development_axes:
		if step.axis == axis and step.tier == tier:
			return step.min_score
	return SCORE_MAX


## Where every realm's score on `axis` begins, and where an untended one goes back to.
static func start_of(repo: DataRepository, axis: String) -> int:
	return clampi(int(repo.bal("dev_start_" + axis)), 0, SCORE_MAX)


## What a month untended does to a score that stands at `at`.
static func untended(repo: DataRepository, axis: String, at: int) -> int:
	var gap := start_of(repo, axis) - at
	return mini(maxi(int(repo.bal("dev_decay_per_month")), 0), absi(gap)) * signi(gap)
