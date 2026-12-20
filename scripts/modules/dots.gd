extends "res://scripts/module_base.gd"
## Dots — the pen-and-paper game played by two AI players: edges appear, boxes get owned.

const MOVE_T := 0.1
const END_PAUSE := 2.4
const BG := Color(0.04, 0.05, 0.08)
const P_COL: Array[Color] = [Color(0.20, 0.85, 1.0), Color(1.0, 0.45, 0.75)]

var _rng := RandomNumberGenerator.new()
var _round_start := -1.0
var _round_len := 0.0
var _cols := 0
var _rows := 0
var _ea: Array[Vector2i] = []
var _eb: Array[Vector2i] = []
var _mp: Array[int] = []
var _mt: Array[float] = []
var _box_rc: Array[Vector2i] = []
var _box_own: Array[int] = []
var _box_t: Array[float] = []

func _dot_px(r: int, c: int, size: Vector2) -> Vector2:
	var m: float = minf(size.x, size.y) * 0.06
	return Vector2(m + float(c) * (size.x - 2.0 * m) / float(_cols),
		m + float(r) * (size.y - 2.0 * m) / float(_rows))

func _build(now: float) -> void:
	_round_start = now
	_rng.seed = int(now * 1000.0)
	_cols = _rng.randi_range(5, 8)
	_rows = _rng.randi_range(3, 6)
	_ea.clear(); _eb.clear(); _mp.clear(); _mt.clear()
	_box_rc.clear(); _box_own.clear(); _box_t.clear()
	var nh: int = (_rows + 1) * _cols
	var nv: int = _rows * (_cols + 1)
	var cnt: Array[int] = []
	cnt.resize(_rows * _cols)
	var open_h: Array[int] = []
	for i in nh:
		open_h.append(i)
	var open_v: Array[int] = []
	for i in nv:
		open_v.append(i)
	var player := 0
	var t := 0.0
	while open_h.size() > 0 or open_v.size() > 0:
		var is_h: bool = true
		if open_h.size() == 0:
			is_h = false
		elif open_v.size() > 0:
			is_h = _rng.randi_range(0, 1) == 0
		var idx: int = 0
		var a := Vector2i.ZERO
		var b := Vector2i.ZERO
		var boxes := PackedInt32Array()
		if is_h:
			idx = _rng.randi_range(0, open_h.size() - 1)
			var ei: int = open_h[idx]
			open_h.remove_at(idx)
			var r: int = ei / _cols
			var c: int = ei % _cols
			a = Vector2i(r, c)
			b = Vector2i(r, c + 1)
			if r >= 1 and r - 1 < _rows:
				boxes.append((r - 1) * _cols + c)
			if r < _rows:
				boxes.append(r * _cols + c)
		else:
			idx = _rng.randi_range(0, open_v.size() - 1)
			var ej: int = open_v[idx]
			open_v.remove_at(idx)
			var r2: int = ej / (_cols + 1)
			var c2: int = ej % (_cols + 1)
			a = Vector2i(r2, c2)
			b = Vector2i(r2 + 1, c2)
			if c2 >= 1:
				boxes.append(r2 * _cols + c2 - 1)
			if c2 < _cols:
				boxes.append(r2 * _cols + c2)
		var captured := false
		for k in boxes.size():
			var bi: int = boxes[k]
			cnt[bi] += 1
			if cnt[bi] == 4:
				_box_rc.append(Vector2i(bi / _cols, bi % _cols))
				_box_own.append(player)
				_box_t.append(t)
				captured = true
		_ea.append(a); _eb.append(b); _mp.append(player); _mt.append(t)
		if not captured:
			player = 1 - player
		t += MOVE_T
	_round_len = t + END_PAUSE

func _frame(now: float, delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), BG, true)
	if _round_start < 0.0 or now >= _round_start + _round_len:
		_build(now)
	var e: float = now - _round_start
	var m: float = minf(size.x, size.y) * 0.06
	var cell: float = minf((size.x - 2.0 * m) / float(_cols), (size.y - 2.0 * m) / float(_rows))
	var lw: float = maxf(2.0, cell * 0.05)
	var dr: float = maxf(2.0, cell * 0.09)
	for k in _box_rc.size():
		var bt: float = _box_t[k]
		if bt > e:
			continue
		var rc: Vector2i = _box_rc[k]
		var ap: float = clampf((e - bt) / 0.4, 0.0, 1.0)
		var own: int = _box_own[k]
		var pts := PackedVector2Array([_dot_px(rc.x, rc.y, size), _dot_px(rc.x, rc.y + 1, size),
			_dot_px(rc.x + 1, rc.y + 1, size), _dot_px(rc.x + 1, rc.y, size)])
		draw_colored_polygon(pts, Color(P_COL[own], clampf(ap * 0.35, 0.0, 1.0)))
	for k in _ea.size():
		var mt: float = _mt[k]
		if mt > e:
			continue
		var va: Vector2i = _ea[k]
		var vb: Vector2i = _eb[k]
		var pa: Vector2 = _dot_px(va.x, va.y, size)
		var pb: Vector2 = _dot_px(vb.x, vb.y, size)
		var g: float = clampf((e - mt) / 0.25, 0.0, 1.0)
		var ecol: Color = P_COL[_mp[k]]
		draw_line(pa, pa.lerp(pb, g), ecol, lw)
	for r in _rows + 1:
		for c in _cols + 1:
			var ta: float = float(r + c) * 0.03
			var s: float = clampf((e - ta) / 0.15, 0.0, 1.0)
			if s <= 0.0:
				continue
			draw_circle(_dot_px(r, c, size), dr * s, Color(0.92, 0.94, 1.0, 0.9))
	var s0 := 0
	var s1 := 0
	for k in _box_own.size():
		if _box_t[k] <= e:
			if _box_own[k] == 0:
				s0 += 1
			else:
				s1 += 1
	var f: Font = ThemeDB.fallback_font
	var fs: int = int(clampf(size.y * 0.024, 12.0, 34.0))
	draw_string(f, Vector2(size.x * 0.02, size.y * 0.05), "P1 %d   P2 %d" % [s0, s1], -1,
		HORIZONTAL_ALIGNMENT_LEFT, fs, Color(0.8, 0.85, 1.0, 0.85))
