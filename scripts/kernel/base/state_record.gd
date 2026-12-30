@abstract
class_name StateRecord
extends RefCounted
## The base of a record in GameState: a class with typed fields, held in one of the tables or
## lists GameState.RECORDS names (docs/architecture/KERNEL_INTERNALS.md §4). A class declares its
## fields and no more: every `var` is saved, copied and fingerprinted, in the order they are
## written, those of the class it extends first. A field that is no plain part of every save
## stands under a heading that says so, and the heading holds to the next one or the class's end:
##
##     class_name Siege extends StateRecord
##     var town := ""
##     var days := 0
##     @export_group(UNLESS_AT_REST)
##     var breach := 0            # its value at rest is its "not there"
##     func pass_day() -> void:
##         touch()                # first, in every method that writes
##         days += 1
##
## SHARING. A copy of the state (GameState.copy: a transaction, a what-if, a state handed to a
## reader) holds the same records as the original, and a record that two states hold is never
## changed again. A writer takes the one to change with edit(table, key), which puts a clone in
## the table the first time and hands out that one afterwards:
##
##     (StateRecord.edit(state.sieges, id) as Siege).pass_day()
##
## A class writes that cast once (UnitRoster.edit_of). Whoever held the record before the edit
## still holds the old one: read it again. A field may be assigned by whoever took the record
## with edit (or its class's edit_of, which touches it), and by nobody else; a method of the
## record's own that writes calls touch() first, and touch() refuses a shared record. A new
## record, or an edited clone(), is put in its table as in any dictionary.
##
## PARTS. A field may hold a record, an Array[…] or a Dictionary[…, …] of them: a part, saved
## inside its owner and cloned with it. The typed container says the class. A part has no
## place in a table, so its owner's methods write it, after the owner's own touch().
##
## FLAT PARTS. A part may also write its keys into its owner's row instead of under a key of its
## own, where the save keeps a group of fields flat beside the owner's: such a part stands under
## the heading FLAT_PARTS. Its own fields are its keys in the row. A class may make it with
## the record (Regiment's groups are always there) or leave it null until the row holds any of
## its keys. A key claimed twice, by the owner and a flat part or
## by two flat parts, is an error when the class's plan is made.
##
##     @export_group(FLAT_PARTS)
##     var march := March.new()   # March extends StateRecord; its fields are row keys
##
## A table or a list of records hashes by identity: what keys a cache on it adds revision_of(table)
## or revision_of_list(list).

## The headings of the fields that are not simply saved. `@export_group` is borrowed for them: nothing here
## is exported, but it is the one mark GDScript lets a class put on its variables, and the script's list of
## variables gives it back, in an exported game too. Under UNLESS_AT_REST a field is saved only when it is
## not at rest, or held; under FLAT_PARTS stands a record whose keys lie in this record's row; under
## SAVED_BY_HAND what the class saves, copies and hashes itself (`_by_hand`).
const UNLESS_AT_REST := "unless at rest"
const FLAT_PARTS := "flat parts"
const SAVED_BY_HAND := "saved by hand"

## Set in the test suite, which fails the test that is running: told of every write to a record
## that more than one state holds. With it, a transaction that ends also finds a write that
## called no touch() (StateTx).
static var on_shared_write: Callable

## Moves with every write. A change key: never saved, never read by the simulation.
var revision := 0
## The saved keys the class does not know, kept as saved.
var extra: Dictionary = {}

## Whether more than one state may hold this record (GameState.copy). Never taken back.
var __shared := false
## The `_sometimes` fields saved although they are at rest (a save that has the key, `_hold`).
var __held: Dictionary[String, bool] = {}
## The fingerprint at the last full reading (`fingerprint_table`), good while __is_read: until
## somebody takes the record to write.
var __read := 0
var __is_read := false
## The class's plan, once asked for: what copies and hashes every record looks it up here.
var __plan_kept: Plan

