extends "res://scripts/module_base.gd"
## Lava Lamp — slow blobs rise and sink inside a tall centered glass; gooey merges via bridges.

const N := 7
const TAU2 := TAU
const METAL := Color(0.42, 0.42, 0.48)
const METAL_HI := Color(0.62, 0.62, 0.68)
const GLASS_EDGE := Color(0.75, 0.78, 0.85, 0.55)
const BG_TOP := Color(0.02, 0.02, 0.04)
const BG_BOT := Color(0.06, 0.04, 0.08)

var _rng := RandomNumberGenerator.new()
var _ph: Array[float] = []
var _per: Array[float] = []
var _siz: Array[float] = []
var _hue: Array[float] = []
var _px: Array[float] = []
var _py: Array[float] = []
var _pr: Array[float] = []

func _ready() -> void:
	_rng.seed = 0x5A1A
	for i in N:
		_ph.append(_rng.randf_range(0.0, TAU2))
		_per.append(_rng.randf_range(9.0, 17.0))
		_siz.append(_rng.randf_range(0.10, 0.20))
		_hue.append(_rng.randf_range(0.02, 0.11))
		_px.append(0.0)
		_py.append(0.0)
		_pr.append(0.0)

func _hw(t: float, w: float) -> float:
	if t < 0.75:
		return w * (0.22 + 0.78 * pow(clampf(t / 0.75, 0.0, 1.0), 1.6))
	return w * lerpf(1.0, 0.6, clampf((t - 0.75) / 0.25, 0.0, 1.0))

func _glow_poly(cx: float, top: float, bot: float, hwf: float, inset: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for k in 17:
		var t: float = float(k) / 16.0
		pts.append(Vector2(cx - _hw(t, hwf) * inset, lerp(top, bot, t)))
	for k in 17:
		var t2: float = 1.0 - float(k) / 16.0
		pts.append(Vector2(cx + _hw(t2, hwf) * inset, lerp(top, bot, t2)))
	draw_colored_polygon(pts, col)

func _frame(now: float, delta: float, size: Vector2) -> void:
	if size.y <= 0.0 or size.x <= 0.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), BG_TOP, true)
	draw_rect(Rect2(0, size.y * 0.5, size.x, size.y * 0.5), BG_BOT, true)
	var w: float = minf(size.x * 0.14, size.y * 0.30)
	var cx: float = size.x * 0.5
	var y_top: float = size.y * 0.10
	var y_bot: float = size.y * 0.86
	var cap_h: float = size.y * 0.05
	var hw0: float = _hw(0.0, w)
	var cap_pts := PackedVector2Array([
		Vector2(cx - hw0 * 0.62, y_top - cap_h), Vector2(cx + hw0 * 0.62, y_top - cap_h),
		Vector2(cx + hw0, y_top), Vector2(cx - hw0, y_top)])
	draw_colored_polygon(cap_pts, METAL)
	var base_pts := PackedVector2Array([
		Vector2(cx - w, y_bot), Vector2(cx + w, y_bot),
		Vector2(cx + w * 1.35, size.y * 0.965), Vector2(cx - w * 1.35, size.y * 0.965)])
	draw_colored_polygon(base_pts, METAL)
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx - w * 0.5, y_bot), Vector2(cx + w * 0.2, y_bot),
		Vector2(cx + w * 0.55, size.y * 0.965), Vector2(cx - w * 0.9, size.y * 0.965)]),
		Color(METAL_HI, 0.5))
	var bottle := PackedVector2Array()
	for k in 17:
		var t: float = float(k) / 16.0
		bottle.append(Vector2(cx - _hw(t, w), lerp(y_top, y_bot, t)))
	for k in 17:
		var t2: float = 1.0 - float(k) / 16.0
		bottle.append(Vector2(cx + _hw(t2, w), lerp(y_top, y_bot, t2)))
	draw_colored_polygon(bottle, Color(0.35, 0.18, 0.10, 0.35))
	_glow_poly(cx, y_top, y_bot, w, 0.8, Color(1.0, 0.35, 0.12, 0.08))
	for i in N:
		var u: float = 0.5 + 0.5 * sin(TAU2 * now / _per[i] + _ph[i])
		var y01: float = 0.05 + 0.9 * (u * u * (3.0 - 2.0 * u))
		var hwa: float = _hw(y01, w)
		var r: float = w * _siz[i] * (0.8 + 0.2 * sin(TAU2 * now / (_per[i] * 1.37) + _ph[i] * 3.3))
		var xoff: float = 0.5 * hwa * sin(TAU2 * now / (_per[i] * 0.63) + _ph[i] * 2.1)
		xoff = clampf(xoff, -maxf(hwa - r * 0.5, 0.0), maxf(hwa - r * 0.5, 0.0))
		_px[i] = cx + xoff
		_py[i] = lerp(y_top, y_bot, y01)
		_pr[i] = r
	for i in N:
		for j in i:
			var dx: float = _px[i] - _px[j]
			var dy: float = _py[i] - _py[j]
			var d: float = sqrt(dx * dx + dy * dy)
			var lim: float = (_pr[i] + _pr[j]) * 1.15
			if d >= lim or d < 0.001:
				continue
			var rm: float = minf(_pr[i], _pr[j]) * 0.5 * (1.0 - d / lim)
			if rm <= 0.5:
				continue
			var gc: Color = Color.from_hsv(_hue[i], 0.85, 0.95, 0.5)
			for s in 3:
				var f: float = float(s + 1) / 4.0
				draw_circle(Vector2(lerpf(_px[j], _px[i], f), lerpf(_py[j], _py[i], f)),
					rm, gc)
	for i in N:
		var col: Color = Color.from_hsv(_hue[i], 0.85, 0.95, 0.92)
		draw_circle(Vector2(_px[i], _py[i]), _pr[i] * 1.5, Color(col, 0.12))
		draw_circle(Vector2(_px[i], _py[i]), _pr[i], col)
		draw_circle(Vector2(_px[i] - _pr[i] * 0.25, _py[i] - _pr[i] * 0.3),
			_pr[i] * 0.3, Color(1, 1, 1, 0.18))
	var bclosed := bottle
	bclosed.append(bottle[0])
	draw_polyline(bclosed, GLASS_EDGE, maxf(2.0, size.y * 0.003))
	draw_polyline(PackedVector2Array([bottle[2], bottle[5], bottle[9]]),
		Color(1, 1, 1, 0.22), maxf(1.5, size.y * 0.004))
