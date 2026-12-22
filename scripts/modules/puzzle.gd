extends "res://scripts/module_base.gd"
## Puzzle — PUZZLE.AD (1993, Starhouse / After Dark 2), ported from the module.
##
## Its own description is mostly a postal address — "If you like Puzzle, please
## send John a picture postcard of your home town" — but its controls say what
## it does: Size (Small, Medium, Large), Speed (Slow, Medium, Fast, Very
## Fast!), Sound and Invert Screen. The screen is cut into tiles, one goes
## missing, and the rest slide into the gap one after another, never solving
## anything.
##
## Ported from after-dark-ref all/modules/puzzle.js. The original cut up a
## screenshot of the Windows desktop; under Wine that screenshot is black
## whatever is on screen, so the reference paints a Windows 95 desktop instead
## and cuts that. Same here: the desktop comes from Desktop95 through
## DesktopSource, cut into tiles of 48/80/128 px scaled by the window, each
## with the bevel the reference added because on black it could not be seen.
## A slide takes 0.6/0.3/0.15/0.06 s, and the tile that moves is never the one
## that just moved back. Invert Screen is the reference's difference-with-white
## pass over the desktop before it is cut.

@export var params := {
	"size": 0,          # 0 small (48 px), 1 medium (80), 2 large (128)
	"speed": 0,         # 0 slow (0.6 s a slide) ... 3 very fast (0.06 s)
	"invert": false,
}

const SIDE := [48, 80, 128]
const SLIDE := [0.6, 0.3, 0.15, 0.06]
const BEVEL_LIGHT := Color(1, 1, 1, 0.35)
const BEVEL_DARK := Color(0, 0, 0, 0.45)

var _rng := RandomNumberGenerator.new()
var _size := Vector2.ZERO
var _cols := 0
var _rows := 0
var _tw := 0.0
var _th := 0.0
var _grid: Array = []
var _hole := Vector2i.ZERO
var _last := Vector2i(-1, -1)
var _moving: Dictionary = {}
var _pause := 0.8
var _src: DesktopSource
var _desk_tex: ImageTexture
var _desk_image: Image
var _atlases: Dictionary = {}


func _ready() -> void:
	_rng.seed = 0x4EA001
	_src = DesktopSource.new()
	add_child(_src)


func _frame(_now: float, delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	_src.request(size)
	if _src.image == _desk_image or _src.image == null:
		if _desk_tex == null:
			return
	else:
		_desk_image = _src.image
		var img := _desk_image.duplicate()
		if bool(params.get("invert", false)):
			img.invert_colors()
		_desk_tex = ImageTexture.create_from_image(img)
		_atlases.clear()
	if size != _size:
		_size = size
		_rebuild()
	_step(delta)
	_draw()


func _rebuild() -> void:
	var scale := maxf(1.0, minf(_size.x, _size.y) / 480.0)
	var side := float(SIDE[clampi(int(params.get("size", 0)), 0, 2)]) * scale
	_cols = maxi(2, int(round(_size.x / side)))
	_rows = maxi(2, int(round(_size.y / side)))
	_tw = _size.x / float(_cols)
	_th = _size.y / float(_rows)
	_grid = []
	for r in _rows:
		var row := PackedInt32Array()
		for c in _cols:
			row.append(r * _cols + c)
		_grid.append(row)
	_hole = Vector2i(int(_rng.randi_range(0, _cols - 1)), int(_rng.randi_range(0, _rows - 1)))
	_grid[_hole.y][_hole.x] = -1
	_moving = {}
	_last = Vector2i(-1, -1)
	_pause = 0.8
	_atlases.clear()


## A neighbour of the hole to slide in, never straight back where it came from.
func _choose() -> Vector2i:
	var opts: Array = []
	for d in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
		var o: Vector2i = _hole + d
		if o.x < 0 or o.y < 0 or o.x >= _cols or o.y >= _rows:
			continue
		if _last.x >= 0 and o.x == _last.x and o.y == _last.y:
			continue
		opts.append(o)
	if opts.is_empty():
		return Vector2i(-1, -1)
	return opts[int(_rng.randi_range(0, opts.size() - 1))]


func _step(delta: float) -> void:
	var slide: float = float(SLIDE[clampi(int(params.get("speed", 0)), 0, 3)])
	if _pause > 0.0:
		_pause -= delta
	elif _moving.is_empty():
		var from := _choose()
		if from.x < 0:
			return
		_moving = {"from": from, "to": _hole, "index": _grid[from.y][from.x], "t": 0.0}
		_grid[from.y][from.x] = -1
	else:
		_moving["t"] = float(_moving["t"]) + delta / slide
		if float(_moving["t"]) >= 1.0:
			var to: Vector2i = _moving["to"]
			_grid[to.y][to.x] = int(_moving["index"])
			_last = to
			_hole = _moving["from"]
			_moving = {}


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, _size), Color.BLACK, true)
	for r in _rows:
		for c in _cols:
			var idx := int(_grid[r][c])
			if idx >= 0:
				_tile(idx, Vector2(float(c) * _tw, float(r) * _th))
	if not _moving.is_empty():
		var m := _moving
		var k := minf(1.0, float(m["t"]))
		var f: Vector2i = m["from"]
		var t: Vector2i = m["to"]
		var pos := Vector2((float(f.x) + float(t.x - f.x) * k) * _tw,
			(float(f.y) + float(t.y - f.y) * k) * _th)
		_tile(int(m["index"]), pos)


## One tile: its slice of the desktop plus the two-tone bevel.
func _tile(index: int, pos: Vector2) -> void:
	var key := str(index)
	var at: AtlasTexture
	if _atlases.has(key):
		at = _atlases[key]
	else:
		at = AtlasTexture.new()
		at.atlas = _desk_tex
		at.region = Rect2(float(index % _cols) * _tw, float(int(index / _cols)) * _th, _tw, _th)
		_atlases[key] = at
	var dest := Rect2(pos, Vector2(_tw, _th))
	draw_texture_rect(at, dest, false)
	draw_rect(Rect2(pos.x, pos.y, _tw, 1), BEVEL_LIGHT, true)
	draw_rect(Rect2(pos.x, pos.y, 1, _th), BEVEL_LIGHT, true)
	draw_rect(Rect2(pos.x, pos.y + _th - 1.0, _tw, 1), BEVEL_DARK, true)
	draw_rect(Rect2(pos.x + _tw - 1.0, pos.y, 1, _th), BEVEL_DARK, true)
