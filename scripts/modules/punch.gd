extends "res://scripts/module_base.gd"
## Punch — a cocktail glass fills and empties with swirling two-tone liquid
## while bubbles rise through it. Geometry is a pure function of `size`;
## bubbles mutate normalized depth state each frame.

const BUBBLE_COUNT := 16
const SURF_SAMPLES := 9

var bub_u: PackedFloat64Array = PackedFloat64Array()
var bub_d: PackedFloat64Array = PackedFloat64Array()
var bub_speed: PackedFloat64Array = PackedFloat64Array()
var bub_r: PackedFloat64Array = PackedFloat64Array()
var seeded: bool = false


func _seed_bubbles() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 55667788
	bub_u.resize(BUBBLE_COUNT)
	bub_d.resize(BUBBLE_COUNT)
	bub_speed.resize(BUBBLE_COUNT)
	bub_r.resize(BUBBLE_COUNT)
	for i in BUBBLE_COUNT:
		bub_u[i] = r.randf()
		bub_d[i] = r.randf()
		bub_speed[i] = r.randf_range(0.05, 0.18)
		bub_r[i] = r.randf_range(0.004, 0.010)
	seeded = true


func _frame(now: float, delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	if not seeded:
		_seed_bubbles()
	var s: float = minf(size.x, size.y)
	var cx: float = size.x * 0.5
	var top_y: float = size.y * 0.16
	var depth: float = s * 0.34
	var half_top: float = s * 0.19
	var apex_y: float = top_y + depth
	# background: dark bar gradient + spotlight ellipse under the glass
	var bands: int = 5
	var bh: float = size.y / float(bands)
	for b in bands:
		draw_rect(Rect2(Vector2(0.0, float(b) * bh), Vector2(size.x, bh + 1.0)),
				Color(0.08, 0.06, 0.12).lerp(Color(0.16, 0.10, 0.20),
						float(b) / float(bands - 1)))
	var spot: PackedVector2Array = PackedVector2Array()
	for k in 16:
		var a: float = TAU * float(k) / 16.0
		spot.append(Vector2(cx + cos(a) * s * 0.22,
				apex_y + s * 0.26 + sin(a) * s * 0.03))
	draw_colored_polygon(spot, Color(1.0, 1.0, 0.9, 0.05))
	# fill cycle
	var fill_ratio: float = 0.5 + 0.46 * sin(now * 0.12)
	var filled: float = depth * clampf(fill_ratio, 0.02, 1.0)
	var surf_d: float = depth - filled
	# bowl width at depth d from rim
	var hw_s: float = lerpf(half_top, s * 0.012, surf_d / maxf(depth, 0.001))
	# liquid polygon: wavy surface points + apex
	var poly: PackedVector2Array = PackedVector2Array()
	var cols: PackedColorArray = PackedColorArray()
	var col_a: Color = Color.from_hsv(fmod(now * 0.05, 1.0), 0.85, 0.95)
	var col_b: Color = Color.from_hsv(fmod(now * 0.05 + 0.45, 1.0), 0.85, 0.95)
	for k in SURF_SAMPLES:
		var u: float = float(k) / float(SURF_SAMPLES - 1)
		var px: float = lerpf(cx - hw_s, cx + hw_s, u)
		var py: float = top_y + surf_d + sin(u * TAU * 1.5 + now * 2.2) * s * 0.008
		poly.append(Vector2(px, py))
		cols.append(col_a.lerp(col_b, 0.5 + 0.5 * sin(u * 6.0 + now * 1.4)))
	poly.append(Vector2(cx, apex_y))
	cols.append(col_b.darkened(0.35))
	draw_polygon(poly, cols)
	# bubbles
	for i in BUBBLE_COUNT:
		var d: float = bub_d[i] * filled
		if filled > s * 0.02:
			bub_d[i] -= bub_speed[i] * delta / maxf(filled, s * 0.02)
			if bub_d[i] <= 0.0:
				bub_d[i] = 0.85 + 0.15 * ((bub_u[i] + 0.37) - floor(bub_u[i] + 0.37))
				bub_u[i] = ((bub_u[i] + 0.618) - floor(bub_u[i] + 0.618))
		d = bub_d[i] * filled
		var hwd: float = lerpf(half_top, s * 0.012, (depth - d) / maxf(depth, 0.001))
		var bx: float = cx + lerp(-hwd, hwd, bub_u[i]) * 0.9
		var by: float = top_y + (depth - d)
		var br: float = bub_r[i] * s
		draw_circle(Vector2(bx, by), br, Color(1.0, 1.0, 1.0, 0.28))
		draw_circle(Vector2(bx - br * 0.3, by - br * 0.3), br * 0.3,
				Color(1.0, 1.0, 1.0, 0.5))
	# glass walls, stem, foot, highlight, cherry
	var wall_col: Color = Color(0.85, 0.9, 1.0, 0.75)
	draw_line(Vector2(cx - half_top, top_y), Vector2(cx, apex_y), wall_col, s * 0.006)
	draw_line(Vector2(cx + half_top, top_y), Vector2(cx, apex_y), wall_col, s * 0.006)
	draw_line(Vector2(cx - half_top, top_y), Vector2(cx + half_top, top_y),
			wall_col, s * 0.004)
	draw_line(Vector2(cx, apex_y), Vector2(cx, apex_y + s * 0.22), wall_col, s * 0.006)
	draw_line(Vector2(cx - s * 0.11, apex_y + s * 0.22),
			Vector2(cx + s * 0.11, apex_y + s * 0.22), wall_col, s * 0.008)
	draw_line(Vector2(cx - half_top * 0.86, top_y + depth * 0.1),
			Vector2(cx - half_top * 0.2, apex_y * 0.99),
			Color(1.0, 1.0, 1.0, 0.30), s * 0.004)
	var cherry: Vector2 = Vector2(cx + half_top * 0.85, top_y - s * 0.01)
	draw_line(cherry, cherry + Vector2(s * 0.02, -s * 0.05),
			Color(0.55, 0.35, 0.2, 0.9), s * 0.004)
	draw_circle(cherry, s * 0.022, Color(0.85, 0.12, 0.18))
	draw_circle(cherry + Vector2(-s * 0.006, -s * 0.006), s * 0.006,
			Color(1.0, 0.8, 0.8, 0.7))
