extends "res://scripts/module_base.gd"
## Boris — BORIS.AD, ported from the module itself.
##
## Its own description: "BORIS (tm) Boris will leap around, scratch the edges of
## your screen, and preen. Boris is a great display to use with MultiModule.
## Try Boris and Meadow, for example." Original Mac version by Boris' owner,
## Rob Vaterlaus. Artwork by Igor Gasowski.
##
## Controls: Number of Cats, Butterfly (Never..Always) and Color. The art is
## every move he has — a walk, a run, a leap, turning round to look at you,
## sitting, washing his face, rearing up and scratching, crouching and pouncing,
## springing up after something, lying down — plus a butterfly to go after.
##
## Motion below is the reference port's, measured off the module running under
## Wine at 1024x768: he walks at ~33 px/s and runs at ~140, the butterfly
## cruises at ~150, cats use the whole height of the screen, sit for 2-10 s,
## run off the sides and leap off the top and bottom, are gone a while, then
## come back in from an edge. A cat's life is a queue of steps (plan); when the
## queue empties, next() decides what he does now.
##
## (Replaces the old hand-drawn tabby that hopped on a sine wave.)

@export var params := {"cats": 3, "butterfly": "frequently", "color": true}

const ART := "boris"
const BUTTERFLIES := ["never", "rarely", "seldom", "occasionally", "frequently", "always"]
## Chance a second that a butterfly turns up ("always" = Infinity).
const FLUTTER := [0.0, 0.01, 0.025, 0.05, 0.12, 1.0e18]
const WALK_SPEED := 33.0
const RUN_SPEED := 140.0
const FLY_SPEED := 150.0
const WALK := [1000, 1001, 1002, 1003, 1004, 1005, 1006, 1007]
const RUN := [1350, 1351, 1352, 1353]
const PREEN := [1250, 1251, 1252, 1253]
## The pounce frames face left; everything else side-on faces right.
const FACES_LEFT := [1750, 1751, 1752, 1753]

var _rng := RandomNumberGenerator.new()
var _count := 3
var _flutter := 0.12
var _color := true
var _s := 1.0
var _size := Vector2.ZERO
var _cats: Array = []
var _fly: Variant = null


func _ready() -> void:
	_rng.seed = 0xB017C47
	_read_params()


func _read_params() -> void:
	_count = clampi(int(params.get("cats", 3)), 1, 4)
	var b: Variant = params.get("butterfly", "frequently")
	var idx := 4
	if typeof(b) == TYPE_INT or typeof(b) == TYPE_FLOAT:
		idx = clampi(int(b), 0, 5)
	else:
		idx = clampi(BUTTERFLIES.find(str(b).strip_edges().to_lower()), 0, 5)
	_flutter = float(FLUTTER[idx])
	_color = bool(params.get("color", true))


func _frame(now: float, delta: float, size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK, true)
	if size != _size:
		_resize(size)
	if _cats.is_empty():
		return
	for c in _cats:
		_move(c, delta)
	_flutter_by(delta)
	var art := AdArt.for_module(ART)
	# Nearer — lower on the screen — in front.
	var order := _cats.duplicate()
	order.sort_custom(func(a, b): return float(a["y"]) < float(b["y"]))
	for c in order:
		if bool(c.get("gone", false)):
			continue
		var frame: int = int(c["frame"])
		var flip: bool = (float(c["dir"]) > 0.0) if frame in FACES_LEFT else (float(c["dir"]) < 0.0)
		var pos := Vector2(float(c["x"]), float(c["y"]) - float(c.get("lift", 0.0)))
		_draw_cat(art, str(frame), pos, flip)
	if _fly != null:
		var ff := _fly_frame(_fly)
		_draw_cat(art, str(ff["id"]), Vector2(float(_fly["x"]), float(_fly["y"])), bool(ff["flip"]), true)


## Draws a cat/butterfly bitmap; with Color off the module drew him in grey.
func _draw_cat(art: AdArt, id: String, pos: Vector2, flip: bool, middle: bool = false) -> void:
	if not _color:
		var g := 0.55
		art.draw_bitmap_tinted(self, id, pos, flip, _s, middle, Color(g, g, g))
	else:
		art.draw_bitmap(self, id, pos, flip, _s, middle)


