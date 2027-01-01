class_name NewsTable
extends RefCounted
## Who hears of what, in one place: for each class of News the subjects that hear it, and whether each is woken at
## once or finds it in its inbox when its turn comes. The one who listens decides which; the one who posts knows
## neither. Made by a module that stands above all the subjects, and never changed. It names classes, for each
## reign and each copy of one has subjects of its own.
##
##     NewsTable.new([March, Enemy, Council, Letters], {
##         TownLost: {March: WAKE, Enemy: WAKE, Council: ON_TURN, Letters: ON_TURN},
##         BattleOver: {Enemy: WAKE, Letters: ON_TURN},
##     })

enum { WAKE, ON_TURN }

## The subjects in the day's order, in which they are woken.
var __order: Array[Script] = []
## Each class of a listener -> its name, whose the inbox is.
var __names: Dictionary[Script, String] = {}
## What a save calls a class of News -> the class.
var __classes: Dictionary[String, Script] = {}
## The same -> who hears it: the listener's class -> WAKE or ON_TURN.
var __hears: Dictionary[String, Dictionary] = {}


func _init(order: Array[Script], hears: Dictionary) -> void:
	__order = order
	for news: Script in hears:
		var kind := (news.new() as News).kind()
		__classes[kind] = news
		__hears[kind] = hears[news]
	for listener: Script in order + __hears.values().reduce(func(all: Array, row: Dictionary) -> Array: return all + row.keys(), []):
		__names[listener] = (listener.new() as NewsListener).subject()


## What is wrong with the table, in words; none for a sound one. `all`: every class of News there is. Asked as a
## reign begins.
func faults(all: Array[Script]) -> Array[String]:
	var out: Array[String] = []
	var names: Array[String] = []
	for listener in __order:
		if __names[listener] in names:
			out.append("two listeners are called %s" % __names[listener])
		names.append(__names[listener])
	for kind in __hears:
		if kind == "":
			out.append("a class of news has no name to be saved by")
		if __hears[kind].is_empty():
			out.append("nobody hears of %s" % kind)
		for listener: Script in __hears[kind]:
			if not listener in __order:
				out.append("%s hears of %s and has no place in the order" % [__names[listener], kind])
	for news in all:
		if not news in __classes.values():
			out.append("%s is in no row" % (news.new() as News).kind())
	return out


func _knows(kind: String) -> bool:
	return __hears.has(kind)


## Who hears of `kind` the way `how` (WAKE, ON_TURN), in the day's order.
func who(kind: String, how: int) -> Array[Script]:
	return __order.filter(func(listener: Script) -> bool: return __hears[kind].get(listener, -1) == how)


func name_of(listener: Script) -> String:
	return __names[listener]


## The news a saved row holds; null for a kind that no row of the table has any more.
func _of_saved(row: Dictionary) -> News:
	var news_class: Script = __classes.get(String(row.get("kind", "")))
	if news_class == null:
		return null
	var news: News = news_class.new()
	var fields := row.duplicate()
	fields.erase("kind")
	news.read(fields)
	return news
