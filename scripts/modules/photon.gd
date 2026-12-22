extends "res://scripts/module_base.gd"
## Photon — PHOTON.AD (1993, Starhouse / After Dark 2), ported from the module.
##
## Its own description: "Photon keeps things active (radioactive?) with bursts
## of various sorts - photons, sort of squiggly outward bursts; electrons,
## spinning around the center; protons, spiralling outwards; and neutrinos,
## bursting straight out the center. 'Length' sets the length of the trails.
## 'Burst Delay' sets the amount of time between bursts. 'Always Centered'
## keeps the bursts always centered on the screen. 'Burst' allows to select the
## type of bursts."
##
## Ported from after-dark-ref all/modules/photon.js, checked against the real
## module under Wine (8-bit, 1024x768): bursts start at the middle of the
## screen, trails are 1-pixel lines, each particle has its own colour from the
## Windows system palette, a burst has 4 to 16 particles (a four-armed cross is
## common), electrons circle at about a fifth of the screen width, photons
## zigzag, protons spiral out, neutrinos go straight, bursts overlap. The
## speeds, counts and zigzag shape are the reference's inference; the delay is.

@export var params := {
	"length": 5,           # trail length: 0 "1" ... 5 "16" (the tag default), 7 "32"
	"burst_delay": 2,      # 0 none, 1 half sec, 2 one sec (the tag default) ... 6 thirty
	"burst": 0,            # 0 mixed, 1 photon, 2 electron, 3 proton, 4 neutrino
	"always_centered": true,
}

const LENGTHS := [1, 2, 4, 8, 12, 16, 24, 32]
const WAIT := [0.0, 0.5, 1.0, 2.0, 5.0, 10.0, 30.0]
## Every particle takes its own colour from the Windows static palette — the
## ones seen in a true-colour grab of the real module (no white or blue).
const COLOURS := [
	Color8(160, 160, 164), Color8(192, 192, 192), Color8(0, 255, 0), Color8(192, 220, 192),
	Color8(0, 255, 255), Color8(255, 0, 255), Color8(255, 251, 240), Color8(0, 128, 128),
	Color8(128, 128, 0), Color8(255, 255, 0), Color8(128, 0, 128), Color8(255, 0, 0),
]
const COUNTS := [4, 8, 12, 16]
const MAX_BURSTS := 4

var _rng := RandomNumberGenerator.new()
var _bursts: Array = []
var _next := 0.0
var _s := 1.0


func _ready() -> void:
	_rng.seed = 0x4EA005


func _frame(_now: float, delta: float, size: Vector2) -> void:
	if size.x > 0.0 and _bursts.is_empty() and _s == 1.0 and size.y > 0.0:
		_s = maxf(1.0, minf(size.x, size.y) / 480.0)
	_next -= delta
	var wait: float = float(WAIT[clampi(int(params.get("burst_delay", 2)), 0, 6)])
	if _next <= 0.0 and _bursts.size() < MAX_BURSTS:
		_bursts.append(_make_burst(size))
		_next = maxf(wait, 0.4)
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK, true)
	var trail_len: int = int(LENGTHS[clampi(int(params.get("length", 5)), 0, 7)])
	for i in range(_bursts.size() - 1, -1, -1):
		var b: Dictionary = _bursts[i]
		b["t"] = float(b["t"]) + delta
		var gone := 0
		var parts: Array = b["parts"]
		for k in parts.size():
			var p: Dictionary = parts[k]
			var at := _place(b, p, float(b["t"]))
			var trail: PackedVector2Array = p["trail"]
			trail.append(at)
			while trail.size() > trail_len + 1:
				trail.remove_at(0)
			p["trail"] = trail
			if at.x < -50.0 or at.y < -50.0 or at.x > size.x + 50.0 or at.y > size.y + 50.0:
				gone += 1
			var col: Color = p["colour"]
			if trail.size() < 2:
				draw_rect(Rect2(at, Vector2(1, 1)), col, true)
			else:
				draw_polyline(trail, col, 1.0)
		if gone == parts.size() or float(b["t"]) > float(b["life"]):
			_bursts.remove_at(i)


func _make_burst(size: Vector2) -> Dictionary:
	var kind_sel: int = clampi(int(params.get("burst", 0)), 0, 4)
	var kind: int = kind_sel if kind_sel != 0 else 1 + int(_rng.randi_range(0, 3))
	var centered: bool = bool(params.get("always_centered", true))
	var cx: float = size.x / 2.0 if centered else _rng.randf_range(size.x * 0.2, size.x * 0.8)
	var cy: float = size.y / 2.0 if centered else _rng.randf_range(size.y * 0.2, size.y * 0.8)
	var n: int = COUNTS[int(_rng.randi_range(0, 3))]
	var parts: Array = []
	for i in n:
		parts.append({
			"a": float(i) / float(n) * TAU + _rng.randf_range(-0.05, 0.05),
			"v": _rng.randf_range(90.0, 220.0) * _s * (2.2 if kind == 4 else 1.0),
			"spin": _rng.randf_range(1.5, 3.5) * (1.0 if _rng.randf_range(0.0, 1.0) < 0.5 else -1.0),
			"orbit": _rng.randf_range(0.18, 0.25) * size.x,
			"wobble": _rng.randf_range(4.0, 9.0),
			"trail": PackedVector2Array(),
			"colour": COLOURS[int(_rng.randi_range(0, COLOURS.size() - 1))],
		})
	return {
		"kind": kind, "x": cx, "y": cy, "t": 0.0, "parts": parts,
		"life": _rng.randf_range(4.0, 7.0) if kind == 2 else 8.0,
	}


## Where a particle is at time t into its burst, by the burst's kind.
func _place(b: Dictionary, p: Dictionary, t: float) -> Vector2:
	var a := float(p["a"])
	var r := 0.0
	match int(b["kind"]):
		1:  # Photon: out, weaving side to side.
			r = float(p["v"]) * t
			a += sin(t * float(p["wobble"])) * 0.25
		2:  # Electron: swings out to its orbit and goes round.
			r = float(p["orbit"]) * minf(1.0, t * 1.2)
			a += float(p["spin"]) * t
		3:  # Proton: spirals out.
			r = float(p["v"]) * t * 0.8
			a += float(p["spin"]) * t * 0.6
		_:  # Neutrino: straight out.
			r = float(p["v"]) * t
	return Vector2(float(b["x"]) + cos(a) * r, float(b["y"]) + sin(a) * r)