## What is known of a class once for all its records, read off an untouched one.
class Plan:
	extends RefCounted
	var blank: StateRecord            ## every field at rest
	var always: Array[String] = []
	var sometimes: Array[String] = []
	var parts: Array[String] = []     ## records and containers of them
	var flat: Array[String] = []      ## parts whose keys lie in the owner's row
	## Every field again by what it takes to copy and to hash it. As StringName: get and set
	## turn a String into one at every call, which is most of what reading a record costs.
	var scalars: Array[StringName] = []   ## numbers, texts, flags: a value is its own copy
	var plain: Array[StringName] = []     ## arrays, dictionaries, and what may be either
	var nested: Array[StringName] = []    ## parts and flat
	## The names of `always` again, for the same reason, and beside each the type of a number, a text
	## or a flag (scalars), -1 for any other.
	var always_names: Array[StringName] = []
	var always_types: PackedInt32Array = []
	var flat_keys: Dictionary[String, Array] = {}   ## a flat part's row keys


static var __plans: Dictionary[Script, Plan] = {}
static var __declarations: Dictionary[Script, Dictionary] = {}


## The fields every save of this record carries. Read off the class, as the three below are; a class
## that names its fields in lists of its own (written before the headings) overrides them.
func _always() -> Array[String]:
	return __under("")


## The fields saved only when they are not at rest, or held.
func _sometimes() -> Array[String]:
	return __under(UNLESS_AT_REST)


## The fields that hold a flat part: a record whose keys lie in this record's row.
func _flat() -> Array[String]:
	return __under(FLAT_PARTS)


## The fields the class saves, copies and hashes itself, in its own to_dict, read, clone and
## fingerprint: a value no list can carry, such as a MapTarget, which is not a record. The
## fingerprint reads what such a value holds, not only that it is there (test_fingerprints.gd).
func _by_hand() -> Array[String]:
	return __under(SAVED_BY_HAND)


## The untouched record that the saved row `d` is read into: this one, or, where a list holds several classes
## that extend the one it names, one of the class the row is of.
func _as_saved(_d: Dictionary) -> StateRecord:
	return self


## A new record for part `field`, for a field that is null at rest.
func _new_part(field: String) -> StateRecord:
	push_error("%s: no class for the part %s" % [(get_script() as Script).get_global_name(), field])
	return null


# --- Writing ---------------------------------------------------------------------

## The record to write in place of this one: itself, or a clone when it is shared. Its holder
## stores the answer; edit does that for a table, edit_in and edit_at for a list.
func to_write() -> StateRecord:
	if __shared:
		return clone()
	__is_read = false
	return self


static func edit(table: Dictionary, key: Variant) -> StateRecord:
	var record: StateRecord = (table[key] as StateRecord).to_write()
	table[key] = record
	return record


## The same for `record`, one that `list` holds.
static func edit_in(list: Array, record: StateRecord) -> StateRecord:
	return edit_at(list, list.find(record)) if record != null else null


static func edit_at(list: Array, i: int) -> StateRecord:
	var record: StateRecord = (list[i] as StateRecord).to_write()
	list[i] = record
	return record


## A second holder for what a state field holds: its own table or list, the same records.
static func hand_out(value: Variant) -> Variant:
	for record: StateRecord in records_in(value):
		record.__shared = true
	return value.duplicate() if value is Dictionary or value is Array else value


func is_shared() -> bool:
	return __shared


## Called first by every method that writes: the change key moves. A shared record is refused.
func touch() -> void:
	if __shared:
		report_shared_write("%s: written while another state holds it; take it with StateRecord.edit" \
			% (get_script() as Script).get_global_name())
	revision += 1
	__is_read = false


static func report_shared_write(what: String) -> void:
	push_error(what)
	if on_shared_write.is_valid():
		on_shared_write.call(what)


## Save `field` although it is at rest: that it was set at all says something.
func _hold(field: String) -> void:
	__held[field] = true


func _let_go(field: String) -> void:
	__held.erase(field)


