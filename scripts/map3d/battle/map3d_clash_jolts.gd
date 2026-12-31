class_name Map3DClashJolts
extends RefCounted
## What a rider's body does where he runs into one of the foe's in a clash of horse (Map3DBattleClash): his horse is
## checked in its stride and picks up again, is shoved to the side, heels over and throws its head up, and he is flung
## back in the saddle. Each is a function of the seconds since the shock and dies away, so it stops with the clock and
## needs nothing kept but when he was struck, from which hand and how hard. View-only.


class Jolt:
	var at_s := 0.0
	var side := 1.0  ## the hand the foe is on: 1 his right, -1 his left
	var weight := 1.0  ## 1 a shock at the full gallop
	var close := 0.0  ## how far it shoves him aside, world metres
	var draws := 0.0  ## how far he has swerved to the foe to meet him, world metres
	var hard := false  ## he takes the worst of it: his horse goes back on its haunches and he is all but out of the saddle

	func _init(p_at_s: float, p_side: float, p_weight: float, p_close: float) -> void:
		at_s = p_at_s
		side = p_side
		weight = p_weight
		close = p_close


const RISES := 0.14  ## seconds in which a shock grows
const CHECKS := 0.3  ## and in which it holds him up
const SWERVES := 0.45  ## the seconds before it in which he swerves to the foe
const LASTS := 1.3  ## and after which nothing of it is left


## How far behind his way `jolts` hold him at the second `t`, seconds: it grows at once, which checks him, and he makes it up.
static func checked(jolts: Array[Jolt], t: float) -> float:
	var out := 0.0
	var most := LookTables.number("map3d_clash_check_s")
	for jolt in jolts:
		out += most * jolt.weight * __swell(t - jolt.at_s, LookTables.number("map3d_clash_checked_s"), CHECKS)
	return minf(out, most * 2.5)


## How far to his right they bring him, world metres: he swerves at a foe who would pass him by, and is shoved off as they meet.
static func shoved(jolts: Array[Jolt], t: float) -> float:
	var out := 0.0
	for jolt in jolts:
		var since := t - jolt.at_s
		out -= jolt.side * jolt.close * __swell(since, 0.5, RISES)
		out += jolt.side * jolt.draws * (smoothstep(-SWERVES, 0.0, since) if since < 0.0 else 1.0 - smoothstep(0.0, 0.6, since))
	return clampf(out, -LookTables.number("map3d_clash_swerve_m"), LookTables.number("map3d_clash_swerve_m"))


## How they tilt horse and man: x to his right, y back on its haunches, radians.
static func tilt(jolts: Array[Jolt], t: float) -> Vector2:
	var out := Vector2.ZERO
	for jolt in jolts:
		var shaken := __shaken(t - jolt.at_s) * jolt.weight
		out += Vector2(-jolt.side * shaken, (1.5 if jolt.hard else 0.5) * shaken)
	return out.limit_length(1.6) * deg_to_rad(LookTables.number("map3d_clash_heel_deg"))


## How far he is flung back in the saddle (y) and over to his right (x), radians of his whole back.
static func flung(jolts: Array[Jolt], t: float) -> Vector2:
	var out := Vector2.ZERO
	for jolt in jolts:
		var shaken := __shaken(t - jolt.at_s - 0.03) * jolt.weight * (1.5 if jolt.hard else 0.8)
		out += Vector2(-jolt.side * 0.6 * shaken, shaken)
	return out.limit_length(1.5) * deg_to_rad(LookTables.number("map3d_clash_flung_deg"))


## Drops those that have died away at `t`.
static func forget(jolts: Array[Jolt], t: float) -> void:
	while not jolts.is_empty() and t > jolts[0].at_s + LASTS:
		jolts.pop_front()


static func __swell(since: float, falls: float, rises: float) -> float:
	if since <= 0.0 or since >= rises + falls:
		return 0.0
	return smoothstep(0.0, 1.0, since / rises) if since < rises else 1.0 - smoothstep(0.0, 1.0, (since - rises) / falls)


## Up at once, held for a breath, back over the middle, and still: a sprung body that has been struck.
static func __shaken(since: float) -> float:
	if since <= 0.0 or since >= LASTS:
		return 0.0
	return smoothstep(0.0, 1.0, since / 0.1) * exp(-3.0 * maxf(since - 0.2, 0.0)) * cos(maxf(since - 0.2, 0.0) * 5.0)
