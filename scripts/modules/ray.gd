extends "res://scripts/module_base.gd"
## Ray — the shipped art (assets/ad/ray/index.json) is a set of ray-traced
## object animations: 'traces' lists bouncsph, diabounc, diamond, multisph,
## rotcube, rotpyra and torus — each a 768x96 strip of eight 96x96 frames with
## per-frame y offsets (the bounce trajectory) plus a palette — and 'cat' is a
## 5-frame walking-cat strip. The module cycles these animations; the previous
## port drew a procedural light beam and used none of it (it also extended
## Node2D directly instead of module_base). Note: the original .js motion model
## beyond frame playback + y offsets is inferred from the index metadata.

const ART_DIR := "res://assets/ad/ray/"
const INDEX_PATH := ART_DIR + "index.json"
const DETAULT_DELAY_MS := 90.0

var _names: PackedStringArray = PackedStringArray()
var _rects: Dictionary = {}      # name -> Array[Rect2] frame rects
var _ys: Dictionary = {}         # name -> Array[int] per-frame y offsets
var _delays: Dictionary = {}     # name -> duration seconds per frame
var _durs: PackedFloat64Array = PackedFloat64Array()
var _total: float = 0.0
var _loaded := false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if not FileAccess.file_exists(INDEX_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(INDEX_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var d: Dictionary = parsed
	var traces: Variant = d.get("traces", {})
	if typeof(traces) == TYPE_DICTIONARY:
		var keys: Array = traces.keys()
		keys.sort()
		for k in keys:
			var t: Dictionary = traces[k]
			var w: int = int(t.get("w", 96))
			var h: int = int(t.get("h", 96))
			var count: int = maxi(1, int(t.get("count", 8)))
			var rects: Array[Rect2] = []
			for i in range(count):
				rects.append(Rect2(float(i * w), 0.0, float(w), float(h)))
			_names.append(str(k))
			_rects[str(k)] = rects
			var ys: Array = t.get("y", [])
			var yarr: Array[int] = []
			for yv in ys:
				yarr.append(int(yv))
			while yarr.size() < count:
				yarr.append(0)
			_ys[str(k)] = yarr
			_delays[str(k)] = DETAULT_DELAY_MS / 1000.0
	var cat: Variant = d.get("cat", {})
	if typeof(cat) == TYPE_DICTIONARY:
		var crects: Array[Rect2] = []
		for fr in cat.get("frames", []):
			crects.append(Rect2(float(fr[0]), float(fr[1]), float(fr[2]), float(fr[3])))
		if crects.size() > 0:
			_names.append("cat")
			_rects["cat"] = crects
			var cyarr: Array[int] = []
			for i in crects.size():
				cyarr.append(0)
			_ys["cat"] = cyarr
			_delays["cat"] = maxf(0.016, float(cat.get("delay", 23)) / 1000.0)
	_total = 0.0
	for i in _names.size():
		var n: String = _names[i]
		var dur: float = float(_rects[n].size()) * float(_delays[n])
		_durs.append(dur)
		_total += dur
	_loaded = _names.size() > 0


func _tex(name: String) -> Texture2D:
	var key := ART_DIR + name + ".png"
	if ResourceLoader.exists(key):
		return load(key)
	return null


func _frame(now: float, _delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.016, 0.016, 0.04), true)
	if not _loaded or _total <= 0.0:
		return
	var t: float = fmod(now, _total)
	var idx: int = 0
	for i in _names.size():
		if t < _durs[i]:
			idx = i
			break
		t -= _durs[i]
	var name: String = _names[idx]
	var tex: Texture2D = _tex(name)
	if tex == null:
		return
	var rects: Array[Rect2] = _rects[name]
	var f: int = clampi(int(t / maxf(0.001, float(_delays[name]))), 0, rects.size() - 1)
	var s: float = maxf(1.0, size.y / 480.0)
	var rect: Rect2 = rects[f]
	var sp: Vector2 = Vector2(rect.size.x, rect.size.y) * s
	var ys: Array[int] = _ys[name]
	var yoff: float = float(ys[clampi(f, 0, ys.size() - 1)]) * s
	var dest := Rect2(size * 0.5 - sp * 0.5 + Vector2(0.0, yoff), sp)
	draw_texture_rect(tex, dest, false)
	# caption: the name of the current animation, bottom-left
	var font: Font = ThemeDB.fallback_font
	if font != null:
		draw_string(font, Vector2(size.x * 0.05, size.y * 0.94), name.to_upper(),
				HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(8, int(size.y * 0.02)),
				Color(0.55, 0.7, 0.9, 0.4))
