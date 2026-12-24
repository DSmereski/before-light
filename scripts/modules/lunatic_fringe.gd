extends "res://scripts/module_base.gd"
## Lunatic Fringe — the original space-battle vignette rebuilt from the real
## LUNATIC.AD sprites (docs/ref_mapping.json -> assets/ad/lunatic/). The
## shared AdArt loader supports only 'sequences'/'bitmaps', not this asset's
## 'strips' format, so the index is parsed here directly and each PNG strip is
## loaded via load(). The player ship and four drifting aliens turn through
## their rotation strips and trade shots across a twinkling starfield.

const DIR := "res://assets/ad/lunatic/"
const ALIENS: Array[String] = ["alien2", "alien3", "puffer", "orb"]
const SHOTS: Array[String] = ["shot0", "shot1", "shot2"]
const STAR_COUNT := 140
const SHOT_LIFE := 1.2
const FLASH_LIFE := 0.35
const MAX_SHOTS := 4

var _rng := RandomNumberGenerator.new()
var _tex: Dictionary = {}
var _frames: Dictionary = {}
var _nf: Dictionary = {}
var _w: Dictionary = {}
var _stars: Array[Vector3] = []
var _actors: Array[Dictionary] = []
var _shots: Array[Dictionary] = []
var _flashes: Array[Dictionary] = []
var _shot_cd: float = 1.0

func _ready() -> void:
	_rng.seed = 0x1FACED
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR + "index.json"))
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var sp: Dictionary = parsed["sprites"]
	for key in sp:
		var name_s: String = str(key)
		var entry: Dictionary = sp[key]
		_tex[name_s] = load(DIR + str(entry["file"]))
		_frames[name_s] = entry["frames"]
		_nf[name_s] = (entry["frames"] as Array).size()
		_w[name_s] = int(entry["w"])
	for i in STAR_COUNT:
		_stars.append(Vector3(_rng.randf(), _rng.randf(), _rng.randf_range(0.0, TAU)))
	_add_actor("ship", 0.055)
	for a in ALIENS:
		_add_actor(a, _rng.randf_range(0.03, 0.06))

func _add_actor(spr: String, spd: float) -> void:
	_actors.append({
		"spr": spr,
		"pos": Vector2(_rng.randf(), _rng.randf()),
		"spd": spd,
		"ph1": _rng.randf_range(0.0, TAU),
		"ph2": _rng.randf_range(0.0, TAU),
		"f1": _rng.randf_range(0.11, 0.23),
		"f2": _rng.randf_range(0.31, 0.57),
	})

func _frame(now: float, delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0 or _tex.is_empty() or _actors.is_empty():
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.01, 0.028), true)
	for st in _stars:
		var tw: float = 0.35 + 0.65 * pow(0.5 + 0.5 * sin(now * 1.4 + st.z), 2.0)
		draw_circle(Vector2(st.x, st.y) * size, maxf(0.8, size.y * 0.0011),
			Color(0.8, 0.85, 1.0, tw * 0.8))
	var sc: float = clampf(size.y / 720.0, 1.0, 2.5)
	for act in _actors:
		var ang: float = float(act["ph1"]) \
			+ 0.9 * sin(now * float(act["f1"])) \
			+ 0.5 * sin(now * float(act["f2"]) + float(act["ph2"]))
		var vel: Vector2 = Vector2(cos(ang), sin(ang)) * float(act["spd"])
		var old_p: Vector2 = act["pos"]
		var p := Vector2(fposmod(old_p.x + vel.x * delta, 1.0), fposmod(old_p.y + vel.y * delta, 1.0))
		act["pos"] = p
		var name_s: String = act["spr"]
		var n: int = maxi(1, int(_nf[name_s]))
		var k: int = int(round(fposmod(atan2(vel.x, -vel.y) / TAU, 1.0) * float(n))) % n
		var fy: Array = (_frames[name_s] as Array)[k]
		var src := Rect2(0.0, float(fy[0]), float(_w[name_s]), float(fy[1]))
		var dst_sz := Vector2(float(_w[name_s]), float(fy[1])) * sc
		draw_texture_rect_region(_tex[name_s], Rect2(p * size - dst_sz * 0.5, dst_sz), src)
	_update_shots(delta)
	for sht in _shots:
		var s_name: String = sht["spr"]
		var s_fy: Array = (_frames[s_name] as Array)[0]
		var s_sz := Vector2(float(_w[s_name]), float(s_fy[1])) * sc
		var s_pos: Vector2 = sht["pos"]
		draw_texture_rect_region(_tex[s_name], Rect2(s_pos * size - s_sz * 0.5, s_sz),
			Rect2(0.0, float(s_fy[0]), float(_w[s_name]), float(s_fy[1])))
	for fl in _flashes:
		var t: float = float(fl["age"]) / FLASH_LIFE
		var r: float = minf(size.x, size.y) * (0.006 + 0.03 * t)
		draw_circle((fl["pos"] as Vector2) * size, r, Color(1.0, 0.95, 0.7, 0.9 * (1.0 - t)))
		draw_circle((fl["pos"] as Vector2) * size, r * 0.45, Color(1.0, 1.0, 0.95, 0.8 * (1.0 - t)))

func _update_shots(delta: float) -> void:
	_shot_cd -= delta
	if _shot_cd <= 0.0 and _shots.size() < MAX_SHOTS:
		_fire_shot()
		_shot_cd = _rng.randf_range(1.2, 2.5)
	var alive: Array[Dictionary] = []
	for sht in _shots:
		var age: float = float(sht["age"]) + delta
		var pos: Vector2 = (sht["pos"] as Vector2) + (sht["vel"] as Vector2) * delta
		if age >= SHOT_LIFE:
			_flashes.append({"pos": pos, "age": 0.0})
		else:
			sht["age"] = age
			sht["pos"] = pos
			alive.append(sht)
	_shots = alive
	var live_f: Array[Dictionary] = []
	for fl in _flashes:
		var f_age: float = float(fl["age"]) + delta
		if f_age < FLASH_LIFE:
			fl["age"] = f_age
			live_f.append(fl)
	_flashes = live_f

func _fire_shot() -> void:
	var ship: Dictionary = _actors[0]
	var target: Dictionary = _actors[1 + _rng.randi_range(0, _actors.size() - 2)]
	var start: Vector2 = ship["pos"]
	var goal: Vector2 = target["pos"]
	_shots.append({
		"spr": SHOTS[_rng.randi_range(0, SHOTS.size() - 1)],
		"pos": start,
		"vel": (goal - start) / SHOT_LIFE,
		"age": 0.0,
	})
