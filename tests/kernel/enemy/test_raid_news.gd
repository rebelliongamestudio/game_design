extends GutTest
## RaidBegun and SpoilsPaid: what each says is saved with it and read back as its own class.


func test_each_is_saved_as_its_own_class() -> void:
	var told: Array[RaidTold] = [RaidBegun._of("h", 7, Msg.make("words.town", {"town": "t"}), Vector2i(1, 2)),
		SpoilsPaid._of("h", 3, 340, 500, "Treton", Vector2i(4, 5))]
	for one in told:
		one.day = 6
		var back := one.get_script().new() as RaidTold
		back.read(JSON.parse_string(JSON.stringify(one.to_dict())))
		assert_eq(back.to_dict(), one.to_dict(), one.kind())
		assert_eq(back.extra, {}, one.kind())
		assert_eq(back.at(), one.at())
