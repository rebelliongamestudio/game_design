class_name LearningWords
extends RefCounted
## What the LEARNING page writes about a thing the realm may learn (LearningRule). Every figure is the
## data's: what the thing brings (LearningRule.worth), and what the rule it moves gives without it.


static func named(repo: DataRepository, rule: LearningRule) -> String:
	return Words.text(NameAnswers.of_the_tables(repo), rule.named())


## What it does once it is mastered.
static func says(repo: DataRepository, rule: LearningRule) -> String:
	return Words.say(NameAnswers.of_the_tables(repo), "ui.learning.says." + rule.code, __figures(repo, rule.code))


## What it does the king harm by, "" for most.
static func harms(repo: DataRepository, rule: LearningRule) -> String:
	if rule.code != "printing_house":
		return ""
	return Words.say(NameAnswers.of_the_tables(repo), "ui.learning.harms.printing_house",
		{"church_tenths": roundi(LearningRule.worth(repo, rule.code, "church_opinion") * 10.0)})


static func price(repo: DataRepository, rule: LearningRule) -> String:
	return Words.say(NameAnswers.of_the_tables(repo), "ui.learning.price", cost(rule))


## The figures of its price: its gold, and the months until it is done.
static func cost(rule: LearningRule) -> Dictionary:
	@warning_ignore("integer_division")  # whole months
	return {"gold": Msg.grouped(rule.gold), "months": rule.days / Calendar.DAYS_PER_TICK}


## The day on which what was `made` is done.
static func done_in(made: LearningAnswers.Choice) -> Dictionary:
	return Calendar.date_of_day(made.ready_day)


static func __figures(repo: DataRepository, code: String) -> Dictionary:
	match code:
		"masons_school":
			return {"gold": Msg.grouped(TownWalls.price_at(repo, roundi(LearningRule.worth(repo, code, "town_wall_gold_permille")))),
				"days": TownWalls.days_at(repo, roundi(LearningRule.worth(repo, code, "town_wall_days"))),
				"gold_before": Msg.grouped(TownWalls.price_at(repo, 0)), "days_before": TownWalls.days_at(repo, 0)}
		"printing_house":
			return {"legitimacy_tenths": roundi(LearningRule.worth(repo, code, "legitimacy") * 10.0)}
		"couched_lance":
			return {"percent": roundi(LearningRule.worth(repo, code, "charge_permille") / 10.0)}
		"college_of_arms":
			return {"regard_signed": roundi(LearningRule.worth(repo, code, "house_regard"))}
		"knights_oath":
			return {"morale": MilitaryQuality.break_morale_at(repo, roundi(LearningRule.worth(repo, code, "break_morale"))),
				"morale_before": MilitaryQuality.break_morale_at(repo, 0)}
	return {}