## Save `field` from now on although it may be at rest: for a writer outside the class whose
## write at rest says something (a Dictionary row whose key was set to "" or 0). Touches first.
func keep(field: String) -> void:
	touch()
	_hold(field)


## Put `field` back at rest and no longer held: the save no longer carries it (a Dictionary
## row's erase). A writer, so it touches first.
func unset(field: String) -> void:
	touch()
	set(field, _apart(_plan().blank.get(field)))
	_let_go(field)


## Whether the save carries `field`.
func holds(field: String) -> bool:
	return __held.has(field) or not __at_rest(field)


## One change key for a table of records: moves when any of them is written, added or removed.
static func revision_of(table: Dictionary) -> int:
	var h := table.size()
	for key: Variant in table:
		h = hash([h, key, (table[key] as StateRecord).revision])
	return h


## The same for a list of records.
static func revision_of_list(records: Array) -> int:
	var h := records.size()
	for record: StateRecord in records:
		h = hash([h, record.get_instance_id(), record.revision])
	return h


# --- Saving ----------------------------------------------------------------------

func to_dict() -> Dictionary:
	var plan := _plan()
	var d := {}
	for field in plan.always:
		var value: Variant = get(field)
		d[field] = value if typeof(value) < TYPE_OBJECT else __saved(value)   # a scalar is its own copy
	for field in plan.sometimes:
		if holds(field):
			d[field] = __saved(get(field))
	for field in plan.flat:
		var part: StateRecord = get(field)
		if part != null:
			d.merge(part.to_dict())
	for key: Variant in extra:
		d[key] = _apart(extra[key])
	return d


## Take the fields of a saved record. For a fresh record; a missing key leaves its field at rest.
func read(d: Dictionary) -> void:
	var plan := _plan()
	var known := 0
	for i in plan.always.size():
		var field := plan.always[i]
		if not d.has(field):
			continue
		known += 1
		var saved: Variant = d[field]
		if typeof(saved) == plan.always_types[i]:   # most are: a text, or a number the state has made whole
			set(plan.always_names[i], saved)
		else:
			__take(field, saved)
	for field in plan.sometimes:
		if d.has(field):
			known += 1
			__take(field, d[field])
			if __at_rest(field) and not (field in plan.parts and get(field) == null):
				_hold(field)
	for field in plan.flat:
		var own := {}
		for key: String in plan.flat_keys[field]:
			if d.has(key):
				own[key] = d[key]
		if own.is_empty():
			continue
		known += own.size()
		var part: StateRecord = get(field)
		set(field, __loaded(part if part != null else _new_part(field), own))
	if known == d.size():
		return
	for key: Variant in d:
		if not (key in plan.always or key in plan.sometimes or __flat_has(plan, key)):
			extra[key] = _apart(d[key])


## Makes `fields` of this record stand as they do in `from`, a record that has them too: saved where it
## saves them. Touches first. The fields of a flat part are the part's own to take.
func take(from: StateRecord, fields: Array[String]) -> void:
	touch()
	for field in fields:
		var value: Variant = from.get(field)
		set(field, __clone_of(value) if holds_records(value) else _apart(value))
		if from.__held.has(field) and field in _plan().sometimes and __at_rest(field):
			_hold(field)
		else:
			_let_go(field)


static func save_table(table: Dictionary) -> Dictionary:
	var out := {}
	for key: Variant in table:
		out[key] = (table[key] as StateRecord).to_dict()
	return out


static func save_list(list: Array) -> Array:
	return list.map(func(record: StateRecord) -> Dictionary: return record.to_dict())


## Fill the empty typed `table` from a saved one.
static func load_table(saved: Dictionary, table: Dictionary) -> void:
	var of: Script = table.get_typed_value_script()
	for key: Variant in saved:
		table[type_convert(key, table.get_typed_key_builtin())] = __loaded((of.new() as StateRecord)._as_saved(saved[key]), saved[key])


