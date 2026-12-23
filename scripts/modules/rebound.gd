extends "res://scripts/module_base.gd"
## Rebound — REBOUND.AD, ported from the decoded rebound.js reference.
##
## Its own description: "Watch plastic or metal balls bounce off each other and
## fly around your monitor." REBOUND.AD stores two balls at each of three sizes;
## the QICT pictures are the ones drawn: even resource IDs are the coloured
## plastic set (qict-1000/1002/1004 = 4, 16 and 32 pixels), odd IDs the metal
## set (qict-1001/1003/1005). The original control panel: Plastic / Metal /
## Both, Wobbly, Clear Screen First, and Not Many / More / Lots More / Bunches /
## Oodles. Measured from the real module under Wine at 1024x768: Balls = n of
## 100 gives n/5 balls (default "Lots More" had 12 up, Oodles 20), and only the
## 16 and 32 pixel balls appear on a full screen — one big in four. Speeds run
## 45..135 px/s scaled by 24/width; collisions are elastic billiard bounces with
## mass going as radius squared, and "Wobbly" turns every wall hit's velocity by
## up to +-0.22 rad. "Clear Screen First" off means the balls fly over the
## Windows 95 desktop (scripts/desktop_source.gd) instead of a black screen.

@export var params := {"ball_type": "both", "balls": "lots more", "wobbly": true, "clear_screen": true}

const ART := "rebound"
## Picture ids per material, by size: 0 tiny (4 px), 1 small (16), 2 big (32).
const BALL_IDS := {
	"plastic": ["qict-1000", "qict-1002", "qict-1004"],
	"metal": ["qict-1001", "qict-1003", "qict-1005"],
}
const BALL_COUNTS := {"not many": 4, "more": 8, "lots more": 12, "bunches": 16, "oodles": 20}
const MAX_BALLS := 20
const BIG_SHARE := 0.25          # one ball in four is a 32 pixel one
const MIN_SPEED := 45.0
const MAX_SPEED := 135.0
const WOBBLE := 0.22

var _rng := RandomNumberGenerator.new()
var _balls: Array = []
var _size := Vector2.ZERO
var _src: DesktopSource  # only when clear_screen is off


func _ready() -> void:
	_rng.seed = 0xFEEDBEEF
	if not bool(params.get("clear_screen", true)):
		_src = DesktopSource.new()
		add_child(_src)


func _resolve_count() -> int:
	var o: Variant = params.get("balls", "lots more")
	var n := -1
	if typeof(o) == TYPE_INT or typeof(o) == TYPE_FLOAT:
		n = int(o)
	else:
		var s := str(o).strip_edges().to_lower()
		if BALL_COUNTS.has(s):
			n = int(BALL_COUNTS[s])
		elif s.is_valid_int():
			n = s.to_int()
	if n <= 0:
		n = int(BALL_COUNTS["lots more"])
	return clampi(n, 1, MAX_BALLS)


## The ids of one size in the chosen material that actually exist in the art.
func _available_ids(type: String, sz: int) -> Array:
	var sets: Array = []
	if type == "both":
		sets = [BALL_IDS["plastic"], BALL_IDS["metal"]]
	else:
		sets = [BALL_IDS.get(type, BALL_IDS["plastic"])]
	var ids: Array = []
	var art := AdArt.for_module(ART)
	for s in sets:
		var id := str(s[sz])
		if art.bitmap_texture(id) != null:
			ids.append(id)
	return ids


