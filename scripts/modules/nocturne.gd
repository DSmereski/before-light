extends "res://scripts/module_base.gd"
## Nocturnes — NOCTURNE.AD (1992, Berkeley Systems), ported from the module.
##
## Its own description is all it needs: "NOCTURNES (tm) Lions and tigers and
## bears, oh my! To hear the crickets, use the sound control."
##
## Ported from after-dark-ref all/modules/nocturne.js. Its one bitmap is a
## sheet of eyes, 32x16 a pair: five kinds of creature down the side and three
## stages of a blink across — open, half shut, all but shut. Pairs open
## somewhere in the dark, look out for a while, blink now and then, and close
## again. The panel's Density is how many are out there (the default is Lots);
## Color tints them. The reference notes the module loads in Wine but never
## makes a single BitBlt there, so this follows the code, not a capture.
##
## The original pre-tints the sheet once per kind (source-in with the tint).
## That is done here the same way — five tinted textures built once from the
## shipped PNG — because modulating a black eye by yellow gives black, not
## yellow. With Color off the tint is white, as in the original.

@export var params := {
	"density": 3,     # 0 sparse (3), 1 a few (6), 2 a bunch (12), 3 lots (22)
	"color": true,    # tint the eyes; off draws them white
}

const ART := "nocturne"
const PAIRS := [3, 6, 12, 22]
const CELL_W := 32
const CELL_H := 16
const KINDS := 5
## Cat, tiger, owl, something small, something smaller.
const TINTS := [
	Color8(255, 255, 85), Color8(255, 170, 0), Color8(255, 255, 170),
	Color8(85, 255, 85), Color8(255, 85, 85),
]

var _rng := RandomNumberGenerator.new()
var _size := Vector2.ZERO
var _count := 22
var _scale := 1
var _sheets: Array = []
var _eyes: Array = []


func _ready() -> void:
	_rng.seed = 0x4EA003
	_count = PAIRS[clampi(int(params.get("density", 3)), 0, 3)]
	_sheets = _tint_sheets()


## source-in tinting: every opaque pixel becomes the tint, alpha untouched.
func _tint_sheets() -> Array:
	var out: Array = []
	var base: Texture2D = AdArt.for_module(ART).bitmap_texture("eyes")
	if base == null:
		return out
	var tinted: bool = bool(params.get("color", true))
	for k in KINDS:
		var img: Image = base.get_image().duplicate()
		var tint: Color = TINTS[k] if tinted else Color.WHITE
		for y in img.get_height():
			for x in img.get_width():
				var p := img.get_pixel(x, y)
				if p.a > 0.0:
					img.set_pixel(x, y, Color(tint.r, tint.g, tint.b, p.a))
		var tex := ImageTexture.create_from_image(img)
		out.append(tex)
	return out


func _frame(_now: float, delta: float, size: Vector2) -> void:
	if size != _size:
		_reset(size)
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK, true)
	if _sheets.is_empty():
		return
	var s := _scale
	for i in _eyes.size():
		var e: Dictionary = _eyes[i]
		if float(e["wait"]) > 0.0:
			e["wait"] = float(e["wait"]) - delta
			continue
		e["age"] = float(e["age"]) + delta
		e["blink"] = float(e["blink"]) - delta
		if float(e["blink"]) <= 0.0:
			e["blinkAt"] = float(e["age"])
			e["blink"] = _rng.randf_range(1.5, 5.0)
		if float(e["age"]) >= float(e["life"]):
			_eyes[i] = _spawn(size, 0.0)
			continue
		var st := _stage(e)
		if st < 0:
			continue
		var sheet: Texture2D = _sheets[int(e["kind"])]
		draw_texture_rect_region(sheet,
			Rect2(Vector2(round(float(e["x"])), round(float(e["y"]))), Vector2(CELL_W * s, CELL_H * s)),
			Rect2(float(st * CELL_W), float(int(e["kind"]) * CELL_H), float(CELL_W), float(CELL_H)))


func _reset(size: Vector2) -> void:
	_size = size
	_scale = maxi(1, int(round(minf(size.x, size.y) / 400.0)))
	_eyes.clear()
	for i in _count:
		_eyes.append(_spawn(size, _rng.randf_range(0.0, 6.0)))


func _spawn(size: Vector2, delay: float) -> Dictionary:
	var s := _scale
	return {
		"x": _rng.randf_range(0.0, size.x - CELL_W * s),
		"y": _rng.randf_range(0.0, size.y - CELL_H * s),
		"kind": int(_rng.randi_range(0, KINDS - 1)),
		"life": _rng.randf_range(4.0, 14.0),
		"wait": delay if delay > 0.0 else _rng.randf_range(0.5, 4.0),
		"age": 0.0,
		"blink": _rng.randf_range(1.0, 4.0),
		"blinkAt": -1.0,
	}


## Which of the three blink stages to show, or -1 for nothing.
func _stage(e: Dictionary) -> int:
	if float(e["wait"]) > 0.0:
		return -1
	var open := 0.25
	var age := float(e["age"])
	var life := float(e["life"])
	if age < open:
		return 2 - int(floor(age / open * 3.0))
	if age > life - open:
		return mini(2, int(floor((age - (life - open)) / open * 3.0)))
	# A blink: shut and open again in a fifth of a second.
	var blink_at := float(e["blinkAt"])
	if blink_at >= 0.0 and age - blink_at < 0.2:
		var steps := [1, 2, 2, 1]
		var i := int(floor((age - blink_at) / 0.05))
		return steps[i] if i < 4 else 0
	return 0
