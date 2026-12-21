extends "res://scripts/module_base.gd"
## Mike's So-Called Life -- a newspaper strip redrawn forever: three procedural
## panels (stick figures, speech bubbles, backgrounds) crossfading every few
## seconds under the masthead.

const STRIP_LEN := 6.0
const RECTS: Array[Rect2] = [
	Rect2(0.04, 0.18, 0.28, 0.52),
	Rect2(0.36, 0.18, 0.28, 0.52),
	Rect2(0.68, 0.18, 0.28, 0.52),
]

var _font: Font = null
var _dots: PackedVector2Array = PackedVector2Array()
var _idx: int = -1
var _cur: Array[Dictionary] = []
var _prev: Array[Dictionary] = []

func _ready() -> void:
	_font = ThemeDB.fallback_font
	var r := RandomNumberGenerator.new()
	r.seed = 0xD075
	for i in 120:
		_dots.append(Vector2(r.randf(), r.randf()))

static func _circle_pts(c: Vector2, r: float, n: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in n:
		var a: float = float(k) * TAU / float(maxi(n, 3))
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	pts.append(pts[0])
	return pts

func _build(idx: int) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = idx * 7919 + 101
	var out: Array[Dictionary] = []
	for p in 3:
		var figs: Array = []
		var nf: int = rng.randi_range(1, 3)
		for f in nf:
			figs.append({
				"u": rng.randf_range(0.15, 0.8),
				"v": rng.randf_range(0.72, 0.86),
				"h": rng.randf_range(0.3, 0.5),
				"a1": rng.randf_range(-2.4, 0.4),
				"a2": rng.randf_range(-2.4, 0.4),
				"l1": rng.randf_range(0.4, 2.6),
				"l2": rng.randf_range(0.4, 2.6),
			})
		var pd: Dictionary = {
			"figs": figs,
			"decor": rng.randi_range(0, 3),
			"has_bubble": rng.randf() < 0.85 and nf >= 1,
		}
		if pd["has_bubble"]:
			var f0: Dictionary = figs[0]
			pd["bubble"] = {
				"bu": clampf(f0["u"] + rng.randf_range(-0.1, 0.15), 0.1, 0.85),
				"bv": clampf(f0["v"] - f0["h"] - 0.22, 0.05, 0.8),
				"bw": rng.randf_range(0.3, 0.55),
				"bh": rng.randf_range(0.12, 0.2),
				"lines": rng.randi_range(1, 3),
			}
		out.append(pd)
	return out

func _figure(fd: Dictionary, rs: Rect2, a: float) -> void:
	var u: float = fd["u"]
	var v: float = fd["v"]
	var h: float = fd["h"]
	var hh: float = h * rs.size.y
	var foot: Vector2 = rs.position + Vector2(u * rs.size.x, v * rs.size.y)
	var head_r: float = maxf(hh * 0.16, 2.0)
	var head_c: Vector2 = foot - Vector2(0, hh - head_r)
	var chest: Vector2 = head_c + Vector2(0, head_r)
	var hip: Vector2 = foot - Vector2(0, hh * 0.45)
	var ink := Color(0.08, 0.08, 0.1, a)
	var lw: float = maxf(rs.size.y * 0.006, 1.0)
	draw_colored_polygon(_circle_pts(head_c, head_r, 10), Color(1, 1, 1, a))
	draw_polyline(_circle_pts(head_c, head_r, 10), ink, lw)
	draw_line(chest, hip, ink, lw)
	var sh: Vector2 = chest
	var a1: float = fd["a1"]
	var a2: float = fd["a2"]
	draw_line(sh, sh + Vector2(cos(a1), sin(a1)) * hh * 0.32, ink, lw)
	draw_line(sh, sh + Vector2(cos(a2), sin(a2)) * hh * 0.32, ink, lw)
	var l1: float = fd["l1"]
	var l2: float = fd["l2"]
	draw_line(hip, hip + Vector2(sin(l1), abs(cos(l1))) * hh * 0.45, ink, lw)
	draw_line(hip, hip + Vector2(sin(l2), abs(cos(l2))) * hh * 0.45, ink, lw)

func _panel(pd: Dictionary, rc: Rect2, a: float) -> void:
	draw_rect(rc, Color(1, 1, 1, 0.95 * a))
	draw_rect(rc, Color(0.05, 0.05, 0.08, a), false, 2.0)
	# decor first (behind figures)
	var d: int = pd["decor"]
	if d == 0:
		var hb2 := Rect2(rc.position + Vector2(0.55, 0.35) * rc.size, Vector2(0.3, 0.3) * rc.size)
		draw_rect(hb2, Color(0.75, 0.6, 0.45, a))
		var roof := PackedVector2Array([hb2.position, Vector2(hb2.end.x, hb2.position.y),
			Vector2((hb2.position.x + hb2.end.x) * 0.5, hb2.position.y - rc.size.y * 0.12)])
		draw_colored_polygon(roof, Color(0.5, 0.25, 0.2, a))
	elif d == 1:
		var tr := Rect2(rc.position + Vector2(0.7, 0.5) * rc.size, Vector2(0.04, 0.2) * rc.size)
		draw_rect(tr, Color(0.45, 0.3, 0.2, a))
		draw_colored_polygon(_circle_pts(tr.position + Vector2(tr.size.x * 0.5, -tr.size.y * 0.5),
			rc.size.y * 0.12, 10), Color(0.3, 0.55, 0.3, a))
	elif d == 2:
		var sc: Vector2 = rc.position + Vector2(0.85, 0.15) * rc.size
		var sr: float = rc.size.y * 0.08
		draw_colored_polygon(_circle_pts(sc, sr, 10), Color(0.98, 0.8, 0.2, a))
		for k in 8:
			var ra: float = float(k) * TAU / 8.0
			draw_line(sc + Vector2(cos(ra), sin(ra)) * sr * 1.3, sc + Vector2(cos(ra), sin(ra)) * sr * 1.8,
				Color(0.98, 0.8, 0.2, a), 1.5)
	else:
		var cb := Rect2(rc.position + Vector2(0.55, 0.62) * rc.size, Vector2(0.35, 0.1) * rc.size)
		draw_rect(cb, Color(0.5, 0.35, 0.55, a))
		draw_rect(Rect2(cb.position + Vector2(0.02, -0.06) * rc.size, Vector2(0.31, 0.08) * rc.size),
			Color(0.6, 0.42, 0.65, a))
	# figures
	var figs: Array = pd["figs"]
	for f in figs.size():
		_figure(figs[f], rc, a)
	# speech bubble over first figure
	if pd["has_bubble"]:
		var b: Dictionary = pd["bubble"]
		var bu: float = b["bu"]
		var bv: float = b["bv"]
		var bw: float = b["bw"]
		var bh: float = b["bh"]
		var ctr: Vector2 = rc.position + Vector2(bu * rc.size.x, bv * rc.size.y)
		var rx: float = bw * rc.size.x * 0.5
		var ry: float = bh * rc.size.y * 0.5
		draw_colored_polygon(_circle_pts(ctr, 1.0, 3), Color(1, 1, 1, a))
		var ell := PackedVector2Array()
		for k in 12:
			var ea: float = float(k) * TAU / 12.0
			ell.append(ctr + Vector2(cos(ea) * rx, sin(ea) * ry))
		ell.append(ell[0])
		draw_colored_polygon(ell, Color(1, 1, 1, a))
		draw_polyline(ell, Color(0.05, 0.05, 0.08, a), 1.5)
		var f0: Dictionary = figs[0]
		var hc: Vector2 = rc.position + Vector2(f0["u"] * rc.size.x, (f0["v"] - f0["h"]) * rc.size.y)
		draw_colored_polygon(PackedVector2Array([
			ctr + Vector2(-rx * 0.2, ry * 0.9), ctr + Vector2(rx * 0.15, ry * 0.9),
			hc + Vector2(0, -maxf(rc.size.y * 0.5 * f0["h"], 2.0))]), Color(1, 1, 1, a))
		var lines: int = b["lines"]
		for k in lines:
			draw_rect(Rect2(ctr + Vector2(-rx * 0.6, -ry * 0.5 + float(k) * ry * 0.45),
				Vector2(rx * (1.2 - 0.25 * float(k)), ry * 0.16)), Color(0.55, 0.55, 0.6, a * 0.8))

func _draw_set(panels: Array[Dictionary], alpha: float) -> void:
	var s := _last_s
	for i in mini(panels.size(), RECTS.size()):
		_panel(panels[i], Rect2(RECTS[i].position * s, RECTS[i].size * s), alpha)

var _last_s := Vector2.ONE

func _frame(now: float, _delta: float, size: Vector2) -> void:
	var s := Vector2(maxf(size.x, 1.0), maxf(size.y, 1.0))
	_last_s = s
	draw_rect(Rect2(Vector2.ZERO, s), Color(0.96, 0.95, 0.9))
	for i in _dots.size():
		draw_circle(_dots[i] * s, 1.0, Color(0.5, 0.5, 0.5, 0.06))
	if _font != null:
		draw_string(_font, Vector2(0, s.y * 0.09), "MIKE'S SO-CALLED LIFE", HORIZONTAL_ALIGNMENT_CENTER,
			int(s.x), int(clampf(s.y * 0.045, 12.0, 90.0)), Color(0.1, 0.1, 0.12))
	var idx: int = floori(now / STRIP_LEN)
	if idx != _idx:
		_prev = _cur
		_cur = _build(idx)
		_idx = idx
	var age: float = now - float(idx) * STRIP_LEN
	var f: float = clampf(age / 0.8, 0.0, 1.0)
	if not _prev.is_empty() and f < 1.0:
		_draw_set(_prev, 1.0 - f)
	if not _cur.is_empty():
		_draw_set(_cur, f)
	# caption bar under the strip
	var cbar := Rect2(s * Vector2(0.04, 0.76), s * Vector2(0.92, 0.05))
	draw_rect(cbar, Color(0.88, 0.86, 0.8))
	draw_rect(Rect2(cbar.position + s * Vector2(0.01, 0.015), s * Vector2(0.5, 0.018)),
		Color(0.45, 0.45, 0.5, 0.6))
	draw_rect(Rect2(cbar.position + s * Vector2(0.01, 0.028), s * Vector2(0.35, 0.014)),
		Color(0.45, 0.45, 0.5, 0.4))
