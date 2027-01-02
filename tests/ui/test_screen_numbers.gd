extends GutTest
## The numbers the screens draw by (LookTables.number), and that a test which changes one does not
## reach the next (tests/pre_run.gd).


func test_every_number_of_the_screens_is_there() -> void:
	var seen := 0
	for folder in DataCsv._table_folders("res://data"):
		if not folder.begins_with("screens/"):
			continue
		for row: Dictionary in DataCsv.parse_csv("res://data/%s/balance.csv" % folder, ["key", "value"]):
			seen += 1
			if not row["key"] in ["map3d_default", "frame_share_ms"]:   # the suite's own
				assert_eq(LookTables.number(row["key"]), float(row["value"]), row["key"])
	assert_gt(seen, 0)
	assert_eq(LookTables.numbers.size(), seen, "and none of the rules'")


func test_a_number_changed_here() -> void:
	assert_eq(LookTables.number("map3d_fov_deg"), __in_the_file("map3d_fov_deg"))
	LookTables.numbers["map3d_fov_deg"] = -1.0
	assert_eq(LookTables.number("map3d_fov_deg"), -1.0)


func test_b_is_as_it_was_in_the_next_test() -> void:
	assert_eq(LookTables.number("map3d_fov_deg"), __in_the_file("map3d_fov_deg"))
	LookTables.forget()


func test_c_the_suites_own_outlive_a_reading_anew() -> void:
	assert_eq(LookTables.number("frame_share_ms"), 0.0)


func __in_the_file(key: String) -> float:
	return DataCsv.load_balance("res://data")[key]
