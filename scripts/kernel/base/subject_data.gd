@abstract
class_name SubjectData
extends StateRecord
## What one subject of the kernel keeps of a reign: one object on GameState, named in
## GameState.subjects(). It declares its fields as any StateRecord does, and the save, the copy, the
## commit and the fingerprints follow (docs/architecture/KERNEL_INTERNALS.md §3.4).
##
##     class_name SightData extends SubjectData
##     var sightings: Dictionary[String, Sighting] = {}
##     func see(key: String, ghost: Sighting) -> void:
##         _put(sightings, key, ghost)
##     func forget(key: String) -> void:
##         _drop(sightings, key)
##     func count_day() -> void:
##         touch()                 # first, in every method that writes by none of the functions below
##         days += 1
##
## Anybody reads the fields; this class's own methods alone write them (test_subject_data.gd, and the kernel's
## write seal). It holds data: a method here needs the subject's own fields and what it is handed, no table of another
## subject. The rules stay static functions of (repo, state) in their own files.
##
## Unlike the records in its tables it is never shared: each state has its own.
##
## SHAPES. A field is one of these, and any other is an error when the class is first used (`misnamed`):
##
##     a value           a number, a text, a flag: what JSON gives back as it was
##     plain data        a list of values, or a table of them by a text, typed so
##     a table, a list   typed to hold records: Dictionary[String, Siege], Array[Battle]
##     one record        a class that extends StateRecord, or null at rest with a `_new_part`
##
## A list in a table, an untyped container or an object of another class could hide a record that two states then
## write. It becomes a record, or stands under _SAVED_BY_HAND, where the class answers for it.
##
## WRITING RECORDS. A record comes into a field, and is taken to be written, by these alone. They note it in `written`,
## so that a copy marks as shared what was written since the last one and need not go through thousands that were not:
##
##     _put(table, key, record)    _edit(table, key)
##     _add(list, record)          _edit_at(list, i)
##     _put_at(list, i, record)    _edit_where(list, is_it)
##     revolt = _noted(Revolt.new()) as Revolt        # one record
##     revolt = _to_edit(revolt) as Revolt            # taken to be written
##     _drop(table, key)                              # out of the table; nothing is written when it is not there
##
## A record taken to be written has a change key of its own that has moved already, so its fields may be assigned as
## they are. Where there is none, null, and nothing is written. A method that hands one out is called `…_to_write`:
##
##     func siege_to_write(town: String) -> Siege:
##         return _edit(sieges, town) as Siege
##
## One that makes the record where there is none has a name of its own (SightData.scouted).

@export_group(_SAVED_BY_HAND)
## The records that came into a field or were taken to be written since the last copy, once every other is marked
## as shared (`rest_is_shared`). What a copy goes by, and nothing else: in no save and no fingerprint.
var written: Array[StateRecord] = []
var rest_is_shared := false


# --- Writing ---------------------------------------------------------------------

## Called first by every method that writes. `revision` becomes a number no other write has had, in any state: what was
## written in a copy that was let go never looks like a later write. A change key (KERNEL_INTERFACE.md §6.3), 0 for a
## subject nobody has written; never saved, never read by a rule.
func touch() -> void:
	super()
	revision = RefCounted.new().get_instance_id()


## `record`, a new one or an edited clone, on its way into a field.
func _noted(record: StateRecord) -> StateRecord:
	touch()
	if rest_is_shared and record != null:
		written.append(record)
	return record


## The record to write in place of `record` (StateRecord.to_write), on its way into the field it came from.
func _to_edit(record: StateRecord) -> StateRecord:
	touch()
	var own := record.to_write()
	own.touch()
	return own if own == record else _noted(own)


func _put(table: Dictionary, key: Variant, record: StateRecord) -> void:
	table[key] = _noted(record)


func _add(list: Array, record: StateRecord) -> void:
	list.append(_noted(record))


func _put_at(list: Array, i: int, record: StateRecord) -> void:
	list[i] = _noted(record)


func _edit(table: Dictionary, key: Variant) -> StateRecord:
	if not table.has(key):
		return null
	table[key] = _to_edit(table[key])
	return table[key]


## Whether there was one under `key` to drop.
func _drop(table: Dictionary, key: Variant) -> bool:
	if not table.has(key):
		return false
	touch()
	return table.erase(key)


func _edit_at(list: Array, i: int) -> StateRecord:
	list[i] = _to_edit(list[i])
	return list[i]


## The first record of `list` for which `is_it` says so, to be written; null for none.
func _edit_where(list: Array, is_it: Callable) -> StateRecord:
	var i := list.find_custom(is_it)
	return _edit_at(list, i) if i >= 0 else null


# --- Its class -------------------------------------------------------------------

