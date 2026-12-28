extends GutTest
## LookTables and Map3DTables: every table is read to its last row. A wrong cell ends the reading, and
## what comes after it would be missing.


func before_each() -> void:
	LookTables.forget()
	Map3DTables.forget()
	DataRepository.last_error = ""


func test_every_table_is_read_to_its_end() -> void:
	LookTables.all()
	assert_eq(DataRepository.last_error, "", "LookTables")
	Map3DTables.all()
	assert_eq(DataRepository.last_error, "", "Map3DTables")
