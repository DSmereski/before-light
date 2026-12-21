extends "res://scripts/module_base.gd"
## Raindrop — raindrops slide down a window pane in front of a dusk cityscape.
## Each drop renders fake refraction by sampling the background color at an
## offset position and drawing a magnified inner disc plus a specular glint.
## The background is an analytic function of normalized position so samples
## match the drawn scene exactly.

const DROP_COUNT := 26
const SPECK_COUNT := 60
const BUILDINGS := 14
const WINDOWS_PER_B := 6
const HORIZON_Y := 0.62

var drops: Array[Dictionary] = []
var specks: PackedVector2Array = PackedVector2Array()
var buildings: Array[Rect2] = []
var windows: Array[Dictionary] = []
var seeded: bool = false


func _seed_all() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 66554433
	drops.clear()
	for i in DROP_COUNT:
		var d: Dictionary = {}
		d["pos"] = Vector2(r.randf(), r.randf())
		d["r"] = r.randf_range(0.006, 0.016)
		d["speed"] = r.randf_range(0.04, 0.12)
		d["wob"] = r.randf_range(0.5, 2.5)
		d["trail"] = int(r.randf_range(3.0, 8.0))
		drops.append(d)
	specks.clear()
	for i in SPECK_COUNT:
		specks.append(Vector2(r.randf(), r.randf()))
	buildings.clear()
	windows.clear()
	var x_acc: float = 0.0
	for i in BUILDINGS:
		var w: float = 0.03 + r.randf() * 0.06
		if x_acc + w > 1.05:
			break
		var h: float = 0.06 + r.randf() * 0.22
		buildings.append(Rect2(Vector2(x_acc, HORIZON_Y - h), Vector2(w, h)))
		for k in WINDOWS_PER_B:
			var wr: Rect2 = Rect2(Vector2(x_acc + 0.008 + fmod(float(k) * 0.021, maxf(w - 0.016, 0.004)),
					HORIZON_Y - h + 0.012 + fmod(float(k) * 0.037, maxf(h - 0.024, 0.004))),
					Vector2(0.006, 0.009))
			if r.randf() < 0.5:
				windows.append({"rect": wr, "lit": r.randf() < 0.55})
		x_acc += w + 0.004
	seeded = true


func _bg_color(p: Vector2) -> Color:
	if p.y > HORIZON_Y:
		return Color(0.10, 0.09, 0.13)
	for b in buildings.size():
		var r2: Rect2 = buildings[b]
		if r2.has_point(p):
			return Color(0.16, 0.15, 0.22)
	var top: Color = Color(0.10, 0.12, 0.30)
	var hor: Color = Color(0.95, 0.55, 0.30)
	var t: float = clampf(p.y / HORIZON_Y, 0.0, 1.0)
	return top.lerp(hor, t * t)


func _frame(now: float, delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	if not seeded:
		_seed_all()
	# sky bands (mirrors _bg_color's vertical gradient)
	var bands: int = 10
	var bh: float = size.y * HORIZON_Y / float(bands)
	for b in bands:
		draw_rect(Rect2(Vector2(0.0, float(b) * bh), Vector2(size.x, bh + 1.0)),
				_bg_color(Vector2(0.5, float(b) * bh / maxf(size.y * HORIZON_Y, 1.0))))
	draw_rect(Rect2(Vector2(0.0, size.y * HORIZON_Y),
			Vector2(size.x, size.y * (1.0 - HORIZON_Y))), Color(0.10, 0.09, 0.13))
	# buildings + windows
	for b in buildings:
		draw_rect(Rect2(b.position * size, b.size * size), Color(0.16, 0.15, 0.22))
	for wdict in windows:
		var wr: Rect2 = wdict["rect"]
		var lit: bool = wdict["lit"]
		var flick: float = 0.75 + 0.25 * sin(now * 0.8 + wr.position.x * 91.0)
		var wc: Color = Color(1.0, 0.85, 0.45, 0.9 * flick) if lit \
				else Color(0.25, 0.26, 0.35, 0.8)
		draw_rect(Rect2(wr.position * size, wr.size * size), wc)
	# static micro-droplets
	for i in specks.size():
		var sp: Vector2 = specks[i] * size
		var sc: Color = _bg_color(specks[i])
		draw_circle(sp, 1.6, Color(sc.r, sc.g, sc.b, 0.5))
	# sliding drops with refraction
	var unit: float = minf(size.x, size.y)
	for i in drops.size():
		var d: Dictionary = drops[i]
		var pos: Vector2 = d["pos"]
		var r: float = float(d["r"])
		var speed: float = float(d["speed"]) * (0.4 + r / 0.016)
		pos.y -= speed * delta
		pos.x += sin(now * float(d["wob"]) + float(i)) * 0.0006
		if pos.y < -0.03:
			pos = Vector2(((float(pos.x) + 0.618) - floor(float(pos.x) + 0.618)), 1.03)
			d["r"] = clampf(randf_range(0.006, 0.016), 0.004, 0.02)
			d["speed"] = randf_range(0.04, 0.12)
		drops[i]["pos"] = pos
		var px: Vector2 = pos * size
		var pr: float = maxf(r * unit, 2.0)
		# trail: shrinking refracted dots above the drop
		var trail_n: int = int(d["trail"])
		for t_i in trail_n:
			var tf: float = 1.0 - float(t_i) / float(maxi(trail_n, 1))
			var tp: Vector2 = px + Vector2(sin(float(t_i) * 1.7 + float(i)) * pr * 0.2,
					-float(t_i) * pr * 1.1)
			var sample_p: Vector2 = (tp / size) + Vector2(0.0, 0.03 * tf)
			var tc: Color = _bg_color(sample_p)
			draw_circle(tp, maxf(pr * 0.45 * tf, 0.5),
					Color(tc.r, tc.g, tc.b, 0.35 * tf))
		# the drop itself: outer lens ring + displaced inner image + glint
		var core_c: Color = _bg_color(pos + Vector2(0.0, r * 0.9))
		var edge_c: Color = _bg_color(pos + Vector2(0.0, -r * 0.6))
		draw_circle(px, pr, Color(edge_c.r, edge_c.g, edge_c.b, 0.55))
		draw_circle(px + Vector2(0.0, pr * 0.15), pr * 0.62,
				Color(core_c.r, core_c.g, core_c.b, 0.95))
		draw_circle(px + Vector2(-pr * 0.3, -pr * 0.35), pr * 0.18,
				Color(1.0, 1.0, 1.0, 0.75))
	# mullion frame
	var line_col: Color = Color(0.6, 0.65, 0.75, 0.25)
	draw_line(Vector2(size.x * 0.5, 0.0), Vector2(size.x * 0.5, size.y), line_col, 3.0)
	draw_line(Vector2(0.0, size.y * 0.5), Vector2(size.x, size.y * 0.5), line_col, 3.0)
	draw_rect(Rect2(Vector2(1.0, 1.0), size - Vector2(2.0, 2.0)),
			Color(0.5, 0.55, 0.65, 0.5), false, 4.0)
