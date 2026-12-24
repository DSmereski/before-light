extends "res://scripts/module_base.gd"
## Marbles — ten glass marbles clack around a felt rink: elastic collisions.
## Each marble renders its real MARBLES.AD sprite: marble i uses sequence
## strip str(8000 + i) and animates through the strip's frames as it rolls.

const N := 10
const REST := 0.96
const SPRITE_MODULE := "marbles"
const SPRITE_SEQ_BASE := 8000

var _rng := RandomNumberGenerator.new()
var _nx: Array[float] = []
var _ny: Array[float] = []
var _vx: Array[float] = []
var _vy: Array[float] = []
var _tx: Array[float] = []
var _ty: Array[float] = []
var _rs: Array[float] = []
var _sparks: Array[Dictionary] = []
var _last_kick := 0.0
var _last_spark := 0.0
var _last_rink_h := -1.0

# Real-art state: index.json frame rects + cached strip textures + roll phase.
var _art: AdArt
var _seqs: Dictionary = {}
var _tex: Array[Texture2D] = []
var _cell: Array[float] = []
var _nframes: Array[int] = []
var _ph: Array[float] = []

func _ready() -> void:
	_rng.seed = 0x4A2B13
	for i in N:
		var a: float = _rng.randf_range(0.0, TAU)
		var sp: float = _rng.randf_range(0.12, 0.30)
		_nx.append(_rng.randf_range(0.15, 0.85))
		_ny.append(_rng.randf_range(0.15, 0.85))
		_vx.append(cos(a) * sp)
		_vy.append(sin(a) * sp)
		_tx.append(0.0)
		_ty.append(0.0)
		_rs.append(_rng.randf_range(0.82, 1.18))
	# Load the shipped MARBLES.AD index and cache one strip texture per marble.
	_art = AdArt.for_module(SPRITE_MODULE)
	var idx_path: String = String(AdArt.ROOT) + SPRITE_MODULE + "/index.json"
	if FileAccess.file_exists(idx_path):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(idx_path))
		if typeof(parsed) == TYPE_DICTIONARY and typeof(parsed.get("sequences", {})) == TYPE_DICTIONARY:
			_seqs = parsed["sequences"]
	for i in N:
		var seq := str(SPRITE_SEQ_BASE + i)
		var t: Texture2D = _art.bitmap_texture(seq) if _art != null else null
		_tex.append(t)
		var cell: float = 32.0
		var nf: int = 0
		if _seqs.has(seq):
			var m: Dictionary = _seqs[seq]
			cell = float(m.get("w", 32))
			nf = int((m.get("frames", []) as Array).size())
		_cell.append(maxf(cell, 1.0))
		_nframes.append(nf)
		_ph.append(_rng.randf_range(0.0, 24.0))

