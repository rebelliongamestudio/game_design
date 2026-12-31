class_name DevelopmentFlags
extends RefCounted
## The story flags that say a realm's development has crossed a tier: `dev_<axis>_up_<tier>` as it comes to the tier,
## `dev_<axis>_down_<tier>` as it falls from it, and for another realm `dev_foreign_<slot>_<axis>_…`. The story's
## tables ask for them (TriggerDsl).


static func _raise(repo: DataRepository, state: GameState, news: DevelopmentTierMoved) -> void:
	var story := state.court.event_state_to_write()
	var up := news.to_tier > news.from_tier
	var prefixes: Array[String] = []
	if news.realm == repo.resolve_realm("player_realm"):
		prefixes.append("dev_%s" % news.axis)
	else:
		# A foreign crossing is named by the SLOT the realm fills (authored
		# triggers name slots, never a pack's kingdom codes); a realm in two
		# slots raises both flags.
		for slot: String in DevelopmentSystem.SLOTS:
			if slot != "player_realm" and repo.resolve_realm(slot) == news.realm:
				prefixes.append("dev_foreign_%s_%s" % [slot, news.axis])
		if prefixes.is_empty():
			prefixes.append("dev_foreign_%s_%s" % [news.realm, news.axis])
	# Every tier crossed gets its flag (a score may jump several tiers).
	for prefix in prefixes:
		var n := news.from_tier
		while n != news.to_tier:
			n += 1 if up else -1
			story._raise_flag("%s_%s_%d" % [prefix, "up" if up else "down", n if up else n + 1])
