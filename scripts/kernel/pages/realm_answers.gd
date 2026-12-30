class_name RealmAnswers
extends KernelAnswers
## What the kernel answers about the realm as a whole (docs/architecture/KERNEL_INTERFACE.md §6):
## `kernel.realm`: its month's reckoning, its strength and what is said of the others', who is at court, what
## has befallen it, and what of it the model may move. Worked out when asked.

## The provinces reckon_a_part() has still to go through, and the month_key() they were listed under.
var __owed: Array[String] = []
var __owed_for := ""


# --- The month --------------------------------------------------------------------

## Moves with anything the realm's month depends on: a change key (KERNEL_INTERFACE.md §6.3).
func month_key() -> String:
	return RealmEconomy.realm_signature(_state())


## Whether the realm's month is worked out as things stand, so that asking for it costs nothing.
func is_reckoned() -> bool:
	return RealmEconomy.is_warm(_repo, _state())


## Works the realm's month out a part a call, for a caller that spreads it over frames: a province, or in
## the end the realm of them all. What it works out is kept on the state's cache alone (RealmEconomy): the
## reign itself is not written. True when there was nothing left to do, and nothing was done.
func reckon_a_part() -> bool:
	if is_reckoned():
		return true
	var state := _state()
	var key := month_key()
	if key != __owed_for:
		__owed_for = key
		__owed = MapOwnership.provinces_of(_repo, state, _repo.resolve_realm("player_realm"))
	if __owed.is_empty():
		RealmEconomy.realm(_repo, state)
	else:
		RealmEconomy.province(_repo, state, __owed.pop_back())
	return false


# --- Its strength, and the others' --------------------------------------------------

## The player's realm's strength on the world ledger; -1 where the ledger has no such figure.
func strength() -> float:
	var v: Variant = WorldFigures.value_of(_repo, _state(), "military.kingdoms.%s.strength" % _repo.resolve_realm("player_realm"))
	return float(v) if v != null else -1.0


## How strong another realm is, as common talk has it, a message; in DEV MODE the number.
func told_strength_of(realm: String) -> Variant:
	var men := 0.0
	for arm: String in _repo.arms:
		var v: Variant = WorldFigures.value_of(_repo, _state(), "military.kingdoms.%s.%s" % [realm, arm])
		men += float(v) if v != null else 0.0
	return Msg.grouped(int(men)) if DevMode.on else Intel.magnitude(_repo, int(men))


## What a figure of the realm stands at, by its metric's name; 0 for a name nothing stands behind.
func figure(metric: String) -> float:
	return RealmFigures.now(_repo, _state(), metric)


## Whether there is a figure of that name.
func has_figure(metric: String) -> bool:
	return RealmFigures.has(_state(), metric)


# --- Its people --------------------------------------------------------------------

## Whether `who` is one of the king's own people within his reach: of his realm, at his court.
func is_at_court(who: String) -> bool:
	return FactionSystem.at_kings_court(_repo, _state(), who)


## Who leads `faction`, a character's id.
## Whether `faction` has ever been founded, over or not.
func has_faction(faction: String) -> bool:
	return _state().factions.has(faction)


func faction_leader(faction: String) -> String:
	return FactionSystem.leader_of(_repo, _state(), faction)


# --- What befalls it ----------------------------------------------------------------

func is_hazard_active(id: String) -> bool:
	return Hazards.is_active(_state(), id)


## What the realm suffers as the reign begins, messages, the worst first.
func opening_news() -> Array[Dictionary]:
	return Hazards.opening_news(_repo, _state())


# --- What the model may move ----------------------------------------------------------

## The world's fields an order's prompt offers, a line each, with the places it may name (WorldLedger).
func world_fields() -> String:
	return WorldLedger.prompt_catalog(_repo, _state())


## Whether the world's field `path` is the player's own.
func is_own_field(path: String) -> bool:
	return WorldLedger.belongs_to_player(_repo, _state(), path)
