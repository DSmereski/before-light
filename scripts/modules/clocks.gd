extends "res://scripts/module_base.gd"
## Port of After Dark's Clocks 3.0 (CLOCKS3.AD), from the reference JS
## (after-dark-ref all/modules/clocks.js, checked against 8-bit captures of
## every type).
##
## Tick, tock - the time, drifting about. Type is Melting Digital, Classic,
## Modern, Art Deco or Mutating; the faces are the module's own bitmaps (a
## wooden Roman-numeral clock, a malachite Art Deco one, a slate one, and for
## Mutating a ring of numerals laid over a bagel, a light bulb, a pepper...),
## drawn at their own size on a 1024x768 screen and bigger only on a big one.
## The hands are plain strokes in one colour - black on Classic and Art Deco,
## white on Modern and Mutating - and the second hand ticks, one pixel with a
## short tail, as the module's own tick did. Melting Digital is 75 frames of
## digits: the ten of them and then each one melting into the next.
##
## Defaults as shipped: Mutating, drift Slow (~19 px/s measured), Mutation
## Rate GenX - a new background about nine times a second, in order, 5000,
## 5010 ... 5090 and round again, not at random. Sounds are left out, as all
## sound is here.

const TYPES: Array = ["melting digital", "classic", "modern", "art deco", "mutating"]
const DRIFTS: Array = ["glacial", "slow", "medium", "fast"]
const DRIFT: Array = [8.0, 19.0, 40.0, 80.0]
const RATES: Array = ["1 min.", "30 secs.", "15 secs.", "10 secs.", "5 secs.", "1 sec.", "genx"]
const EVERY: Array = [60.0, 30.0, 15.0, 10.0, 5.0, 1.0, 0.11]
## Where each face's hands turn, how long they are (hour, minute, second; px,
## measured off the captures) and how wide the hour and minute hands.
const FACES: Dictionary = {
	"classic": {"cx": 100.0, "cy": 101.0, "hour": 37.0, "minute": 60.0, "second": 52.0, "hw": 2.2, "mw": 1.3, "ink": Color.BLACK},
	"art deco": {"name": "deco", "cx": 95.0, "cy": 90.0, "hour": 23.0, "minute": 33.0, "second": 33.0, "hw": 1.6, "mw": 1.1, "ink": Color.BLACK},
	"modern": {"cx": 91.5, "cy": 91.5, "hour": 40.0, "minute": 57.0, "second": 71.0, "hw": 2.2, "mw": 1.3, "ink": Color.WHITE},
	"mutating": {"cx": 71.5, "cy": 72.0, "hour": 32.0, "minute": 60.0, "second": 52.0, "hw": 1.6, "mw": 1.2, "ink": Color.WHITE},
}
const DIGIT_W: float = 47.0
const DIGIT_H: float = 70.0
## Seconds a digit takes to melt into the next.
const MELT: float = 0.45

@export var params: Dictionary = {"type": "mutating", "drift_speed": 1, "mutation_rate": 6}

var _art: AdArt
var _rng := RandomNumberGenerator.new()
var _type: String = "mutating"
var _drift: float = 19.0
var _every: float = 0.11
var _w: float = 0.0
var _h: float = 0.0
var _k: float = 1.0
var _vx: float = 1.0
var _vy: float = 0.0
## null until placed (re-placed on resize, as in the JS).
var _x: float = -1.0
var _y: float = 0.0
var _object_index: int = 0
var _object: String = "object5000"
var _next_mutation: float = 0.0
var _shown_text: String = ""
## Each digit's running melt: {"frames": PackedInt32Array, "t": float} or {}.
var _melts: Array = [{}, {}, {}, {}, {}, {}]

