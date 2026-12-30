class_name Map3DClipTune
extends RefCounted
## Which clip a figure plays in a situation (map3d_animation.csv) and how long it stands its guard
## between the clips of a chain (balance.csv `map3d_unit_chain_rest_*`): what everything that takes a
## figure out of its piece's action, or gives it back, plays it by. A figure's guard is asked for
## with its piece's figure key (`Map3DPieceBuild.model`), so a figure whose guard in a fight is not
## the clip it stands a garrison in has its own row.

var rows: Dictionary[String, Array] = {}  ## Map3DTables.animation
var rest_min_s := 0.0  ## the shortest guard between two clips of a chain
var rest_max_s := 0.0  ## the longest


static func of(repo: DataRepository) -> Map3DClipTune:
	var out := Map3DClipTune.new()
	out.rows = Map3DTables.all().animation
	out.rest_min_s = LookTables.number("map3d_unit_chain_rest_min_s")
	out.rest_max_s = LookTables.number("map3d_unit_chain_rest_max_s")
	return out


## `situation`'s row of the table for the figure `model` (Map3DAnimator.row_of): its own, else every figure's.
func row(situation: String, model := "") -> FigureClip:
	return Map3DAnimator.row_of(rows, situation, model)


## The clip `situation` asks for, "" when it has no row.
func action(situation: String, model := "") -> String:
	return row(situation, model).action


## The seconds a figure takes to blend into `situation`'s clip.
func blend_s(situation: String, model := "") -> float:
	return row(situation, model).blend_s


## The chain `piece`'s arm plays `p_action` as (army_art.csv `chains`), null when it is one clip.
func chain(piece: Map3DPiece, p_action: String) -> Map3DClipChain:
	var clips: Array = piece.build.chains.get(p_action, [])
	if clips.is_empty():
		return null
	var guard := row(Map3DSituations.CHAIN_GUARD, piece.build.model)
	return Map3DClipChain.new(clips, rest_min_s, rest_max_s, guard.action, guard.blend_s)
