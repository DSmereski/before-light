extends Node2D
## Zen / Marbling — drifting luminous blobs summed into a flowing field.
## Computed at low res every frame and upscaled smooth, like the original's chunky glow.

const RW := 192
var _tex: ImageTexture
var _img: Image
var _blobs: Array[Vector3] = []
var _h := 108

func _ready() -> void:
	for i in 4:
		_blobs.append(Vector3(randf(), randf(), randf_range(0.3, 0.8) + i * 0.13))

func _frame(now: float, delta: float, size: Vector2) -> void:
	var rh := maxi(32, int(RW * size.y / maxf(size.x, 1.0)))
	if _img == null or _img.get_height() != rh:
		_img = Image.create(RW, rh, false, Image.FORMAT_RGB8)
	var sigma2 := 0.02
	for y in rh:
		var v := float(y) / float(rh)
		for x in RW:
			var u := float(x) / float(RW)
			var acc := 0.0
			for b in _blobs:
				var bx := 0.5 + 0.42 * sin(now * b.z * 0.6 + b.x * TAU)
				var by := 0.5 + 0.42 * cos(now * b.z * 0.5 + b.y * TAU)
				var dx := u - bx
				var dy := v - by
				acc += exp(-(dx * dx + dy * dy) / sigma2)
			var f := clampf(acc, 0.0, 1.0)
			var col := Color(
				0.5 + 0.5 * cos(TAU * (f + 0.00)),
				0.5 + 0.5 * cos(TAU * (f + 0.35)),
				0.5 + 0.5 * cos(TAU * (f + 0.62)))
			col = col.linear_srgb_to_srgb() if false else col
			_img.set_pixel(x, y, col)
	if _tex == null:
		_tex = ImageTexture.create_from_image(_img)
	else:
		_tex.update(_img)
	draw_texture_rect(_tex, Rect2(Vector2.ZERO, size), false)
