extends "res://scripts/module_base.gd"
## Word Morph — words morph letter-by-letter between dictionary words.
## Shared letters slide (rotating mid-flight) from old slot to new slot,
## leftovers fly off one edge while newcomers fly in from the other.

const WORDS := [
	"GODOT", "SWANS", "LASER", "PUZZLE", "COSMOS", "MATRIX",
	"PHANTOM", "QUANTUM", "CRYSTAL", "NEBULA", "ZEPHYR", "WIZARD",
]
const HOLD := 1.6
const MORPH := 1.4


func _frame(now: float, _delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.02, 0.08))
	var font: Font = ThemeDB.fallback_font
	if font == null:
		return
	var cycle: float = HOLD + MORPH
	var cyc_idx: int = int(floorf(now / cycle))
	var a: String = WORDS[cyc_idx % WORDS.size()]
	var b: String = WORDS[(cyc_idx + 1) % WORDS.size()]
	var raw: float = fmod(now, cycle)
	var p: float = 0.0 if raw < HOLD else clampf((raw - HOLD) / MORPH, 0.0, 1.0)
	var la: int = a.length()
	var lb: int = b.length()
	var slots: int = maxi(la, lb)
	if slots == 0:
		return
	var fs_a: int = maxi(10, int(minf(size.y * 0.16, size.x * 0.8 / float(maxi(la, 1)))))
	var fs_b: int = maxi(10, int(minf(size.y * 0.16, size.x * 0.8 / float(maxi(lb, 1)))))
	var fs: int = mini(fs_a, fs_b)
	var wa: PackedVector2Array = _layout(font, a, fs, size)
	var wb: PackedVector2Array = _layout(font, b, fs, size)
	for i in slots:
		var ha: bool = i < la
		var hb: bool = i < lb
		var pi: float = clampf(p * float(slots + 4) - float(i), 0.0, 1.0)
		pi = smoothstep(0.0, 1.0, pi)
		if ha and hb:
			var pos := wa[i].lerp(wb[i], pi)
			var rot: float = sin(PI * pi) * (0.4 if i % 2 == 0 else -0.4)
			_glyph(font, String(a[i]), Vector2(fs, fs), pos, rot,
					Color.from_hsv(fmod(float(i) * 0.09 + now * 0.06, 1.0), 0.85, 1.0, 1.0 - 0.45 * pi))
			if pi > 0.0:
				_glyph(font, String(b[i]), Vector2(fs, fs), pos, rot,
						Color.from_hsv(fmod(float(i + lb) * 0.09 + now * 0.06, 1.0), 0.85, 1.0, 0.55 * pi))
		elif ha:
			var pf: Vector2 = wa[i].lerp(Vector2(-fs * 1.5, size.y * 0.5), pi)
			_glyph(font, String(a[i]), Vector2(fs, fs), pf, PI * pi,
					Color.from_hsv(fmod(float(i) * 0.09 + now * 0.06, 1.0), 0.85, 1.0, 1.0 - pi))
		else:
			var pf2: Vector2 = Vector2(size.x + fs * 1.5, size.y * 0.5).lerp(wb[i], pi)
			_glyph(font, String(b[i]), Vector2(fs, fs), pf2, PI * (1.0 - pi),
					Color.from_hsv(fmod(float(i) * 0.09 + now * 0.06, 1.0), 0.85, 1.0, pi))
	# Progress underline.
	draw_line(Vector2(size.x * 0.5 - size.x * 0.25, size.y * 0.72),
			Vector2(size.x * 0.5 - size.x * 0.25 + size.x * 0.5 * p, size.y * 0.72),
			Color(0.5, 0.7, 1.0, 0.35), 2.0)


func _layout(font: Font, w: String, fs: int, size: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	var widths: PackedFloat32Array = PackedFloat32Array()
	var tw: float = 0.0
	for i in w.length():
		var m: Vector2 = font.get_string_size(String(w[i]), HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs)
		widths.append(m.x)
		tw += m.x
	var x: float = (size.x - tw) * 0.5
	for i in w.length():
		out.append(Vector2(x, size.y * 0.5))
		x += widths[i]
	return out


func _glyph(font: Font, ch: String, sc: Vector2, center: Vector2, rot: float, col: Color) -> void:
	if ch == "":
		return
	var m: Vector2 = font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1.0, int(sc.y))
	if m.x <= 0.01:
		return
	draw_set_transform(center, rot, sc / Vector2(sc.y, sc.y))
	draw_string(font, Vector2(-m.x * 0.5, -m.y * 0.5), ch,
			HORIZONTAL_ALIGNMENT_LEFT, -1, int(sc.y), col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
