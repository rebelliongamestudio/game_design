class_name LawFace
extends VBoxContainer
## One person whom a decree moves, on the law's sheet (LawSheet): the face, the name, and by how much their
## opinion of the king moves; why, on hover. The look is scenes/panels/law_face.tscn.

@export var pleased := Color("3f5b22")
@export var displeased := Color("9b2c1f")


func show_person(repo: DataRepository, state: GameState, id: String, points: int, why: String) -> void:
	%Face.texture = CharacterPortrait.texture_for(id)
	%Name.text = Words.person_name(repo, state, id)
	%Points.text = LawWords.points(points)
	%Points.add_theme_color_override(&"font_color", pleased if points > 0 else displeased)
	tooltip_text = "%s\n%s" % [%Name.text, why]