## The module drew him at his own size on a 1024x768 screen.
func _resize(size: Vector2) -> void:
	_size = size
	_s = maxf(1.0, roundf(minf(size.x, size.y) / 768.0))
	_read_params()
	_cats = []
	for i in _count:
		var c := {
			"x": _rand_f(size.x * 0.1, size.x * 0.9),
			"y": _rand_f(size.y * 0.15, size.y * 0.95),
			"dir": 1.0 if _rng.randf() < 0.5 else -1.0,
			"plan": [],
			"frame": 1000,
			"gone": false,
			"lift": 0.0,
		}
		_cats.append(c)
		_next(c)
	_fly = null


func _rand_f(a: float, b: float) -> float:
	return _rng.randf_range(a, b)


func _pick(list: Array) -> int:
	return list[_rng.randi_range(0, list.size() - 1)]


func _step(frames: Array, time: float, fps: float = 0.0, vx: float = 0.0, vy: float = 0.0,
		arc: float = 0.0, extra: Dictionary = {}) -> Dictionary:
	var s := {"frames": frames, "time": time, "fps": fps, "vx": vx, "vy": vy, "arc": arc, "at": 0.0}
	for k in extra:
		s[k] = extra[k]
	return s


## What he does now: chase a butterfly in reach, else wander, run, leap,
## groom, or go scratch an edge.
func _next(c: Dictionary) -> void:
	var p: Array = []
	c["plan"] = p
	var f = _fly
	# A butterfly within reach is all that matters.
	if f != null and not bool(f.get("leaving", false)) \
			and absf(float(f["x"]) - float(c["x"])) < 300.0 * _s \
			and absf(float(f["y"]) - float(c["y"])) < 220.0 * _s:
		var dx: float = float(f["x"]) - float(c["x"])
		c["dir"] = 1.0 if dx > 0.0 else -1.0
		if absf(dx) > 70.0 * _s:
			p.append(_step(RUN, minf(1.2, (absf(dx) - 50.0 * _s) / (RUN_SPEED * _s)), 12.0,
				RUN_SPEED * _s, maxf(-60.0, minf(60.0, (float(f["y"]) + 40.0 * _s - float(c["y"])) * 0.8))))
			f["startle"] = 1.0
			return
		if float(c["y"]) - float(f["y"]) > 70.0 * _s:
			# It is overhead: spring up after it.
			p.append(_step([1800], 0.2))
			p.append(_step([1801, 1802], 0.35, 6.0, 0.0, 0.0, 90.0 * _s))
			p.append(_step([1803], 0.25))
		else:
			p.append(_step([1750, 1751], _rand_f(0.6, 1.2), 4.0))
			p.append(_step([1752], 0.35, 0.0, 120.0 * _s, 0.0, 40.0 * _s))
			p.append(_step([1753], 0.4))
		f["startle"] = 1.0
		return
	var r := _rng.randf()
	if r < 0.1:
		_leave(c, p)
	elif r < 0.32:
		# Wander somewhere — anywhere on the screen, top to bottom.
		var tx := _rand_f(_size.x * 0.05, _size.x * 0.95)
		var ty := _rand_f(_size.y * 0.08, _size.y * 0.97)
		c["dir"] = 1.0 if tx > float(c["x"]) else -1.0
		var t: float = maxf(0.8, absf(tx - float(c["x"])) / (WALK_SPEED * _s))
		p.append(_step(WALK, t, 10.0, WALK_SPEED * _s, (ty - float(c["y"])) / t))
	elif r < 0.44:
		c["dir"] = 1.0 if _rng.randf() < 0.5 else -1.0
		p.append(_step(RUN, _rand_f(0.8, 1.8), 12.0, RUN_SPEED * _s, _rand_f(-30.0, 30.0) * _s))
		if _rng.randf() < 0.5:
			_leap(p)
	elif r < 0.52:
		_leap(p)
	elif r < 0.78:
		# Turn round, sit, and see to himself.
		p.append(_step([1050], 0.15))
		p.append(_step([1100], 0.15))
		var sit: int = _pick([1200, 1600, 1850, 1150])
		p.append(_step([sit], _rand_f(0.8, 2.5)))
		var then := _rng.randf()
		if then < 0.45:
			p.append(_step(PREEN, _rand_f(2.0, 5.0), 6.0))
			p.append(_step([1200], _rand_f(0.5, 1.5)))
		elif then < 0.65:
			p.append(_step([1900, sit], _rand_f(1.5, 3.0), 2.0))
		elif then < 0.8:
			p.append(_step([1950], _rand_f(4.0, 10.0)))
			p.append(_step([sit], 0.8))
		p.append(_step([1100], 0.15))
		p.append(_step([1050], 0.15))
	else:
		# Off to the nearest side, to scratch it.
		c["dir"] = 1.0 if float(c["x"]) > _size.x / 2.0 else -1.0
		var edge: float = _size.x - 24.0 * _s if float(c["dir"]) > 0.0 else 24.0 * _s
		var run: float = absf(edge - float(c["x"])) / (WALK_SPEED * _s)
		p.append(_step(WALK, run, 10.0, WALK_SPEED * _s, 0.0, 0.0, {"stopAt": edge}))
		p.append(_step([1650], 0.3))
		p.append(_step([1651], 0.3))
		p.append(_step([1700, 1701], _rand_f(1.5, 3.5), 6.0))
		p.append(_step([1651], 0.3))
		p.append(_step([1650], 0.3))
		p.append(_step([1000], 0.05, 0.0, 0.0, 0.0, 0.0, {"turn": true}))


