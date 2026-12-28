class_name HeldShare
extends RefCounted
## What taken land gives its holder from a month of his hold on: a row of
## data/realm/held_land_shares.csv (HeldLand).

var from_month := 0        ## the first month of the hold it is for, counted from 1
var share_permille := 0    ## of the tax, the civil and the strategic goods the land makes


static func of(line: CsvLine) -> HeldShare:
	var out := HeldShare.new()
	out.from_month = line.whole("from_month")
	out.share_permille = line.whole("share_permille")
	return out
