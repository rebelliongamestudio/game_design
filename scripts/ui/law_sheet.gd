class_name LawSheet
extends PanelContainer
## The law in the king's hand, a sheet of vellum on the LAWS page: what it is worth each month now and at the
## value he has chosen, what is paid once as the word arrives, what it leaves alone, and whom at the table it
## would move. Once he has decreed it, the councillor who minds most speaks here instead. Every figure is
## LawAhead's; the look is scenes/panels/law_sheet.tscn.

const FIGURE := preload("res://scenes/panels/law_figure.tscn")
const FACE := preload("res://scenes/panels/law_face.tscn")

## This view's session: the nearest provider above it, found once as the view enters the tree (Session.of).
var session: Session


func _enter_tree() -> void:
	session = Session.of(self)


## `against`: who spoke against the decree of this law just given, null for none; `said` what they said.
func show_law(repo: DataRepository, state: GameState, ahead: LawAhead, against: LawJudgement.Objection, said: String) -> void:
	var stands := LawSystem.decreed(repo, state, ahead.law)
	var chosen := ahead.value != stands
	%Name.text = Words.law_label(repo, ahead.law)
	BookTerm.mark(%Name, session, "law:" + ahead.law)   # here, not on its row: a press on the row takes the law in hand
	%Change.text = "%s  →  %s" % [Words.value_word(stands), Words.value_word(ahead.value)] if chosen else Words.value_word(stands)
	%Does.text = LawWords.does(ahead.law)
	%Does.visible = %Does.text != ""
	# a decree still on the road also has a now and a then
	var beside := chosen or (ahead.monthly + ahead.standing).any(func(f: LawAhead.Figure) -> bool: return f.moves())
	%MonthHead.text = _word("each_month") if not ahead.monthly.is_empty() else _word("while_it_stands")
	%NowHead.text = _word("now") if beside else ""
	%ThenHead.text = _word("then") if beside else _word("now")
	%Month.visible = not (ahead.monthly + ahead.standing).is_empty()
	__fill(%MonthFigures, ahead.monthly, beside)
	%StandingHead.text = _word("while_it_stands")
	%StandingHead.visible = not ahead.monthly.is_empty() and not ahead.standing.is_empty()
	__fill(%StandingFigures, ahead.standing, beside)
	%OnceHead.text = _word("once")
	%Once.visible = not ahead.once.is_empty()
	__fill(%OnceFigures, ahead.once, false)
	%Untouched.text = LawWords.untouched(ahead) if chosen else ""
	%Untouched.visible = %Untouched.text != ""
	__write_table(repo, state, ahead, chosen)
	__write_objection(repo, state, against, said)


## The law's name, which leads to its entry in THE BOOKS.
func title() -> Label:
	return %Name


static func __fill(into: Container, figures: Array[LawAhead.Figure], beside: bool) -> void:
	for at in maxi(figures.size(), into.get_child_count()):
		if at >= into.get_child_count():
			into.add_child(FIGURE.instantiate())
		var line: LawFigure = into.get_child(at)
		line.visible = at < figures.size()
		if line.visible:
			line.show_figure(figures[at], beside)


## Whom the decree would move, the one who minds most first.
func __write_table(repo: DataRepository, state: GameState, ahead: LawAhead, chosen: bool) -> void:
	%Table.visible = chosen
	var moved := LawJudgement.in_order(ahead.judged)
	var sums := ahead.judged.judged()
	%TableHead.text = _word("at_the_table") if not moved.is_empty() else _word("nobody_minds")
	%Faces.visible = not moved.is_empty()
	for at in maxi(moved.size(), %Faces.get_child_count()):
		if at >= %Faces.get_child_count():
			%Faces.add_child(FACE.instantiate())
		var face: LawFace = %Faces.get_child(at)
		face.visible = at < moved.size()
		if face.visible:
			var id := moved[at]
			var lines := ahead.judged.opinions().filter(func(line: Change.OfOpinion) -> bool: return line.character_id == id)
			face.show_person(repo, state, id, roundi(sums[id]), LawWords.reasons(repo, state, lines))


func __write_objection(repo: DataRepository, state: GameState, against: LawJudgement.Objection, said: String) -> void:
	%Objection.visible = against != null
	if against == null:
		return
	%Speaker.texture = CharacterPortrait.texture_for(against.speaker)
	%SpeakerName.text = "%s  %s" % [Words.person_name(repo, state, against.speaker), LawWords.points(-against.points)]
	%Said.text = said


static func _word(key: String) -> String:
	return Words.word("law", key)


## Test seams.
func month_text() -> String:
	return "\n".join(__shown(%MonthFigures) + __shown(%StandingFigures))

func once_text() -> String:
	return "\n".join(__shown(%OnceFigures)) if %Once.visible else ""

func untouched_text() -> String:
	return %Untouched.text

func said_text() -> String:
	return %Said.text if %Objection.visible else ""

func faces() -> Array[Node]:
	return %Faces.get_children().filter(func(face: LawFace) -> bool: return face.is_visible_in_tree())

func __shown(of: Container) -> PackedStringArray:
	var out: PackedStringArray = []
	for line: LawFigure in of.get_children():
		if line.visible:
			out.append(line.written())
	return out