## A field of none of the shapes above, besides what is wrong with any record's.
func misnamed() -> Array[String]:
	var out := super()
	for field in _flat():
		out.append("the field %s: a subject has no flat part" % field)
	for field in _always() + _sometimes():
		var why := __wrong_shape(field)
		if why != "":
			out.append("the field %s is %s: a value, a container typed to hold values or records, or a record; else it stands under _SAVED_BY_HAND" % [field, why])
	return out


func __wrong_shape(field: String) -> String:
	var value: Variant = get(field)
	match typeof(value):
		TYPE_NIL:
			return "" if _new_part(field) != null else "null, and of no class that _new_part names"
		TYPE_OBJECT:
			return "" if value is StateRecord else "an object that is no record"
		TYPE_ARRAY:
			return __wrong_content((value as Array).get_typed_builtin(), (value as Array).get_typed_script())
		TYPE_DICTIONARY:
			if (value as Dictionary).get_typed_key_builtin() != TYPE_STRING:
				return "a table by another key than a text"
			return __wrong_content((value as Dictionary).get_typed_value_builtin(), (value as Dictionary).get_typed_value_script())
		_:
			return __wrong_value(typeof(value))
	return ""


static func __wrong_value(type: int) -> String:
	return "" if type in [TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING] else "a %s, which no save gives back" % type_string(type)


static func __wrong_content(type: int, script: Variant) -> String:
	match type:
		TYPE_NIL:
			return "a container that does not say what it holds"
		TYPE_ARRAY, TYPE_DICTIONARY:
			return "a container of containers"
		TYPE_OBJECT:
			var of: Script = script
			while of != null and of.get_global_name() != &"StateRecord":
				of = of.get_base_script()
			return "" if of != null else "a container of objects that are no records"
	return __wrong_value(type)


# --- Saving ----------------------------------------------------------------------

## This subject's part of the save, encoded, into `saved`: its fields are keys of the save's own.
func save_into(saved: Dictionary) -> void:
	saved.merge(SavedValues.encode_values(to_dict()), true)


## Takes its fields out of the whole save.
func load_from(saved: Dictionary) -> void:
	var own := {}
	for field in row_keys():
		if saved.has(field):
			own[field] = SavedValues.decode_values(saved[field])
	read(own)
	revision = RefCounted.new().get_instance_id()


# --- Copying ---------------------------------------------------------------------

## The same for another state: its own tables of the same records (StateRecord, "SHARING"). A class with fields of its own
## under _SAVED_BY_HAND gives them to the copy, around `super`.
func copy() -> SubjectData:
	hand_out(written if rest_is_shared else _held_records())
	written.clear()
	rest_is_shared = true
	if on_shared_write.is_valid():
		for record: StateRecord in _held_records():
			if not record._is_shared():
				report_shared_write("%s: a %s came into a field by none of the functions that note it, and a copy would share it unmarked" \
					% [(get_script() as Script).get_global_name(), (record.get_script() as Script).get_global_name()])
	var plan := _plan()
	var out: SubjectData = (get_script() as Script).new()
	for field in plan.scalars:
		out.set(field, get(field))
	for field in plan.plain:
		out.set(field, _apart(get(field)))
	for field in plan.nested:
		var held: Variant = get(field)
		out.set(field, held.duplicate() if held is Dictionary or held is Array else held)
	out.rest_is_shared = true
	_give_marks(out)
	out.revision = revision
	return out


## Everything `work` holds, for a commit in which it was written: whole, and into this object, so that who holds it holds
## the state as it is now.
func take_over(work: SubjectData) -> void:
	for field: String in _always() + _sometimes() + _flat() + _by_hand():
		set(field, work.get(field))
	work._give_marks(self)
	revision = work.revision


## Every record in its tables.
func _held_records() -> Array:
	var out: Array = []
	for field in _plan().nested:
		out.append_array(_records_in(get(field)))
	return out


## Takes every record in its tables for its own, for a test that writes one where the kernel would take a clone; those of
## the fields `but` stay shared.
func own_records(but: Array[String] = []) -> void:
	for field in _plan().nested:
		if field in but:
			continue
		var held: Variant = get(field)
		if held is Dictionary:
			for id: Variant in held:
				_edit(held, id)
		elif held is Array:
			for i in (held as Array).size():
				_edit_at(held, i)
		elif held != null:
			set(field, (held as StateRecord).to_write())
	written.clear()
	rest_is_shared = false


## Field -> a hash of its value (GameState.fingerprints), so that the write seal can name what was written.
## `known`, `remember`: as there.
func fingerprints(known := false, remember := true) -> Dictionary[String, int]:
	var plan := _plan()
	var out: Dictionary[String, int] = {}
	for field in plan.scalars + plan.plain:
		out[field] = hash(get(field))
	for field in plan.nested:
		out[field] = _fingerprint_table(get(field), known) if remember else _fingerprint_of(get(field))
	for field in plan.sometimes:
		out[field] = hash([out[field], holds(field)])
	return out
