extends "res://scripts/module_base.gd"
## Mowin' Man — a man pushes a mower across the lawn in serpentine passes;
## cut grass turns pale behind him and stays dark ahead.
## After Dark 3.2 homage. Draws only via _frame(); positions scale with size.

const SKY_TOP := Color(0.45, 0.72, 0.96)
const SKY_BOT := Color(0.78, 0.90, 0.99)
const SUN_COL := Color(1.0, 0.88, 0.45)
const GRASS_A := Color(0.16, 0.45, 0.18)
const GRASS_B := Color(0.13, 0.39, 0.16)
const GRASS_CUT_A := Color(0.56, 0.79, 0.37)
const GRASS_CUT_B := Color(0.50, 0.74, 0.33)
const SHIRT := Color(0.86, 0.22, 0.18)
const PANTS := Color(0.25, 0.30, 0.55)
const SKIN := Color(0.94, 0.76, 0.60)
const MOWER_RED := Color(0.55, 0.12, 0.12)
const METAL := Color(0.75, 0.78, 0.82)

const SKY_FRAC := 0.26
const ROW_H := 110.0
const CROSS_SECONDS := 6.0

var last_size: Vector2 = Vector2.ZERO
var rows: int = 1
var row_h: float = 110.0
var lawn_y: float = 0.0
var lawn_h: float = 0.0
var row_frac: PackedFloat64Array = PackedFloat64Array()
var cur_row: int = 0
var walk_phase: float = 0.0
var tuft_x: PackedFloat64Array = PackedFloat64Array()
var tuft_r: PackedInt64Array = PackedInt64Array()
var rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	rng.seed = 91738465
	_rebuild(Vector2(1920.0, 1080.0))


func _rebuild(size: Vector2) -> void:
	last_size = size
	lawn_y = size.y * SKY_FRAC
	lawn_h = size.y - lawn_y
	rows = maxi(1, int(lawn_h / ROW_H))
	row_h = lawn_h / float(rows)
	row_frac.resize(rows)
	for i in rows:
		row_frac[i] = 0.0
	cur_row = 0
	tuft_x.clear()
	tuft_r.clear()
	for r in rows:
		for k in 10:
			tuft_x.append(rng.randf())
			tuft_r.append(r)


