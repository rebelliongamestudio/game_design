class_name Map3DBattleCharge
extends RefCounted
## The clips of a rider who charges: his lance comes down at the gallop and stays couched until he is through the men he
## rides at; at spears set against him he strikes as he pulls up. Which clip and how far into it is a function of the
## ride's second, reckoned back from where he arrives, so the strides of one clip run on into the next and a day
## joined part-way finds him at the right one. Map3DBattleRides lays the ride out by `fit`;
## Map3DBattleGroups.ride_on plays it. View-only.


## Where a rider is in his charge: the situation whose clip he plays, and the seconds into it.
class Moment:
	var situation := ""
	var into_s := 0.0

	func _init(p_situation: String, p_into_s: float) -> void:
		situation = p_situation
		into_s = p_into_s


## Whether `piece`'s arm has the clips to charge with.
static func can(piece: Map3DPiece) -> bool:
	return not piece.battle.groups.is_empty() \
		and __clip(piece, piece.battle.groups[0].figure, Map3DSituations.CHARGE_RUN) != ""


## Fits the lengths of `piece`'s clips to `ride`, and gives its gallop's own pace, world metres a second at scale `k`.
static func fit(piece: Map3DPiece, ride: Map3DPiece.Ride, k: float) -> float:
	var child := piece.battle.groups[0].figure
	var charge := Map3DPiece.Charge.new()
	charge.lower_s = __length(piece, child, Map3DSituations.CHARGE_LOWER)
	charge.stride_s = __length(piece, child, Map3DSituations.CHARGE_RUN)
	charge.strike_s = __length(piece, child, Map3DSituations.CHARGE_STRIKE)
	charge.stands_s = LookTables.number("map3d_charge_stands_s")
	charge.slows_s = LookTables.number("map3d_charge_slows_s")
	charge.couched = LookTables.number("map3d_charge_couched_strides")
	ride.charge = charge
	return LookTables.number("map3d_charge_stride_m") * k / maxf(charge.stride_s, 0.001)


## Where `rider` is in his charge at the second `t` of `ride`; null before he sets off and after his blow.
static func at(ride: Map3DPiece.Ride, rider: Map3DPiece.Rider, t: float) -> Moment:
	var charge := ride.charge
	if charge == null or not rider.lowers or t < rider.sets_off:
		return null
	if not ride.balks:
		return __riding(ride, rider, t)
	var into := (t - rider.arrives) * charge.rate + charge.stands_s
	if into >= charge.strike_s or t >= rider.turns_back:
		return null
	if into >= 0.0:
		return Moment.new(Map3DSituations.CHARGE_STRIKE, into)
	var way := (rider.arrives - rider.sets_off) * charge.rate - charge.stands_s
	# whole strides with the lance couched, so that every clip begins on the stride the one before it ends on
	var run := clampf(ceilf((way - charge.lower_s) / charge.stride_s), 0.0, charge.couched) * charge.stride_s
	if -into > run + charge.lower_s:  # his lance is still up
		return null
	if -into <= run:
		return Moment.new(Map3DSituations.CHARGE_RUN, fposmod(run + into, charge.stride_s))
	return Moment.new(Map3DSituations.CHARGE_LOWER, maxf(charge.lower_s + run + into, 0.0))


## The same for one who does not stop: the lance stays couched until he is through them.
static func __riding(ride: Map3DPiece.Ride, rider: Map3DPiece.Rider, t: float) -> Moment:
	var charge := ride.charge
	var left := (rider.arrives - t) * charge.rate
	if left <= 0.0:
		return null
	var most := charge.couched + ceilf(rider.among_s * charge.rate / charge.stride_s)
	var way := (rider.arrives - rider.sets_off) * charge.rate
	var run := clampf(ceilf((way - charge.lower_s) / charge.stride_s), 0.0, most) * charge.stride_s
	if left <= run:
		return Moment.new(Map3DSituations.CHARGE_RUN, fposmod(run - left, charge.stride_s))
	return null if left > run + charge.lower_s else Moment.new(Map3DSituations.CHARGE_LOWER, charge.lower_s + run - left)


## One frame of `rider`, a figure of `piece`, on a clock at `speed`; whether his charge has him.
static func step(piece: Map3DPiece, rider: Map3DPiece.Rider, speed: int) -> bool:
	var ride := piece.battle.ride
	var moment := at(ride, rider, ride.t)
	if moment == null:
		return false
	var anim: AnimationPlayer = rider.man.build.anims[0]
	if anim.has_meta("duel"):  # his man stands before him: the pair's turns have him, from his blow on
		return false
	var clip := __clip(piece, rider.man, moment.situation)
	if anim.current_animation != clip:
		Map3DClipChain.stop(anim)
		Map3DAnimator.play_at(anim, clip, __row(piece, moment.situation).blend_s, moment.into_s)
	anim.speed_scale = ride.charge.rate * speed
	return true


## Whether `clip` is one of those `rider` of `piece` charges with.
static func plays(piece: Map3DPiece, rider: Map3DPiece.Rider, clip: String) -> bool:
	return rider.lowers and clip in [__clip(piece, rider.man, Map3DSituations.CHARGE_LOWER),
		__clip(piece, rider.man, Map3DSituations.CHARGE_RUN), __clip(piece, rider.man, Map3DSituations.CHARGE_STRIKE), ""]


static func __length(piece: Map3DPiece, child: Map3DPiece, situation: String) -> float:
	return (child.build.anims[0] as AnimationPlayer).get_animation(__clip(piece, child, situation)).length


static func __row(piece: Map3DPiece, situation: String) -> FigureClip:
	return Map3DAnimator.row_of(Map3DTables.all().animation, situation, piece.build.model)


static func __clip(piece: Map3DPiece, child: Map3DPiece, situation: String) -> String:
	var action := __row(piece, situation).action
	return "" if action == "" or child.build.anims.is_empty() else Map3DAnimator.clip_named(child.build.anims[0], action)
