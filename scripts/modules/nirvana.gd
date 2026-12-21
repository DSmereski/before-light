extends "res://scripts/module_base.gd"
## Nirvana — slowly rotating psychedelic mandala blooms: concentric counter-
## spinning petal rings with cycling hues, one large bloom plus two drifting
## smaller ones. Pure function of time; no per-frame randomness.

const LAYERS := 5
const PETALS := 12
const BG := Color(0.04, 0.02, 0.09)


func _frame(now: float, _delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), BG)
	var c0: Vector2 = size * 0.5
	var r_main: float = minf(size.x, size.y) * 0.42
	# slow rainbow aura behind the main bloom
	for ring in 3:
		var aura_hue: float = fmod(now * 0.03 + float(ring) * 0.12, 1.0)
		draw_circle(c0, r_main * (1.12 + float(ring) * 0.10),
				Color.from_hsv(aura_hue, 0.7, 0.5, 0.10))
	_draw_bloom(c0, r_main, now * 0.5, 0.0)
	# two smaller satellite blooms drifting on lissajous paths
	var c1: Vector2 = Vector2(size.x * (0.5 + 0.33 * sin(now * 0.07)),
			size.y * (0.5 + 0.30 * sin(now * 0.053 + 1.3)))
	_draw_bloom(c1, minf(size.x, size.y) * 0.15, now * 0.8 + 2.1, 0.35)
	var c2: Vector2 = Vector2(size.x * (0.5 + 0.31 * cos(now * 0.045 + 4.0)),
			size.y * (0.5 + 0.32 * sin(now * 0.061 + 2.6)))
	_draw_bloom(c2, minf(size.x, size.y) * 0.13, -now * 0.65 + 4.4, 0.62)


func _draw_bloom(center: Vector2, radius: float, t: float, hue_off: float) -> void:
	if radius <= 1.0:
		return
	for layer in LAYERS:
		var lf: float = float(layer + 1) / float(LAYERS)
		var rr: float = radius * lf * (1.0 + 0.05 * sin(t * 1.7 + float(layer)))
		var spin: float = t * (0.25 + 0.08 * float(layer))
		if layer % 2 == 1:
			spin = -spin
		var spread: float = TAU / float(PETALS) * 0.5
		for i in PETALS:
			var ang: float = spin + TAU * float(i) / float(PETALS)
			var hue: float = fmod(hue_off + float(i) / float(PETALS) + float(layer) * 0.17 + t * 0.04, 1.0)
			var col: Color = Color.from_hsv(hue, 0.85, 0.9, 0.85)
			var tip: Vector2 = center + Vector2(cos(ang), sin(ang)) * rr
			var bl: Vector2 = center + Vector2(cos(ang + spread), sin(ang + spread)) * rr * 0.55
			var br: Vector2 = center + Vector2(cos(ang - spread), sin(ang - spread)) * rr * 0.55
			var base: Vector2 = center + Vector2(cos(ang), sin(ang)) * rr * 0.16
			draw_colored_polygon(PackedVector2Array([base, bl, tip, br]), col)
	# hot core
	var core_hue: float = fmod(t * 0.07 + hue_off, 1.0)
	var core_r: float = radius * 0.10 * (1.0 + 0.15 * sin(t * 2.2))
	draw_circle(center, core_r * 1.6, Color.from_hsv(core_hue, 0.5, 1.0, 0.35))
	draw_circle(center, core_r, Color.from_hsv(core_hue, 0.25, 1.0, 0.95))
