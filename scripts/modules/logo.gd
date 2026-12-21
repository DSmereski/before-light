extends "res://scripts/module_base.gd"
## Logo -- giant chrome wordmark "AFTER DARK": per-letter layout faked with
## measured glyph advances, yaw-squeezed spacing, stacked extrusion layers and
## a travelling glint so the metal appears to rotate and shine.

const TEXT := "AFTER DARK"

var _font: Font = null
var _stars: PackedVector2Array = PackedVector2Array()
var _bg: GradientTexture2D = null
var _fs_cached: int = -1
var _wcache: Dictionary = {}
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 0x1060
	_font = ThemeDB.fallback_font
	for i in 70:
		_stars.append(Vector2(_rng.randf(), _rng.randf()))

func _measure(fs_i: int) -> void:
	_wcache.clear()
	if _font == null:
		return
	for i in TEXT.length():
		var ch: String = TEXT[i]
		if not _wcache.has(ch):
			_wcache[ch] = _font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_i).x

func _frame(now: float, _delta: float, size: Vector2) -> void:
	var s := Vector2(maxf(size.x, 1.0), maxf(size.y, 1.0))
	if _bg == null:
		var g := Gradient.new()
		g.set_color(0, Color(0.01, 0.01, 0.04))
		g.set_color(1, Color(0.08, 0.04, 0.12))
		_bg = GradientTexture2D.new()
		_bg.gradient = g
		_bg.fill = 1
	draw_texture_rect(_bg, Rect2(Vector2.ZERO, s), false)
	for i in _stars.size():
		var tw: float = 0.25 + 0.3 * sin(now * 2.0 + float(i) * 1.7)
		draw_circle(_stars[i] * s, 1.3, Color(1, 1, 1, tw))
	var fs_f: float = clampf(minf(s.x, s.y) * 0.17, 20.0, 460.0)
	var fs_i: int = int(fs_f)
	if fs_i != _fs_cached:
		_measure(fs_i)
		_fs_cached = fs_i
	var n: int = TEXT.length()
	if n < 1:
		return
	var yaw: float = sin(now * 0.4) * 0.85
	var cs: float = cos(yaw)
	var cw: float = maxf(abs(cs), 0.06)
	# total advance in pixels
	var total: float = 0.0
	for i in n:
		var w0: float = _wcache.get(TEXT[i], fs_f * 0.6) if _wcache.has(TEXT[i]) else fs_f * 0.6
		total += w0 * cw
	var cursor: float = (s.x - total) * 0.5
	var bob: float = 0.012 * sin(now * 0.8)
	var yb: float = 0.47 + bob
	# glow slab behind the wordmark
	draw_rect(Rect2(Vector2(cursor - s.x * 0.01, (yb - 0.03) * s.y), Vector2(total + s.x * 0.02, fs_f * 1.0)),
		Color(0.3, 0.35, 0.6, 0.08))
	var o: float = fs_f * 0.02
	for i in n:
		var ch: String = TEXT[i]
		var w: float = _wcache.get(TEXT[i], fs_f * 0.6) if _wcache.has(TEXT[i]) else fs_f * 0.6
		var xc: float = cursor + w * 0.5
		var off: float = float(i) / float(n - 1) - 0.5
		var yn: float = yb + off * 0.16 * sin(yaw)
		var pos := Vector2(cursor, yn * s.y)
		# travelling glint + edge darkening when turned
		var b: float = 0.5 + 0.5 * sin(now * 1.8 - xc / s.x * 5.0)
		var edge: float = clampf(1.0 - 0.35 * abs(off) * 2.0 * abs(sin(yaw)), 0.3, 1.0)
		var bb: float = clampf(b * edge + 0.15, 0.1, 1.0)
		if _font == null:
			draw_rect(Rect2(pos, Vector2(w * cw, fs_f * 0.75)), Color(0.55 + 0.45 * bb, 0.6, 0.75, 1.0))
		else:
			draw_string(_font, pos + Vector2(o * 0.6, o * 1.2), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_i,
				Color(0.1, 0.12, 0.18, 0.9 * bb))
			draw_string(_font, pos + Vector2(o * 0.3, o * 0.6), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_i,
				Color(0.42, 0.46, 0.55, 0.95 * bb))
			draw_string(_font, pos, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs_i,
				Color(0.55 + 0.45 * bb, 0.6 + 0.38 * bb, 0.75 + 0.25 * bb, 1.0))
		cursor += w * cw
	# tagline centred under the mark
	if _font != null:
		draw_string(_font, Vector2(0, (yb + 0.19) * s.y), "before light", HORIZONTAL_ALIGNMENT_CENTER, int(s.x),
			int(fs_f * 0.16), Color(0.6, 0.65, 0.8, 0.7))
