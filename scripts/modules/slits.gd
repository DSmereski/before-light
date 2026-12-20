extends "res://scripts/module_base.gd"
## Slits -- vertical slit windows glide across a mosaic canvas, revealing and
## scrolling colored tile strips wherever they pass. Layout is fully derived
## from `size` each frame.

const COLS := 64
const ROWS := 28
const SLIT_COUNT := 5

var _slits: Array[Dictionary] = []
var _blk_y: Array[PackedFloat32Array] = []
var _blk_h: Array[PackedFloat32Array] = []
var _blk_c: Array[PackedColorArray] = []
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 0x5117
	for c in COLS:
		var ys := PackedFloat32Array()
		var hs := PackedFloat32Array()
		var cs := PackedColorArray()
		var y := 0.0
		var hue: float = fmod(float(c) / float(COLS) + _rng.randf_range(-0.02, 0.02), 1.0)
		while y < 1.0:
			var h: float = minf(_rng.randf_range(0.03, 0.16), 1.0 - y)
			ys.append(y)
			hs.append(h)
			cs.append(Color.from_hsv(fmod(hue + _rng.randf_range(-0.05, 0.05) + 1.0, 1.0), 0.7, 0.95))
			y += h
		_blk_y.append(ys)
		_blk_h.append(hs)
		_blk_c.append(cs)
	for i in SLIT_COUNT:
		_slits.append({
			"x": _rng.randf(),
			"spd": _rng.randf_range(0.04, 0.16) * (1.0 if _rng.randf() > 0.4 else -1.0),
			"w": _rng.randf_range(0.015, 0.05),
			"scroll": _rng.randf_range(-0.3, 0.3),
			"phase": _rng.randf_range(0.0, TAU),
		})

func _frame(now: float, delta: float, size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.012, 0.02), true)
	var cw: float = size.x / float(COLS)
	var ch: float = size.y / float(ROWS)
	for c in COLS:
		var cs0: PackedColorArray = _blk_c[c]
		if cs0.size() == 0:
			continue
		var base: Color = cs0[0]
		draw_rect(Rect2(Vector2(float(c) * cw, 0.0), Vector2(cw - 1.0, size.y)),
			Color(base.r, base.g, base.b, 0.10), true)
	for s_i in range(_slits.size()):
		var sl: Dictionary = _slits[s_i]
		var xf: float = fmod(float(sl["x"]) + float(sl["spd"]) * delta + 1.0, 1.0)
		_slits[s_i]["x"] = xf
		var sw: float = float(sl["w"]) * size.x
		var sx: float = xf * size.x - sw * 0.5
		var scrl: float = fmod(float(sl["scroll"]) * now + float(sl["phase"]), 1.0)
		var wob: float = sin(now * 0.5 + float(sl["phase"])) * size.y * 0.02
		draw_rect(Rect2(Vector2(sx - sw * 0.35, 0.0), Vector2(sw * 1.7, size.y)),
			Color(0.6, 0.8, 1.0, 0.04), true)
		var c0: int = maxi(int(floor(sx / cw)), 0)
		var c1: int = mini(int(ceil((sx + sw) / cw)), COLS - 1)
		for cc in range(c0, c1 + 1):
			var cx: float = float(cc) * cw
			var ys: PackedFloat32Array = _blk_y[cc]
			var hs: PackedFloat32Array = _blk_h[cc]
			var cs: PackedColorArray = _blk_c[cc]
			for b in range(ys.size()):
				var yy: float = fmod(float(ys[b]) + scrl + 1.0, 1.0)
				var hh: float = float(hs[b])
				var col: Color = cs[b]
				var ry: float = yy * size.y + wob
				draw_rect(Rect2(Vector2(cx, ry), Vector2(cw - 1.0, hh * size.y)), col, true)
				if yy + hh > 1.0:
					draw_rect(Rect2(Vector2(cx, ry - size.y), Vector2(cw - 1.0, hh * size.y)), col, true)
		draw_line(Vector2(sx, 0), Vector2(sx, size.y), Color(0.75, 0.9, 1.0, 0.8), 2.0)
		draw_line(Vector2(sx + sw, 0), Vector2(sx + sw, size.y), Color(0.75, 0.9, 1.0, 0.8), 2.0)