## Fill the empty typed `list` from a saved one.
static func load_list(saved: Array, list: Array) -> void:
	var of: Script = list.get_typed_script()
	for d: Dictionary in saved:
		list.append(__loaded((of.new() as StateRecord)._as_saved(d), d))


## The same from the table a save before version 14 has in the list's place: each row under its id, which
## goes into `id_field` where the row did not carry it itself.
static func load_list_or_table(saved: Variant, list: Array, id_field := "") -> void:
	if saved is Dictionary:
		saved = (saved as Dictionary).keys().map(func(id: String) -> Dictionary:
			return saved[id] if id_field == "" else (saved[id] as Dictionary).merged({id_field: id}))
	load_list(saved, list)


## Points as the save has them: [[x, y], …] whole numbers.
static func to_pairs(points: Array) -> Array:
	var out: Array = []
	for p: Vector2i in points:
		out.append([p.x, p.y])
	return out


## Points back from the save (a JSON number may come back a float).
static func from_pairs(pairs: Array) -> Array:
	var out: Array = []
	for p: Array in pairs:
		out.append(Vector2i(int(p[0]), int(p[1])))
	return out


# --- Copying ---------------------------------------------------------------------

## A record of its own with the same fields: neither sees the other's writes.
func clone() -> StateRecord:
	var c: StateRecord = (get_script() as Script).new()
	__give(c)
	c.revision = revision
	return c


## A clone of a part: a record, a table or a list of them.
static func __clone_of(value: Variant) -> Variant:
	if value is StateRecord:
		return (value as StateRecord).clone()
	if value is Dictionary:
		var table: Dictionary = value.duplicate()   # typed as it was
		for key: Variant in table:
			table[key] = (table[key] as StateRecord).clone()
		return table
	if value is Array:
		var list: Array = value.duplicate()
		for i in list.size():
			list[i] = (list[i] as StateRecord).clone()
		return list
	return value


## A hash of every saved field, read in place (GameState.fingerprints).
func fingerprint() -> int:
	var plan := _plan()
	var values: Array = []
	values.resize(2 + plan.scalars.size() + plan.plain.size() + plan.nested.size())
	values[0] = extra
	values[1] = __held
	var i := 2
	for field in plan.scalars:
		values[i] = get(field)
		i += 1
	for field in plan.plain:
		values[i] = get(field)
		i += 1
	for field in plan.nested:
		values[i] = fingerprint_of(get(field))
		i += 1
	return hash(values)


static func fingerprint_of(value: Variant) -> int:
	if value is StateRecord:
		return (value as StateRecord).fingerprint()
	var out: Array = []
	if value is Dictionary:
		for key: Variant in value:
			out.append(key)
			out.append((value[key] as StateRecord).fingerprint())
	elif value is Array:
		for record: StateRecord in value:
			out.append(record.fingerprint())
	return hash(out)


## The fingerprint of what a field of the state holds, as `fingerprint_of` gives it, each record's
## remembered. With `known`, a record that nobody has taken to write since (`to_write`, `touch`)
## answers with the one remembered; a field set without either does not show then.
static func fingerprint_table(value: Variant, known := false) -> int:
	if value is StateRecord:
		return (value as StateRecord).__fingerprint_kept(known)
	var out: Array = []
	if value is Dictionary:
		for key: Variant in value:
			out.append(key)
			out.append((value[key] as StateRecord).__fingerprint_kept(known))
	elif value is Array:
		for record: StateRecord in value:
			out.append(record.__fingerprint_kept(known))
	return hash(out)


func __fingerprint_kept(known: bool) -> int:
	if not (known and __is_read):
		__read = fingerprint()
		__is_read = true
	return __read


## The records in what a state field holds.
static func records_in(value: Variant) -> Array:
	if value is Dictionary:
		return (value as Dictionary).values()
	return value if value is Array else [value] if value != null else []


