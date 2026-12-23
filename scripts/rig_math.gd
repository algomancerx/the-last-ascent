class_name RigMath
extends RefCounted

## Exact analytical 2-bone Law of Cosines IK solver (Godot 2D: +X right, +Y down).
## Never uses Skeleton2D so it is immune to Godot 4.3 negative-scale (#80252),
## instance-crash (#102054), and gl_compatibility skinning bugs (#80057).
##
## bend_sign:
##   -facing for human knees and canine stifles (bend forward toward facing)
##   +facing for human elbows and canine elbows (bend backward opposite facing)
static func solve_two_bone_ik(
	root: Vector2,
	target: Vector2,
	l1: float,
	l2: float,
	bend_sign: float
) -> Dictionary:
	var to_target: Vector2 = target - root
	var dist_raw: float = to_target.length()
	var min_reach: float = absf(l1 - l2) + 0.05
	var max_reach: float = (l1 + l2) * 0.992  # soft damping prevents hyperextension pop
	var d: float = clampf(dist_raw, min_reach, max_reach)

	var dir: Vector2 = Vector2(0.0, 1.0)
	if dist_raw > 0.001:
		dir = to_target / dist_raw
	var base_angle: float = atan2(dir.y, dir.x)

	var cos_alpha: float = clampf((l1 * l1 + d * d - l2 * l2) / maxf(2.0 * l1 * d, 0.0001), -1.0, 1.0)
	var alpha: float = acos(cos_alpha)

	var angle_1: float = base_angle + bend_sign * alpha
	var mid: Vector2 = root + Vector2(cos(angle_1), sin(angle_1)) * l1
	var end_clamped: Vector2 = root + dir * d
	var angle_2: float = atan2(end_clamped.y - mid.y, end_clamped.x - mid.x)

	return {
		"mid": mid,
		"end": end_clamped,
		"angle_1": angle_1,
		"angle_2": angle_2,
	}


## Build a silky-smooth tapered capsule polygon with rounded semicircular end caps
## centered at p0 and p1. Rotating up to 160 degrees NEVER exposes seams or corners.
static func build_capsule_points(p0: Vector2, p1: Vector2, r0: float, r1: float, arc_steps: int = 10) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var delta: Vector2 = p1 - p0
	var length: float = delta.length()
	if length < 0.01:
		for i in range(arc_steps * 2):
			var a: float = TAU * float(i) / float(arc_steps * 2)
			pts.append(p0 + Vector2(cos(a), sin(a)) * maxf(r0, r1))
		return pts

	var base_a: float = atan2(delta.y, delta.x)
	# Semicircle around p1 (far end)
	for i in range(arc_steps + 1):
		var t: float = float(i) / float(arc_steps)
		var a: float = base_a - PI * 0.5 + PI * t
		pts.append(p1 + Vector2(cos(a), sin(a)) * r1)
	# Semicircle around p0 (root end)
	for i in range(arc_steps + 1):
		var t: float = float(i) / float(arc_steps)
		var a: float = base_a + PI * 0.5 + PI * t
		pts.append(p0 + Vector2(cos(a), sin(a)) * r0)
	return pts


## Build a smooth tapered limb polygon along a 3-point chain (p0 -> p1 -> p2)
## with a rounded joint contour so limbs never look like disconnected sticks or hexagons.
static func build_two_seg_limb_points(
	p0: Vector2,
	p1: Vector2,
	p2: Vector2,
	r0: float,
	r1: float,
	r2: float,
	cap_steps: int = 8
) -> PackedVector2Array:
	var d01: Vector2 = (p1 - p0).normalized()
	var d12: Vector2 = (p2 - p1).normalized()
	if d01.length_squared() < 0.01:
		d01 = Vector2(0, 1)
	if d12.length_squared() < 0.01:
		d12 = d01

	var n0: Vector2 = Vector2(-d01.y, d01.x)
	var n2: Vector2 = Vector2(-d12.y, d12.x)
	var nm: Vector2 = (n0 + n2).normalized()
	if nm.length_squared() < 0.01:
		nm = n0

	var pts := PackedVector2Array()
	# Left contour: root -> joint -> end
	var a_root: float = atan2(d01.y, d01.x)
	for i in range(cap_steps + 1):
		var a: float = a_root + PI * 0.5 + PI * (float(i) / float(cap_steps))
		pts.append(p0 + Vector2(cos(a), sin(a)) * r0)
	pts.append(p1 - nm * r1)

	# Far end rounded cap around p2
	var a_end: float = atan2(d12.y, d12.x)
	for i in range(cap_steps + 1):
		var a: float = a_end - PI * 0.5 + PI * (float(i) / float(cap_steps))
		pts.append(p2 + Vector2(cos(a), sin(a)) * r2)

	# Right contour back to root
	pts.append(p1 + nm * r1)
	return pts


## Max Kaufmann's frame-rate-independent critically damped spring (returns Vector2(value, speed)).
static func damp_spring(value: float, speed: float, target: float, duration: float, delta: float) -> Vector2:
	var omega: float = 2.0 / maxf(duration, 0.001)
	var exp_term: float = exp(-omega * delta)
	var change: float = value - target
	var temp: float = (speed + change * omega) * delta
	var new_speed: float = (speed - temp * omega) * exp_term
	var new_value: float = target + (change + temp) * exp_term
	return Vector2(new_value, new_speed)


## t3ssel8r Second-Order Spring-Damper Dynamics (f = Hz, zeta = damping, r = response/anticipation).
class SecondOrder1D:
	var y: float = 0.0
	var yd: float = 0.0
	var xp: float = 0.0
	var f: float = 2.5
	var zeta: float = 0.75
	var r: float = 0.0

	func _init(start_val: float, freq: float, damping: float, response: float = 0.0) -> void:
		y = start_val
		xp = start_val
		yd = 0.0
		f = freq
		zeta = damping
		r = response

	func reset(val: float) -> void:
		y = val
		xp = val
		yd = 0.0

	func step(x: float, dt: float) -> float:
		var clamped_dt: float = clampf(dt, 0.0005, 0.05)
		var xd: float = (x - xp) / clamped_dt
		xp = x
		var w: float = TAU * maxf(f, 0.1)
		var k1: float = zeta / (PI * maxf(f, 0.1))
		var k2: float = 1.0 / (w * w)
		var k3: float = (r * zeta) / w
		var k2_stable: float = maxf(k2, maxf(clamped_dt * clamped_dt * 0.5 + clamped_dt * k1 * 0.5, clamped_dt * k1))
		y += clamped_dt * yd
		yd += clamped_dt * (x + k3 * xd - y - k1 * yd) / k2_stable
		return y