func _spawn(w: float, h: float) -> Dictionary:
	var sz := 0
	if minf(w, h) >= 240.0:
		sz = 2 if _rng.randf() < BIG_SHARE else 1
	var ids := _available_ids(str(params.get("ball_type", "both")).to_lower(), sz)
	if ids.is_empty():
		return {}
	var id := str(ids[_rng.randi_range(0, ids.size() - 1)])
	var art := AdArt.for_module(ART)
	var tex := art.bitmap_texture(id)
	if tex == null:
		return {}
	var diameter := tex.get_size().x
	var radius := diameter * 0.5
	var angle := _rng.randf_range(0.0, TAU)
	var speed := _rng.randf_range(MIN_SPEED, MAX_SPEED) * (24.0 / maxf(12.0, diameter))
	return {
		"id": id,
		"radius": radius,
		"x": _rng.randf_range(radius, maxf(radius + 1.0, w - radius)),
		"y": _rng.randf_range(radius, maxf(radius + 1.0, h - radius)),
		"vx": cos(angle) * speed,
		"vy": sin(angle) * speed,
		"mass": radius * radius,
	}


func _reset(w: float, h: float) -> void:
	_balls = []
	for i in _resolve_count():
		var b := _spawn(w, h)
		if not b.is_empty():
			_balls.append(b)


## Two balls that meet bounce apart, as billiard balls do.
func _collide(a: Dictionary, b: Dictionary) -> void:
	var dx := float(b["x"]) - float(a["x"])
	var dy := float(b["y"]) - float(a["y"])
	var reach := float(a["radius"]) + float(b["radius"])
	var d: float = sqrt(dx * dx + dy * dy)
	if d >= reach or d == 0.0:
		return
	var nx := dx / d
	var ny := dy / d
	var push := (reach - d) * 0.5
	a["x"] = float(a["x"]) - nx * push
	a["y"] = float(a["y"]) - ny * push
	b["x"] = float(b["x"]) + nx * push
	b["y"] = float(b["y"]) + ny * push
	var closing := (float(a["vx"]) - float(b["vx"])) * nx + (float(a["vy"]) - float(b["vy"])) * ny
	if closing <= 0.0:
		return
	var k := 2.0 * closing / (float(a["mass"]) + float(b["mass"]))
	a["vx"] = float(a["vx"]) - k * float(b["mass"]) * nx
	a["vy"] = float(a["vy"]) - k * float(b["mass"]) * ny
	b["vx"] = float(b["vx"]) + k * float(a["mass"]) * nx
	b["vy"] = float(b["vy"]) + k * float(a["mass"]) * ny


func _bounce(ball: Dictionary, w: float, h: float) -> void:
	var r := float(ball["radius"])
	var hit := false
	if float(ball["x"]) < r or float(ball["x"]) > w - r:
		ball["x"] = clampf(float(ball["x"]), r, w - r)
		ball["vx"] = -float(ball["vx"])
		hit = true
	if float(ball["y"]) < r or float(ball["y"]) > h - r:
		ball["y"] = clampf(float(ball["y"]), r, h - r)
		ball["vy"] = -float(ball["vy"])
		hit = true
	if hit and bool(params.get("wobbly", true)):
		var turn := _rng.randf_range(-WOBBLE, WOBBLE)
		var c: float = cos(turn)
		var s: float = sin(turn)
		var vx := float(ball["vx"]) * c - float(ball["vy"]) * s
		ball["vy"] = float(ball["vx"]) * s + float(ball["vy"]) * c
		ball["vx"] = vx


func _frame(_now: float, delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var w := size.x
	var h := size.y
	var bg := false
	if _src != null:
		_src.request(size)
		if _src.texture != null:
			draw_texture_rect(_src.texture, Rect2(Vector2.ZERO, size), false)
			bg = true
	if not bg:
		draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK, true)
	if size != _size:
		_size = size
		_reset(w, h)
	for b in _balls:
		b["x"] = float(b["x"]) + float(b["vx"]) * delta
		b["y"] = float(b["y"]) + float(b["vy"]) * delta
	for i in _balls.size():
		for j in range(i + 1, _balls.size()):
			_collide(_balls[i], _balls[j])
	for b in _balls:
		_bounce(b, w, h)
	var art := AdArt.for_module(ART)
	for b in _balls:
		art.draw_bitmap(self, str(b["id"]), Vector2(float(b["x"]), float(b["y"])), false, 1.0, true)
