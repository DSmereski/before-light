extends "res://scripts/module_base.gd"
## Port of After Dark's Swan Lake (SWANS.AD), from the reference JS
## (after-dark-ref all/modules/swans.js, checked against a capture of the real
## module under Wine).
##
## Swans and their cygnets swim gracefully across your screen. The art is 40
## DIBs, every swan facing left: 100 a whole swan side on; 300-305 her neck and
## head six ways (the two raised necks, 306-307, are not used - where they go
## was not seen); 400-403 her body, the feathers lifting; 200-204 the
## reflection under a side-on swan, rippling; 600-608 her turning to face you;
## 700-707 the reflections of those; 500-502 a cygnet with its own reflection.
## A side-on swan is picture 100 with this moment's neck laid over it at its
## top left and body 28 across and 23 down, and the reflection right under her,
## 60 down - which is where the capture of the real thing has them.
##
## From the capture: on black, swans side on, swimming across and a little up
## or down at about 80 px/s with the control unset, then off the edge; turning
## round by way of facing you. Synchronized Swim (inferred): one heading, one
## pace, in step - a line across, in formation.

const SPEEDS: Array = ["too slow", "just right", "too fast", "absurdly fast"]
const PACE: Array = [80.0, 140.0, 260.0, 520.0]
const NECK: Array = ["300", "301", "302", "303", "304", "305"]
const BODY: Array = ["400", "401", "402", "403"]
const RIPPLE: Array = ["200", "201", "202", "203", "204"]
const TURN: Array = ["600", "601", "602", "603", "604", "605", "606", "607", "608"]
const CYGNET: Array = ["500", "501", "502"]

@export var params: Dictionary = {"speed": 0, "num_swans": 4, "synchronized": false}

var _art: AdArt
var _rng := RandomNumberGenerator.new()
var _pace: float = 80.0
var _count: int = 4
var _sync: bool = false
var _w: float = 0.0
var _h: float = 0.0
var _s: float = 1.0
var _heading: int = 1
var _drift: float = 0.0
## Each swan: {"x","y","dir","vy","neck","body","ripple","t","turn","turned","cygnets"}.
var _swans: Array = []

func _ready() -> void:
	_rng.seed = 0x5A95
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_art = AdArt.for_module("swans")
	_pace = float(PACE[clampi(int(params.get("speed", 0)), 0, PACE.size() - 1)])
	_count = clampi(int(params.get("num_swans", 4)), 1, 10)
	_sync = bool(params.get("synchronized", false))

func _frame(now: float, delta: float, size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	if _art == null:
		return
	if size.x != _w or size.y != _h:
		_w = size.x
		_h = size.y
		_s = maxf(1.0, roundi(minf(size.x, size.y) / 768.0))
		_swans = []
	if _swans.is_empty():
		_begin()
	for sw in _swans:
		_move(sw, delta)
	var order := _swans.duplicate()
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["y"]) < float(b["y"]))
	for sw in order:
		_draw_swan(sw)

func _spawn(sw: Dictionary, enter: bool) -> void:
	var dir: int = _heading if _sync else (1 if _rng.randf() < 0.5 else -1)
	sw["dir"] = dir
	sw["vy"] = _drift if _sync else _rng.randf_range(-0.25, 0.25)
	sw["y"] = _rng.randf_range(30.0 * _s, _h - 100.0 * _s)
	if enter:
		sw["x"] = (-90.0 * _s) if dir > 0 else (_w + 10.0 * _s)
	else:
		sw["x"] = _rng.randf_range(0.0, _w - 80.0 * _s)
	sw["neck"] = 300
	sw["body"] = 400
	sw["ripple"] = 0
	sw["t"] = _rng.randf_range(0.0, 3.0)
	sw["turn"] = -1.0
	sw["turned"] = false
	sw["cygnets"] = _rng.randi_range(1, 3) if _rng.randf() < 0.4 else 0

func _begin() -> void:
	_heading = 1 if _rng.randf() < 0.5 else -1
	_drift = _rng.randf_range(-0.25, 0.25)
	_swans = []
	for i in range(_count):
		var sw := {}
		_spawn(sw, false)
		if _sync:
			# In formation: a line across, in step.
			sw["x"] = ((-90.0 if _heading > 0 else _w + 10.0) * _s) - float(_heading) * float(i) * 130.0 * _s
			sw["y"] = _h * 0.2 + float(i) * minf(110.0 * _s, (_h * 0.6) / maxf(1.0, float(_count - 1)))
		_swans.append(sw)

