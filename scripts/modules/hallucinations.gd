extends "res://scripts/module_base.gd"
## Hallucinations — a kaleidoscope: one wedge of orbiting lights mirrored around
## the center, hue-cycling and slowly spinning over breathing rings.

@export var params := {"sectors": 8, "spin": 0.2, "intensity": 1.0}

const ELEMENTS := 5
const TRAIL_SEGS := 5

func _frame(now: float, delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var sectors: int = clampi(int(params.get("sectors", 8)), 3, 16)
	var spin := float(params.get("spin", 0.2))
	var inten := clampf(float(params.get("intensity", 1.0)), 0.1, 2.0)
	var c := size * 0.5
	var mdim := minf(size.x, size.y)
	var wa: float = TAU / float(sectors)
	var hue0: float = fposmod(now * 0.03, 1.0)
	# background + breathing center glow
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.015, 0.01, 0.03), true)
	for k in range(6, 0, -1):
		draw_circle(c, mdim * 0.06 * k * (0.9 + 0.1 * sin(now * 0.7)), Color.from_hsv(hue0, 0.5, 0.5, 0.035))
	# breathing rings
	for k in 3:
		var rr: float = mdim * (0.2 + 0.22 * k) * (0.92 + 0.08 * sin(now * (0.5 + 0.2 * k) + k * 2.0))
		var ring := PackedVector2Array()
		for j in 49:
			var aa: float = TAU * float(j) / 48.0
			ring.append(c + Vector2(cos(aa), sin(aa)) * rr)
		draw_polyline(ring, Color.from_hsv(fposmod(hue0 + 0.15 * k, 1.0), 0.6, 0.9, 0.1 * inten), maxf(1.0, size.y * 0.002))
	# wedge elements, mirrored per sector (true kaleidoscope reflection)
	for k in ELEMENTS:
		var rk: float = mdim * (0.1 + 0.32 * float(k) / float(ELEMENTS)) * (0.75 + 0.25 * sin(now * (0.4 + 0.11 * k) + k * 2.1))
		var al: float = wa * (0.5 + 0.42 * sin(now * (0.3 + 0.07 * k) + k * 1.7))
		var sz: float = mdim * 0.011 * (1.0 + 0.5 * sin(now * 0.9 + k * 1.3))
		var hue := fposmod(hue0 + float(k) * 0.11, 1.0)
		var ea: float = inten * (0.45 + 0.35 * sin(now * 1.1 + k))
		for s in sectors:
			var base: float = s * wa + now * spin
			for m in 2:
				var ang: float = base + (wa - al if m == 1 else al)
				var p := c + Vector2(cos(ang), sin(ang)) * rk
				draw_circle(p, sz, Color.from_hsv(hue, 0.75, 1.0, ea))
				# short trail sweeping behind the dot
				var prev := p
				for j in range(1, TRAIL_SEGS + 1):
					var ta: float = ang - (float(j) / float(TRAIL_SEGS)) * wa * 0.3 * (1.0 if m == 0 else -1.0)
					var tp := c + Vector2(cos(ta), sin(ta)) * rk
					draw_line(prev, tp, Color.from_hsv(hue, 0.75, 1.0, ea * (1.0 - float(j) / float(TRAIL_SEGS + 1.0)) * 0.6), maxf(1.0, sz * 0.8))
					prev = tp
