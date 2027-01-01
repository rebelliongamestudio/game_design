class_name RevoltClock
extends RefCounted
## Whom time works against in a revolt (COUNCIL_SYSTEM.md, "Open revolt"): the realm waits so long for a
## king who gets nowhere, and each field their host loses costs the lords who rose some of their heart.
## Figures: revolt_patience_days, revolt_first_warning_days, revolt_last_warning_days and
## revolt_defeat_commitment in data/council/balance.csv.


## The day of an open revolt: the king is told when the realm's patience runs low.
static func _step_day(repo: DataRepository, state: GameState) -> void:
	var left := _days_left(repo, state)
	if left in [int(repo.bal("revolt_first_warning_days")), int(repo.bal("revolt_last_warning_days"))]:
		MissiveLog.add(repo, state, RealmLetters._revolt_drags_on(repo, state, left))


## The days the realm still waits for the king; 0 or less, it waits no longer. Counted from his last
## success: a chief town of a province in arms that he holds now, from the day he took it, or a province
## that came home since they rose; with neither, from the day they rose.
static func _days_left(repo: DataRepository, state: GameState) -> int:
	var ours := repo.resolve_realm("player_realm")
	var last := state.realm.revolt.day
	for town: String in state.land.occupied_towns():
		var province := state.land.province_of_town(town)
		if state.land.occupation_of(town).occupier == ours and province != "" and state.land.seat_of(province) == town \
				and state.land.realm_of(province) == state.realm.revolt.realm:
			last = maxi(last, state.land.occupation_of(town).day)
	for moved in state.country.territory_log:   # it knows the month, not the day: the month's last counts
		if moved.from == state.realm.revolt.realm and moved.to == ours and moved.tick >= Calendar.tick_of_day(state.realm.revolt.day):
			last = maxi(last, mini(Calendar.absolute_day(moved.tick), state.absolute_day()))
	return last + int(repo.bal("revolt_patience_days")) - state.absolute_day()


## `host` lost a field, or a town of its own (WarBeats; a storm that a town threw back is neither). If it is
## the rebels', those of a house in arms who stand with the faction for all to see go less far from today.
## One it leaves cold goes home as any other (FactionCourse), and his house after him (Revolts).
static func _lose_heart(repo: DataRepository, state: GameState, host: String) -> void:
	if state.realm.revolt == null or not state.realm.revolt.is_open() or state.realm.revolt.host != host:
		return
	var f := state.realm.factions[state.realm.revolt.faction]
	for who in f.member_ids():
		if not f.members[who].hidden and (state.people.characters[who] as Character).family_name in state.realm.revolt.houses:
			FactionSystem.commit(state, state.realm.revolt.faction, who, int(repo.bal("revolt_defeat_commitment")),
				Msg.make("faction.reason.field_lost"))
