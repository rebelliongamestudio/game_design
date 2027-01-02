extends GutTest
## Who hears of the news of the kernel (NewsListener, NewsRegister), by one pattern, and that a save gives back what
## waits in an inbox.
const SourceCode := preload("res://tests/source_code.gd")

const KERNEL := "res://scripts/kernel/"
## What the screens are told is no subject's.
const NO_SUBJECT := "outside"


## The listeners of the game, by the path of each.
static func __listeners() -> Dictionary[String, Script]:
	var out: Dictionary[String, Script] = {}
	for c: Dictionary in ProjectSettings.get_global_class_list():
		if c["base"] == &"NewsListener" and String(c["path"]).begins_with(KERNEL):
			out[c["path"]] = load(c["path"])
	return out


func test_a_subject_has_one_listener_called_after_its_folder() -> void:
	var there := __listeners()
	assert_gt(there.size(), 5)
	for path in there:
		var name := (there[path].new() as NewsListener).subject()
		var folder := path.trim_prefix(KERNEL).get_slice("/", 0)
		assert_eq(path.get_file(), "%s_listener.gd" % name, path)
		assert_eq(String(there[path].get_global_name()), name.capitalize().replace(" ", "") + "Listener", path)
		if name != NO_SUBJECT:
			assert_eq(name, folder, path)


## Reading empties an inbox: a second reader would find nothing, or take what was the first's.
func test_one_function_of_its_own_reads_an_inbox() -> void:
	for path: String in SourceCode.scripts():
		if path == KERNEL + "base/news_bus.gd" or not SourceCode.of(path).contains("NewsBus.collect("):
			continue
		assert_true(path in __listeners(), "%s reads an inbox: only its listener does" % path)
		assert_eq(SourceCode.of(path).count("NewsBus.collect("), 1, "%s reads its inbox in one place" % path)
		assert_true(RegEx.create_from_string("NewsBus\\.collect\\(state, _*NAME\\)").search(SourceCode.of(path)) != null, "%s reads its own inbox" % path)


## A value that JSON does not give back as it was, a Vector2 for one, may stand in no news.
func test_all_news_is_read_back_from_a_file_as_it_was() -> void:
	var table := NewsRegister._table()
	for news in __every_news():
		var row := {"kind": news.kind()}.merged(news.to_dict())
		var read: Dictionary = SavedValues.decode_values(JSON.parse_string(JSON.stringify(SavedValues.encode_values(row))))
		var back := table._of_saved(read)
		assert_eq(var_to_str(back.to_dict()), var_to_str(news.to_dict()), var_to_str(news.to_dict()))


func test_the_check_sees_a_place_on_the_map() -> void:
	var row := {"at": Vector2(3.5, 4.0)}
	var read: Dictionary = SavedValues.decode_values(JSON.parse_string(JSON.stringify(SavedValues.encode_values(row))))
	assert_ne(var_to_str(read), var_to_str(row))


## One of every class that stands in the register, each value of it set; of those that hold another record, one for each
## kind of it.
func __every_news() -> Array[News]:
	var out: Array[News] = []
	for c: Dictionary in ProjectSettings.get_global_class_list():
		if not String(c["path"]).begins_with(KERNEL):
			continue
		var script: Script = load(c["path"])
		if script.is_abstract() or script == News or not __is_news(script):
			continue
		if script == RegimentTold:
			for kind: String in __texts_of(RegimentNews):
				out.append(RegimentTold.of(__filled(RegimentNews.of_kind(kind), ["kind"]) as RegimentNews))
		elif script == HostTold:
			for kind: String in [HostNews._ADVANCE, HostNews.TURN, HostNews.FOOD]:
				out.append(HostTold.of(__filled(HostNews.of_kind(kind), ["kind"]) as HostNews))
		elif script == SiegeTold:
			for kind: String in ["siege_day", "siege_breached", "siege_repulsed", "siege_ours_storm_off", "siege_ours_tunnel", "siege_terms_off",
					"siege_fallen", "siege_lifted", "siege_mining", SiegeNews.COST, SiegeNews.MILITIA_HOME, SiegeNews.NEAR, SiegeNews.PASSED]:
				out.append(SiegeTold.of(__filled(SiegeNews.of_kind(kind), ["kind"]) as SiegeNews))
		elif script == CourierTold:
			for ride: Script in [CourierRide, CourierRide.Orders, CourierRide.Decree, CourierRide.Summons, CourierRide.Waste, CourierRide.Report,
					CourierRide.Spy]:
				out.append(CourierTold._of(__filled(ride.new(), []) as CourierRide))
		elif script == BattleOver:
			out.append(BattleOver._of(__filled(BattleNews.of_kind(BattleNews.END), ["kind"]) as BattleNews.Over))
		elif script in [LoanComesDue, LoanDefaulted]:
			var loan := __filled(CrownLoan.new(), ["_plan"]) as CrownLoan
			loan.security = CrownLoan.Security.of_tariff("i5")
			out.append(LoanComesDue._of(loan, 2) if script == LoanComesDue else LoanDefaulted._of(loan, 7, loan.security))
		else:
			out.append(__filled(script.new(), []) as News)
		assert_true(NewsRegister._table()._knows(out[-1].kind()))
	assert_gt(out.size(), 20)
	return out


static func __is_news(script: Script) -> bool:
	while script != null and script != News:
		script = script.get_base_script()
	return script == News


## The texts that a class names as constants: its kinds.
static func __texts_of(script: Script) -> Array:
	return script.get_script_constant_map().values().filter(func(value: Variant) -> bool: return value is String)


## `record` with every plain field set, but for those of `but`.
static func __filled(record: StateRecord, but: Array[String]) -> StateRecord:
	for p: Dictionary in record.get_property_list():
		var field: String = p["name"]
		if not p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE or field in but or field.begins_with("_") or field in ["revision", "extra"]:
			continue
		var value: Variant = record.get(field)
		match typeof(value):
			TYPE_BOOL: record.set(field, not value)
			TYPE_INT: record.set(field, 7)
			TYPE_FLOAT: record.set(field, 1.25)
			TYPE_STRING: record.set(field, "i5")
			TYPE_DICTIONARY:
				if not (value as Dictionary).is_typed():
					record.set(field, {"key": "words.town", "params": {"town": "i5", "n": 3}})
			TYPE_ARRAY:
				if not (value as Array).is_typed() or (value as Array).get_typed_builtin() == TYPE_STRING:
					(value as Array).append("i5")
	return record
