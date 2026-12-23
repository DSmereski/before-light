extends "res://scripts/module_base.gd"
## Port of After Dark's Daredevil Dan (DAREDEVI.AD), from the reference JS
## (after-dark-ref all/modules/daredevil.js, checked against the module under
## Wine 2026-10-15).
##
## The show: a stunt is staged between two ramps - a row of school buses, a
## piranha tank, or flaming pillars. Dan warms the bike off-screen left, comes
## back from the right at ground level, up the right ramp in a wheelie and
## over. Clear the obstacle and the next of its kind is bigger (buses 1..9,
## tank 4..8, pillars 2..5); miss it and the bike breaks apart, an OW! floats
## up and an ambulance collects him. Now and then a monster truck comes in
## behind him and flattens the lot; between stunts he sometimes leaves on a
## rocket.
##
## Insurance Risk ($500-$100,000) sets how often the jump goes wrong:
## params.risk indexes CRASH (0..4, default 2 = "$5,000").
##
## Still guessed by the reference: the odds of each stunt, of the truck and
## the rocket, and how high the jump arcs - ported as the JS has them.

const RISKS: Array = ["$500", "$1,000", "$5,000", "$10,000", "$100,000"]
## Chance one jump goes wrong, per risk tier; bigger obstacles are worse.
const CRASH: Array = [0.04, 0.08, 0.14, 0.22, 0.35]
const SPEED: float = 430.0
const BUS: float = 53.0
const PILLAR: float = 54.0
const RAMP: float = 70.0
const LANE: float = 63.0
## The rise the art gives a 70 px ramp (the JS's 35 px at scale 1).
const RAMP_RISE: float = 35.0
const ART_MODULE: String = "daredevi"

@export var params: Dictionary = {"risk": 2}

var _art: AdArt = null
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _t: float = 0.0
var _last_size: Vector2 = Vector2.ZERO
var _s: float = 1.0
var _w: float = 0.0
var _h: float = 0.0
var _crash: float = 0.14
var _buses: int = 1
var _tank: int = 4
var _pillars: int = 2
var _stunt: String = "buses"
var _ground: float = 0.0
var _size: float = 0.0
var _x0: float = 0.0
var _x1: float = 0.0
var _ramp_l: float = 0.0
var _ramp_r: float = 0.0
var _fails: bool = false
var _flat: bool = false
## {} when no truck this stunt, else {"x": float, "on": bool}.
var _truck: Dictionary = {}
## Dan: {"mode": String, "x": float, "t": float} (+ "y"/"up" for the rocket).
var _dan: Dictionary = {}
## {} until he lands short, then {"x": float, "y": float}.
var _wreck: Dictionary = {}
## {} until it arrives, then {"x": float, "wait": float, "loaded": bool}.
var _ambulance: Dictionary = {}
var _fish: Array = [0.0, 1.3, 2.6]

func _ready() -> void:
	_rng.seed = 0xD0D1
	_art = AdArt.for_module(ART_MODULE)
	var risk_i: int = clampi(int(params.get("risk", 2)), 0, CRASH.size() - 1)
	_crash = float(CRASH[risk_i])

