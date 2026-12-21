extends "res://scripts/module_base.gd"
## Volcano — night silhouette erupting glowing lava blobs and drifting smoke,
## pulsing crater glow and molten streams down the flanks.

const LAVA_N := 80
const SMOKE_N := 40
const STAR_N := 160

var _rng := RandomNumberGenerator.new()
var _lx: Array[float] = []
var _ly: Array[float] = []
var _lvx: Array[float] = []
var _lvy: Array[float] = []
var _llife: Array[float] = []
var _lmax: Array[float] = []
var _sx: Array[float] = []
var _sy: Array[float] = []
var _svx: Array[float] = []
var _svy: Array[float] = []
var _slife: Array[float] = []
var _smax: Array[float] = []
var _stx: Array[float] = []
var _sty: Array[float] = []
var _sta: Array[float] = []

func _ready() -> void:
	_rng.seed = 0xF0CA
	for i in LAVA_N:
		_lx.append(0.0); _ly.append(0.0); _lvx.append(0.0); _lvy.append(0.0)
		_llife.append(-1.0); _lmax.append(1.0)
	for i in SMOKE_N:
		_sx.append(0.0); _sy.append(0.0); _svx.append(0.0); _svy.append(0.0)
		_slife.append(-1.0); _smax.append(1.0)
	for i in STAR_N:
		_stx.append(_rng.randf())
		_sty.append(_rng.randf() * 0.55)
		_sta.append(_rng.randf_range(0.2, 0.9))

