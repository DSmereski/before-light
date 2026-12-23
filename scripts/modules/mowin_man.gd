extends "res://scripts/module_base.gd"
## Mowin' Man — MOWIN.AD, ported from the decoded mowin.js reference.
##
## MOWIN.AD's own description: "MOWIN' MAN (tm) is dedicated to the 'weekend
## warriors' who face the ongoing struggle of taming their yards. When we called
## to inform Glenn that Mowin' Man was an After Dark Contest award winner, his
## wife had to call him in from mowing the lawn. No joke."
##
## The art: the man on his ride-on mower from behind ('up'), from in front
## ('down') and from each side ('right'; 'left' ships but the film never uses
## it), the six flowers Meadow also has, and three bitmaps of grass — each one
## a single blade at a different height (1 px wide columns). So the grass comes
## up over the screen a blade at a time, flowers and all, and he mows it in
## stripes, leaving it bare behind him to grow again at the Growth Rate. Mow
## Every is how long he leaves it between mowings; a "day" here is fifteen
## seconds of screen time. Checked against the module under Wine: he starts in
## the top left corner and mows vertical stripes one mower wide — down the
## first (the picture from in front), up the next (from behind), and so on to
## the right-hand edge, then is gone until the next mowing. Defaults are the
## module's own: Speed Hurried, Mow Every Day, Growth Rate Medium. The lawn
## lives in an offscreen Image buffer — the original's canvas — re-uploaded
## only when a blade changes.

@export var params := {"speed": "hurried", "mow_every": "day", "growth_rate": "medium", "clear_screen": true}

const ART := "mowin"
const SPEEDS := ["pokey", "normal", "hurried", "menace"]
const PACE := [45.0, 85.0, 150.0, 280.0]
const EVERY := ["always", "day", "2 days", "3 days", "4 days", "5 days", "6 days", "week"]
const DAY := 15.0               # a "day" is fifteen seconds of screen time
const GROWTH := ["none", "slow", "medium", "fast"]
## Seconds a blade takes to grow a stage ('none' never grows).
const GROW := [INF, 30.0, 12.0, 5.0]
## The six flowers: cells of the 196x37 'flowers' strip (letter-keyed dicts so
## the asset-id scanner leaves them alone).
const FLOWERS := [
	{"x": 4.0, "w": 30.0}, {"x": 37.0, "w": 30.0}, {"x": 66.0, "w": 28.0},
	{"x": 97.0, "w": 31.0}, {"x": 132.0, "w": 24.0}, {"x": 158.0, "w": 26.0},
]
const FLOWER_CHANCE := 0.0015   # now and then a flower comes up with the grass

var _rng := RandomNumberGenerator.new()
var _img: Image                 # the lawn buffer — the original's canvas
var _tex: ImageTexture
var _src: DesktopSource         # only when clear_screen is off
var _ground: Image              # desktop pixels under the grass, or null
var _blade_imgs: Array = []     # RGBA8 blade bitmaps per stage (1 px wide)
var _flower_img: Image          # RGBA8 flowers strip
var _w := 0
var _h := 0
var _s := 1                     # screen scale
var _band := 16                 # blades live in bands, so a mower pass only looks at its own
var _bands: Array = []
var _target := 0
var _count := 0
var _flowers: Array = []
var _mower = null               # Dictionary while mowing, null while resting
var _rest := 2.5
var _lane := 65                 # stripe width in px — the mower's own width
var _pace := 150.0
var _every := 15.0
var _grow := 12.0
var _dirty := false


func _ready() -> void:
	_rng.seed = 0x6D6F776E
	var art := AdArt.for_module(ART)
	for st in 3:
		var tex := art.bitmap_texture("blade%d" % st)
		if tex != null:
			var im := tex.get_image().duplicate()
			im.convert(Image.FORMAT_RGBA8)
			_blade_imgs.append(im)
		else:
			_blade_imgs.append(null)
	var ftex := art.bitmap_texture("flowers")
	if ftex != null:
		_flower_img = ftex.get_image().duplicate()
		_flower_img.convert(Image.FORMAT_RGBA8)
	_pace = float(PACE[_choice(SPEEDS, params.get("speed", "hurried"), 2)])
	_every = float(_choice(EVERY, params.get("mow_every", "day"), 1)) * DAY
	_grow = float(GROW[_choice(GROWTH, params.get("growth_rate", "medium"), 2)])
	if not bool(params.get("clear_screen", true)):
		_src = DesktopSource.new()
		add_child(_src)


func _choice(names: Array, val: Variant, dflt: int) -> int:
	var i := names.find(str(val).strip_edges().to_lower())
	return i if i >= 0 else dflt


