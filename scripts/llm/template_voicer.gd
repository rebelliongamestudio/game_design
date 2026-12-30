class_name TemplateVoicer
extends RefCounted

## A template line for `key` in the current language, its {…} filled from the
## realm names and `vars`: `line`, in words.
static func line_for(data: DataRepository, key: String, speaker_traits: Array,
		tick: int, vars: Dictionary = {}) -> String:
	return Words.text(NameAnswers.of_the_tables(data), line(data, key, speaker_traits, tick, vars))


## A template line for `key` (data/council/templates.csv, mirrored into the
## translation table) as a message with `vars` for its params, so the stage words it
## again in another language: a row tinted by one of the speaker's traits when
## there is one, else a generic row, picked by the tick. Words as they stand for a
## row with no line in the table (a fixture's) and for a missing template.
static func line(data: DataRepository, key: String, speaker_traits: Array,
		tick: int, vars: Dictionary = {}) -> Variant:
	var generic: Array[TemplateLine] = []
	var tinted: Array[TemplateLine] = []
	for row: TemplateLine in data.templates:
		if row.key != key:
			continue
		if row.trait_code == "":
			generic.append(row)
		elif row.trait_code in speaker_traits:
			tinted.append(row)
	var pool := tinted if not tinted.is_empty() else generic
	if pool.is_empty():
		return "[missing template: %s]" % key
	# A template names a kingdom as {raider_realm} rather than spelling this
	# map's name (Words.text fills the slots). Caller vars win, so a beat can
	# still override one.
	var said: Variant = pool[tick % pool.size()].spoken()
	if said is String:
		return String(said).format(Words.args(NameAnswers.of_the_tables(data), vars)).format(data.realm_vars())
	return Msg.make(String(said["key"]), vars)
