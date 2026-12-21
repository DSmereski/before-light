extends "res://scripts/module_base.gd"
## DNA — rotating double helix: glowing nodes, base-pair rungs, soft backbone curves.

const NODES := 44
const COL_A := Color(0.3, 0.9, 1.0)
const COL_B := Color(1.0, 0.4, 0.8)

func _node(x: float, y: float, z: float, r_base: float, col: Color) -> void:
	var dep: float = (z + 1.0) * 0.5
	var r: float = r_base * (0.55 + 0.8 * dep)
	draw_circle(Vector2(x, y), r * 2.4, Color(col.r, col.g, col.b, 0.10 + 0.10 * dep))
	draw_circle(Vector2(x, y), r, Color(col.r, col.g, col.b, 0.55 + 0.45 * dep))
	draw_circle(Vector2(x - r * 0.25, y - r * 0.3), r * 0.35, Color(1.0, 1.0, 1.0, 0.2 + 0.5 * dep))

func _frame(now: float, delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var bg := Gradient.new()
	bg.set_color(0, Color(0.01, 0.015, 0.05))
	bg.set_color(1, Color(0.05, 0.02, 0.08))
	var gt := GradientTexture2D.new(); gt.gradient = bg; gt.fill = 1
	draw_texture_rect(gt, Rect2(Vector2.ZERO, size), false)
	var cx: float = size.x * 0.5
	var top: float = size.y * 0.07
	var bot: float = size.y * 0.93
	var R: float = minf(size.x, size.y) * 0.14
	var spin: float = now * 0.85
	# precompute node positions (two strands half a turn apart)
	var px1: Array[float] = []
	var px2: Array[float] = []
	var py: Array[float] = []
	var pz: Array[float] = []
	for i in NODES:
		var t: float = float(i) / float(NODES - 1)
		var y: float = lerp(top, bot, t)
		var a: float = spin + t * TAU * 2.4
		px1.append(cx + cos(a) * R)
		px2.append(cx + cos(a + PI) * R)
		py.append(y)
		pz.append(sin(a))
	# faint backbone curves
	var b1 := PackedVector2Array()
	var b2 := PackedVector2Array()
	for i in NODES:
		b1.append(Vector2(px1[i], py[i]))
		b2.append(Vector2(px2[i], py[i]))
	draw_polyline(b1, Color(0.25, 0.85, 1.0, 0.20), maxf(1.5, size.y * 0.003))
	draw_polyline(b2, Color(1.0, 0.35, 0.75, 0.20), maxf(1.5, size.y * 0.003))
	# base-pair rungs (behind nodes)
	for i in NODES:
		var dep: float = (pz[i] + 1.0) * 0.5
		draw_line(Vector2(px1[i], py[i]), Vector2(px2[i], py[i]),
			Color(0.75, 0.8, 1.0, 0.10 + 0.30 * dep), maxf(1.0, size.y * 0.0022) * (0.6 + 0.8 * dep))
	# nodes back-to-front: far pass (z<0), then near pass (z>=0)
	var nr: float = maxf(2.0, size.y * 0.008)
	for pass_i in 2:
		for i in NODES:
			var za: float = pz[i]
			var zb: float = -za
			if pass_i == 0 and za < 0.0:
				_node(px1[i], py[i], za, nr, COL_A)
			elif pass_i == 1 and za >= 0.0:
				_node(px1[i], py[i], za, nr, COL_A)
			if pass_i == 0 and zb < 0.0:
				_node(px2[i], py[i], zb, nr, COL_B)
			elif pass_i == 1 and zb >= 0.0:
				_node(px2[i], py[i], zb, nr, COL_B)