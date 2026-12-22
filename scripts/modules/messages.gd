extends "res://scripts/module_base.gd"
## Messages — MESSAGE3.AD (1993, Starhouse / After Dark 2), ported from the module.
##
## Its own description: "MESSAGES lets you create and display one of up to eight
## different screen saving messages. 'Move' chooses how the message will move
## around on the screen. 'Speed' determines how fast the message will move.
## 'Edit / Select' allows you to edit and select the messages, and to set their
## color, font, size and style."
##
## Ported from after-dark-ref all/modules/messages.js. The eight messages it
## shipped with are in MESG_AD3.DAT: 246-byte records, each an
## italic/underline/bold flag word, a point size, a face name, a colour index
## into the module's own list (White, Red, Green, Blue, Cyan, Magenta, Yellow),
## an alignment and the text — they are below exactly as shipped, and `message`
## picks one by its text (anything else is taken as your own message, in the
## first one's style).
##
## Checked against the real module under Wine (8-bit, defaults Floating, Speed
## 56 = Moving): it showed the sixth message, "After Dark - The Ultimate Screen
## Saver Collection", red, bold italic, centred — 32 px a line, 340x52 in all,
## so a message's size is its line height in pixels. Floating went on the
## diagonals only, 19.4 px/s each way, bouncing off the edges, on black.
## Popping and Sliding are the reference's inference of the other two modes.
##
## The one thing that cannot match: the reference maps the Windows 3.1 faces
## (System, Script, Tms Rmn, ...) onto browser fonts; this draws them all in the
## project font at the right size, weight and style.

@export var params := {
	"message": "after dark",   # one of the eight below, or any text of your own
	"move": 1,                 # 0 popping, 1 floating (the tag default), 2 sliding
	"speed": 3,                # 0 sluggish ... 3 moving (the tag default) ... 6 zoom!
}

const MOVES := ["popping", "floating", "sliding"]
const SPEEDS := ["sluggish", "slow", "medium", "moving", "quick", "flying", "zoom!"]
## Pixels a second along each axis for floating and sliding; seconds a pop for
## popping. Moving (56 on the slider, the default) floated 19.4 px/s each way.
const PACE := [3.0, 8.0, 13.0, 19.4, 24.0, 29.0, 33.0]
const POP := [8.0, 6.0, 4.0, 3.0, 2.0, 1.2, 0.6]
const COLOURS := [
	Color8(255, 255, 255), Color8(255, 0, 0), Color8(0, 255, 0), Color8(0, 0, 255),
	Color8(0, 255, 255), Color8(255, 0, 255), Color8(255, 255, 0),
]
## MESG_AD3.DAT, record by record.
const MESSAGES := [
	{"text": "OUT TO LUNCH", "face": "System", "pt": 36, "colour": 6},
	{"text": "Coffee Break", "face": "Script", "pt": 90, "colour": 4, "bold": true},
	{"text": "I Quit!", "face": "Tms Rmn", "pt": 37, "colour": 2},
	{"text": "Why are you staring\nat my computer?", "face": "Lucida Sans Typewriter",
		"pt": 24, "colour": 3, "bold": true},
	{"text": "Gone for the day", "face": "System", "pt": 16, "colour": 0},
	{"text": " After Dark - The Ultimate \n Screen Saver Collection ", "face": "Roman",
		"pt": 32, "colour": 1, "bold": true, "italic": true, "center": true},
	{"text": "Temporarily \nComatose ", "face": "Helv", "pt": 24, "colour": 5,
		"bold": true, "italic": true, "underline": true},
	{"text": "Equal rights for silicon intelligences! ", "face": "System", "pt": 32,
		"colour": 2, "bold": true, "italic": true},
]

var _rng := RandomNumberGenerator.new()
var _size := Vector2.ZERO
var _msg: Dictionary = MESSAGES[0]
var _move := 1
var _pace := 19.4
var _pop := 3.0
var _px := 0.0
var _lines: PackedStringArray = PackedStringArray()
var _widths := PackedFloat64Array()
var _widest := 0.0
var _line_h := 0.0
var _pos := Vector2.ZERO
var _vel := Vector2.ZERO
var _timer := 0.0


func _ready() -> void:
	_rng.seed = 0x4EA00A
	_msg = _pick(str(params.get("message", "after dark")))
	_move = clampi(int(params.get("move", 1)), 0, 2)
	var speed := clampi(int(params.get("speed", 3)), 0, 6)
	_pace = float(PACE[speed])
	_pop = float(POP[speed])


