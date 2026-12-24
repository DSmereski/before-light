extends "res://scripts/module_base.gd"
## You Bet Your Head — the classic Berkeley Systems quiz-show parody. Its
## shipped data (assets/ad/ybyh/index.json) says so outright: 228 real
## questions with six answers each ("If you wanted to sprinkle the world's most
## oft used spice on lunch, you'd pick up the:" -> salt/pepper/ketchup/...),
## three contestants' heads (sequence 1001 blue, 1002 red, 1003 green, ten
## frames each: upright, blinking, stretched, squashed), a buzzer (1016) and
## set dressings (wood desk, curtain, banners, digits, boxes, gold). The
## previous port drew a procedural Escher maze head and used none of it. This
## version runs the show: a question appears, its answers type out, one
## contestant buzzes in — the head stretches (frames 6-7) when right and
## squashes (8-9) when wrong, while the others idle-cycle upright/blink frames.
## The exact frame->pose mapping is inferred from index.json's 'text' note.

const INDEX_PATH := "res://assets/ad/ybyh/index.json"
const ART_DIR := "res://assets/ad/ybyh/"
const HEADS: Array[String] = ["1001", "1002", "1003"]
const PERIOD := 12.0
const ANSWER_GAP := 0.8
const BUZZ_AT := 7.0

var _art: AdArt
var _questions: Array = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_rng.seed = 0xBEEF
	_art = AdArt.for_module("ybyh")
	if FileAccess.file_exists(INDEX_PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(INDEX_PATH))
		if typeof(parsed) == TYPE_DICTIONARY:
			var qs: Variant = parsed.get("questions", [])
			if typeof(qs) == TYPE_ARRAY:
				_questions = qs


func _wrap(font: Font, text: String, fs: int, max_w: float) -> PackedStringArray:
	var lines := PackedStringArray()
	var cur := ""
	for word in text.split(" "):
		var test := word if cur == "" else cur + " " + word
		if font.get_string_size(test, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > max_w \
				and cur != "":
			lines.append(cur)
			cur = word
		else:
			cur = test
	if cur != "":
		lines.append(cur)
	return lines


func _head_frame(seq: String, t: float, reacting_bad: bool, reacting_good: bool) -> int:
	var n: int = _art.frame_count(seq)
	if n <= 0:
		return 0
	if reacting_good and n > 6:
		return 5 + int(t * 4.0) % mini(2, n - 5)   # stretched frames (sheet: 5-6)
	if reacting_bad and n > 8:
		return 8 + int(t * 4.0) % mini(2, n - 8)   # squashed frames
	return int(t * 1.5) % mini(6, n)               # upright/blink rotation


func _frame(now: float, _delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.03, 0.09), true)
	if _art == null:
		return
	var period_i: int = int(floorf(now / PERIOD))
	var local: float = fmod(now, PERIOD)
	# --- the stage: curtains behind, wood desk in front -------------------
	var s: float = maxf(1.0, size.y / 480.0)
	var desk_h: float = size.y * 0.16
	var desk := Rect2(0.0, size.y - desk_h, size.x, desk_h)
	if _art.bitmap_texture("wood") != null:
		draw_texture_rect(_art.bitmap_texture("wood"), desk, false)
	else:
		draw_rect(desk, Color(0.35, 0.22, 0.12), true)
	# --- the three contestants --------------------------------------------
	var answering := false
	var picked: int = 0
	var correct := false
	if _questions.size() > 0 and local >= BUZZ_AT:
		answering = true
		var qr := RandomNumberGenerator.new()
		qr.seed = (period_i * 2654435761) & 0xFFFFFFFF
		var q: Dictionary = _questions[period_i % _questions.size()]
		var na: int = maxi(1, int(q.get("a", []).size()))
		picked = qr.randi_range(0, na - 1)
		correct = picked == 0   # the first listed answer is the real one
	for h in HEADS.size():
		var seq: String = HEADS[h]
		if _art.frame_count(seq) == 0:
			continue
		var hx: float = size.x * (0.3 + 0.2 * float(h))
		var hy: float = size.y - desk_h - size.y * 0.06
		var good: bool = answering and h == picked and correct
		var bad: bool = answering and h == picked and not correct
		var fr: int = _head_frame(seq, now, bad, good)
		_art.draw_frame(self, seq, fr, Vector2(hx, hy), false, s * 1.4)
	if answering and _art.frame_count("1016") > 0:
		var bx: float = size.x * (0.3 + 0.2 * float(picked))
		_art.draw_frame(self, "1016", int(now * 6.0) % _art.frame_count("1016"),
				Vector2(bx, size.y - desk_h * 0.5), false, s)
	# --- the question card --------------------------------------------------
	var font: Font = ThemeDB.fallback_font
	if font == null or _questions.size() == 0:
		return
	var qd: Dictionary = _questions[period_i % _questions.size()]
	var qt: String = str(qd.get("q", ""))
	var fs: int = maxi(10, int(size.y * 0.032))
	var qlines: PackedStringArray = _wrap(font, qt, fs, size.x * 0.8)
	var qm: Vector2 = font.get_string_size(qt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var card_top: float = size.y * 0.08
	for i in qlines.size():
		var lw: float = font.get_string_size(qlines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, Vector2((size.x - lw) * 0.5, card_top + float(i) * fs * 1.3),
				qlines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs,
				Color(0.95, 0.93, 0.8, 0.95))
	# --- the answers, typed out one after another ---------------------------
	var alines: Array = qd.get("a", [])
	var afs: int = maxi(9, int(size.y * 0.024))
	var shown: int = len_all(alines, local)
	for i in shown:
		var atxt: String = str(alines[i])
		var am: Vector2 = font.get_string_size(atxt, HORIZONTAL_ALIGNMENT_LEFT, -1, afs)
		var acol := Color(0.75, 0.75, 0.8, 0.85)
		if answering and i == picked:
			acol = Color(0.98, 0.85, 0.3, 0.95) if correct else Color(0.85, 0.4, 0.35, 0.95)
			atxt = atxt + ("  <-- CORRECT!" if correct else "  <-- wrong!")
		draw_string(font, Vector2(size.x * 0.5 - am.x * 0.5,
				card_top + qm.y + (float(i) + 1.6) * afs * 1.5), atxt,
				HORIZONTAL_ALIGNMENT_LEFT, -1, afs, acol)


func len_all(arr: Array, local: float) -> int:
	if local < 0.4:
		return mini(1, arr.size())
	return clampi(int((local - 0.4) / ANSWER_GAP) + 1, 1, arr.size())
