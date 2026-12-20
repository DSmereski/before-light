extends "res://scripts/module_base.gd"
## Bogglin — green ooze orbs whose sub-globs orbit, swell apart into two
## lobes and merge back, all with layered-circle metaball shading.

@export var blob_count := 5
var _blobs: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 0xB066
	for i in blob_count:
		var subs: Array = []
		var ns: int = 2 + (i % 2)
		for k in ns:
			subs.append({
				"a0": _rng.randf_range(0.0, TAU),
				"os": _rng.randf_range(0.5, 1.1) * (1.0 if k % 2 == 0 else -1.0),
				"rp": _rng.randf_range(0.0, TAU),
			})
		_blobs.append({
			"bx": _rng.randf_range(0.12, 0.88),
			"by": _rng.randf_range(0.15, 0.85),
			"drift_a": _rng.randf_range(0.0, TAU),
			"drift_s": _rng.randf_range(0.05, 0.12),
			"R": _rng.randf_range(0.035, 0.06),
			"subs": subs,
		})

func _frame(now: float, _delta: float, size: Vector2) -> void:
	var bg := Gradient.new()
	bg.set_color(0, Color(0.06, 0.04, 0.12))
	bg.set_color(1, Color(0.12, 0.06, 0.16))
	var gt := GradientTexture2D.new(); gt.gradient = bg; gt.fill = 1
	draw_texture_rect(gt, Rect2(Vector2.ZERO, size), false)
	var min_dim: float = minf(size.x, size.y)
	var centers: Array[Vector2] = []
	var radii: Array[float] = []
	for b in _blobs:
		var bx: float = b["bx"]
		var by: float = b["by"]
		var da: float = b["drift_a"]
		var ds: float = b["drift_s"]
		var R: float = b["R"]
		var base := Vector2(
			clampf(bx + 0.10 * sin(now * ds + da), 0.05, 0.95),
			clampf(by + 0.10 * sin(now * ds * 0.8 + da * 1.7), 0.05, 0.95))
		var subs: Array = b["subs"]
		for s in subs:
			var a0: float = s["a0"]
			var os: float = s["os"]
			var rp: float = s["rp"]
			# orbit radius breathes between tight (one blob) and wide (split pair)
			var orbit: float = R * (0.4 + 0.9 * (0.5 + 0.5 * sin(now * ds * 2.5 + rp)))
			var ang: float = a0 + now * os
			var r: float = R * (0.72 + 0.18 * sin(now * 2.3 + rp) + 0.10 * sin(now * 3.7 + rp * 2.1))
			centers.append(base + Vector2(cos(ang), sin(ang)) * orbit)
			radii.append(r)
	# glow pass first so neighbouring orbs fuse visually
	for i in centers.size():
		draw_circle(centers[i], radii[i] * min_dim * 1.7, Color(0.15, 0.55, 0.25, 0.16))
	for i in centers.size():
		var c: Vector2 = centers[i]
		var rr: float = radii[i] * min_dim
		draw_circle(c, rr, Color(0.30, 0.80, 0.38, 0.55))
		draw_circle(c + Vector2(-rr * 0.25, -rr * 0.25), rr * 0.5, Color(0.62, 0.95, 0.55, 0.85))
		draw_circle(c + Vector2(-rr * 0.35, -rr * 0.35), rr * 0.16, Color(0.92, 1.0, 0.9, 0.7))
