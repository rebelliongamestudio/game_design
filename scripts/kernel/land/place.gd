class_name Place
extends StateRecord
## One place of the land's tree (Land): a realm, a province, a town or a manor. Above and below it are named by their
## ids, never held: two objects that hold each other are never freed.
##
## A reign shares with the map every place it has not written (LandMap.begins). Read the fields; Land alone writes them.

## The kinds, each from its own number: an id says what it is of, and `id - TOWN` is its place in Land.towns.
const REALM := 1_000_000
const PROVINCE := 2_000_000
const TOWN := 3_000_000
const MANOR := 4_000_000

const NONE := -1

@export_group(SAVED_BY_HAND)   # Land saves what moved, by its name
var id := NONE
var code := ""                ## what a save calls it; a manor's is its cell
var parent := NONE            ## the place it lies in; NONE for a realm, and for a manor of the wildlands
var children: Array[int] = [] ## the places that lie in it, by id


func clone() -> StateRecord:
	var out := super() as Place
	out.id = id
	out.code = code
	out.parent = parent
	out.children = children.duplicate()
	return out


func fingerprint() -> int:
	return hash([super(), id, code, parent, children])
