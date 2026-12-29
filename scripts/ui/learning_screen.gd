class_name LearningScreen
extends MapPage
## What the king has his realm learn: LEARNING in the bottom bar opens it over the map. One tree with a branch
## for each development axis (LearningTree), gilded as far as that score has come, and the first choice of each
## side hanging from it, three sheets (LearningSheet). At the score the sheets light up: a sheet pressed is
## taken in hand, the foot says what it costs and what it shuts out, and the seal gives the order
## (Learnings.ORDER). The later choices are not shown. The look is scenes/screens/learning_screen.tscn; the
## page reads the state and computes nothing.

## The king has chosen: the result of the order.
signal sealed(outcome: OrderOutcome)

const TIER := 1

## The thing the king has in hand (LearningRule.code), "" for none.
var __held := ""


func _ready() -> void:
	super()
	%Close.pressed.connect(close)
	%Seal.pressed.connect(__seal)
	for axis in DevelopmentTier.AXES:
		for at in sheets(axis).size():
			sheets(axis)[at].pressed.connect(__take.bind(axis, at))


## A language change words this again: Godot tells every node in the tree
## (a node not ready yet words itself as it is built).
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and visible:
		_refresh()


func _put_away() -> void:
	__held = ""


## Esc lays the sheet in hand back first.
func _step_back() -> void:
	if __held == "":
		close()
	else:
		__held = ""
		_refresh()


func _refresh() -> void:
	var state := session.kernel.state
	if state == null:
		return
	var repo := session.kernel.data
	if __held != "" and session.kernel.learning.stand_of(__held) != LearningAnswers.Stand.OPEN:
		__held = ""
	var grown: Array[float] = []
	for axis in DevelopmentTier.AXES:
		__write_side(repo, axis)
		grown.append(__share(repo, axis))
	%Tree.grow(grown[0], grown[1])
	__write_foot(repo, state)


## The three sheets of a side, from the left.
func sheets(axis: String) -> Array[LearningSheet]:
	var out: Array[LearningSheet] = []
	for at in range(1, 4):
		out.append(get_node("%" + axis.capitalize() + str(at)))
	return out


# ---- a side ------------------------------------------------------------

func __write_side(repo: DataRepository, axis: String) -> void:
	var side := axis.capitalize()
	(get_node("%" + side + "Score") as Label).text = __score_words(repo, axis)
	(get_node("%" + side + "Month") as Label).text = __month_words(repo, axis)
	BookTerm.mark(get_node("%" + side), session, "axis:" + axis)
	var things := LearningRule.at_tier(repo, axis, TIER)
	var hung := sheets(axis)
	for at in mini(things.size(), hung.size()):
		var now := session.kernel.learning.stand_of(things[at].code)
		hung[at].show_thing(repo, things[at], now, things[at].code == __held, __below(repo, things[at], now))
		# a sheet that can be taken is taken by a press anywhere; its name leads on once it is in hand
		var free := now == LearningAnswers.Stand.OPEN and things[at].code != __held
		BookTerm.mark(hung[at].name_label(), session, "" if free else "learning:" + things[at].code)


## What is written at a sheet's foot.
func __below(repo: DataRepository, rule: LearningRule, now: LearningAnswers.Stand) -> String:
	match now:
		LearningAnswers.Stand.AT_WORK:
			return __say("ui.learning.at_work", {"done": LearningWords.done_in(session.kernel.learning.chosen(rule.axis, TIER))})
		LearningAnswers.Stand.MASTERED:
			return __say("ui.learning.mastered")
		LearningAnswers.Stand.CLOSED:
			return __say("ui.learning.closed")
	return LearningWords.price(repo, rule)


## How far a side has come, 0 where every realm begins, 1 where the first choice stands open or is made.
func __share(repo: DataRepository, axis: String) -> float:
	var things := LearningRule.at_tier(repo, axis, TIER)
	if session.kernel.learning.chosen(axis, TIER) != null or things.any(func(rule: LearningRule) -> bool: return session.kernel.learning.stand_of(rule.code) == LearningAnswers.Stand.OPEN):
		return 1.0
	var from := DevelopmentTier.start_of(repo, axis)
	return clampf(inverse_lerp(from, DevelopmentTier.score_for(repo, axis, TIER), session.kernel.learning.score(axis)), 0.0, 0.99)


## The score, and how it stands with the first choice.
func __score_words(repo: DataRepository, axis: String) -> String:
	var score := session.kernel.learning.score(axis)
	if session.kernel.learning.chosen(axis, TIER) != null:
		return __say("ui.learning.score_made", {"score": score})
	if __share(repo, axis) >= 1.0:
		return __say("ui.learning.score_open", {"score": score})
	var at := DevelopmentTier.score_for(repo, axis, TIER)
	var months := session.kernel.learning.months_to(axis, at)
	if months <= 0:
		return __say("ui.learning.score_shut", {"score": score, "at": at})
	return __say("ui.learning.score_ahead", {"score": score, "at": at, "months": months})


