class_name EconomyProvince
extends Button
## One row of the ECONOMY page's table, a province or the whole realm: its name and what a cart of bread and of
## arms fetches there, each with the arrow of the last month. The whole row is pressed. The look is
## scenes/panels/economy_province.tscn.

var __code := ""


func show_row(of_code: String, named: String, bread: String, arms: String) -> void:
	__code = of_code
	%Named.text = named
	%BreadGold.text = bread
	%ArmsGold.text = arms


## The province's code, "" for the whole realm.
func code() -> String:
	return __code


func name_text() -> String:
	return %Named.text


func bread_text() -> String:
	return %BreadGold.text


func arms_text() -> String:
	return %ArmsGold.text


func bread_trend() -> Control:
	return %BreadTrend


func arms_trend() -> Control:
	return %ArmsTrend