func _frame(now: float, delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var dt: float = minf(delta, 1.0 / 30.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.055, 0.045, 0.05), true)
	var rh: float = size.y * 0.82
	var rw: float = minf(size.x * 0.94, rh * 1.9)
	var rink := Rect2((size.x - rw) * 0.5, (size.y - rh) * 0.5, rw, rh)
	# keep velocities consistent when the rink changes size (window resize)
	if _last_rink_h > 0.0 and absf(rh - _last_rink_h) > 1.0:
		var sc: float = rh / _last_rink_h
		for i in N:
			_vx[i] *= sc
			_vy[i] *= sc
	_last_rink_h = rh
	var r0: float = rh * 0.034
	# integrate
	for i in N:
		_tx[i] = rink.position.x + _nx[i] * rw + _vx[i] * dt
		_ty[i] = rink.position.y + _ny[i] * rh + _vy[i] * dt
		_vx[i] *= 1.0 - 0.05 * dt
		_vy[i] *= 1.0 - 0.05 * dt
	# pairwise elastic collisions (equal mass, restitution REST)
	for i in N:
		for j in range(i + 1, N):
			var dx: float = _tx[j] - _tx[i]
			var dy: float = _ty[j] - _ty[i]
			var d2: float = dx * dx + dy * dy
			var rsum: float = r0 * (_rs[i] + _rs[j])
			if d2 >= rsum * rsum or d2 < 1e-9:
				continue
			var d: float = sqrt(d2)
			var nxv: float = dx / d
			var nyv: float = dy / d
			var ov: float = (rsum - d) * 0.5
			_tx[i] -= nxv * ov
			_ty[i] -= nyv * ov
			_tx[j] += nxv * ov
			_ty[j] += nyv * ov
			var vn: float = (_vx[i] - _vx[j]) * nxv + (_vy[i] - _vy[j]) * nyv
			if vn <= 0.0:
				continue
			var imp: float = vn * (1.0 + REST) * 0.5
			_vx[i] -= imp * nxv
			_vy[i] -= imp * nyv
			_vx[j] += imp * nxv
			_vy[j] += imp * nyv
			if vn > rh * 0.12 and now - _last_spark > 0.06:
				_sparks.append({
					"x": ((_tx[i] + _tx[j]) * 0.5 - rink.position.x) / rw,
					"y": ((_ty[i] + _ty[j]) * 0.5 - rink.position.y) / rh,
					"t": now,
				})
				_last_spark = now
	# walls + store normalized positions back
	for i in N:
		var ri: float = r0 * _rs[i]
		var px: float = _tx[i]
		var py: float = _ty[i]
		if px - ri < rink.position.x:
			px = rink.position.x + ri
			_vx[i] = absf(_vx[i]) * REST
		elif px + ri > rink.end.x:
			px = rink.end.x - ri
			_vx[i] = -absf(_vx[i]) * REST
		if py - ri < rink.position.y:
			py = rink.position.y + ri
			_vy[i] = absf(_vy[i]) * REST
		elif py + ri > rink.end.y:
			py = rink.end.y - ri
			_vy[i] = -absf(_vy[i]) * REST
		_nx[i] = (px - rink.position.x) / rw
		_ny[i] = (py - rink.position.y) / rh
	# energy keeper: nudge a marble if the table goes dead
	var tot := 0.0
	for i in N:
		tot += sqrt(_vx[i] * _vx[i] + _vy[i] * _vy[i])
	if tot / float(N) < rh * 0.03 and now - _last_kick > 1.5:
		var ki: int = int(_rng.randf_range(0.0, float(N)))
		var ka: float = _rng.randf_range(0.0, TAU)
		_vx[ki] += cos(ka) * rh * 0.35
		_vy[ki] += sin(ka) * rh * 0.35
		_last_kick = now
	# felt rink with wooden frame
	draw_rect(rink, Color(0.06, 0.20, 0.12), true)
	var ring_pts := PackedVector2Array()
	for k in 33:
		var aa: float = TAU * float(k) / 32.0
		ring_pts.append(rink.get_center() + Vector2(cos(aa), sin(aa)) * rh * 0.18)
	draw_polyline(ring_pts, Color(0.9, 0.95, 0.9, 0.06), maxf(1.0, size.y * 0.002))
	var ft: float = maxf(4.0, size.y * 0.016)
	draw_rect(Rect2(rink.position - Vector2(ft, ft), rink.size + Vector2(ft * 2.0, ft * 2.0)), Color(0.32, 0.19, 0.10), true)
	draw_rect(rink, Color(0.06, 0.20, 0.12), true)
	draw_rect(Rect2(rink.position, Vector2(rink.size.x, ft * 0.35)), Color(0.0, 0.0, 0.0, 0.25), true)
	# marbles: real MARBLES.AD sprite frames instead of drawn circles
	for i in N:
		var p := Vector2(rink.position.x + _nx[i] * rw, rink.position.y + _ny[i] * rh)
		var ri2: float = r0 * _rs[i]
		# roll animation: advance the phase by travelled pixels / sprite cell size
		var speed: float = sqrt(_vx[i] * _vx[i] + _vy[i] * _vy[i])
		_ph[i] += speed * dt / _cell[i]
		var nf: int = _nframes[i]
		var frame_i: int = int(_ph[i]) % maxi(nf, 1)
		var tex: Texture2D = _tex[i]
		if tex != null and nf > 0:
			var fr: Rect2 = _art.frame_rect(str(SPRITE_SEQ_BASE + i), frame_i)
			if not fr.has_area():
				fr = Rect2(0.0, 0.0, _cell[i], _cell[i])
			draw_texture_rect_region(tex, Rect2(p - Vector2(ri2, ri2), Vector2(ri2 * 2.0, ri2 * 2.0)), fr)
		else:
			# fallback if the art is missing: plain glass-ball circle
			draw_circle(p + Vector2(ri2 * 0.18, ri2 * 0.24), ri2 * 1.02, Color(0.0, 0.0, 0.0, 0.35))
			draw_circle(p, ri2, Color(0.65, 0.75, 0.9))
	# collision sparks
	var keep_s: Array[Dictionary] = []
	for spk in _sparks:
		var sa: float = now - float(spk["t"])
		if sa >= 0.18:
			continue
		keep_s.append(spk)
		var u: float = sa / 0.18
		var sp2 := Vector2(float(spk["x"]), float(spk["y"])) * Vector2(rw, rh) + rink.position
		draw_circle(sp2, r0 * (0.3 + 0.9 * u), Color(1.0, 1.0, 0.85, 0.5 * (1.0 - u)))
	_sparks = keep_s