func _leap(p: Array) -> void:
	p.append(_step([1351], 0.12, 0.0, RUN_SPEED * _s))
	p.append(_step([1450], 0.55, 0.0, 220.0 * _s, 0.0, 60.0 * _s))
	p.append(_step([1353], 0.15, 0.0, 100.0 * _s))


## He doesn't stay on the screen: run off a side, or off the top or bottom.
func _leave(c: Dictionary, p: Array) -> void:
	var up: bool = float(c["y"]) < _size.y * 0.3
	var down: bool = float(c["y"]) > _size.y * 0.8
	c["dir"] = 1.0 if float(c["x"]) > _size.x / 2.0 else -1.0
	var edge: float = _size.x - float(c["x"]) if float(c["dir"]) > 0.0 else float(c["x"])
	if up or down:
		p.append(_step(RUN, 0.3, 12.0, RUN_SPEED * _s, 0.0, 0.0, {"leaving": true}))
		p.append(_step([1450] if up else [1752], 2.0, 0.0, RUN_SPEED * _s,
			(-1.0 if up else 1.0) * 190.0 * _s, 0.0, {"leaving": true}))
	else:
		p.append(_step(RUN, (edge + 80.0 * _s) / (RUN_SPEED * _s), 12.0, RUN_SPEED * _s,
			0.0, 0.0, {"leaving": true}))
	p.append(_step([1000], _rand_f(1.0, 6.0), 0.0, 0.0, 0.0, 0.0, {"away": true}))


## Come back in from an edge — sometimes dropping in from the top in the pounce.
func _enter(c: Dictionary) -> void:
	var p: Array = c["plan"]
	var r := _rng.randf()
	c["dir"] = 1.0 if _rng.randf() < 0.5 else -1.0
	c["x"] = -40.0 * _s if float(c["dir"]) > 0.0 else _size.x + 40.0 * _s
	if r < 0.3:
		c["y"] = -10.0 * _s
		c["x"] = _rand_f(0.0, _size.x * 0.3) if float(c["dir"]) > 0.0 else _rand_f(_size.x * 0.7, _size.x)
		p.push_front(_step(RUN, _rand_f(0.6, 1.4), 12.0, RUN_SPEED * _s))
		p.push_front(_step([1752], _rand_f(0.5, 1.0), 0.0, RUN_SPEED * _s, 120.0 * _s, 0.0, {"leaving": true}))
	else:
		c["y"] = _rand_f(_size.y * 0.15, _size.y * 0.95)
		p.push_front(_step(WALK, _rand_f(2.0, 5.0), 10.0, WALK_SPEED * _s))


