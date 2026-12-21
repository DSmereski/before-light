extends "res://scripts/module_base.gd"
## Lunatic Fringe — a spinning radial mandala: three counter-rotating layers
## of wavy rainbow strands around a pulsing core, ringed by a traveling fringe.

const SEG := 9

var _rng := RandomNumberGenerator.new()
var _jit: Array[float] = []

func _ready() -> void:
	_rng.seed = 0x14E7
	for i in 256:
		_jit.append(_rng.randf_range(0.0, TAU))

func _frame(now: float, delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.015, 0.01, 0.035), true)
	var c := size * 0.5
	var m: float = minf(size.x, size.y)
	var breath: float = 1.0 + 0.045 * sin(now * 0.5)
	# faint background rays for depth
	for k in 20:
		var a0: float = TAU * float(k) / 20.0 + now * 0.03
		var r1: float = m * 0.75 * breath
		draw_colored_polygon(PackedVector2Array([
			c, c + Vector2(cos(a0 - 0.05), sin(a0 - 0.05)) * r1,
			c + Vector2(cos(a0 + 0.05), sin(a0 + 0.05)) * r1]), Color(0.35, 0.2, 0.6, 0.035))
	# three counter-rotating strand layers
	var layers := [[48, 0.22, 0], [64, -0.16, 1], [80, 0.11, 2]]
	for li in layers.size():
		var L: Array = layers[li]
		var count: int = int(L[0])
		var spd: float = float(L[1])
		var layer: int = int(L[2])
		var rot: float = now * spd + _jit[layer] * 0.5
		var r_in: float = m * 0.085 * breath
		var r_out: float = m * (0.30 + 0.06 * float(layer)) * breath
		var width: float = maxf(1.4, size.y * 0.0035)
		for k in count:
			var a: float = rot + TAU * float(k) / float(count)
			var hue: float = fposmod(now * 0.07 + float(k) / float(count) * 0.6 + float(layer) * 0.18, 1.0)
			var pts := PackedVector2Array()
			for s in SEG + 1:
				var t: float = float(s) / float(SEG)
				var rr: float = lerpf(r_in, r_out, t) * (1.0 + 0.06 * sin(now * 2.2 + t * 5.0 + k * 0.37))
				var da: float = sin(now * 2.8 + t * 6.5 + k * 0.9 + _jit[k % _jit.size()]) * 0.14 * t
				pts.append(c + Vector2(cos(a + da), sin(a + da)) * rr)
			draw_polyline(pts, Color.from_hsv(hue, 0.85, 1.0, 0.8), width)
			draw_circle(pts[SEG], width * 1.6, Color.from_hsv(hue, 0.5, 1.0, 0.9))
	# outer traveling fringe ring
	var fr_n := 96
	var fr_r: float = m * 0.44 * breath
	for k in fr_n:
		var a2: float = TAU * float(k) / float(fr_n) - now * 0.05
		var wave: float = 0.5 + 0.5 * sin(now * 2.0 - float(k) * 0.33)
		var ln: float = m * (0.045 + 0.075 * wave)
		var hue2: float = fposmod(now * 0.07 + float(k) / float(fr_n), 1.0)
		var dir := Vector2(cos(a2), sin(a2))
		draw_line(c + dir * fr_r, c + dir * (fr_r + ln), Color.from_hsv(hue2, 0.9, 1.0, 0.75), maxf(1.2, size.y * 0.003))
		draw_circle(c + dir * (fr_r + ln), maxf(1.5, size.y * 0.004), Color.from_hsv(hue2, 0.4, 1.0, 0.9))
	# pulsing core
	var pulse: float = 0.8 + 0.2 * sin(now * 2.6)
	draw_circle(c, m * 0.075 * breath * pulse, Color(1.0, 0.9, 1.0, 0.10))
	draw_circle(c, m * 0.05 * breath * pulse, Color(1.0, 0.85, 0.95, 0.25))
	draw_circle(c, m * 0.028 * breath * pulse, Color(1.0, 1.0, 1.0, 0.9))