## Whether `value` is a record, or a container typed to hold them.
static func holds_records(value: Variant) -> bool:
	match typeof(value):
		TYPE_OBJECT:
			return value is StateRecord
		TYPE_ARRAY:
			return (value as Array).get_typed_builtin() == TYPE_OBJECT
		TYPE_DICTIONARY:
			return (value as Dictionary).get_typed_value_builtin() == TYPE_OBJECT
	return false


# --- Fields, one at a time -------------------------------------------------------

func _plan() -> Plan:
	if __plan_kept == null:
		__plan_kept = __plan_of_class()
	return __plan_kept


## The fields this record's class and those it extends declare under `heading`, "" for none.
func __under(heading: String) -> Array[String]:
	var out: Array[String] = []
	out.assign(__declared(get_script()).get(heading, []))
	return out


## Heading -> the fields declared under it, those of the class that is extended first. A script lists its
## own variables and headings before those of the class it extends. (The editor's build puts a line before
## each class and an exported game does not, so nothing here goes by that line.)
static func __declared(script: Script) -> Dictionary[String, Array]:
	if script.get_global_name() == &"StateRecord":
		return {}
	if __declarations.has(script):
		return __declarations[script]
	var base := script.get_base_script()
	var out: Dictionary[String, Array] = __declared(base).duplicate(true)
	var lines := __lines(script)
	var heading := ""
	for p in lines.slice(0, lines.size() - __lines(base).size()):
		if p["usage"] & PROPERTY_USAGE_GROUP:
			heading = p["name"]
		else:
			(out.get_or_add(heading, []) as Array).append(p["name"])
	__declarations[script] = out
	return out


static func __lines(script: Script) -> Array[Dictionary]:
	return script.get_script_property_list().filter(func(p: Dictionary) -> bool:
		return p["usage"] & (PROPERTY_USAGE_GROUP | PROPERTY_USAGE_SCRIPT_VARIABLE))


func __plan_of_class() -> Plan:
	var script: Script = get_script()
	var plan: Plan = __plans.get(script)
	if plan == null:
		plan = Plan.new()
		__plans[script] = plan
		plan.blank = script.new()
		plan.always = _always()
		plan.sometimes = _sometimes()
		plan.flat = _flat()
		var types := {}
		for p in __lines(script):
			types[p["name"]] = p["type"]
		for wrong in misnamed():
			push_error("%s %s: %s" % [script.resource_path, script.get_global_name(), wrong])
		for field: String in plan.always + plan.sometimes:
			if types[field] == TYPE_OBJECT or holds_records(plan.blank.get(field)):
				plan.parts.append(field)
			elif types[field] in [TYPE_NIL, TYPE_ARRAY, TYPE_DICTIONARY]:
				plan.plain.append(field)
			else:
				plan.scalars.append(field)
		plan.nested.assign(plan.parts + plan.flat)
		plan.always_names.assign(plan.always)
		for field in plan.always_names:
			plan.always_types.append(types[String(field)] if field in plan.scalars else -1)
		for field in plan.flat:
			var part: StateRecord = _new_part(field)
			plan.flat_keys[field] = part.row_keys()
		for clash in __clashes(plan):
			push_error("%s: %s" % [script.get_global_name(), clash])
	return plan


## What is wrong with the fields this class declares, none for a class whose save is whole: a field no save
## would carry (left out of a list, or under no list because the class that is extended has lists), a heading
## that is none of the three, and a private `__` variable, which is no field and yet would be saved like one. A
## cache belongs to `state.cache`. If a record ever needs a variable of its own that no save has, that takes a
## heading more, so that the reader sees it.
func misnamed() -> Array[String]:
	var out: Array[String] = []
	var named := _always() + _sometimes() + _flat() + _by_hand()
	var declared := __declared(get_script())
	for heading in declared:
		if not heading in ["", UNLESS_AT_REST, FLAT_PARTS, SAVED_BY_HAND]:
			out.append("no such heading: %s" % heading)
		for field: String in declared[heading]:
			if not field in named:
				out.append("the field %s is saved nowhere" % field)
			elif field.begins_with("__"):
				out.append("%s would be saved: what a record keeps for itself alone goes into state.cache" % field)
	return out