func _move(c: Dictionary, dt: float) -> void:
	var p: Array = c["plan"]
	if p.is_empty():
		_next(c)
		p = c["plan"]
	if p.is_empty():
		return
	var st: Dictionary = p[0]
	if bool(st.get("turn", false)) and not bool(st.get("turned", false)):
		c["dir"] = -float(c["dir"])
		st["turned"] = true
	var time: float = float(st["time"])
	st["at"] = float(st.get("at", 0.0)) + dt
	if bool(st.get("away", false)):
		c["gone"] = true
		if float(st["at"]) >= time:
			p.pop_front()
			c["gone"] = false
			_enter(c)
		return
	var fps: float = float(st.get("fps", 0.0)) if float(st.get("fps", 0.0)) > 0.0 else 1.0
	var frames: Array = st["frames"]
	c["frame"] = int(frames[int(st["at"] * fps) % frames.size()])
	var vx: float = float(st.get("vx", 0.0))
	if vx != 0.0:
		var nx: float = float(c["x"]) + float(c["dir"]) * vx * dt
		if st.has("stopAt"):
			var stop_at: float = float(st["stopAt"])
			if (float(c["dir"]) > 0.0 and nx >= stop_at) or (float(c["dir"]) < 0.0 and nx <= stop_at):
				nx = stop_at
				st["at"] = time
		c["x"] = nx
	var vy: float = float(st.get("vy", 0.0))
	if vy != 0.0:
		c["y"] = float(c["y"]) + vy * dt
	var arc: float = float(st.get("arc", 0.0))
	c["lift"] = sin(minf(1.0, float(st["at"]) / maxf(time, 0.0001)) * PI) * arc if arc != 0.0 else 0.0
	# Unless he is on his way off, stay on the screen; turn round at the sides.
	if not bool(st.get("leaving", false)):
		var margin := 30.0 * _s
		if float(c["x"]) < margin and float(c["dir"]) < 0.0 and not st.has("stopAt"):
			c["x"] = margin
			c["dir"] = 1.0
		if float(c["x"]) > _size.x - margin and float(c["dir"]) > 0.0 and not st.has("stopAt"):
			c["x"] = _size.x - margin
			c["dir"] = -1.0
		c["y"] = clampf(float(c["y"]), 52.0 * _s, _size.y - 2.0)
	if float(st["at"]) >= time:
		p.pop_front()


## The butterfly: turns up by chance, cruises on a wandering heading, startles
## upward when a cat goes after it, and leaves after a while.
func _flutter_by(dt: float) -> void:
	if _fly == null:
		if _flutter >= 1.0e17 or _rng.randf() < _flutter * dt:
			var from_left := _rng.randf() < 0.5
			_fly = {
				"x": -20.0 if from_left else _size.x + 20.0,
				"y": _rand_f(_size.y * 0.2, _size.y * 0.7),
				"a": 0.0 if from_left else PI,
				"t": 0.0,
				"life": _rand_f(12.0, 30.0),
				"startle": 0.0,
				"leaving": false,
			}
		return
	var f: Dictionary = _fly
	f["t"] = float(f["t"]) + dt
	if float(f["t"]) > float(f["life"]):
		f["leaving"] = true
	var startle: float = float(f.get("startle", 0.0))
	var speed: float = (190.0 if startle > 0.0 else FLY_SPEED) * _s
	f["startle"] = maxf(0.0, startle - dt * 0.5)
	# Flutter: the heading wanders; startled, it climbs.
	var a: float = float(f["a"]) + _rand_f(-3.0, 3.0) * dt
	if startle > 0.0:
		a += (-PI / 2.0 - float(f["a"])) * dt * 2.0
	f["a"] = a
	if not bool(f["leaving"]):
		if float(f["x"]) < 40.0:
			f["a"] = _rand_f(-0.5, 0.5)
		if float(f["x"]) > _size.x - 40.0:
			f["a"] = PI + _rand_f(-0.5, 0.5)
		if float(f["y"]) < _size.y * 0.12:
			f["a"] = _rand_f(0.3, 2.8)
		if float(f["y"]) > _size.y * 0.8:
			f["a"] = -_rand_f(0.3, 2.8)
	var vx := cos(float(f["a"])) * speed
	var vy := sin(float(f["a"])) * speed
	f["x"] = float(f["x"]) + vx * dt
	f["y"] = float(f["y"]) + vy * dt + sin(float(f["t"]) * 9.0) * 20.0 * _s * dt
	if bool(f["leaving"]) and (float(f["x"]) < -60.0 or float(f["x"]) > _size.x + 60.0 \
			or float(f["y"]) < -60.0 or float(f["y"]) > _size.y + 60.0):
		_fly = null


## Which butterfly frame: the heading picks the pose, the clock picks the flap.
func _fly_frame(f: Dictionary) -> Dictionary:
	var vx := cos(float(f["a"]))
	var vy := sin(float(f["a"]))
	var group := 150
	if absf(vy) > 0.8:
		group = 152
	elif absf(vy) > 0.4:
		group = 151
	elif absf(vx) > 0.9:
		group = 153
	var flap: int = int(float(f["t"]) * 12.0) % (2 if group == 152 else 3)
	var id: int = group * 100 + (2 if group == 152 and flap == 1 else flap)
	return {"id": id, "flip": vx < 0.0}
