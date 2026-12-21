extends "res://scripts/module_base.gd"
## Frankenscreen — a mad-science monitor of stitched-together panels; lightning
## arcs across it every few seconds, flashing the seams and loose hardware.

@export var params := {"flash_period": 3.0, "panel_cols": 3, "sparks": 12}

const MAX_SPARKS := 24
const BOLT_SEGS := 14

var _rng := RandomNumberGenerator.new()
var _sx: Array[float] = []
var _sy: Array[float] = []
var _sph: Array[float] = []

func _ready() -> void:
	_rng.seed = 0xB017
	for i in MAX_SPARKS:
		_sx.append(_rng.randf())
		_sy.append(_rng.randf())
		_sph.append(_rng.randf_range(0.0, TAU))

func _frame(now: float, delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var period: float = clampf(float(params.get("flash_period", 3.0)), 1.0, 8.0)
	var cols: int = clampi(int(params.get("panel_cols", 3)), 1, 6)
	var sparks: int = clampi(int(params.get("sparks", 12)), 0, MAX_SPARKS)
	# phosphor-dark lab background
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.035, 0.03), true)
	var rows := 2
	var pad := Vector2(size.x * 0.04, size.y * 0.06)
	var pw: float = (size.x - pad.x * 2.0) / float(cols)
	var phh: float = (size.y - pad.y * 2.0) / float(rows)
	# flash envelope for this cycle (bolt lives the first 0.4s)
	var cyc: int = int(now / period)
	var t_in: float = fposmod(now, period)
	var flash := 0.0
	if t_in < 0.4:
		flash = pow(1.0 - t_in / 0.4, 2.0) * (0.6 + 0.4 * sin(now * 90.0))
	# stitched panels with seam stitches
	for r in rows:
		for cc in cols:
			var pr := Rect2(pad.x + pw * float(cc), pad.y + phh * float(r), pw * 0.94, phh * 0.9)
			var seam := Color(0.2, 0.75, 0.5, 0.35 + flash * 0.65)
			draw_rect(pr, Color(0.03, 0.06, 0.05, 1.0), true)
			draw_rect(pr, seam, false, maxf(1.5, size.y * 0.002))
			var n_st: int = maxi(2, int(pr.size.x / (size.y * 0.03)))
			for k in range(n_st + 1):
				var sxp: float = pr.position.x + pr.size.x * float(k) / float(n_st + 1)
				draw_line(Vector2(sxp, pr.position.y - size.y * 0.006), Vector2(sxp, pr.position.y + size.y * 0.006), seam, maxf(1.0, size.y * 0.0015))
				draw_line(Vector2(sxp, pr.end.y - size.y * 0.006), Vector2(sxp, pr.end.y + size.y * 0.006), seam, maxf(1.0, size.y * 0.0015))
	# lightning bolt (deterministic per cycle) with glow, branch, and wash
	if flash > 0.02:
		var br := RandomNumberGenerator.new()
		br.seed = 99173 + cyc * 7919
		var x0: float = br.randf_range(size.x * 0.15, size.x * 0.85)
		var y0 := -size.y * 0.02
		var x1: float = br.randf_range(size.x * 0.2, size.x * 0.8)
		var y1: float = size.y * br.randf_range(0.5, 0.9)
		var pts := PackedVector2Array()
		pts.append(Vector2(x0, y0))
		for k in range(1, BOLT_SEGS):
			var t: float = float(k) / float(BOLT_SEGS)
			pts.append(Vector2(lerpf(x0, x1, t) + br.randf_range(-1.0, 1.0) * size.x * 0.035, lerpf(y0, y1, t)))
		pts.append(Vector2(x1, y1))
		draw_polyline(pts, Color(0.6, 0.8, 1.0, flash * 0.25), maxf(4.0, size.y * 0.012))
		draw_polyline(pts, Color(0.9, 0.95, 1.0, flash), maxf(1.5, size.y * 0.003))
		if pts.size() > 6:
			var bi: int = 4 + cyc % 5
			var bpts := PackedVector2Array([pts[bi]])
			var ba: float = br.randf_range(-1.2, 1.2)
			for k in range(1, 6):
				ba += br.randf_range(-0.5, 0.5)
				bpts.append(bpts[k - 1] + Vector2(cos(ba), sin(ba)) * size.y * 0.05)
			draw_polyline(bpts, Color(0.7, 0.85, 1.0, flash * 0.7), maxf(1.0, size.y * 0.002))
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.7, 0.85, 1.0, flash * 0.1), true)
	# loose screws and bolts drifting over the screen
	for i in sparks:
		var cxp: float = fposmod(_sx[i] + sin(now * 0.1 + _sph[i]) * 0.02, 1.0) * size.x
		var cyp: float = fposmod(_sy[i] + cos(now * 0.08 + _sph[i]) * 0.02, 1.0) * size.y
		var rot: float = now * (0.3 + _sph[i] * 0.1)
		var rr: float = minf(size.x, size.y) * 0.012
		var hp := PackedVector2Array()
		for k in 7:
			var aa: float = rot + TAU * float(k % 6) / 6.0
			hp.append(Vector2(cxp, cyp) + Vector2(cos(aa), sin(aa)) * rr)
		draw_polyline(hp, Color(0.35, 0.8, 0.55, 0.3 + flash * 0.4), maxf(1.0, size.y * 0.0015))
	# scanlines for the CRT lab-monitor feel
	var step_px: float = maxf(3.0, size.y / 220.0)
	var sy2: float = 0.0
	while sy2 < size.y:
		draw_line(Vector2(0.0, sy2), Vector2(size.x, sy2), Color(0.0, 0.0, 0.0, 0.14), maxf(1.0, step_px * 0.4))
		sy2 += step_px