## The shipped list, matched by text or by its number; anything else is your own
## message in the first record's style.
func _pick(text: String) -> Dictionary:
	var want := " ".join(text.strip_edges().split(" ", false)) if text != "" else ""
	if want.is_empty():
		return MESSAGES[0]
	var low := want.to_lower()
	for i in MESSAGES.size():
		var have: String = str(MESSAGES[i]["text"])
		var norm := " ".join(have.split(" ", false)).to_lower()
		if norm == low or norm.begins_with(low) or str(i + 1) == low:
			return MESSAGES[i]
	var own: Dictionary = MESSAGES[0].duplicate()
	own["text"] = text
	return own


func _frame(_now: float, delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	if size != _size or _lines.is_empty():
		_size = size
		_render()
		_place(size)
		# Floating keeps to the diagonals.
		_vel = Vector2(
			_pace if _rng.randf_range(0.0, 1.0) < 0.5 else -_pace,
			_pace if _rng.randf_range(0.0, 1.0) < 0.5 else -_pace)
		if _move == 2:
			_pos.x = size.x
		_timer = _pop
	_move_along(delta)
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK, true)
	_draw_text()


## The message measured once, so moving it is just a position change. The size
## is the line height in pixels, as Windows' CreateFont takes a positive height:
## 32 "points" came out 32 px a line.
func _render() -> void:
	var pt := float(_msg["pt"])
	var px := pt * 0.8
	_lines = str(_msg["text"]).split("\n")
	_widths = PackedFloat64Array()
	var widest := 0.0
	for l in _lines:
		var w := _font().get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1.0, maxi(1, int(round(px)))).x
		_widths.append(w)
		widest = maxf(widest, w)
	# Never wider than the screen it is on.
	if widest > _size.x * 0.92 and widest > 0.0:
		px *= _size.x * 0.92 / widest
		_widths = PackedFloat64Array()
		widest = 0.0
		for l in _lines:
			var w2 := _font().get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1.0, maxi(1, int(round(px)))).x
			_widths.append(w2)
			widest = maxf(widest, w2)
		widest = _size.x * 0.92
	_px = px
	_widest = widest
	_line_h = ceilf(px / 0.8)


func _font() -> Font:
	return ThemeDB.fallback_font


func _place(size: Vector2) -> void:
	var sw := _sprite_w()
	var sh := _sprite_h()
	_pos = Vector2(
		_rng.randf_range(0.0, maxf(0.0, size.x - sw)),
		_rng.randf_range(0.0, maxf(0.0, size.y - sh)))


func _sprite_w() -> float:
	return ceilf(_widest) + 8.0


func _sprite_h() -> float:
	return _line_h * float(_lines.size()) + 8.0


func _move_along(delta: float) -> void:
	var sw := _sprite_w()
	var sh := _sprite_h()
	if _move == 0:
		# Popping: up somewhere, then gone and up somewhere else.
		_timer -= delta
		if _timer <= 0.0:
			_place(_size)
			_timer = _pop
	elif _move == 1:
		_pos.x += _vel.x * delta
		_pos.y += _vel.y * delta
		if _pos.x < 0.0:
			_pos.x = 0.0
			_vel.x = absf(_vel.x)
		if _pos.y < 0.0:
			_pos.y = 0.0
			_vel.y = absf(_vel.y)
		if _pos.x + sw > _size.x:
			_pos.x = maxf(0.0, _size.x - sw)
			_vel.x = -absf(_vel.x)
		if _pos.y + sh > _size.y:
			_pos.y = maxf(0.0, _size.y - sh)
			_vel.y = -absf(_vel.y)
	else:
		# Sliding: in from the right, out at the left, at a new height.
		_pos.x -= _pace * delta
		if _pos.x + sw < 0.0:
			_pos.x = _size.x
			_pos.y = _rng.randf_range(0.0, maxf(0.0, _size.y - sh))


func _draw_text() -> void:
	var col: Color = COLOURS[clampi(int(_msg.get("colour", 0)), 0, COLOURS.size() - 1)]
	var size_px := maxi(1, int(round(_px)))
	var center := bool(_msg.get("center", false))
	var underline := bool(_msg.get("underline", false))
	for i in _lines.size():
		var l: String = _lines[i]
		var lw := float(_widths[i])
		var x := _pos.x + 4.0 + ((_widest - lw) / 2.0 if center else 0.0)
		var y := _pos.y + 4.0 + float(i) * _line_h
		draw_string(_font(), Vector2(x, y), l, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size_px, col)
		if underline:
			draw_rect(Rect2(x, y + _px * 1.02, lw, maxf(1.0, _px / 14.0)), col, true)
