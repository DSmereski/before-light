extends "res://scripts/module_base.gd"
## Messages — configurable marquee text scrolling right-to-left with hue-cycling glyphs.

@export var message: String = "BEFORE LIGHT"
@export var speed_factor: float = 0.22
var _font: Font = ThemeDB.fallback_font

func _frame(now: float, _delta: float, size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.015, 0.015, 0.02), true)
	var msg := message if message.strip_edges() != "" else "BEFORE LIGHT"
	var fs: float = clampf(size.y * 0.16, 24.0, 300.0)
	var adv := _font.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs).x
	if adv <= 0.0:
		return
	var travel := size.x + adv + 80.0
	var x := size.x - fmod(now * speed_factor * size.x, travel)
	var y := size.y * 0.5 + fs * 0.35 + sin(now * 0.7) * size.y * 0.012
	var cx := x
	for i in msg.length():
		var ch := msg[i]
		var w := _font.get_char_size(ch.unicode_at(0), fs).x
		var hue := fmod(now * 0.09 + float(i) * 0.045, 1.0)
		var col := Color.from_hsv(hue, 0.85, 0.95)
		draw_string(_font, Vector2(cx + 2.0, y + 2.0), ch, HORIZONTAL_ALIGNMENT_LEFT,
				-1.0, fs, Color(col.r, col.g, col.b, 0.22))
		draw_string(_font, Vector2(cx, y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs, col)
		cx += w
		if cx > size.x + w:
			break