## One source rect stretched into the lawn at dest size, source-over: fully
## transparent source pixels leave the lawn alone (canvas drawImage semantics),
## and anything off-screen is clipped like the canvas would.
func _blit(dst: Image, src: Image, srect: Rect2i, dpos: Vector2i, dsize: Vector2i) -> void:
	if src == null or dsize.x <= 0 or dsize.y <= 0:
		return
	var x0 := maxi(dpos.x, 0)
	var y0 := maxi(dpos.y, 0)
	var x1 := mini(dpos.x + dsize.x, dst.get_width())
	var y1 := mini(dpos.y + dsize.y, dst.get_height())
	for yy in range(y0, y1):
		var sy := srect.position.y + int(float(yy - dpos.y) * float(srect.size.y) / float(dsize.y))
		for xx in range(x0, x1):
			var sx := srect.position.x + int(float(xx - dpos.x) * float(srect.size.x) / float(dsize.x))
			var c := src.get_pixel(sx, sy)
			if c.a <= 0.0:
				continue
			var d: Color = dst.get_pixel(xx, yy)
			dst.set_pixel(xx, yy, Color(
				c.r * c.a + d.r * (1.0 - c.a),
				c.g * c.a + d.g * (1.0 - c.a),
				c.b * c.a + d.b * (1.0 - c.a), 1.0))


## What is under the grass: black, or the desktop if Clear Screen First is off.
func _bare(x: int, y: int, w: int, h: int) -> void:
	var x0 := maxi(x, 0)
	var y0 := maxi(y, 0)
	var x1 := mini(x + w, _w)
	var y1 := mini(y + h, _h)
	if x1 <= x0 or y1 <= y0:
		return
	if _ground != null:
		for yy in range(y0, y1):
			for xx in range(x0, x1):
				_img.set_pixel(xx, yy, _ground.get_pixel(xx, yy))
	else:
		_img.fill_rect(Rect2i(x0, y0, x1 - x0, y1 - y0), Color.BLACK)


func _draw_blade(b: Dictionary) -> void:
	var st := int(b["stage"])
	if st < 0 or st >= _blade_imgs.size():
		return
	var src: Image = _blade_imgs[st]
	if src == null:
		return
	var bh := src.get_height()
	_blit(_img, src, Rect2i(0, 0, 1, bh),
		Vector2i(int(float(b["x"])), int(float(b["y"])) - bh * _s), Vector2i(_s, bh * _s))


func _sprout() -> void:
	var s := float(_s)
	var b := {
		"x": float(int(_rng.randf_range(0.0, float(_w) / s)) * _s),
		"y": float(int(_rng.randf_range(4.0, float(_h)))),
		"stage": 0,
		"next": _grow * _rng.randf_range(0.5, 1.5),
	}
	var bi := mini(int(float(b["y"]) / float(_band)), _bands.size() - 1)
	_bands[bi].append(b)
	_count += 1
	_draw_blade(b)
	_dirty = true
	# Now and then a flower comes up with the grass.
	if _rng.randf() < FLOWER_CHANCE and _flower_img != null:
		var kind := _rng.randi_range(0, FLOWERS.size() - 1)
		var cell: Dictionary = FLOWERS[kind]
		var fw := int(cell["w"])
		_flowers.append({"x": float(b["x"]), "y": float(b["y"])})
		_blit(_img, _flower_img, Rect2i(int(cell["x"]), 0, fw, 37),
			Vector2i(int(float(b["x"]) - float(fw) * s / 2.0), int(float(b["y"])) - 37 * _s),
			Vector2i(fw * _s, 37 * _s))


func _rebuild(w: int, h: int) -> void:
	_w = w
	_h = h
	_s = maxi(1, int(floorf(float(mini(w, h)) / 768.0 + 0.5)))
	_img = Image.create(w, h, false, Image.FORMAT_RGBA8)
	_img.fill(Color.BLACK)
	_tex = ImageTexture.create_from_image(_img)
	_band = 16 * _s
	_bands = []
	for b in range(int(ceilf(float(h) / float(_band))) + 1):
		_bands.append([])
	_target = int(floorf(float(w) * float(h) / (14.0 * float(_s) * float(_s)) + 0.5))
	_count = 0
	_flowers = []
	_mower = null
	# The module's lawn is in within a couple of seconds and he starts straight away.
	_rest = 2.5
	if _src != null and _src.image != null:
		_ground = _src.image.duplicate()
	_bare(0, 0, w, h)
	_dirty = true


func _start_mow() -> void:
	var ftex := AdArt.for_module(ART).bitmap_texture("down")
	if ftex == null:
		_rest = 1.5
		return
	_lane = int(ftex.get_size().x * float(_s))
	# Down the first stripe, from just above the top of the screen.
	_mower = {"x": 0.0, "y": -ftex.get_size().y * float(_s), "dir": 1.0, "turning": 0.0, "next": 0.0}


