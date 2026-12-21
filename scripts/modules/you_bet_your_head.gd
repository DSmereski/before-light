extends "res://scripts/module_base.gd"
## You Bet Your Head — M.C. Escher-style head silhouette filled with a shifting
## maze. A DFS maze is generated per head cell grid; only walls whose midpoint
## falls inside the head profile are drawn. Every PERIOD seconds a new maze
## crossfades in ("shifting"), and wall colors sweep as a hue wave.

const COLS := 16
const ROWS := 20
const PERIOD := 8.0
const HEAD: Array = [
	Vector2(0.56, 0.02), Vector2(0.74, 0.08), Vector2(0.86, 0.22), Vector2(0.91, 0.38),
	Vector2(0.90, 0.50), Vector2(0.96, 0.58), Vector2(0.86, 0.62), Vector2(0.88, 0.68),
	Vector2(0.80, 0.71), Vector2(0.82, 0.78), Vector2(0.72, 0.84), Vector2(0.60, 0.89),
	Vector2(0.46, 0.93), Vector2(0.30, 0.90), Vector2(0.18, 0.80), Vector2(0.10, 0.64),
	Vector2(0.06, 0.46), Vector2(0.10, 0.26), Vector2(0.24, 0.10), Vector2(0.40, 0.02),
]

var _cur_e: PackedByteArray = PackedByteArray()
var _cur_s: PackedByteArray = PackedByteArray()
var _nxt_e: PackedByteArray = PackedByteArray()
var _nxt_s: PackedByteArray = PackedByteArray()
var _gen_idx: int = -1
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 0xBEEF


func _frame(now: float, _delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.03, 0.09))
	var period_i: int = int(floorf(now / PERIOD))
	if period_i != _gen_idx:
		_gen_idx = period_i
		_cur_e = _nxt_e
		_cur_s = _nxt_s
		_rng.seed = (period_i * 2654435761) & 0xFFFFFFFF
		_next_maze(_nxt_e, _nxt_s)
	var f: float = minf(size.x, size.y)
	var ox: float = (size.x - f) * 0.5
	var poly := PackedVector2Array()
	for hp in HEAD:
		poly.append(Vector2(ox + hp.x * f, hp.y * f))
	var fade: float = clampf(fmod(now, PERIOD) / 1.2, 0.0, 1.0)
	# Head interior wash.
	draw_colored_polygon(poly, Color(0.10, 0.08, 0.22))
	# Old maze fading out while the new one fades in.
	_draw_maze(_cur_e, _cur_s, poly, f, ox, 1.0 - 0.55 * fade, now)
	if fade < 1.0:
		_draw_maze(_nxt_e, _nxt_s, poly, f, ox, 0.55 * fade, now)
	else:
		_draw_maze(_nxt_e, _nxt_s, poly, f, ox, 0.45, now)
	# Silhouette outline + eye.
	var closed := poly.duplicate()
	closed.append(poly[0])
	draw_polyline(closed, Color(0.95, 0.9, 0.75, 0.9), maxf(f * 0.004, 1.5))
	var eye := Vector2(ox + 0.66 * f, 0.40 * f)
	var blink: float = 1.0 if fmod(now, 5.0) < 4.4 else 0.15
	draw_circle(eye, f * 0.022, Color(0.98, 0.95, 0.85, 0.9))
	draw_circle(eye + Vector2(f * 0.006, 0.0), f * 0.009,
			Color(0.1, 0.08, 0.2, 0.9 * blink))


func _draw_maze(e: PackedByteArray, s: PackedByteArray, poly: PackedVector2Array,
		f: float, ox: float, alpha: float, now: float) -> void:
	if e.size() < COLS * ROWS:
		return
	var cw: float = f / float(COLS)
	var ch: float = f / float(ROWS)
	var wdt: float = maxf(f * 0.0022, 0.8)
	for r in ROWS:
		for c in COLS:
			var idx: int = r * COLS + c
			# East wall of cell (c, r).
			if e[idx] == 1:
				var p1 := Vector2(ox + float(c + 1) * cw, float(r) * ch)
				var p2 := Vector2(ox + float(c + 1) * cw, float(r + 1) * ch)
				if Geometry2D.is_point_in_polygon((p1 + p2) * 0.5, poly):
					draw_line(p1, p2, _wall(c, r, now, alpha), wdt)
			# South wall of cell (c, r).
			if s[idx] == 1:
				var q1 := Vector2(ox + float(c) * cw, float(r + 1) * ch)
				var q2 := Vector2(ox + float(c + 1) * cw, float(r + 1) * ch)
				if Geometry2D.is_point_in_polygon((q1 + q2) * 0.5, poly):
					draw_line(q1, q2, _wall(c, r, now, alpha), wdt)
	# Cell (COLS-1, r) east edge + row ROWS-1 south edge handled by defaults (all 1).


func _wall(c: int, r: int, now: float, alpha: float) -> Color:
	var d: float = sqrt(pow(float(c) - float(COLS) * 0.5, 2.0)
			+ pow(float(r) - float(ROWS) * 0.5, 2.0))
	var h: float = fmod(now * 0.05 + d * 0.06, 1.0)
	return Color.from_hsv(h, 0.7, 0.95, alpha)


func _next_maze(e: PackedByteArray, s: PackedByteArray) -> void:
	e.resize(COLS * ROWS)
	s.resize(COLS * ROWS)
	e.fill(1)
	s.fill(1)
	var visited: PackedByteArray = PackedByteArray()
	visited.resize(COLS * ROWS)
	var stack: Array = []
	stack.append(0)
	visited[0] = 1
	while not stack.is_empty():
		var cur: int = int(stack[stack.size() - 1])
		var cx: int = cur % COLS
		var cy: int = cur / COLS
		var nbrs: Array = []
		if cx > 0:
			nbrs.append([cur - 1, 0])   # west: our left wall is (cx-1)'s east wall
		if cx < COLS - 1:
			nbrs.append([cur + 1, 1])   # east: our east wall
		if cy > 0:
			nbrs.append([cur - COLS, 2])  # north: our top is above cell's south wall
		if cy < ROWS - 1:
			nbrs.append([cur + COLS, 3])  # south: our south wall
		var open_nbrs: Array = []
		for nb in nbrs:
			if visited[int(nb[0])] == 0:
				open_nbrs.append(nb)
		if open_nbrs.is_empty():
			stack.pop_back()
			continue
		var pick: Array = open_nbrs[_rng.randi_range(0, open_nbrs.size() - 1)]
		var nidx: int = int(pick[0])
		var dir: int = int(pick[1])
		match dir:
			0:
				e[nidx] = 0        # remove shared wall owned by neighbor's east
			1:
				e[cur] = 0
			2:
				s[nidx] = 0
			3:
				s[cur] = 0
		visited[nidx] = 1
		stack.append(nidx)
