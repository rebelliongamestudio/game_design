extends GutTest
## BattleRite.Moved: what a rite, a duel, a talk and a small force moved comes back from a save as it was.


func test_what_was_moved_is_read_back() -> void:
	var moved: Array[BattleRite.Moved] = [BattleRite.Moved.of(BattleRite.Moved.MORALE, "a1", -2, Msg.make("k", {"n": 3})),
		BattleRite.Moved.of("wounded", "man", -1, Msg.make("k"))]
	var rite := BattleRite._settled(4, "t", BattleRite.Duel.new())
	rite.duel.effects = moved
	rite.king = BattleRite.KingsRite.new()
	rite.king.effects = BattleRite.Moved.copies_of(moved)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(rite.to_dict()))
	var back := BattleRite.from_dict(saved)
	assert_eq(back.duel.effects.map(func(e: BattleRite.Moved) -> Array: return [e.kind, e.who, e.delta]), [["morale", "a1", -2], ["wounded", "man", -1]])
	assert_eq(back.king.effects.size(), 2)
	assert_true(back.duel.effects.all(func(e: BattleRite.Moved) -> bool: return e.extra.is_empty() and Msg.is_message(e.reason)))


func test_a_copy_has_its_own() -> void:
	var moved: Array[BattleRite.Moved] = [BattleRite.Moved.of(BattleRite.Moved.GOLD, "realm", -40, Msg.make("k"))]
	var copies := BattleRite.Moved.copies_of(moved)
	copies[0].delta = 0
	assert_eq(moved[0].delta, -40)