func _move(sw: Dictionary, dt: float) -> void:
	sw["t"] = float(sw["t"]) + dt
	# The reflection ripples; now and then she lifts her feathers or moves her head.
	sw["ripple"] = floori(float(sw["t"]) * 6.0) % RIPPLE.size()
	if _rng.randf() < dt * 0.6:
		sw["neck"] = int(str(NECK[_rng.randi_range(0, NECK.size() - 1)]))
	if _rng.randf() < dt * 0.8:
		sw["body"] = int(str(BODY[_rng.randi_range(0, BODY.size() - 1)]))
	var turn: float = float(sw["turn"])
	if turn >= 0.0:
		# Turning: round to face you, then on round the other way.
		turn += dt * 8.0
		var k: int = floori(turn)
		var n: int = TURN.size()
		if k == n and not bool(sw.get("turned", false)):
			sw["dir"] = -int(sw["dir"])
			sw["turned"] = true
		if k >= n * 2 - 1:
			sw["turn"] = -1.0
			sw["turned"] = false
			return
		sw["turn"] = turn
		return
	sw["x"] = float(sw["x"]) + int(sw["dir"]) * _pace * _s * dt
	sw["y"] = float(sw["y"]) + float(sw["vy"]) * _pace * _s * dt
	if float(sw["y"]) < 10.0 * _s or float(sw["y"]) > _h - 90.0 * _s:
		sw["vy"] = -float(sw["vy"])
	if not _sync and _rng.randf() < dt * 0.03:
		sw["turn"] = 0.0
	var off: bool
	if int(sw["dir"]) > 0:
		off = float(sw["x"]) > _w + 20.0 * _s
	else:
		off = float(sw["x"]) < -110.0 * _s
	if off:
		if _sync:
			var all_off := true
			for o in _swans:
				if int(o["dir"]) > 0:
					if float(o["x"]) <= _w:
						all_off = false
						break
				else:
					if float(o["x"]) >= -100.0 * _s:
						all_off = false
						break
			if all_off:
				_begin()
		else:
			_spawn(sw, true)

## Draw a part at (dx, dy) inside the swan's 75-wide box, mirrored when she
## faces right. draw_bitmap mirrors about pos.x; centring it on the part's box
## makes that the same box mirror the JS's translate+scale(-1,1) produces.
func _part(sw: Dictionary, name: String, dx: float, dy: float) -> void:
	var tex := _art.bitmap_texture(name)
	if tex == null:
		return
	var right: bool = int(sw["dir"]) > 0
	var bw: float = float(tex.get_width()) * _s
	var bh: float = float(tex.get_height()) * _s
	var x: float
	if right:
		x = float(sw["x"]) + (75.0 - dx - float(tex.get_width())) * _s
	else:
		x = float(sw["x"]) + dx * _s
	var y: float = float(sw["y"]) + dy * _s
	_art.draw_bitmap(self, name, Vector2(x + bw / 2.0, y + bh / 2.0), right, _s, true)

func _draw_swan(sw: Dictionary) -> void:
	var cygnets: int = int(sw["cygnets"])
	for i in range(cygnets):
		# Her cygnets paddle along behind her.
		var c := {
			"x": float(sw["x"]) - float(sw["dir"]) * (84.0 + float(i) * 38.0) * _s,
			"y": float(sw["y"]) + (20.0 + float(i % 2) * 12.0) * _s,
			"dir": sw["dir"],
		}
		var ci: int = floori(float(sw["t"]) * 3.0 + float(i)) % CYGNET.size()
		if ci < 0:
			ci += CYGNET.size()
		_part(c, str(CYGNET[ci]), 0.0, 0.0)
	var turn: float = float(sw["turn"])
	if turn >= 0.0:
		var n: int = TURN.size()
		var k: int = floori(turn)
		var f: int = k if k < n else 2 * n - 2 - k
		f = clampi(f, 0, n - 1)
		var name := str(TURN[f])
		var tex := _art.bitmap_texture(name)
		var bh: float = float(tex.get_height()) if tex != null else 60.0
		if f < 8:
			_part(sw, str(700 + f), 0.0, bh)
		_part(sw, name, 0.0, 60.0 - bh)
		return
	# The whole swan, then this moment's body and neck laid over it.
	_part(sw, str(RIPPLE[int(sw["ripple"]) % RIPPLE.size()]), 0.0, 60.0)
	_part(sw, "100", 0.0, 0.0)
	_part(sw, str(int(sw["body"])), 28.0, 23.0)
	_part(sw, str(int(sw["neck"])), 0.0, 0.0)
