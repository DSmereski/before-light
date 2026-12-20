extends "res://scripts/module_base.gd"
## Alien Flagellation — three-eyed visitor on his pedestal cracking a
## ball-on-a-string in a relentless figure-eight.

@export var swing_speed := 1.7

func _frame(now: float, _delta: float, size: Vector2) -> void:
	var bg := Gradient.new()
	bg.set_color(0, Color(0.05, 0.05, 0.12))
	bg.set_color(1, Color(0.14, 0.07, 0.16))
	var gt := GradientTexture2D.new(); gt.gradient = bg; gt.fill = 1
	draw_texture_rect(gt, Rect2(Vector2.ZERO, size), false)
	var s: float = minf(size.x, size.y) * 0.34
	var base := Vector2(size.x * 0.42, size.y * 0.52)
	# pedestal
	draw_colored_polygon(PackedVector2Array([
		Vector2(base.x - 0.55 * s, size.y * 0.92),
		Vector2(base.x - 0.38 * s, size.y * 0.80),
		Vector2(base.x + 0.38 * s, size.y * 0.80),
		Vector2(base.x + 0.55 * s, size.y * 0.92)]), Color(0.30, 0.28, 0.42))
	draw_rect(Rect2(Vector2(base.x - 0.62 * s, size.y * 0.92), Vector2(1.24 * s, 0.035 * s)),
		Color(0.20, 0.18, 0.30), true)
	# figure-eight ball
	var amp: float = 0.62 * s
	var ball_c := base + Vector2(s * 0.55, -s * 0.55)
	var ball: Vector2 = ball_c + Vector2(sin(now * swing_speed) * amp,
		sin(now * swing_speed * 2.0) * amp * 0.5)
	var lean: float = (ball.x - base.x) / (size.x + 0.001)
	# legs
	draw_line(base + Vector2(-0.14 * s, 0), Vector2(base.x - 0.16 * s, size.y * 0.80),
		Color(0.45, 0.80, 0.45), s * 0.09)
	draw_line(base + Vector2(0.14 * s, 0), Vector2(base.x + 0.16 * s, size.y * 0.80),
		Color(0.45, 0.80, 0.45), s * 0.09)
	# torso
	var torso_c: Vector2 = base + Vector2(lean * s * 0.4, -0.42 * s)
	draw_colored_polygon(PackedVector2Array([
		torso_c + Vector2(-0.30, -0.34) * s, torso_c + Vector2(0.30, -0.34) * s,
		torso_c + Vector2(0.20, 0.42) * s, torso_c + Vector2(-0.20, 0.42) * s]),
		Color(0.45, 0.80, 0.45))
	# head with three eyes
	var head_c: Vector2 = torso_c + Vector2(0.0, -0.60 * s)
	draw_circle(head_c, s * 0.34, Color(0.50, 0.85, 0.50))
	var bl: float = 0.15 if fmod(now, 4.2) > 4.0 else 1.0
	var look: Vector2 = (ball - head_c).normalized() * s * 0.03
	for e in [-1, 0, 1]:
		var ex: float = float(e) * 0.16 * s
		var ey: float = -0.05 * s
		draw_circle(head_c + Vector2(ex, ey), s * 0.09, Color(1, 1, 1))
		draw_circle(head_c + Vector2(ex, ey) + look, s * 0.045 * bl, Color(0.05, 0.1, 0.05))
	draw_line(head_c + Vector2(-0.10, 0.16) * s, head_c + Vector2(0.12, 0.14) * s,
		Color(0.1, 0.2, 0.1), s * 0.02)
	# antennae
	for a in [-1, 0, 1]:
		var ax: float = float(a) * 0.18 * s
		var sway: float = sin(now * 2.0 + float(a)) * 0.05 * s
		draw_line(head_c + Vector2(ax, -0.30 * s), head_c + Vector2(ax + sway, -0.52 * s),
			Color(0.45, 0.80, 0.45), s * 0.03)
		draw_circle(head_c + Vector2(ax + sway, -0.52 * s), s * 0.04, Color(0.95, 0.90, 0.40))
	# free arm on hip
	var lsh: Vector2 = torso_c + Vector2(-0.26 * s, -0.24 * s)
	draw_line(lsh, lsh + Vector2(-0.14 * s, 0.20 * s), Color(0.40, 0.72, 0.40), s * 0.07)
	draw_line(lsh + Vector2(-0.14 * s, 0.20 * s), torso_c + Vector2(-0.18 * s, 0.30 * s),
		Color(0.40, 0.72, 0.40), s * 0.06)
	# whipping arm: two-bone IK shoulder -> hand, hand grips the whip handle
	var shoulder: Vector2 = torso_c + Vector2(0.26 * s, -0.24 * s)
	var hand: Vector2 = shoulder.lerp(ball, 0.70) + Vector2(0.0, sin(now * 3.1) * 0.02 * s)
	var bone_len: float = shoulder.distance_to(hand) * 0.62
	var mid: Vector2 = (shoulder + hand) * 0.5
	var d: float = shoulder.distance_to(hand) * 0.5
	var h: float = sqrt(maxf(bone_len * bone_len - d * d, 0.0))
	var nrm: Vector2 = (hand - shoulder).normalized().orthogonal()
	var elbow: Vector2 = mid + nrm * h
	draw_line(shoulder, elbow, Color(0.45, 0.80, 0.45), s * 0.07)
	draw_line(elbow, hand, Color(0.45, 0.80, 0.45), s * 0.06)
	# whip string with flex
	var whip := PackedVector2Array()
	for i in 6:
		var t: float = float(i) / 5.0
		var wob: float = sin(now * 7.0) * 0.04 * s * sin(t * PI)
		whip.append(hand + (ball - hand) * t + nrm * wob)
	draw_polyline(whip, Color(0.9, 0.9, 0.9, 0.8), s * 0.02)
	# ball with motion ghosts
	for gi in range(1, 4):
		var ba: float = (now - float(gi) * 0.07) * swing_speed
		var gp: Vector2 = ball_c + Vector2(sin(ba) * amp, sin(ba * 2.0) * amp * 0.5)
		draw_circle(gp, s * 0.075 * (1.0 - float(gi) * 0.18),
			Color(0.95, 0.45, 0.35, 0.6 - float(gi) * 0.15))
	draw_circle(ball, s * 0.075, Color(0.95, 0.45, 0.35, 1.0))
