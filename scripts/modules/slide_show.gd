extends "res://scripts/module_base.gd"
## Slide Show — a projector in a dark room cycles slides. The shipped art
## (assets/ad/slide/index.json) is the real BITMAPS.ADC/PICTURES.ADC catalog:
## adlogo, toastvga, baby-bottle, bad-dog, fishies, flying-toaster,
## guernsey-madness, hula-girl, marbles, out-n-about, rodger-dodger, rps,
## super-guy. Those images are now cycled inside the projector frame; the
## procedural styles remain as fallback when the catalog cannot be read.

const PER := 7.0
const STYLES := 6
const ART_INDEX := "res://assets/ad/slide/index.json"

var _slide_ids: Array[String] = []
var _rng := RandomNumberGenerator.new()
var _motes: Array[Vector2] = []
var _mote_ph: Array[float] = []

func _ready() -> void:
	_rng.seed = 0x5D1DE
	for i in 36:
		_motes.append(Vector2(_rng.randf(), _rng.randf()))
		_mote_ph.append(_rng.randf_range(0.0, TAU))
	if FileAccess.file_exists(ART_INDEX):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(ART_INDEX))
		if typeof(parsed) == TYPE_DICTIONARY:
			var bmps: Variant = parsed.get("bitmaps", {})
			if typeof(bmps) == TYPE_DICTIONARY:
				var keys: Array = bmps.keys()
				keys.sort()
				for k in keys:
					_slide_ids.append(str(k))


func _slide_rect(size: Vector2) -> Rect2:
	var sh: float = size.y * 0.66
	var sw: float = minf(size.x * 0.62, sh * 1.45)
	return Rect2((size.x - sw) * 0.5, (size.y - sh) * 0.5 - size.y * 0.015, sw, sh)

