extends "res://scripts/module_base.gd"
## Mandelbrot — progressive compute-and-zoom, rows painted per frame like the CRT era.

const W := 256
const MAX_ITER := 96
const ZOOMS := [Vector2(-0.5, 0.0), Vector2(-0.7436438, 0.1318259),
	Vector2(-1.25066, 0.02012), Vector2(-0.743645, 0.131826)]
var _zoom_i := 0
var _rows_done := 0
var _img: Image
var _tex: ImageTexture
var _hold := 0.0

func _ready() -> void:
	_start_zoom()

func _start_zoom() -> void:
	_rows_done = 0
	var h := maxi(32, int(W * get_viewport_rect().size.y / maxf(get_viewport_rect().size.x, 1.0)))
	_img = Image.create(W, h, false, Image.FORMAT_RGB8)
	if _tex == null:
		_tex = ImageTexture.create_from_image(_img)

func _frame(now: float, delta: float, size: Vector2) -> void:
	if _img == null:
		return
	if _rows_done >= _img.get_height():
		_hold += delta
		if _hold > 4.0:
			_zoom_i = (_zoom_i + 1) % ZOOMS.size()
			_start_zoom()
		return
	var h := _img.get_height()
	var scale0 := 3.2 / pow(4.0, float(_zoom_i))
	var c0: Vector2 = ZOOMS[_zoom_i]
	var upto := mini(_img.get_height(), _rows_done + maxi(2, int(h * delta * 4.0)))
	for y in range(_rows_done, upto):
		var v := (float(y) / float(h)) * 2.0 - 1.0
		for x in W:
			var u := (float(x) / float(W)) * 2.0 - 1.0
			var c := Vector2(c0.x + u * scale0 * 0.5 + (c0.y * 0.0), c0.y + v * scale0 * 0.5 * 1.0)
			var z := Vector2.ZERO
			var i := 0
			while i < MAX_ITER and z.length_squared() <= 4.0:
				z = Vector2(z.x * z.x - z.y * z.y, 2.0 * z.x * z.y) + c
				i += 1
			var col := Color(0, 0, 0)
			if i < MAX_ITER:
				var nu := float(i) - log(log(z.length()) ) / log(2.0)
				var t := fmod(nu / 8.0, 1.0)
				col = Color(0.5 + 0.5 * cos(TAU * (t + 0.0)), 0.5 + 0.5 * cos(TAU * (t + 0.4)), 0.5 + 0.5 * cos(TAU * (t + 0.6)))
			_img.set_pixel(x, y, col)
	_rows_done = upto
	_tex.update(_img)
	draw_texture_rect(_tex, Rect2(Vector2.ZERO, size), false)
