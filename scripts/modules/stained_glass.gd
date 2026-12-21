extends Node2D
## Stained Glass — cathedral lancet window whose panes light up in sequence.

const CYCLE := 9.0
const PALETTE: Array[Color] = [
	Color(0.75, 0.12, 0.18), Color(0.15, 0.30, 0.75), Color(0.10, 0.55, 0.30),
	Color(0.90, 0.65, 0.15), Color(0.50, 0.20, 0.70), Color(0.85, 0.35, 0.55),
	Color(0.20, 0.60, 0.65),
]
var _t := 0.0
var _sz := Vector2.ZERO
var _geom_s := Vector2.ZERO
var _panels: Array[Dictionary] = []
var _sil := PackedVector2Array()
var _x0 := 0.0
var _x1 := 0.0
var _sy := 0.0
var _by := 0.0
var _w := 1.0
var _cl := Vector2.ZERO
var _cr := Vector2.ZERO

func _process(delta: float) -> void:
	_t += clampf(delta, 0.0, 0.1)
	var s := get_viewport_rect().size
	if s.x < 2.0 or s.y < 2.0:
		return
	if _geom_s != s:
		_build(s)
	_sz = s
	queue_redraw()

func _build(s: Vector2) -> void:
	_geom_s = s
	_panels.clear()
	var m := minf(s.x, s.y) * 0.06
	_by = s.y - m
	var avail := maxf(s.y - 2.0 * m, 10.0)
	var rect_h := avail * 0.66
	_sy = _by - rect_h
	var w := minf(s.x * 0.55, maxf((avail - rect_h) / 0.866, 10.0))
	w = maxf(w, 10.0)
	_w = w
	_x0 = (s.x - w) * 0.5
	_x1 = _x0 + w
	_cl = Vector2(_x0, _sy)
	_cr = Vector2(_x1, _sy)
	var apex_y := _sy - w * 0.866
	# Silhouette: bottom-left up, right-centred arc to apex, left-centred arc down, close.
	var sil := PackedVector2Array()
	sil.append(Vector2(_x0, _by))
	sil.append(Vector2(_x0, _sy))
	for i in range(13):
		var a := PI + (-PI / 6.0) * float(i) / 12.0
		sil.append(_cr + Vector2(cos(a), sin(a)) * w)
	for i in range(13):
		var a2 := PI / 3.0 - (PI / 3.0) * float(i) / 12.0
		sil.append(_cl + Vector2(cos(a2), sin(a2)) * w)
	sil.append(Vector2(_x1, _by))
	sil.append(Vector2(_x0, _by))
	_sil = sil
	var rng := RandomNumberGenerator.new()
	rng.seed = 4823
	var cols := 6
	var cw := w / float(cols)
	var rows := maxi(4, int((_by - apex_y) / maxf(cw, 1.0)))
	var chh := (_by - apex_y) / float(rows)
	var verts: Array[Vector2] = []
	for r in range(rows + 1):
		for c in range(cols + 1):
			var jx := rng.randf_range(-0.35, 0.35) * cw
			var jy := rng.randf_range(-0.35, 0.35) * chh
			if r == 0 or r == rows or c == 0 or c == cols:
				jx *= 0.5
				jy *= 0.5
			verts.append(Vector2(_x0 + float(c) * cw + jx, apex_y + float(r) * chh + jy))
	for r in range(rows):
		for c in range(cols):
			var q := PackedVector2Array([
				verts[r * (cols + 1) + c],
				verts[r * (cols + 1) + c + 1],
				verts[(r + 1) * (cols + 1) + c + 1],
				verts[(r + 1) * (cols + 1) + c]])
			var ok := true
			for v in q:
				if not _inside(v):
					ok = false
					break
			if not ok:
				continue
			var pts := q
			pts.append(q[0])
			_panels.append({"pts": pts,
				"col": PALETTE[rng.randi_range(0, PALETTE.size() - 1)],
				"delay": fmod(float(c) * 0.17 + float(r) * 0.11, 1.0)})

func _inside(p: Vector2) -> bool:
	if p.y >= _sy and p.y <= _by:
		return p.x >= _x0 and p.x <= _x1
	if p.y < _sy:
		return p.distance_to(_cl) <= _w and p.distance_to(_cr) <= _w
	return false

func _draw() -> void:
	if _sz.x < 2.0 or _sz.y < 2.0 or _sil.size() < 3:
		return
	draw_rect(Rect2(Vector2.ZERO, _sz), Color(0.03, 0.03, 0.05), true)
	draw_colored_polygon(_sil, Color(0.09, 0.09, 0.13))
	for pd in _panels:
		var ph := fmod(_t - float(pd["delay"]) * CYCLE, CYCLE)
		var att := smoothstep(0.0, 0.5, ph)
		var dec := 1.0 - smoothstep(CYCLE * 0.45, CYCLE * 0.95, ph)
		var e := clampf(att * dec, 0.0, 1.0)
		var base: Color = pd["col"]
		var cc := base.lerp(Color(1.0, 1.0, 1.0), 0.45 * e)
		var alpha := 0.30 + 0.68 * e
		var pts: PackedVector2Array = pd["pts"]
		draw_colored_polygon(pts, Color(cc.r, cc.g, cc.b, alpha))
		draw_polyline(pts, Color(0.04, 0.04, 0.06, 0.9), 2.0)