func _frame(now: float, delta: float, size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	if _art == null:
		return
	if size != _last_size:
		_last_size = size
		_w = size.x
		_h = size.y
		_s = maxf(1.0, roundf(minf(size.x, size.y) / 768.0))
		_stage()
	if _dan.is_empty():
		return
	_t = now
	var d: Dictionary = _dan
	d["t"] = float(d["t"]) + delta
	var v: float = SPEED * _s
	if str(d["mode"]) == "rocket":
		_rocket(d, delta, v)
		return
	_scenery()
	match str(d["mode"]):
		"warm":
			_warm(d, delta, v)
		"approach":
			_approach(d, delta, v)
		"air":
			_air(d, delta, v)
		"away":
			_away(d, delta, v)
		"crash":
			_aftermath(d, delta)
	if not _truck.is_empty():
		_monster(d, delta)

## Set up the next stunt, somewhere new on the screen.
func _stage() -> void:
	var r: float = _rng.randf()
	_stunt = "buses" if r < 0.6 else ("tank" if r < 0.8 else "fire")
	_ground = roundf(_rand(0.36, 0.64) * _h)
	if _stunt == "buses":
		_size = float(_buses) * BUS * _s
	elif _stunt == "tank":
		_size = float(_tank) * 50.0 * _s
	else:
		_size = float(_pillars - 1) * PILLAR * _s + 15.0 * _s
	_x0 = roundf(_w / 2.0 - _size / 2.0)
	_x1 = _x0 + _size
	_ramp_l = _x0 - 28.0 * _s - RAMP * _s
	_ramp_r = _x1 + 28.0 * _s
	var n: float = float(_buses) if _stunt == "buses" else (float(_tank - 2) if _stunt == "tank" else float(_pillars))
	_fails = _rng.randf() < minf(0.8, _crash * (0.6 + n * 0.25))
	if not _fails and _stunt == "buses" and _rng.randf() < 0.15:
		_truck = {"x": 0.0, "on": false}
	else:
		_truck = {}
	_flat = false
	_dan = {"mode": "warm", "x": -40.0 * _s, "t": 0.0}
	_wreck = {}
	_ambulance = {}
	_fish = [0.0, 1.3, 2.6]

func _rand(a: float, b: float) -> float:
	return a + _rng.randf() * (b - a)

## The jump was made: the next of its kind is bigger.
func _grow() -> void:
	if _stunt == "buses":
		_buses = 1 if _buses >= 9 else _buses + 1
	elif _stunt == "tank":
		_tank = 4 if _tank >= 8 else _tank + 1
	elif _stunt == "fire":
		_pillars = 2 if _pillars >= 5 else _pillars + 1

## The next stunt - or, sometimes first, a ride on a rocket.
func _next() -> void:
	if _rng.randf() < 0.12:
		_dan = {"mode": "rocket", "x": -40.0 * _s, "y": _rand(0.4, 0.8) * _h, "t": 0.0, "up": false}
		return
	_stage()

## Frame `idx` of `seq` with its bottom middle at (x, y), optionally mirrored
## or squashed flat (the JS's put(): dest height 4*s when squashed).
func _put(seq: String, idx: int, x: float, y: float, flip: bool = false, squash: bool = false) -> void:
	if _art == null or not _art.has_sequence(seq):
		return
	var fr: Rect2 = _art.frame_rect(seq, idx)
	if fr.size.x <= 0.0 or fr.size.y <= 0.0:
		return
	var fw: float = fr.size.x * _s
	var fh: float = maxf(2.0, 4.0 * _s) if squash else fr.size.y * _s
	_art.draw_frame_stretched(self, seq, idx, Rect2(x - fw / 2.0, y - fh, fw, fh), flip)

## Dan on his bike, facing the way he is going (the art faces left).
func _rider(x: float, y: float, dir: float, wheelie: bool = false) -> void:
	var flip: bool = dir > 0.0
	var side: float = -1.0 if flip else 1.0
	if wheelie:
		_put("1000", 1, x, y, flip)
		_put("1003", 0, x + side * 6.0 * _s, y - 10.0 * _s, flip)
	else:
		_put("1000", 0, x, y, flip)
		_put("1003", int(_t * 6.0) % 4, x + side * 6.0 * _s, y - 4.0 * _s, flip)

## The ramps and the obstacle of the current stunt.
func _scenery() -> void:
	var g: float = _ground
	# The ramps' high ends face in: the art's is on its left.
	_put("1050", 0, _ramp_l + RAMP * _s / 2.0, g, true, _flat)
	_put("1050", 0, _ramp_r + RAMP * _s / 2.0, g, false, _flat)
	if _stunt == "buses":
		for i in range(_buses):
			_put("1010", 0, _x0 + (float(i) + 0.5) * BUS * _s, g, false, _flat)
	elif _stunt == "fire":
		for i in range(_pillars):
			var px: float = _x0 + 7.0 * _s + float(i) * PILLAR * _s
			_put("1041", 0, px, g)
			_put("1040", int(_t * 8.0) + i, px, g - 44.0 * _s)
	else:
		# The tank: its glass in strips, darker at the ends.
		var count: int = _art.frame_count("1070")
		if count > 0:
			var x: float = _x0
			while x < _x1:
				var u: float = (x - _x0) / maxf(1.0, _size)
				var k: int = int(roundf((1.0 - absf(u * 2.0 - 1.0)) * float(count - 1)))
				_art.draw_frame_stretched(self, "1070", k, Rect2(x, g - 24.0 * _s, 5.0 * _s, 24.0 * _s))
				x += 5.0 * _s
		# Piranhas jump out and fall back in with a splash.
		for i in range(_fish.size()):
			var ph: float = fposmod(_t + float(_fish[i]), 3.2)
			var fx: float = _x0 + _size * (0.2 + 0.3 * float(i))
			if ph < 0.8:
				_put("1060", int(ph * 6.0), fx, g - 24.0 * _s - sin(ph / 0.8 * PI) * 50.0 * _s, i % 2 == 1)
			elif ph < 1.1:
				_put("1080", int((ph - 0.8) * 10.0), fx, g - 20.0 * _s)

## Warming up the motorcycle, in front of the stage.
func _warm(d: Dictionary, delta: float, v: float) -> void:
	d["x"] = float(d["x"]) + v * delta
	_rider(float(d["x"]), _ground + LANE * _s, 1.0, false)
	if float(d["x"]) > _w + 40.0 * _s:
		d["mode"] = "approach"
		d["x"] = _w + 40.0 * _s
		d["t"] = 0.0

## Back from the right at ground level, up the right-hand ramp in a wheelie.
func _approach(d: Dictionary, delta: float, v: float) -> void:
	d["x"] = float(d["x"]) - v * delta
	var top: float = _ramp_r + RAMP * _s
	var on_ramp: bool = float(d["x"]) < top
	var y: float = _ground - (top - float(d["x"])) / (RAMP * _s) * RAMP_RISE * _s if on_ramp else _ground
	_rider(float(d["x"]), y, -1.0, on_ramp)
	if float(d["x"]) <= _ramp_r:
		d["mode"] = "air"
		d["t"] = 0.0
		d["from"] = float(d["x"])
		d["to"] = _x0 + _size * _rand(0.25, 0.75) if _fails else _ramp_l + RAMP * _s

## The jump itself: an arc from the right ramp, short (fails) or clean.
func _air(d: Dictionary, _delta: float, v: float) -> void:
	var from: float = float(d["from"])
	var to: float = float(d["to"])
	var span: float = from - to
	var k: float = minf(1.0, float(d["t"]) * v / span) if span > 0.0 else 1.0
	var x: float = from - span * k
	var lift: float = sin(k * PI) * (50.0 + span / _s * 0.15) * _s
	var base: float = _ground - RAMP_RISE * _s + (k * RAMP_RISE * _s if _fails else 0.0)
	_rider(x, base - lift, -1.0, true)
	if k >= 1.0:
		d["t"] = 0.0
		if _fails:
			d["mode"] = "crash"
			_wreck = {"x": x, "y": base}
		else:
			d["mode"] = "away"
			_grow()

## Down the left ramp and off.
func _away(d: Dictionary, delta: float, v: float) -> void:
	d["x"] = float(d["x"]) - v * delta
	var down: float = _ramp_l + RAMP * _s - float(d["x"])
	var y: float = _ground - RAMP_RISE * _s + down / (RAMP * _s) * RAMP_RISE * _s if down < RAMP * _s else _ground
	_rider(float(d["x"]), y, -1.0, false)
	if float(d["x"]) < -60.0 * _s and (_truck.is_empty() or float(_truck.get("x", 0.0)) < -120.0 * _s):
		_next()

## The miss: bike in pieces, an OW!, and the ambulance comes and gets him.
func _aftermath(d: Dictionary, delta: float) -> void:
	var g: float = _ground
	var wr: Dictionary = _wreck
	var top: float = g - 24.0 * _s if _stunt == "tank" else (g - 44.0 * _s if _stunt == "buses" else g)
	var dt: float = float(d["t"])
	var loaded: bool = not _ambulance.is_empty() and bool(_ambulance.get("loaded", false))
	if _stunt == "tank":
		if dt < 0.6:
			_put("1080", int(dt * 5.0), float(wr.get("x", _x0)), top + 4.0 * _s)
	else:
		# The bike in pieces, a wheel off it, Dan flat on his back.
		_put("1000", 2 + int(dt * 6.0) % 3, float(wr.get("x", _x0)) - 20.0 * _s, top)
		_put("1001", int(dt * 12.0), float(wr.get("x", _x0)) + 30.0 * _s + minf(dt, 1.0) * 40.0 * _s, top)
		if not loaded:
			_put("1003", 6, float(wr.get("x", _x0)) + 10.0 * _s, top)
		if _stunt == "fire" and dt < 3.0:
			_put("1006", int(dt * 8.0), float(wr.get("x", _x0)) + 10.0 * _s, top - 4.0 * _s)
	if dt > 0.6 and dt < 4.0 and not loaded:
		_put("1030", 0, float(wr.get("x", _x0)) + 10.0 * _s, top - 22.0 * _s)
	if dt > 2.0 and _ambulance.is_empty():
		_ambulance = {"x": -40.0 * _s, "wait": 0.0, "loaded": false}
	if not _ambulance.is_empty():
		var stop: float = _ramp_l - 40.0 * _s
		if not bool(_ambulance["loaded"]):
			_ambulance["x"] = minf(stop, float(_ambulance["x"]) + 300.0 * _s * delta)
			if float(_ambulance["x"]) == stop:
				_ambulance["wait"] = float(_ambulance["wait"]) + delta
				if float(_ambulance["wait"]) > 1.5:
					_ambulance["loaded"] = true
		else:
			_ambulance["x"] = float(_ambulance["x"]) + 300.0 * _s * delta
		_put("1020", int(dt * 4.0), float(_ambulance["x"]), g, true)
		if int(dt * 6.0) % 2 == 1:
			_put("1021", 0, float(_ambulance["x"]) + 10.0 * _s, g - 50.0 * _s)
		if bool(_ambulance["loaded"]) and float(_ambulance["x"]) > _w + 60.0 * _s:
			_next()

## The monster truck, in behind him on the approach, flattening the lot.
func _monster(d: Dictionary, delta: float) -> void:
	var tr: Dictionary = _truck
	if not bool(tr.get("on", false)):
		if str(d["mode"]) != "approach" or float(d["x"]) > _ramp_r + RAMP * _s + 150.0 * _s:
			return
		tr["on"] = true
		tr["x"] = _w + 60.0 * _s
	tr["x"] = float(tr["x"]) - SPEED * 0.9 * _s * delta
	if float(tr["x"]) < _ramp_r + RAMP * _s:
		_flat = true
	_put("1100", 0, float(tr["x"]), _ground - 40.0 * _s)
	_put("1101", int(_t * 12.0), float(tr["x"]) - 26.0 * _s, _ground)
	_put("1101", int(_t * 12.0), float(tr["x"]) + 26.0 * _s, _ground)

## Across on the bike, then up and away to the right on a rocket.
func _rocket(d: Dictionary, delta: float, v: float) -> void:
	if not bool(d.get("up", false)):
		d["x"] = float(d["x"]) + v * delta
		_rider(float(d["x"]), float(d.get("y", _h * 0.5)), 1.0, false)
		if float(d["x"]) > _w / 2.0:
			d["up"] = true
		return
	d["x"] = float(d["x"]) + v * 0.75 * delta
	d["y"] = float(d["y"]) - v * 0.75 * delta
	_put("1005", int(float(d["t"]) * 10.0), float(d["x"]) - 24.0 * _s, float(d["y"]) + 12.0 * _s)
	_rider(float(d["x"]), float(d["y"]), 1.0, true)
	if float(d["y"]) < -60.0 * _s or float(d["x"]) > _w + 60.0 * _s:
		_stage()