func _frame(now: float, delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var bg := Gradient.new()
	bg.set_color(0, Color(0.01, 0.01, 0.04))
	bg.set_color(1, Color(0.16, 0.05, 0.10))
	var gt := GradientTexture2D.new(); gt.gradient = bg; gt.fill = 1
	draw_texture_rect(gt, Rect2(Vector2.ZERO, size), false)
	for i in STAR_N:
		var a: float = _sta[i] * (0.6 + 0.4 * sin(now * 0.8 + float(i)))
		draw_circle(Vector2(_stx[i], _sty[i]) * size, maxf(1.0, size.y * 0.0012), Color(0.9, 0.92, 1.0, a))
	var cx: float = size.x * 0.5
	var y_g: float = size.y * 0.80
	var y_p: float = size.y * 0.34
	var cw: float = minf(size.x, size.y) * 0.06
	# back ridge for depth
	var ridge := PackedVector2Array()
	ridge.append(Vector2(-4.0, size.y + 4.0))
	for k in 25:
		var rx: float = float(k) / 24.0
		var ry: float = y_g - size.y * 0.06 * (0.5 + 0.5 * sin(rx * 9.0 + 1.2)) - size.y * 0.03 * sin(rx * 23.0)
		ridge.append(Vector2(rx * size.x, ry))
	ridge.append(Vector2(size.x + 4.0, size.y + 4.0))
	draw_colored_polygon(ridge, Color(0.05, 0.03, 0.08))
	# smoke plume (behind the cone)
	var wind: float = sin(now * 0.25) * size.x * 0.012
	for i in SMOKE_N:
		if _slife[i] < 0.0:
			_sx[i] = cx + _rng.randf_range(-cw * 0.5, cw * 0.5)
			_sy[i] = y_p - size.y * 0.01
			_svx[i] = _rng.randf_range(-0.3, 0.3) * size.x * 0.02
			_svy[i] = -_rng.randf_range(0.05, 0.14) * size.y
			_slife[i] = 0.0
			_smax[i] = _rng.randf_range(3.0, 6.5)
		_slife[i] += delta
		if _slife[i] >= _smax[i]:
			_slife[i] = -1.0
			continue
		_sx[i] += (_svx[i] + wind) * delta
		_sy[i] += _svy[i] * delta
		var lf: float = _slife[i] / _smax[i]
		var sr: float = size.y * (0.015 + 0.05 * lf)
		draw_circle(Vector2(_sx[i], _sy[i]), sr, Color(0.35, 0.30, 0.40, 0.16 * (1.0 - lf)))
	# volcano silhouette with crater notch
	var vol := PackedVector2Array([
		Vector2(-4.0, size.y + 4.0),
		Vector2(cx - size.x * 0.46, y_g),
		Vector2(cx - cw, y_p),
		Vector2(cx - cw * 0.35, y_p + cw * 0.30),
		Vector2(cx + cw * 0.35, y_p + cw * 0.30),
		Vector2(cx + cw, y_p),
		Vector2(cx + size.x * 0.46, y_g),
		Vector2(size.x + 4.0, size.y + 4.0)])
	draw_colored_polygon(vol, Color(0.015, 0.01, 0.03))
	# eruption envelope: burst early in each 6.5 s cycle, then quiet
	var cyc: float = fmod(now, 6.5)
	var I: float = 0.30 + 0.70 * pow(clampf(1.0 - cyc / 2.4, 0.0, 1.0), 1.8)
	I *= 0.85 + 0.15 * sin(now * 11.0) + 0.08 * sin(now * 23.0 + 1.0)
	# crater glow
	for k in 5:
		draw_circle(Vector2(cx, y_p), cw * (0.8 + float(k) * 0.75) * (0.7 + 0.5 * I), Color(1.0, 0.45, 0.1, 0.05 + 0.05 * I))
	draw_circle(Vector2(cx, y_p + cw * 0.1), cw * 0.5, Color(1.0, 0.75, 0.3, 0.35 + 0.3 * I))
	# molten streams down the flanks (flickering)
	var dirs := [-1.0, 1.0, 0.5]
	for s in 3:
		var d: float = dirs[s]
		var pts := PackedVector2Array()
		for k in 13:
			var t: float = float(k) / 12.0
			var sxp: float = cx + d * (cw * 0.45 + t * size.x * 0.085) + sin(t * 9.0 + s * 2.1 + now * 0.7) * cw * 0.18
			var syp: float = lerp(y_p + cw * 0.2, y_g + size.y * 0.02, t)
			pts.append(Vector2(sxp, syp))
		var sa: float = 0.25 + 0.35 * I * (0.6 + 0.4 * sin(now * 5.0 + s * 1.7))
		draw_polyline(pts, Color(1.0, 0.42, 0.08, sa), maxf(1.5, size.y * 0.0035))
		draw_polyline(pts, Color(1.0, 0.8, 0.3, sa * 0.7), maxf(1.0, size.y * 0.0015))
	# lava blobs — ballistic, respawn dead ones first
	var g: float = size.y * 0.55
	for i in LAVA_N:
		if _llife[i] < 0.0:
			_lx[i] = cx + _rng.randf_range(-cw * 0.5, cw * 0.5)
			_ly[i] = y_p
			var sp: float = size.y * _rng.randf_range(0.35, 0.75) * (0.5 + 0.6 * I)
			var an: float = -PI * 0.5 + _rng.randf_range(-0.7, 0.7)
			_lvx[i] = cos(an) * sp * _rng.randf_range(0.4, 0.9)
			_lvy[i] = sin(an) * sp
			_llife[i] = 0.0
			_lmax[i] = _rng.randf_range(1.6, 3.2)
	for i in LAVA_N:
		if _llife[i] < 0.0:
			continue
		_llife[i] += delta
		if _llife[i] >= _lmax[i]:
			_llife[i] = -1.0
			continue
		_lvy[i] += g * delta
		_lx[i] += _lvx[i] * delta
		_ly[i] += _lvy[i] * delta
		if _ly[i] > y_g + size.y * 0.12 and _lvy[i] > 0.0:
			_llife[i] = -1.0
			continue
		var lf2: float = _llife[i] / _lmax[i]
		var rr: float = size.y * 0.005 * (1.0 + 1.6 * (1.0 - lf2))
		var col: Color = Color(1.0, lerpf(0.92, 0.30, lf2), lerpf(0.55, 0.05, lf2))
		draw_circle(Vector2(_lx[i], _ly[i]), rr * 2.8, Color(col.r, col.g, col.b, 0.16 * (1.0 - lf2) + 0.04))
		draw_circle(Vector2(_lx[i], _ly[i]), rr, Color(col.r, col.g, col.b, 0.95))