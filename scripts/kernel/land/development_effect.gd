@abstract
class_name DevelopmentEffect
extends WordedRow
## One thing a realm's development does to it, of a tier it stands on (TierEffect) or of a thing it has
## mastered (LearningEffect). DevelopmentSystem says which are in force and pays them.

const __TIMINGS: Array[String] = ["monthly", "permanent"]

var channel := ""      ## a metric, paid monthly, or a rule's own, which asks DevelopmentSystem for it
var target := ""       ## the arm, the flag or the unlocked thing it is about; "" for the rest
var amount := ""       ## DataRepository.amount_of's words
var monthly := false   ## a line of the month's ledger, else in force while it stands
var reason := ""


func _take(line: CsvLine) -> void:
	channel = line.text("channel")
	target = line.text("target")
	amount = line.text("amount")
	monthly = line.text("timing") == "monthly"
	reason = line.text("reason")
	if not line.text("timing") in __TIMINGS:
		line.wrong("timing", "an effect is monthly or permanent")


## What it is worth under the balance as it stands.
func worth(repo: DataRepository) -> float:
	return repo.amount_of(amount)


func explained() -> Variant:
	return said("reason", reason)
