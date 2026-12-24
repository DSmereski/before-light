extends "res://scripts/module_base.gd"
## Frankenscreen — FRANKEN.AD, ported from the vendored data
## (assets/ad/franken, the reference named by docs/ref_mapping.json).
##
## The module ships three films (index.json films 1000/2000/3000), each one
## stop-motion scripted as cels: every cel stacks part sprites (faces, rings,
## lenses, flesh) at fixed offsets in one shared picture space. The three
## films' content shares a single authored canvas - about 462x330 on the
## original's 640x480 - and the screen IS that composite: parts from all three
## films, stitched into one picture, hence the name. This port draws exactly
## that: the canvas is scaled to the live viewport keeping its aspect, and each
## film cycles its own cels while the others animate beside it.
##
## The earlier version here drew invented panels, lightning and scanlines and
## never touched the artwork; the films are used now.

@export var params := {"fps": 10.0}  # film ticks a second

const ART := "franken"

var _rng := RandomNumberGenerator.new()
var _art: AdArt
## Shared canvas bounds and the films, each {"cels": [[{seq, frame, dx, dy}, ...], ...]}.
var _cx0 := 0.0
var _cy0 := 0.0
var _cw := 1.0
var _ch := 1.0
var _films: Array = []
var _ticks: Array = []    # per-film animation position
var _fps := 10.0


func _ready() -> void:
	_rng.seed = 0xB017
	_art = AdArt.for_module(ART)
	_fps = clampf(float(params.get("fps", 10.0)), 1.0, 30.0)
	_load_films()


## The films straight out of the vendored index.json - never hand-rolled.
func _load_films() -> void:
	_films = []
	var p := "res://assets/ad/%s/index.json" % ART
	if not FileAccess.file_exists(p):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
	if typeof(data) != TYPE_DICTIONARY:
		return
	var films: Variant = (data as Dictionary).get("films", {})
	if typeof(films) != TYPE_DICTIONARY:
		return
	# First pass: the shared canvas, from every entry's placed frame rect.
	var x0 := INF
	var y0 := INF
	for fid in films:
		var film: Variant = (films as Dictionary)[fid]
		if typeof(film) != TYPE_DICTIONARY:
			continue
		for cel in (film as Dictionary).get("cels", []):
			for e in (cel as Array):
				var arr: Array = e as Array
				if arr.size() < 6:
					continue
				var fr: Rect2 = _art.frame_rect(str(arr[0]), int(arr[1]))
				if fr.size.x <= 0.0:
					continue
				x0 = minf(x0, float(arr[4]))
				y0 = minf(y0, float(arr[5]))
	if not is_finite(x0):
		return
	_cx0 = x0
	_cy0 = y0
	# Second pass: per-film extents, which give the canvas size.
	var x1 := x0
	var y1 := y0
	for fid in films:
		var film2: Variant = (films as Dictionary)[fid]
		if typeof(film2) != TYPE_DICTIONARY:
			continue
		for cel in (film2 as Dictionary).get("cels", []):
			for e in (cel as Array):
				var arr: Array = e as Array
				if arr.size() < 6:
					continue
				var fr: Rect2 = _art.frame_rect(str(arr[0]), int(arr[1]))
				if fr.size.x <= 0.0:
					continue
				x1 = maxf(x1, float(arr[4]) + fr.size.x)
				y1 = maxf(y1, float(arr[5]) + fr.size.y)
	_cw = maxf(1.0, x1 - _cx0)
	_ch = maxf(1.0, y1 - _cy0)
	for fid in films:
		var film3: Variant = (films as Dictionary)[fid]
		if typeof(film3) != TYPE_DICTIONARY:
			continue
		var parsed: Array = []
		for cel in (film3 as Dictionary).get("cels", []):
			var layers: Array = []
			for e in (cel as Array):
				var arr: Array = e as Array
				if arr.size() < 6:
					continue
				layers.append({
					"seq": str(arr[0]),
					"frame": int(arr[1]),
					"dx": float(arr[4]),
					"dy": float(arr[5]),
				})
			if not layers.is_empty():
				parsed.append(layers)
		if not parsed.is_empty():
			_films.append(parsed)
	_ticks = []
	for i in _films.size():
		_ticks.append(_rng.randf() * 60.0)


func _frame(_now: float, delta: float, size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK, true)
	if _art == null or _films.is_empty():
		return  # films missing; nothing to show
	# The authored canvas, fitted to the live viewport keeping its aspect.
	var k: float = minf(size.x / _cw, size.y / _ch)
	var ox: float = (size.x - _cw * k) * 0.5
	var oy: float = (size.y - _ch * k) * 0.5
	for i in _films.size():
		var cels: Array = _films[i]
		_ticks[i] = float(_ticks[i]) + _fps * delta
		var ci: int = int(float(_ticks[i])) % cels.size()
		for layer in cels[ci]:
			var l: Dictionary = layer
			var fr: Rect2 = _art.frame_rect(str(l["seq"]), int(l["frame"]))
			if fr.size.x <= 0.0:
				continue
			var dest := Rect2(
				Vector2(ox + (float(l["dx"]) - _cx0) * k, oy + (float(l["dy"]) - _cy0) * k),
				fr.size * k)
			_art.draw_frame_stretched(self, str(l["seq"]), int(l["frame"]), dest)
