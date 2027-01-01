class_name ServiceTerms
extends RefCounted
## What a regiment serves by: what it is paid and by whom, whether it has a home, who leads it, whether it leaves its
## town, whether recruits join it, what it is called and wears. A rule asks these and never what kind of regiment it is,
## so a new kind says here what is different about it and nowhere else: a class inside that extends this one, and a line
## in `of`, or in `of_unit` when its row alone tells it. What is written in this class itself holds for every regiment
## that has nothing of its own to say: the crown's.
##
## Read anew each time it is asked, and never kept: it holds the unit's row, and what the kingdom knows of it today.
## Whose a regiment is and whether it takes the king's orders is HouseMen's to say, whatever kind it is.

var __unit: Unit


## The terms of regiment `code`; the common ones when it is none.
static func of(repo: DataRepository, state: GameState, code: String) -> ServiceTerms:
	var unit := Units.row(repo, code, state)
	var out := of_unit(repo, unit)
	if out.__is_common():
		if Regiment.militia_town_of(state, code) != "":
			out = __OfMilitia.new()
		elif state.force.regiments.has(code) and HouseMen.house_of(repo, state, code) != MapManors.crown(state):
			out = __OfHouse.new(state.force.regiments[code], HouseMen.is_kings(repo, state, code))
		out.__unit = unit
	return out


## The terms that its row alone tells: a militia or a house's men are not known by it (`of`).
static func of_unit(repo: DataRepository, unit: Unit) -> ServiceTerms:
	var out := ServiceTerms.new()
	if unit != null and repo.companies.has(unit.company):
		out = __OfCompany.new(repo.companies[unit.company])
	elif unit != null and unit.is_royal:
		out = __OfHousehold.new()
	out.__unit = unit
	return out


## Whether nothing was found that serves by terms of its own.
func __is_common() -> bool:
	return get_script() == ServiceTerms


# --- What is asked ----------------------------------------------------------------

## What its men are paid, per mille of a soldier's pay in the field.
func pay_permille() -> int:
	return 1000


## Whether there is a place it is at home in, where it lives on less than in the field.
func has_home() -> bool:
	return true


## Whose day of pay it is, at home or in the field: the count of Regiment.PayDays it goes to.
func paid_by(at_home: bool) -> String:
	return "crown_home" if at_home else "crown_field"


## Whether the crown pays it while it is at home.
func is_paid_at_home() -> bool:
	return true


## Whether somebody calls it home from the king's service when its pay is owed too long.
func is_called_home_unpaid() -> bool:
	return false


## Whether it eats what its house has laid up, in a town of that house's.
func eats_its_houses_stores() -> bool:
	return false


## Whether it never leaves the town it was raised in: it marches nowhere, takes no order that would send it, and stands
## for no army of the king's elsewhere.
func stays_in_its_town() -> bool:
	return false


## Whether it breaks up when it is beaten, as it has no way to retreat.
func breaks_up_when_beaten() -> bool:
	return false


## Whether the man who leads it may ride out before the battle for his side.
func may_send_a_champion() -> bool:
	return true


## Whether it brings a captain of its own, who is no person of the court and leads it wherever it is sent.
func _brings_its_captain() -> bool:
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
class __OfCompany:
	extends ServiceTerms

	var __rule: CompanyRule


	func _init(rule: CompanyRule) -> void:
		__rule = rule


	func pay_permille() -> int:
		return __rule.pay_permille


	func has_home() -> bool:
		return false


	func _brings_its_captain() -> bool:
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


## A town's militia (TownMilitia): raised in it, and gone when it is beaten or no longer needed.
class __OfMilitia:
	extends ServiceTerms

	func stays_in_its_town() -> bool:
		return true


	func breaks_up_when_beaten() -> bool:
		return true


## The royal household, the king's own guard: whoever leads it stays by him.
class __OfHousehold:
	extends ServiceTerms

	func may_send_a_champion() -> bool:
		return false


## A house's men (HouseLevies, docs/design/ECONOMY_SYSTEM.md §5): their house keeps them at home, and in the king's
## service for their free days of the year.
class __OfHouse:
	extends ServiceTerms

	var __service: Regiment.HouseService
	var __serves := false


	func _init(regiment: Regiment, serves_the_king: bool) -> void:
		__service = regiment.house_service
		__serves = serves_the_king


	func paid_by(at_home: bool) -> String:
		if __serves:
			return "house_field" if __service.free_days > 0 else "crown_field"
		return "house_home" if at_home else "house_field"


	func is_paid_at_home() -> bool:
		return false


	func is_called_home_unpaid() -> bool:
		return __service.service != null and not __service.going_home


	func eats_its_houses_stores() -> bool:
		return __service.service == null