func _ready() -> void:
	_rng.seed = 0xC10C45
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_art = AdArt.for_module("clocks")
	_type = str(params.get("type", "mutating")).to_lower()
	if not TYPES.has(_type):
		_type = "mutating"
	_drift = float(DRIFT[clampi(int(params.get("drift_speed", 1)), 0, DRIFT.size() - 1)])
	_every = float(EVERY[clampi(int(params.get("mutation_rate", 6)), 0, EVERY.size() - 1)])

func _frame(now: float, delta: float, size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	if _art == null:
		return
	if size.x != _w or size.y != _h:
		_w = size.x
		_h = size.y
		# Its own size on a 1024x768 screen; bigger only on a big one.
		_k = maxf(1.0, floori(minf(size.x, size.y) / 768.0))
		var a: float = _rng.randf() * TAU
		_vx = cos(a)
		_vy = sin(a)
		_x = -1.0
		_shown_text = ""
		_melts = [{}, {}, {}, {}, {}, {}]
		_next_mutation = 0.0
	if _type == "mutating":
		_next_mutation -= delta
		if _next_mutation <= 0.0:
			# The backgrounds come round in order.
			_object = "object" + str(5000 + 10 * _object_index)
			_object_index = (_object_index + 1) % 10
			_next_mutation += _every
			if _next_mutation <= 0.0:
				_next_mutation = _every
	var sz := _clock_size()
	if _x < 0.0:
		_x = _rng.randf_range(0.0, maxf(0.0, _w - sz.x))
		_y = _rng.randf_range(0.0, maxf(0.0, _h - sz.y))
	var speed: float = _drift * _k
	_x += _vx * speed * delta
	_y += _vy * speed * delta
	if _x < 0.0:
		_x = 0.0
		_vx = absf(_vx)
	if _y < 0.0:
		_y = 0.0
		_vy = absf(_vy)
	if _x + sz.x > _w:
		_x = maxf(0.0, _w - sz.x)
		_vx = -absf(_vx)
	if _y + sz.y > _h:
		_y = maxf(0.0, _h - sz.y)
		_vy = -absf(_vy)
	var unix: float = Time.get_unix_time_from_system()
	var d: Dictionary = Time.get_datetime_dict_from_system()
	var s: float = float(d["second"]) + (unix - floorf(unix))
	var m: float = float(d["minute"]) + s / 60.0
	var hr: float = fmod(float(d["hour"]), 12.0) + m / 60.0
	if _type == "melting digital":
		_digital(_x, _y, d, s, delta)
	else:
		_analog(_x, _y, hr, m, s)

func _face_id() -> String:
	if _type == "mutating":
		return _object
	var spec: Dictionary = FACES[_type]
	return str(spec.get("name", _type))

func _clock_size() -> Vector2:
	if _type == "melting digital":
		return Vector2((6.0 * DIGIT_W + 2.0 * 20.0) * _k, DIGIT_H * _k)
	var tex := _art.bitmap_texture(_face_id())
	if tex == null:
		return Vector2(200.0 * _k, 200.0 * _k)
	return Vector2(float(tex.get_width()) * _k, float(tex.get_height()) * _k)

## One hand as a tapered triangle from the pivot, as the JS's hand().
func _hand(cx: float, cy: float, angle: float, length: float, width: float, ink: Color) -> void:
	var dx: float = sin(angle)
	var dy: float = -cos(angle)
	var pts := PackedVector2Array()
	pts.append(Vector2(cx - dx * length * 0.08 - dy * width, cy - dy * length * 0.08 + dx * width))
	pts.append(Vector2(cx + dx * length, cy + dy * length))
	pts.append(Vector2(cx - dx * length * 0.08 + dy * width, cy - dy * length * 0.08 - dx * width))
	draw_polygon(pts, PackedColorArray([ink]))

func _analog(x: float, y: float, hr: float, m: float, s: float) -> void:
	var spec: Dictionary = FACES[_type]
	var face_tex := _art.bitmap_texture(_face_id())
	if face_tex == null:
		return
	var fw: float = float(face_tex.get_width()) * _k
	var fh: float = float(face_tex.get_height()) * _k
	_art.draw_bitmap(self, _face_id(), Vector2(x + fw / 2.0, y + fh / 2.0), false, _k, true)
	var cx: float = x + float(spec["cx"]) * _k
	var cy: float = y + float(spec["cy"]) * _k
	if _type == "mutating":
		# The numerals ring goes over the middle of whatever it is today.
		cx = x + fw / 2.0
		cy = y + fh / 2.0
		_art.draw_bitmap(self, "numerals", Vector2(cx, cy), false, _k, true)
	var ink: Color = spec["ink"]
	_hand(cx, cy, hr / 12.0 * TAU, float(spec["hour"]) * _k, float(spec["hw"]) * _k, ink)
	_hand(cx, cy, m / 60.0 * TAU, float(spec["minute"]) * _k, float(spec["mw"]) * _k, ink)
	# The second hand ticks, as the module's own tick did: one pixel, with a short tail.
	var tick: float = floorf(s) / 60.0 * TAU
	draw_line(Vector2(cx - sin(tick) * 8.0 * _k, cy + cos(tick) * 8.0 * _k),
			Vector2(cx + sin(tick) * float(spec["second"]) * _k, cy - cos(tick) * float(spec["second"]) * _k),
			ink, _k)

## The frames of the digit strip that take a digit from a to b (' ' is blank).
func _melt(a: String, b: String) -> PackedInt32Array:
	var col: int = -1
	if a == " " and b == "1":
		col = 12
	elif a == "1" and b == " ":
		col = 13
	elif a == "5" and b == "0":
		col = 14
	elif a != " " and b != " " and (a.to_int() + 1) % 10 == b.to_int():
		col = 2 if a == "9" else a.to_int() + 3
	var out := PackedInt32Array()
	if col < 0:
		return out
	for i in range(5):
		out.append(col * 5 + i)
	return out

func _digital(x: float, y: float, d: Dictionary, s: float, delta: float) -> void:
	var unix_hr: int = int(d["hour"]) % 12
	if unix_hr == 0:
		unix_hr = 12
	var text := (" %d" % unix_hr if unix_hr < 10 else "%d" % unix_hr)
	text += "%02d" % int(d["minute"])
	text += "%02d" % int(d["second"])
	if text != _shown_text:
		var old := _shown_text
		for i in range(6):
			if old != "" and i < old.length() and old.unicode_at(i) != text.unicode_at(i):
				var frames := _melt(old.substr(i, 1), text.substr(i, 1))
				_melts[i] = {"frames": frames, "t": 0.0} if not frames.is_empty() else {}
		_shown_text = text
	var px: float = x
	for dd in range(6):
		var ch: String = text.substr(dd, 1)
		var frame: int = -1 if ch == " " else ch.to_int()
		var mt: Dictionary = _melts[dd]
		if not mt.is_empty():
			var frames: PackedInt32Array = mt["frames"]
			mt["t"] = float(mt["t"]) + delta
			if float(mt["t"]) < MELT and not frames.is_empty():
				frame = int(frames[floori(float(mt["t"]) / MELT * 5.0) % frames.size()])
			else:
				_melts[dd] = {}
		if frame >= 0:
			_art.draw_bitmap_region(self, "digits",
					Rect2(0.0, float(frame) * DIGIT_H, DIGIT_W, DIGIT_H),
					Rect2(roundf(px), roundf(y), DIGIT_W * _k, DIGIT_H * _k))
		px += DIGIT_W * _k
		if dd == 1 or dd == 3:
			draw_rect(Rect2(px + 6.0 * _k, y + DIGIT_H * _k * 0.3, 7.0 * _k, 7.0 * _k), Color.WHITE)
			draw_rect(Rect2(px + 6.0 * _k, y + DIGIT_H * _k * 0.62, 7.0 * _k, 7.0 * _k), Color.WHITE)
			px += 20.0 * _k
