class_name ServiceTerms
extends RefCounted
## What a regiment serves by: what it is paid, whether it has a home, who leads it, whether recruits join it, what it is
## called and wears. A rule asks these and never what kind of regiment it is, so a new kind says here what is
## different about it and nowhere else: a class inside that extends this one, and a line in `of_unit`. What is written
## in this class itself holds for every regiment that has nothing of its own to say.
##
## Read anew each time it is asked (`of`), and never kept: it holds the unit's row.

var __unit: Unit


## The terms of regiment `code`; the common ones when it has no row.
static func of(repo: DataRepository, state: GameState, code: String) -> ServiceTerms:
	return of_unit(repo, Units.row(repo, code, state))


static func of_unit(repo: DataRepository, unit: Unit) -> ServiceTerms:
	var out := ServiceTerms.new()
	if unit != null and repo.companies.has(unit.company):
		out = OfCompany.new(repo.companies[unit.company])
	out.__unit = unit
	return out


# --- What is asked ----------------------------------------------------------------

## What its men are paid, per mille of a soldier's pay in the field.
func pay_permille() -> int:
	return 1000


## Whether there is a place it is at home in, where it lives on less than in the field.
func has_home() -> bool:
	return true


## Whether it brings a captain of its own, who is no person of the court and leads it wherever it is sent.
func brings_its_captain() -> bool:
	return false


## Whether men the crown recruits may join it.
func takes_recruits() -> bool:
	return true


## Its name, a text or a message; "" for one with no row.
func named() -> Variant:
	return __unit.label if __unit != null else ""


## The name of the colours it wears (data/screens' palette), "" for its realm's.
func colours() -> String:
	return ""


## The training it joins with, and never falls below for want of drill.
func first_training(repo: DataRepository) -> int:
	return int(repo.bal("army_start_training"))


## Whether it serves for its pay alone, and is sent away rather than sent home. For the card that says whose it is.
func is_for_hire() -> bool:
	return false


# --- Whose terms are their own ------------------------------------------------------

## A company of soldiers for hire (Companies, docs/design/ECONOMY_SYSTEM.md §5.6).
class OfCompany:
	extends ServiceTerms

	var __rule: CompanyRule


	func _init(rule: CompanyRule) -> void:
		__rule = rule


	func pay_permille() -> int:
		return __rule.pay_permille


	func has_home() -> bool:
		return false


	func brings_its_captain() -> bool:
		return true


	func takes_recruits() -> bool:
		return false


	func named() -> Variant:
		return __rule.named()


	func colours() -> String:
		return "company_" + __rule.company


	func first_training(_repo: DataRepository) -> int:
		return __rule.training


	func is_for_hire() -> bool:
		return true
