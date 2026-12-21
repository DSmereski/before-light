extends "res://scripts/module_base.gd"
## Photon — glowing photons orbit a pulsing nucleus on three tilted rings.
## Pure function of time; starfield rebuilt only when the viewport changes.

const SEG := 64
const BG := Color(0.02, 0.02, 0.06)
const RX: Array[float] = [0.36, 0.28, 0.31]
const RY: Array[float] = [0.13, 0.20, 0.09]
const TILT0: Array[float] = [0.5, 2.1, 4.0]
const PRECESS: Array[float] = [0.10, -0.07, 0.05]
const SPEED: Array[float] = [1.4, -0.9, 0.6]
const HUE: Array[float] = [0.55, 0.09, 0.78]

var last_size: Vector2 = Vector2.ZERO
var star_pos: PackedVector2Array = PackedVector2Array()
var star_tw: PackedFloat64Array = PackedFloat64Array()
var neb_c: PackedVector2Array = PackedVector2Array()
var neb_h: PackedFloat64Array = PackedFloat64Array()
var rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	rng.seed = 12309977
	_rebuild(Vector2(1920.0, 1080.0))


func _rebuild(size: Vector2) -> void:
	last_size = size
	var n: int = clampi(int(size.x * size.y / 30000.0), 30, 160)
	star_pos.resize(n)
	star_tw.resize(n)
	for i in n:
		star_pos[i] = Vector2(rng.randf(), rng.randf())
		star_tw[i] = rng.randf_range(0.6, 2.2)
	neb_c.resize(4)
	neb_h.resize(4)
	for i in 4:
		neb_c[i] = Vector2(rng.randf(), rng.randf())
		neb_h[i] = rng.randf()


func _orbit_pt(center: Vector2, rx: float, ry: float, tilt: float, ang: float) -> Vector2:
	var local: Vector2 = Vector2(cos(ang) * rx, sin(ang) * ry)
	return center + Vector2(local.x * cos(tilt) - local.y * sin(tilt),
			local.x * sin(tilt) + local.y * cos(tilt))


func _frame(now: float, _delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	if size != last_size:
		_rebuild(size)
	draw_rect(Rect2(Vector2.ZERO, size), BG)
	for i in star_pos.size():
		var sp: Vector2 = Vector2(star_pos[i].x * size.x, star_pos[i].y * size.y)
		var a: float = 0.2 + 0.6 * (0.5 + 0.5 * sin(now * star_tw[i] + float(i)))
		draw_circle(sp, 1.2, Color(0.8, 0.85, 1.0, a))
	var unit: float = minf(size.x, size.y)
	for i in 4:
		var nc: Vector2 = Vector2(neb_c[i].x * size.x, neb_c[i].y * size.y)
		draw_circle(nc, unit * 0.18, Color.from_hsv(neb_h[i], 0.6, 0.4, 0.05))
	var center: Vector2 = size * 0.5
	# --- orbits ---------------------------------------------------------------
	for j in RX.size():
		var rx: float = RX[j] * unit
		var ry: float = RY[j] * unit
		var tilt: float = TILT0[j] + now * PRECESS[j]
		var pts: PackedVector2Array = PackedVector2Array()
		for k in SEG:
			pts.append(_orbit_pt(center, rx, ry, tilt, TAU * float(k) / float(SEG)))
		pts.append(pts[0])
		draw_polyline(pts, Color.from_hsv(HUE[j], 0.7, 0.8, 0.35), 1.5)
	# --- nucleus --------------------------------------------------------------
	var pulse: float = 1.0 + 0.18 * sin(now * 2.6)
	var nr: float = maxf(unit * 0.05 * pulse, 2.0)
	for g in 4:
		draw_circle(center, nr * (1.0 + 0.35 * float(g)),
				Color(0.6, 0.8, 1.0, 0.16 / float(g + 1)))
	draw_circle(center, nr, Color(0.92, 0.97, 1.0, 0.95))
	# --- photons with trails ----------------------------------------------------
	for j in SPEED.size():
		var rx2: float = RX[j] * unit
		var ry2: float = RY[j] * unit
		var tilt2: float = TILT0[j] + now * PRECESS[j]
		var base_ang: float = now * SPEED[j] + float(j) * 2.1
		for t_i in 7:
			var ang: float = base_ang - float(t_i) * 0.14 * signf(SPEED[j])
			var p: Vector2 = _orbit_pt(center, rx2, ry2, tilt2, ang)
			var fa: float = 1.0 - float(t_i) / 7.0
			var fr: float = maxf(unit * 0.012 * fa, 0.5)
			draw_circle(p, fr * 2.2, Color.from_hsv(HUE[j], 0.6, 1.0, 0.25 * fa))
			draw_circle(p, fr, Color.from_hsv(HUE[j], 0.25, 1.0, 0.9 * fa))
