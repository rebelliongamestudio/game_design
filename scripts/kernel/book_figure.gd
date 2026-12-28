class_name BookFigure
extends RefCounted
## A figure an entry of THE BOOKS names in its text: a row of data/screens/ui/book_figures.csv. It
## says which table of the game holds it, so an entry never writes a rule's number of its own.

var entry := ""
var name := ""     ## its placeholder in the entry's text; what it ends in says how it is shown (Words)
var table := ""    ## the table that holds it: one of __held's names
var row := ""      ## the row's key, its parts joined by "|"
var column := ""   ## the row's member; "" where the table holds one figure a row
var less := 0.0    ## shown is (the figure - less) x times, whole
var times := 1.0


static func of(line: CsvLine) -> BookFigure:
	var out := BookFigure.new()
	out.entry = line.text("entry")
	out.name = line.text("name")
	out.table = line.text("table")
	out.row = line.text("row")
	out.column = line.text("column")
	out.less = line.number("less")
	out.times = line.number("times")
	return out


## The figure as the text takes it; null when the table holds no such cell.
func shown(repo: DataRepository) -> Variant:
	var held: Variant = __held(repo)
	return null if held == null else roundi((float(held) - less) * times)


func __held(repo: DataRepository) -> Variant:
	var key := row.split("|")
	match table:
		"balance":
			return repo.balance.get(row)
		"army_matchups":
			return __of(FightFactor.of_arm(repo, key[0]).get(key[1]))
		"arms":
			var arm: ArmRule = repo.arm_rules.get(row)
			if arm == null:
				return null
			return arm.get(column) if column in arm else __of(arm.hire)
		"town_defence":
			return __of(repo.army_town_defence.get(row))
		"town_works":
			return __of(repo.siege_tactics.get(row))
		"tactics":
			return __of(repo.battle_tactics.get(row))
		"tactic_matchups":
			var tactic: TacticRule = repo.battle_tactics.get(key[0])
			return tactic.against.get(key[1]) if tactic != null else null
		"prisoner_terms":
			return __of(repo.prisoner_terms.get(row))
		"courier_kinds":
			return __of(repo.courier_kinds.get(row))
		"hazard_kinds":
			return __of(repo.hazard_kinds.get(row))
		"manor_buildings":
			var rule: BuildingRule = repo.manor_buildings.get(row)
			if rule == null:
				return null
			return rule.get(column) if column in rule else __of(rule.yields)
		"manor_focus":
			return __of(repo.manor_focus.get(row))
		"law_effects":
			for effect in repo.law_effects:
				if effect.law_code == key[0] and effect.value == key[1] and effect.channel == key[2]:
					return effect.worth(repo)
		"tier_effects":
			for effect in repo.development_tier_effects:
				if effect.axis == key[0] and effect.tier == int(key[1]) and effect.channel == key[2] and effect.target == key[3]:
					return effect.worth(repo)
		"development_axes":
			for step in repo.development_axes:
				if step.axis == key[0] and step.tier == int(key[1]):
					return __of(step)
		"learnings":
			return __of(repo.learnings.get(row))
		"learning_effects":
			return Learnings.worth(repo, key[0], key[1]) \
				if repo.learning_effects.any(func(e: LearningEffect) -> bool: return e.code == key[0] and e.channel == key[1]) else null
	return null


func __of(held: Object) -> Variant:
	return held.get(column) if held != null else null