func _frame(now: float, delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	if size != last_size:
		_rebuild(size)
	_draw_sky(size)
	# --- mowing progress -----------------------------------------------------
	var moving: bool = false
	if cur_row < rows:
		moving = true
		row_frac[cur_row] += delta / CROSS_SECONDS
		walk_phase += delta * 10.0
		if row_frac[cur_row] >= 1.0:
			row_frac[cur_row] = 1.0
			cur_row += 1
			if cur_row >= rows:
				var hold: float = fmod(now, 1.0)
				if hold < delta:
					for i in rows:
						row_frac[i] = 0.0
					cur_row = 0
	# --- ground ---------------------------------------------------------------
	for r in rows:
		var ry: float = lawn_y + float(r) * row_h
		var uncut: Color = GRASS_A if r % 2 == 0 else GRASS_B
		draw_rect(Rect2(Vector2(0.0, ry), Vector2(size.x, row_h + 1.0)), uncut)
		var f: float = clampf(row_frac[r], 0.0, 1.0)
		if f > 0.001:
			var cut: Color = GRASS_CUT_A if r % 2 == 0 else GRASS_CUT_B
			var dir_sign: int = 1 if r % 2 == 0 else -1
			var mw: float = size.x * f
			var mx: float = 0.0 if dir_sign > 0 else size.x - mw
			draw_rect(Rect2(Vector2(mx, ry), Vector2(mw, row_h + 1.0)), cut)
	_draw_tufts()
	if moving and cur_row < rows:
		_draw_mower_man(now, size, cur_row)


func _draw_sky(size: Vector2) -> void:
	var bands: int = 6
	var sh: float = size.y * SKY_FRAC / float(bands)
	for b in bands:
		var t: float = float(b) / float(maxi(bands - 1, 1))
		draw_rect(Rect2(Vector2(0.0, float(b) * sh), Vector2(size.x, sh + 1.0)),
				SKY_TOP.lerp(SKY_BOT, t))
	var sun_pos: Vector2 = Vector2(size.x * 0.84, size.y * 0.10)
	var sr: float = maxf(minf(size.x, size.y) * 0.045, 4.0)
	draw_circle(sun_pos, sr * 1.8, Color(SUN_COL.r, SUN_COL.g, SUN_COL.b, 0.18))
	draw_circle(sun_pos, sr * 1.3, Color(SUN_COL.r, SUN_COL.g, SUN_COL.b, 0.35))
	draw_circle(sun_pos, sr, SUN_COL)


func _covered(r: int, x_norm: float) -> bool:
	var f: float = clampf(row_frac[r], 0.0, 1.0)
	if f <= 0.001:
		return false
	var dir_sign: int = 1 if r % 2 == 0 else -1
	if dir_sign > 0:
		return x_norm <= f
	return x_norm >= 1.0 - f


func _draw_tufts() -> void:
	for i in tuft_x.size():
		var r: int = tuft_r[i]
		if r < 0 or r >= rows:
			continue
		var xn: float = tuft_x[i]
		if _covered(r, xn):
			continue
		var p: Vector2 = Vector2(xn * last_size.x, lawn_y + (float(r) + 0.5) * row_h)
		draw_circle(p, 1.6, Color(0.10, 0.34, 0.12, 0.8))


func _pt(base: Vector2, ox: float, oy: float, facing: float) -> Vector2:
	return base + Vector2(ox * facing, oy)


func _draw_mower_man(now: float, size: Vector2, r: int) -> void:
	var f: float = clampf(row_frac[r], 0.0, 1.0)
	var dir_sign: float = 1.0 if r % 2 == 0 else -1.0
	var fx: float = f if dir_sign > 0.0 else 1.0 - f
	var feet: Vector2 = Vector2(fx * size.x, lawn_y + (float(r) + 0.86) * row_h)
	var h: float = clampf(row_h * 0.95, 36.0, 190.0)
	# shadow
	draw_colored_polygon(PackedVector2Array([
			feet + Vector2(-h * 0.34, 0.0), feet + Vector2(h * 0.34, 0.0),
			feet + Vector2(h * 0.26, h * 0.06), feet + Vector2(-h * 0.26, h * 0.06)]),
			Color(0.0, 0.0, 0.0, 0.18))
	# legs (walk cycle)
	var hip: Vector2 = _pt(feet, 0.0, -h * 0.46, dir_sign)
	var sw1: float = sin(walk_phase) * 0.16
	var sw2: float = sin(walk_phase + PI) * 0.16
	draw_line(hip, _pt(feet, sw1 * h, 0.0, dir_sign), PANTS, h * 0.09)
	draw_line(hip, _pt(feet, sw2 * h, 0.0, dir_sign), PANTS, h * 0.09)
	# torso
	draw_colored_polygon(PackedVector2Array([
			_pt(feet, -h * 0.11, -h * 0.44, dir_sign),
			_pt(feet, h * 0.11, -h * 0.44, dir_sign),
			_pt(feet, h * 0.13, -h * 0.78, dir_sign),
			_pt(feet, -h * 0.13, -h * 0.78, dir_sign)]), SHIRT)
	# head + cap
	var head: Vector2 = _pt(feet, 0.0, -h * 0.88, dir_sign)
	draw_circle(head, h * 0.09, SKIN)
	draw_colored_polygon(PackedVector2Array([
			head + Vector2(-h * 0.10, -h * 0.03),
			head + Vector2(h * 0.10, -h * 0.03),
			head + Vector2(h * 0.02, -h * 0.12),
			head + Vector2(-h * 0.06, -h * 0.10)]), Color(0.93, 0.85, 0.35))
	# arm reaching to handle
	var grip: Vector2 = _pt(feet, h * 0.44, -h * 0.56, dir_sign)
	draw_line(_pt(feet, h * 0.06, -h * 0.74, dir_sign), grip, SHIRT, h * 0.06)
	# mower: handle, deck, wheels
	var deck_c: Vector2 = _pt(feet, h * 0.58, -h * 0.16, dir_sign)
	draw_line(grip, _pt(feet, h * 0.60, -h * 0.24, dir_sign), METAL, h * 0.035)
	draw_colored_polygon(PackedVector2Array([
			deck_c + Vector2(dir_sign * -h * 0.16, -h * 0.08),
			deck_c + Vector2(dir_sign * h * 0.16, -h * 0.08),
			deck_c + Vector2(dir_sign * h * 0.14, h * 0.08),
			deck_c + Vector2(dir_sign * -h * 0.14, h * 0.08)]), MOWER_RED)
	draw_circle(deck_c + Vector2(dir_sign * h * 0.11, h * 0.06), h * 0.07, METAL)
	draw_circle(deck_c + Vector2(dir_sign * -h * 0.11, h * 0.06), h * 0.055, METAL)
	# clippings spray behind the deck
	for k in 5:
		var sh: float = sin(float(k) * 12.9898 + floor(walk_phase * 3.0) * 0.731) * 43758.545
		var gh: float = sh - floor(sh)
		var gp: Vector2 = deck_c + Vector2(-dir_sign * h * (0.12 + gh * 0.20),
				-h * 0.10 - gh * h * 0.18)
		draw_circle(gp, h * 0.015, Color(0.35, 0.62, 0.25, 0.9))
	# subtle sun flicker keeps 'now' used even when parked
	if now < 0.0:
		draw_circle(Vector2.ZERO, 1.0, SUN_COL)
