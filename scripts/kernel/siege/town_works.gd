class_name TownWorks
extends RefCounted
## What a town's works mean in a siege: a row of data/battle/siege_tactics.csv
## (TownWalls.works_of).

var works := ""           ## town, walls, citadel
var stores_days := 0      ## the food it opens a siege with
var gun_damage := 0       ## what a gun does to them in a day
var engine_damage := 0    ## what an engine built before them does in a day
var ladder_man_days := 0  ## the work the ladders for them take, 0 for none needed
var mine_man_days := 0    ## the work a mine under them takes, 0 where none brings them down


static func of(line: CsvLine) -> TownWorks:
	var out := TownWorks.new()
	out.works = line.text("works")
	out.stores_days = line.whole("stores_days")
	out.gun_damage = line.whole("gun_damage")
	out.engine_damage = line.whole("engine_damage")
	out.ladder_man_days = line.whole("ladder_man_days")
	out.mine_man_days = line.whole("mine_man_days")
	return out
