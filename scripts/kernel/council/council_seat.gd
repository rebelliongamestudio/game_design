class_name CouncilSeat
extends WordedRow
## A seat of the council: a row of data/council/council_seats.csv.

var seat_code := ""
var label := ""
var primary_skill := ""                ## the skill its holder is judged by
var advises_on: Array[String] = []     ## the orders its holder may speak for
var topics: Array[String] = []         ## the words that send a question to its holder
var salary_gold := 0
var capacity_per_skill := 0.0          ## what a point of the holder's skill adds to the crown's capacity
var presents_events := false
var founding := false                  ## whether the council has it from the first day
## What the crown loses while it is empty (`vacancy_penalty`): what of, and how much, a share of it where
## `vacancy_is_percent` ("army_quality:-15%"). A word alone names a loss that no figure tells.
var vacancy_of := ""
var vacancy_amount := 0.0
var vacancy_is_percent := false


static func of(line: CsvLine) -> CouncilSeat:
	var out := CouncilSeat.new()
	out.seat_code = line.text("seat_code")
	out.label = line.text("label")
	out.primary_skill = line.text("primary_skill")
	out.advises_on = line.parts("advises_on")
	out.topics = line.parts("topics")
	out.salary_gold = line.whole("salary_gold")
	out.capacity_per_skill = line.number("capacity_bonus_per_skill")
	out.presents_events = line.flag("presents_events")
	out.founding = line.whole("unlock_year") == 0
	var loses := line.text("vacancy_penalty").split(":")
	out.vacancy_of = loses[0]
	if loses.size() == 2:
		out.vacancy_is_percent = loses[1].ends_with("%")
		out.vacancy_amount = float(loses[1].trim_suffix("%"))
	return out


## What its emptiness costs the crown, in words.
func vacancy_told() -> Dictionary:
	return Msg.make("council.vacancy." + vacancy_of, {"amount": String.num(absf(vacancy_amount), 1).trim_suffix(".0")})


## The seat's name, in the table's words.
func named() -> Variant:
	return said("label", label)
