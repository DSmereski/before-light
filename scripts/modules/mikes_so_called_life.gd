extends "res://scripts/module_base.gd"
## Mike's So-Called Life -- plays the REAL recorded comic pages shipped in
## assets/ad/mikes/index.json (films['1000']: 871 newspaper strips composed of
## bitmap cells on a 408x199 canvas), one page at a time under the masthead.
## Replaces the old procedural stick-figure generator, which ignored the art.

const STRIP_W := 408.0
const STRIP_H := 199.0
const TICK_RATE := 20.0
const INDEX_PATH := "res://assets/ad/mikes/index.json"
const FALLBACK_DURATION := 8.0

var _font: Font = null
var _ok: bool = false
var _pages: PackedInt32Array = PackedInt32Array()
var _cells_by_page: Dictionary = {}   # page index (int) -> Array of cells [seq, frame, layer, flag, x, y]
var _frames: Dictionary = {}          # seq id (String) -> frames Array of {x, y, w, h}
var _tex: Dictionary = {}             # seq id (String) -> Texture2D (sheet)
var _art: AdArt = null
var _duration: float = FALLBACK_DURATION


func _ready() -> void:
	_font = ThemeDB.fallback_font
	_load_film()


func _load_film() -> void:
	if not FileAccess.file_exists(INDEX_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(INDEX_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var idx: Dictionary = parsed
	_frames = idx.get("sequences", {})
	var films: Dictionary = idx.get("films", {})
	if not films.has("1000"):
		return
	var film: Dictionary = films["1000"]
	var entries: Array = film.get("entries", [])
	var cels: Array = film.get("cels", [])
	if entries.is_empty() or cels.is_empty():
		return
	# Ordered unique page list from the entries' page_index column, plus the
	# per-page cell lists.
	var seen: Dictionary = {}
	var pages := PackedInt32Array()
	var ticks := PackedInt32Array()
	for e in entries:
		var row: Array = e
		var pi: int = int(row[1])
		if not seen.has(pi):
			seen[pi] = true
			pages.append(pi)
			if pi >= 0 and pi < cels.size():
				_cells_by_page[pi] = cels[pi]
		ticks.append(int(row[0]))
	if pages.is_empty():
		return
	_pages = pages
	# Page duration: median gap between consecutive recorded ticks / 20 fps,
	# clamped to a watchable 4..12 s.
	ticks.sort()
	var deltas := PackedInt32Array()
	for i in range(1, ticks.size()):
		deltas.append(ticks[i] - ticks[i - 1])
	if deltas.size() > 0:
		deltas.sort()
		var med: float = float(deltas[deltas.size() / 2])
		_duration = clampf(med / TICK_RATE, 4.0, 12.0)
	_ok = true


func _texture(seq: String) -> Texture2D:
	if _tex.has(seq):
		return _tex[seq]
	if _art == null:
		_art = AdArt.for_module("mikes")
	var t: Texture2D = _art.bitmap_texture(seq)
	_tex[seq] = t
	return t


func _frame(now: float, _delta: float, size: Vector2) -> void:
	var s := Vector2(maxf(size.x, 1.0), maxf(size.y, 1.0))
	draw_rect(Rect2(Vector2.ZERO, s), Color(0.96, 0.95, 0.9))
	if _ok:
		var page_i: int = floori(now / _duration) % _pages.size()
		var page: int = _pages[page_i]
		var sc: float = minf(s.x / STRIP_W, s.y / STRIP_H)
		var off: Vector2 = (s - Vector2(STRIP_W, STRIP_H) * sc) * 0.5
		var cells: Array = _cells_by_page.get(page, [])
		for c in cells:
			var cell: Array = c
			var seq: String = str(cell[0])
			var fidx: int = int(cell[1])
			if not _frames.has(seq):
				continue
			var frames: Array = _frames[seq]["frames"]
			if fidx < 0 or fidx >= frames.size():
				continue
			var f: Dictionary = frames[fidx]
			var fw: float = float(f["w"])
			var fh: float = float(f["h"])
			var tex: Texture2D = _texture(seq)
			if tex == null:
				continue
			var src := Rect2(float(f["x"]), float(f["y"]), fw, fh)
			var dest := Rect2(off + Vector2(float(cell[4]), float(cell[5])) * sc,
				Vector2(fw, fh) * sc)
			draw_texture_rect_region(tex, dest, src)
	if _font != null:
		draw_string(_font, Vector2(0, s.y * 0.09), "MIKE'S SO-CALLED LIFE",
			HORIZONTAL_ALIGNMENT_CENTER, int(s.x), int(clampf(s.y * 0.045, 12.0, 90.0)),
			Color(0.1, 0.1, 0.12))
