extends "res://scripts/module_base.gd"
## Nocturne — moody blue night sky: twinkling stars, a slow moon crossing an
## arc, drifting musical notes and faint clouds.
## Notes move by mutating state in _frame (allowed here because positions are
## normalized 0..1 and rescaled by `size` every frame).

const GLYPHS: Array[String] = ["♪", "♫", "♩", "♬"]
const NOTE_COUNT := 16
const MOON_PERIOD := 160.0

var _font: Font = ThemeDB.fallback_font
var last_size: Vector2 = Vector2.ZERO
var star_pos: PackedVector2Array = PackedVector2Array()
var star_phase: PackedFloat64Array = PackedFloat64Array()
var star_size: PackedFloat64Array = PackedFloat64Array()
var note_pos: Array[Vector2] = []
var note_vel: Array[Vector2] = []
var note_age: Array[float] = []
var note_ttl: Array[float] = []
var note_size: Array[float] = []
var note_glyph: Array[int] = []
var note_hue: Array[float] = []
var rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	rng.seed = 44771203
	_rebuild(Vector2(1920.0, 1080.0))
	_resize_notes()
	for i in NOTE_COUNT:
		_respawn_note(i, true)


func _rebuild(size: Vector2) -> void:
	last_size = size
	var n: int = clampi(int(size.x * size.y / 14000.0), 40, 260)
	star_pos.resize(n)
	star_phase.resize(n)
	star_size.resize(n)
	for i in n:
		star_pos[i] = Vector2(rng.randf(), rng.randf())
		star_phase[i] = rng.randf_range(0.0, TAU)
		star_size[i] = rng.randf_range(0.8, 2.4)


func _resize_notes() -> void:
	note_pos.resize(NOTE_COUNT)
	note_vel.resize(NOTE_COUNT)
	note_age.resize(NOTE_COUNT)
	note_ttl.resize(NOTE_COUNT)
	note_size.resize(NOTE_COUNT)
	note_glyph.resize(NOTE_COUNT)
	note_hue.resize(NOTE_COUNT)


func _respawn_note(i: int, initial: bool) -> void:
	note_pos[i] = Vector2(rng.randf_range(-0.05, 1.0),
			rng.randf_range(0.15, 1.05) if initial else rng.randf_range(0.75, 1.05))
	note_vel[i] = Vector2(rng.randf_range(0.010, 0.045), -rng.randf_range(0.030, 0.085))
	note_ttl[i] = rng.randf_range(6.0, 14.0)
	if initial:
		note_age[i] = rng.randf_range(0.0, note_ttl[i])
	else:
		note_age[i] = 0.0
	note_size[i] = rng.randf_range(24.0, 72.0)
	note_glyph[i] = rng.randi_range(0, GLYPHS.size() - 1)
	note_hue[i] = rng.randf_range(0.52, 0.78)


func _sky_col(y_norm: float) -> Color:
	var top: Color = Color(0.03, 0.05, 0.16)
	var bot: Color = Color(0.16, 0.16, 0.38)
	return top.lerp(bot, clampf(y_norm, 0.0, 1.0))


func _frame(now: float, delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	if size != last_size:
		_rebuild(size)
	var bands: int = 8
	var bh: float = size.y / float(bands)
	for b in bands:
		draw_rect(Rect2(Vector2(0.0, float(b) * bh), Vector2(size.x, bh + 1.0)),
				_sky_col(float(b) / float(bands - 1)))
	# stars
	for i in star_pos.size():
		var tw: float = 0.25 + 0.75 * (0.5 + 0.5 * sin(now * 1.3 + star_phase[i]))
		var sp: Vector2 = Vector2(star_pos[i].x * size.x, star_pos[i].y * size.y)
		draw_circle(sp, star_size[i], Color(0.85, 0.9, 1.0, tw))
	# moon on a slow arc
	var u: float = fmod(now / MOON_PERIOD, 1.0)
	var moon: Vector2 = Vector2(size.x * lerpf(-0.15, 1.15, u),
			size.y * (0.42 - 0.30 * sin(u * PI)))
	var mr: float = maxf(minf(size.x, size.y) * 0.055, 6.0)
	draw_circle(moon, mr * 1.9, Color(0.90, 0.90, 0.72, 0.06))
	draw_circle(moon, mr * 1.4, Color(0.90, 0.90, 0.72, 0.12))
	draw_circle(moon, mr, Color(0.95, 0.94, 0.80, 1.0))
	draw_circle(moon + Vector2(-mr * 0.30, -mr * 0.15), mr * 0.16, Color(0.80, 0.79, 0.66))
	draw_circle(moon + Vector2(mr * 0.25, mr * 0.30), mr * 0.11, Color(0.80, 0.79, 0.66))
	draw_circle(moon + Vector2(mr * 0.10, -mr * 0.42), mr * 0.08, Color(0.82, 0.81, 0.68))
	# drifting clouds (three soft dark clusters)
	for c in 3:
		var cx: float = fmod(now * (0.012 + 0.006 * float(c)) + 0.31 * float(c), 1.4) - 0.2
		var cy: float = 0.18 + 0.16 * float(c)
		var cc: Vector2 = Vector2(cx * size.x, cy * size.y)
		var cr: float = minf(size.x, size.y) * (0.05 + 0.012 * float(c))
		var cloud_col: Color = Color(0.08, 0.10, 0.24, 0.55)
		draw_circle(cc, cr, cloud_col)
		draw_circle(cc + Vector2(cr * 0.9, cr * 0.15), cr * 0.75, cloud_col)
		draw_circle(cc + Vector2(-cr * 0.85, cr * 0.2), cr * 0.65, cloud_col)
	# notes
	if note_pos.size() < NOTE_COUNT:
		_resize_notes()
		for i in NOTE_COUNT:
			_respawn_note(i, true)
	for i in note_pos.size():
		note_pos[i] += note_vel[i] * delta
		note_age[i] += delta
		if note_age[i] > note_ttl[i] or note_pos[i].y < -0.1 or note_pos[i].x > 1.1 \
				or note_pos[i].x < -0.1:
			_respawn_note(i, false)
		var fade: float = clampf(minf(note_age[i] / 1.2,
				(note_ttl[i] - note_age[i]) / 1.2), 0.0, 1.0)
		var wob: float = sin(note_age[i] * 2.2 + float(i)) * 0.008
		var np: Vector2 = Vector2((note_pos[i].x + wob) * size.x, note_pos[i].y * size.y)
		var col: Color = Color.from_hsv(note_hue[i], 0.55, 0.95, 0.25 + 0.7 * fade)
		draw_string(_font, np, GLYPHS[note_glyph[i]], HORIZONTAL_ALIGNMENT_LEFT,
				-1.0, int(note_size[i]), col)
