extends "res://scripts/module_base.gd"
## Nonsense — absurd morphing blob shapes with googly eyes drifting around.
## Blob outlines are pure functions of time (sum-of-sines radii); drift moves
## normalized positions that get rescaled by `size` every frame.

const BLOB_COUNT := 7
const SEGMENTS := 20
const BG := Color(0.09, 0.07, 0.13)

var cen: Array[Vector2] = []
var vel: Array[Vector2] = []
var rad: Array[float] = []
var hue: Array[float] = []
var k1: Array[float] = []
var k2: Array[float] = []
var s1: Array[float] = []
var s2: Array[float] = []
var a1: Array[float] = []
var a2: Array[float] = []
var smiley: Array[bool] = []
var seeded: bool = false


func _seed_blobs() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 8127349
	cen.clear()
	vel.clear()
	rad.clear()
	hue.clear()
	k1.clear()
	k2.clear()
	s1.clear()
	s2.clear()
	a1.clear()
	a2.clear()
	smiley.clear()
	for i in BLOB_COUNT:
		cen.append(Vector2(r.randf(), r.randf()))
		vel.append(Vector2(r.randf_range(-0.05, 0.05), r.randf_range(-0.04, 0.04)))
		rad.append(r.randf_range(0.04, 0.11))
		hue.append(r.randf())
		k1.append(float(r.randi_range(2, 4)))
		k2.append(float(r.randi_range(5, 8)))
		s1.append(r.randf_range(0.4, 1.2))
		s2.append(r.randf_range(0.8, 2.0))
		a1.append(r.randf_range(0.06, 0.16))
		a2.append(r.randf_range(0.03, 0.09))
		smiley.append(r.randf() < 0.7)
	seeded = true


func _frame(now: float, delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	if not seeded:
		_seed_blobs()
	draw_rect(Rect2(Vector2.ZERO, size), BG)
	var unit: float = minf(size.x, size.y)
	for i in BLOB_COUNT:
		cen[i] += vel[i] * delta
		cen[i].x = wrapf(cen[i].x, -0.1, 1.1)
		cen[i].y = wrapf(cen[i].y, -0.1, 1.1)
		var center: Vector2 = Vector2(cen[i].x * size.x, cen[i].y * size.y)
		var r: float = unit * rad[i] * (1.0 + 0.06 * sin(now * 0.9 + float(i) * 1.7))
		var pts: PackedVector2Array = PackedVector2Array()
		var cols: PackedColorArray = PackedColorArray()
		for j in SEGMENTS:
			var ang: float = TAU * float(j) / float(SEGMENTS)
			var rr: float = r * (1.0 + a1[i] * sin(k1[i] * ang + now * s1[i])
					+ a2[i] * sin(k2[i] * ang + now * s2[i]))
			pts.append(center + Vector2(cos(ang), sin(ang)) * rr)
			cols.append(Color.from_hsv(fmod(hue[i] + float(j) * 0.02, 1.0), 0.8, 0.85, 0.9))
		draw_polygon(pts, cols)
		draw_polyline(_closed(pts), Color.from_hsv(fmod(hue[i] + 0.5, 1.0), 0.6, 1.0, 0.8), 2.0)
		_draw_eyes(center, r, Vector2(cos(now * 0.7 + float(i) * 2.1),
				sin(now * 0.5 + float(i) * 1.3)), i, now, smiley[i])


func _closed(pts: PackedVector2Array) -> PackedVector2Array:
	var out: PackedVector2Array = pts.duplicate()
	if out.size() > 1:
		out.append(out[0])
	return out


func _draw_eyes(center: Vector2, r: float, dir: Vector2, idx: float, now: float,
		with_smile: bool) -> void:
	var d: Vector2 = dir.normalized()
	if d == Vector2.ZERO:
		d = Vector2.RIGHT
	var fwd: Vector2 = d * r * 0.22
	var perp: Vector2 = Vector2(-d.y, d.x)
	var eye_r: float = r * 0.22
	var sep: float = r * 0.36
	for e in 2:
		var sgn: float = 1.0 if e == 0 else -1.0
		var ep: Vector2 = center + fwd + perp * sep * sgn
		draw_circle(ep, eye_r, Color(0.98, 0.98, 0.95, 0.95))
		var jiggle: Vector2 = perp * sin(now * 3.1 + idx * 2.0 + float(e) * 1.9) * eye_r * 0.25
		var off: Vector2 = d * eye_r * 0.35 + jiggle
		if off.length() > eye_r * 0.45:
			off = off.normalized() * eye_r * 0.45
		draw_circle(ep + off, eye_r * 0.45, Color(0.05, 0.05, 0.08))
	if with_smile:
		var mc: Vector2 = center + fwd * 1.2
		draw_arc(mc, r * 0.30, PI * 0.15, PI * 0.85, 10,
				Color.from_hsv(fmod(idx * 0.13, 1.0), 0.5, 0.3, 0.9), 2.0)
