extends "res://scripts/module_base.gd"
## Morphing text — words scatter and re-form letter by letter over a CRT
## scanline field with a soft center bloom.

@export var params := {"cycle": 5.0, "morph_time": 1.8, "glow": 1.0}

const WORDS := ["SIGNAL", "STATIC", "DREAM", "NEON", "PULSE", "ECHO", "DRIFT"]
const MAX_CHARS := 8

var _rng := RandomNumberGenerator.new()
var _ph: Array[float] = []

func _ready() -> void:
	_rng.seed = 0x4D30
	for i in MAX_CHARS:
		_ph.append(_rng.randf_range(0.0, TAU))

func _frame(now: float, delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var font := ThemeDB.fallback_font
	if font == null:
		return
	var cyc: float = maxf(1.5, float(params.get("cycle", 5.0)))
	var mt: float = clampf(float(params.get("morph_time", 1.8)), 0.2, cyc - 0.5)
	var glow: float = clampf(float(params.get("glow", 1.0)), 0.0, 2.0)
	# dark CRT background + faint center bloom
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.02, 0.045), true)
	for k in range(5, 0, -1):
		draw_circle(size * 0.5, minf(size.x, size.y) * 0.11 * k, Color(0.1, 0.14, 0.3, 0.05))
	# scanlines
	var step_px: float = maxf(3.0, size.y / 240.0)
	var sy: float = 0.0
	while sy < size.y:
		draw_line(Vector2(0.0, sy), Vector2(size.x, sy), Color(0.0, 0.0, 0.0, 0.16), maxf(1.0, step_px * 0.4))
		sy += step_px
	# cycle state: which word is current, and morph progress u in [0,1]
	var n_words: int = WORDS.size()
	var idx: int = int(now / cyc) % n_words
	var t_in: float = fposmod(now, cyc)
	var u: float = clampf((t_in - (cyc - mt)) / mt, 0.0, 1.0)
	var fs: float = minf(size.x, size.y) * 0.13
	var cell: float = fs * 0.62
	var word_a: String = WORDS[idx]
	var word_b: String = WORDS[(idx + 1) % n_words]
	var n_slots: int = maxi(word_a.length(), word_b.length())
	var spread := 0.4
	# draw outgoing (dissolving, flying toward the next slot) and incoming letters
	for i in n_slots:
		var d_i: float = float(i) / maxf(1.0, float(n_slots - 1)) * spread
		var u_i: float = clampf((u - d_i) / (1.0 - spread), 0.0, 1.0)
		var e_i: float = u_i * u_i * (3.0 - 2.0 * u_i)
		var flick: float = 1.0 - 0.35 * sin(u_i * PI) * (0.5 + 0.5 * sin(now * 26.0 + _ph[i]))
		# outgoing letter A[i]: flies from its slot toward B's slot while dissolving
		if i < word_a.length():
			var ax: float = size.x * 0.5 - cell * word_a.length() * 0.5 + cell * float(i)
			var bx: float = size.x * 0.5 - cell * word_b.length() * 0.5 + cell * float(i)
			var arc_y: float = sin(u_i * PI) * fs * 0.55 * sin(_ph[i] * 3.1)
			var gp := Vector2(lerpf(ax, bx, e_i), size.y * 0.5 + arc_y)
			var ga: float = (1.0 - u_i) * flick
			if ga > 0.02:
				var gcol := Color(0.95, 0.93, 0.85, ga)
				draw_string(font, gp, word_a[i], HorizontalAlignment.HORIZONTAL_ALIGNMENT_LEFT, -1.0, int(fs), gcol)
				if glow > 0.0:
					draw_string(font, gp + Vector2(fs * 0.05, 0.0), word_a[i], HorizontalAlignment.HORIZONTAL_ALIGNMENT_LEFT, -1.0, int(fs), Color(0.4, 0.7, 1.0, ga * 0.18 * glow))
		# incoming letter B[i]: assembles from a scattered offset into its slot
		if i < word_b.length():
			var bxp: float = size.x * 0.5 - cell * word_b.length() * 0.5 + cell * float(i)
			var off := Vector2(cos(_ph[i] * 6.28), sin(_ph[i] * 6.28)) * (1.0 - u_i) * fs * 0.9
			var arc_y2: float = sin(u_i * PI) * fs * 0.4 * cos(_ph[i] * 2.3)
			var np := Vector2(bxp, size.y * 0.5) + off + Vector2(0.0, arc_y2)
			var na: float = u_i * flick
			if na > 0.02:
				var ncol := Color(0.6, 0.92, 1.0).lerp(Color(0.95, 0.97, 1.0), u_i)
				ncol.a = na
				draw_string(font, np, word_b[i], HorizontalAlignment.HORIZONTAL_ALIGNMENT_LEFT, -1.0, int(fs), ncol)
				if glow > 0.0:
					draw_string(font, np + Vector2(-fs * 0.05, 0.0), word_b[i], HorizontalAlignment.HORIZONTAL_ALIGNMENT_LEFT, -1.0, int(fs), Color(0.4, 0.7, 1.0, na * 0.18 * glow))