## The keys this record writes into a row: its own fields, and those of its flat parts, theirs
## included.
func row_keys() -> Array[String]:
	var plan := _plan()
	var out: Array[String] = plan.always + plan.sometimes
	for field in plan.flat:
		out.append_array(plan.flat_keys[field])
	return out


## The row keys this class claims twice, by its own fields and its flat parts: none, for a
## class whose save can be read back.
func clashes() -> Array[String]:
	return __clashes(_plan())


static func __clashes(plan: Plan) -> Array[String]:
	var out: Array[String] = []
	var claimed: Dictionary[String, String] = {}
	for field in plan.always + plan.sometimes:
		claimed[field] = "its own field"
	for field in plan.flat:
		for key: String in plan.flat_keys[field]:
			if claimed.has(key):
				out.append("the key %s is claimed by the flat part %s and by %s" % [key, field, claimed[key]])
			claimed[key] = "the flat part " + field
	return out


static func __flat_has(plan: Plan, key: Variant) -> bool:
	for field in plan.flat:
		if key in plan.flat_keys[field]:
			return true
	return false


func __at_rest(field: String) -> bool:
	var rest: Variant = _plan().blank.get(field)
	var now: Variant = get(field)
	return typeof(now) == typeof(rest) and now == rest


## Put a copy of every field into `other`, a record of the same class.
func __give(other: StateRecord) -> void:
	var plan := _plan()
	for field in plan.scalars:
		other.set(field, get(field))
	for field in plan.plain:
		other.set(field, _apart(get(field)))
	for field in plan.nested:
		other.set(field, __clone_of(get(field)))
	_give_marks(other)


## Put what a record saves besides the values of its fields into `other`: the keys it does not know, and which
## fields at rest it holds.
func _give_marks(other: StateRecord) -> void:
	if not (extra.is_empty() and other.extra.is_empty()):
		other.extra = extra.duplicate(true)
	if not (__held.is_empty() and other.__held.is_empty()):
		other.__held = __held.duplicate()


## Set `field` from its saved value, as the type the field is. A flag is saved as what it is,
## true or false; an old save's 0 and 1, or "0" and "1", read as the flag too.
func __take(field: String, saved: Variant) -> void:
	var now: Variant = get(field)
	if field in _plan().parts:
		if saved == null or (now == null and saved is Dictionary and (saved as Dictionary).is_empty()):
			return   # a part saved empty is none
		if now is Dictionary:
			load_table(saved, now)
		elif now is Array:
			load_list(saved, now)
		else:
			set(field, __loaded(now if now != null else _new_part(field), saved))
		return
	match typeof(now):
		TYPE_BOOL:
			set(field, saved if saved is bool else int(saved) != 0)
		TYPE_INT:
			set(field, int(saved))
		TYPE_FLOAT:
			set(field, float(saved))
		TYPE_ARRAY:
			if saved is Array:
				(now as Array).assign((saved as Array).duplicate(true))
		TYPE_DICTIONARY:
			if saved is Dictionary:
				(now as Dictionary).assign((saved as Dictionary).duplicate(true))
		TYPE_STRING when not saved is Dictionary:   # a text, or a message in its place
			set(field, String(saved))
		_:
			set(field, _apart(saved))


static func __loaded(record: StateRecord, d: Dictionary) -> StateRecord:
	record.read(d)
	return record


static func __saved(value: Variant) -> Variant:
	if not holds_records(value):
		return _apart(value)
	if value is Dictionary:
		return save_table(value)
	return save_list(value) if value is Array else (value as StateRecord).to_dict()


## A plain value that shares nothing with `value`.
static func _apart(value: Variant) -> Variant:
	return value.duplicate(true) if value is Dictionary or value is Array else value