func _art(idx: int, r: Rect2, now: float) -> void:
	var style: int = idx % STYLES
	var hue0: float = fposmod(idx * 0.173 + 0.08, 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = (idx * 2654435761 + 101) & 0x7FFFFFFF
	draw_rect(r, Color.from_hsv(hue0, 0.25, 0.10), true)
	if style == 0:
		# sunset bands + sun
		var bands := 9
		for k in bands:
			var t: float = float(k) / float(bands - 1)
			var c := Color.from_hsv(fposmod(hue0 + t * 0.25, 1.0), 0.85, 0.35 + 0.6 * t)
			draw_rect(Rect2(r.position.x, r.position.y + r.size.y * (1.0 - float(k + 1) / float(bands)), r.size.x, r.size.y / float(bands) + 1.0), c, true)
		var sr: float = minf(r.size.x, r.size.y) * 0.18
		draw_circle(Vector2(r.get_center().x, r.position.y + r.size.y * 0.42), sr, Color(1.0, 0.95, 0.75, 0.9))
	elif style == 1:
		# mountains under a low sun
		draw_rect(Rect2(r.position.x, r.position.y, r.size.x, r.size.y * 0.62), Color.from_hsv(hue0, 0.5, 0.35), true)
		draw_circle(Vector2(r.position.x + r.size.x * rng.randf_range(0.25, 0.75), r.position.y + r.size.y * 0.22), minf(r.size.x, r.size.y) * 0.10, Color(1.0, 0.93, 0.8))
		for k in 3:
			var bx: float = r.position.x + r.size.x * (0.15 + 0.35 * float(k)) + rng.randf_range(-0.05, 0.05) * r.size.x
			var bw: float = r.size.x * rng.randf_range(0.3, 0.5)
			var bh2: float = r.size.y * rng.randf_range(0.3, 0.55)
			var base_y: float = r.position.y + r.size.y * (0.62 + 0.1 * float(k))
			draw_colored_polygon(PackedVector2Array([
				Vector2(bx - bw * 0.5, base_y), Vector2(bx, base_y - bh2), Vector2(bx + bw * 0.5, base_y)]),
				Color.from_hsv(fposmod(hue0 + 0.55, 1.0), 0.45, 0.16 + 0.1 * float(k)))
		draw_rect(Rect2(r.position.x, r.position.y + r.size.y * 0.78, r.size.x, r.size.y * 0.22), Color.from_hsv(fposmod(hue0 + 0.55, 1.0), 0.4, 0.10), true)
	elif style == 2:
		# equalizer bars
		var nb := 13
		for k in nb:
			var hgt: float = (0.2 + 0.75 * pow(0.5 + 0.5 * sin(now * (1.5 + rng.randf_range(0.0, 2.0)) + rng.randf_range(0.0, TAU)), 1.4)) * r.size.y
			hgt = minf(hgt, r.size.y * 0.95)
			var bwid: float = r.size.x / float(nb) * 0.62
			var bx2: float = r.position.x + r.size.x * (float(k) + 0.5) / float(nb) - bwid * 0.5
			draw_rect(Rect2(bx2, r.end.y - hgt, bwid, hgt), Color.from_hsv(fposmod(hue0 + float(k) / float(nb) * 0.5, 1.0), 0.8, 0.9), true)
	elif style == 3:
		# starburst
		var cc := r.get_center()
		var mr: float = minf(r.size.x, r.size.y) * 0.46
		for k in 24:
			var a: float = TAU * float(k) / 24.0 + now * 0.15
			draw_line(cc, cc + Vector2(cos(a), sin(a)) * mr, Color.from_hsv(fposmod(hue0 + float(k) / 24.0 * 0.6, 1.0), 0.8, 0.95, 0.85), maxf(1.5, minf(r.size.x, r.size.y) * 0.012))
		draw_circle(cc, mr * 0.18, Color(1.0, 1.0, 1.0, 0.9))
	elif style == 4:
		# polka grid breathing
		var cols := 7
		var rows := 5
		for iy in rows:
			for ix in cols:
				var u: float = (float(ix) + 0.5) / float(cols)
				var v: float = (float(iy) + 0.5) / float(rows)
				var rad: float = minf(r.size.x / float(cols), r.size.y / float(rows)) * (0.22 + 0.16 * sin(now * 2.0 + float(ix) * 1.3 + float(iy) * 0.9))
				draw_circle(Vector2(r.position.x + u * r.size.x, r.position.y + v * r.size.y), maxf(1.0, rad), Color.from_hsv(fposmod(hue0 + (u + v) * 0.4, 1.0), 0.75, 0.95))
	else:
		# spiral of dots
		var cc2 := r.get_center()
		var mr2: float = minf(r.size.x, r.size.y) * 0.46
		for k in 90:
			var t3: float = float(k) / 90.0
			var a3: float = t3 * TAU * 3.5 + now * 0.4
			draw_circle(cc2 + Vector2(cos(a3), sin(a3)) * (mr2 * t3), maxf(1.2, minf(r.size.x, r.size.y) * 0.02 * (1.0 - t3 * 0.6)), Color.from_hsv(fposmod(hue0 + t3 * 0.7, 1.0), 0.8, 0.95))

func _art_tex(id: String, r: Rect2) -> void:
	var path := "res://assets/ad/slide/" + id + ".png"
	if not ResourceLoader.exists(path):
		return
	var tex: Texture2D = load(path)
	if tex == null:
		return
	var ts := Vector2(tex.get_size())
	if ts.x < 1.0 or ts.y < 1.0:
		return
	var k: float = minf(r.size.x / ts.x, r.size.y / ts.y)
	var dest := Vector2(ts.x, ts.y) * k
	draw_texture_rect(tex, Rect2(r.position + (r.size - dest) * 0.5, dest), false)


func _frame(now: float, delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.012, 0.010, 0.016), true)
	var idx: int = int(now / PER)
	var local: float = fposmod(now, PER) / PER
	# brightness envelope: fade in and out through black
	var a: float = 1.0
	if local < 0.10:
		a = local / 0.10
	elif local > 0.90:
		a = (1.0 - local) / 0.10
	a = clampf(a, 0.0, 1.0)
	var flicker: float = 0.93 + 0.07 * sin(now * 21.0) * sin(now * 6.3)
	var sr := _slide_rect(size)
	# warm glow halo around the screen (stacked circles, no gradients needed)
	var gc := sr.get_center()
	var gmax: float = sqrt(sr.size.x * sr.size.x + sr.size.y * sr.size.y) * 0.5
	for k in 9:
		var u: float = float(k) / 8.0
		draw_circle(gc, gmax * (0.55 + 0.5 * u), Color(1.0, 0.93, 0.75, 0.028 * a * flicker * (1.0 - u)))
	# frame + matte
	var ft: float = maxf(4.0, size.y * 0.014)
	draw_rect(Rect2(sr.position - Vector2(ft, ft), sr.size + Vector2(ft * 2.0, ft * 2.0)), Color(0.30, 0.22, 0.12), true)
	draw_rect(Rect2(sr.position - Vector2(ft * 0.45, ft * 0.45), sr.size + Vector2(ft * 0.9, ft * 0.9)), Color(0.55, 0.42, 0.22), true)
	draw_rect(sr, Color(0.02, 0.02, 0.03), true)
	# art with a slow Ken Burns zoom (rect shrinks as the slide progresses)
	var zoom: float = 1.0 + 0.07 * local
	var aw: float = sr.size.x / zoom
	var ah: float = sr.size.y / zoom
	var ar := Rect2(gc.x - aw * 0.5, gc.y - ah * 0.5, aw, ah)
	if not _slide_ids.is_empty():
		_art_tex(_slide_ids[idx % _slide_ids.size()], ar)
	else:
		_art(idx, ar, now)
	if a < 1.0:
		draw_rect(ar, Color(0.0, 0.0, 0.0, 1.0 - a), true)
	# dust motes drifting in the projector light
	var box := sr.grow(size.y * 0.16)
	for i in _motes.size():
		var mx: float = fposmod(_motes[i].x + now * (0.008 + 0.012 * _mote_ph[i]), 1.0)
		var my: float = fposmod(_motes[i].y + now * (0.004 + 0.006 * _mote_ph[i]), 1.0)
		var mp := Vector2(box.position.x + mx * box.size.x, box.position.y + my * box.size.y + sin(now * 0.7 + _mote_ph[i] * 9.0) * size.y * 0.01)
		var tw: float = 0.5 + 0.5 * sin(now * (2.0 + _mote_ph[i]) + _mote_ph[i] * 13.0)
		draw_circle(mp, maxf(1.0, size.y * 0.0018), Color(1.0, 0.95, 0.8, (0.04 + 0.10 * tw) * (0.35 + 0.65 * a)))
	# film grain + an occasional scratch
	for k in 46:
		var gp := Vector2(sr.position.x + _rng.randf() * sr.size.x, sr.position.y + _rng.randf() * sr.size.y)
		draw_circle(gp, maxf(1.0, size.y * 0.0012), Color(1.0, 1.0, 1.0, 0.045) if k % 2 == 0 else Color(0.0, 0.0, 0.0, 0.06))
	var scyc: float = fposmod(now, 3.7)
	if scyc < 0.12:
		var sx: float = sr.position.x + fposmod(float(int(now / 3.7)) * 0.61803398875, 1.0) * sr.size.x
		draw_line(Vector2(sx, sr.position.y), Vector2(sx, sr.end.y), Color(1.0, 1.0, 1.0, 0.10), maxf(1.0, size.y * 0.0015))
	# slide number under the frame
	draw_string(ThemeDB.fallback_font, Vector2(sr.end.x - size.y * 0.09, sr.end.y + ft + size.y * 0.035), str(idx + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, int(size.y * 0.022), Color(0.6, 0.55, 0.45, 0.5))