## What moves the score each month, or which laws would.
func __month_words(repo: DataRepository, axis: String) -> String:
	var by_law := session.kernel.learning.points_by_law(axis)
	if by_law.is_empty():
		return __say("ui.learning.lawless." + axis)
	var lines: Array = []
	for law in by_law:
		lines.append(Msg.make("ui.learning.moves", {"what": __law_words(repo, law, axis), "points_signed": by_law[law]}))
	var untended := DevelopmentTier.untended(repo, axis, session.kernel.learning.score(axis))
	if untended != 0:
		lines.append(Msg.make("ui.learning.moves", {"what": Msg.make("ui.learning.untended"), "points_signed": untended}))
	return __say("ui.learning.month", {"items": lines})


## A law by its name, or by its value when more than one of its values would move the score.
func __law_words(repo: DataRepository, law: String, axis: String) -> String:
	var movers := repo.laws[law].values().filter(func(value: String) -> bool: return LawRule.decree_points(repo, law, value, axis) != 0)
	return (Words.value_word(session.kernel.laws.decreed(law)) if movers.size() > 1 else Words.law_label(repo, law)).to_lower()


# ---- the foot ----------------------------------------------------------

func __write_foot(repo: DataRepository, state: GameState) -> void:
	%Seal.visible = __held != ""
	%Refused.visible = false
	if __held != "":
		__write_choice(repo, state, repo.learnings[__held])
		return
	var last := __last_chosen()
	if last == null or session.kernel.learning.waiting() > 0:
		%Rule.text = __say("ui.learning.foot.rule", {"at": DevelopmentTier.score_for(repo, DevelopmentTier.AXES[0], TIER)})
		%Aside.text = __say("ui.learning.foot.shuts")
		return
	var thing := repo.learnings[last.code]
	%Rule.text = __say("ui.learning.foot.mastered", {"thing": thing.named()}) if session.kernel.learning.stand_of(last.code) == LearningAnswers.Stand.MASTERED \
		else __say("ui.learning.foot.at_work", {"thing": thing.named(), "done": LearningWords.done_in(last)})
	%Aside.text = __say("ui.learning.foot.keeps")


## What the thing in hand costs, and what it shuts out.
func __write_choice(repo: DataRepository, state: GameState, thing: LearningRule) -> void:
	var figures := LearningWords.cost(thing)
	figures["thing"] = thing.named()
	%Rule.text = __say("ui.learning.foot.price", figures)
	var others := LearningRule.at_tier(repo, thing.axis, TIER).filter(func(rule: LearningRule) -> bool: return rule.code != thing.code)
	%Aside.text = __say("ui.learning.foot.takes", {"one": others[0].named(), "other": others[1].named(),
		"points": -thing.other_score, "dev_axis": thing.other_axis()})
	%Seal.text = __say("ui.learning.seal", {"gold": Msg.grouped(thing.gold)})
	var why := session.kernel.engine.actions.validate(__order(thing.code), state)
	%Seal.disabled = not Msg.is_ok(why)
	%Refused.visible = not Msg.is_ok(why)
	%Refused.text = Words.text(repo, state, why)


func __last_chosen() -> LearningAnswers.Choice:
	var last: LearningAnswers.Choice = null
	for axis in DevelopmentTier.AXES:
		var made := session.kernel.learning.chosen(axis, TIER)
		if made != null and (last == null or made.begun > last.begun):
			last = made
	return last


# ---- the choice --------------------------------------------------------

## A sheet is pressed: into the king's hand, or out of it again.
func __take(axis: String, at: int) -> void:
	var code := LearningRule.at_tier(session.kernel.data, axis, TIER)[at].code
	__held = "" if __held == code else code
	_refresh()


func __seal() -> void:
	var order := __order(__held)
	var outcome: OrderOutcome = await session.ask(&"try_execute", [order])
	if outcome.ok:
		var thing := session.kernel.data.learnings[order.params["learning"]]
		session.publish_news(Msg.make("ui.learning.begun", LearningWords.cost(thing).merged({"thing": thing.named()})))
	else:
		session.publish_news(outcome.error)
	_refresh()
	if outcome.ok:
		InterfaceSounds.play(self, "seal")
	sealed.emit(outcome)


static func __order(code: String) -> ActionRequest:
	return ActionRequest.make(Learnings.ORDER, {"learning": code})


func __say(key: String, params: Dictionary = {}) -> String:
	return Words.say(session.kernel.data, session.kernel.state, key, params)


## Test seams.
func seal_button() -> Button:
	return %Seal

func foot_text() -> String:
	return "%s %s" % [%Rule.text, %Aside.text]