## Cut everything under the deck: bare it, put back short blades, and lose the flowers.
func _mow(mx: float, my: float, mw: float, mh: float) -> void:
	var x := maxi(0, int(mx))
	var y := int(my)
	var w := int(mw)
	var h := int(mh)
	if w <= 0 or h <= 0:
		return
	_bare(x, y, w, h)
	_dirty = true
	var top := int(float(y) / float(_band))
	var bottom := int((float(y) + float(h) + 8.0 * float(_s)) / float(_band))
	for k in range(maxi(0, top), mini(_bands.size() - 1, bottom) + 1):
		var band: Array = _bands[k]
		for b in band:
			var bx := int(float(b["x"]))
			var by := int(float(b["y"]))
			if bx >= x and bx < x + w and by >= y and by - 8 * _s < y + h:
				# Cut to nothing; it comes back through all three heights.
				b["stage"] = -1
				b["next"] = _grow * _rng.randf_range(0.5, 1.5)
			if bx >= x - 1 and bx < x + w + 1 and by >= y - 1 and by - 8 * _s < y + h + 8 * _s:
				_draw_blade(b)
	var keep: Array = []
	for f in _flowers:
		var fx := int(float(f["x"]))
		var fy := int(float(f["y"]))
		if not (fx >= x and fx < x + w and fy >= y and fy - 20 * _s < y + h):
			keep.append(f)
	_flowers = keep


func _step_mower(dt: float) -> void:
	if _mower == null:
		_rest -= dt
		if _rest <= 0.0:
			_start_mow()
		return
	var m: Dictionary = _mower
	var pace := _pace * float(_s)
	if float(m["turning"]) > 0.0:
		# Sideways onto the next stripe, cutting the corner as he goes.
		m["x"] = float(m["x"]) + pace * dt
		m["turning"] = float(m["turning"]) - pace * dt
		var rtex := AdArt.for_module(ART).bitmap_texture("right")
		if rtex == null:
			_mower = null
			return
		var rs := rtex.get_size() * float(_s)
		_mow(float(m["x"]), (float(_h) - rs.y * 0.6) if float(m["dir"]) > 0.0 else 0.0, rs.x * 0.6, rs.y * 0.6)
		if float(m["turning"]) <= 0.0:
			m["turning"] = 0.0
			m["x"] = float(m["next"])
			m["dir"] = -float(m["dir"])
			m["y"] = (-rs.y * 0.2) if float(m["dir"]) > 0.0 else (float(_h) - rs.y * 0.8)
	else:
		# Down a stripe seen from in front, up the next seen from behind.
		var id := "down" if float(m["dir"]) > 0.0 else "up"
		var tex := AdArt.for_module(ART).bitmap_texture(id)
		if tex == null:
			_mower = null
			return
		var ts := tex.get_size() * float(_s)
		m["y"] = float(m["y"]) + float(m["dir"]) * pace * dt
		# The deck is under him; it cuts a stripe his own width.
		_mow(float(m["x"]), float(m["y"]), float(_lane), ts.y)
		var at_end := (float(m["y"]) + ts.y * 0.8 >= float(_h)) if float(m["dir"]) > 0.0 else (float(m["y"]) + ts.y * 0.2 <= 0.0)
		if at_end:
			m["next"] = float(m["x"]) + float(_lane)
			if float(m["next"]) >= float(_w):
				_mower = null
				_rest = maxf(_every, 1.5)
				return
			# Turn onto the next stripe.
			m["turning"] = float(_lane)
			var rtex := AdArt.for_module(ART).bitmap_texture("right")
			if rtex == null:
				_mower = null
				return
			m["y"] = (float(_h) - rtex.get_size().y * float(_s)) if float(m["dir"]) > 0.0 else 0.0


func _frame(_now: float, delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var w := int(size.x)
	var h := int(size.y)
	if w != _w or h != _h:
		_rebuild(w, h)
	if _src != null:
		_src.request(size)
		if _ground == null and _src.image != null:
			# The desktop arrived after the lawn was built: bare over it once.
			_ground = _src.image.duplicate()
			_bare(0, 0, w, h)
			_flowers = []
			_dirty = true
	draw_texture_rect(_tex, Rect2(Vector2.ZERO, Vector2(_w, _h)), false)
	# The lawn fills in; after that the mown blades grow back.
	var sprouts: int = mini(_target - _count, int(ceilf(float(_target) * delta / 2.5)))
	for i in range(maxi(0, sprouts)):
		_sprout()
	if _grow < INF:
		var bi := _rng.randi_range(0, _bands.size() - 1)
		var band: Array = _bands[bi]
		for b in band:
			b["next"] = float(b["next"]) - delta * float(_bands.size())
			if float(b["next"]) <= 0.0 and int(b["stage"]) < 2:
				b["stage"] = int(b["stage"]) + 1
				b["next"] = _grow * _rng.randf_range(0.5, 1.5)
				_draw_blade(b)
				_dirty = true
	_step_mower(delta)
	if _mower != null:
		var m: Dictionary = _mower
		var id := "right" if float(m["turning"]) > 0.0 else ("down" if float(m["dir"]) > 0.0 else "up")
		var tex := AdArt.for_module(ART).bitmap_texture(id)
		if tex != null:
			var ts := tex.get_size() * float(_s)
			draw_texture_rect(tex, Rect2(roundf(float(m["x"])), roundf(float(m["y"])), ts.x, ts.y), false)
	if _dirty:
		_tex.update(_img)
		_dirty = false
