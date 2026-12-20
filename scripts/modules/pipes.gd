extends "res://scripts/module_base.gd"
## Pipes -- growing network of 3D-looking pipe segments joining at elbows.
## All geometry lives in unit 3D space and is projected fresh from `size`,
## so ultrawide and 16:9 viewports both work with no cached window state.

const MAX_PIPES := 26
const TARGET_ALIVE := 5
const DIRS: Array[Vector3] = [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 1, 0),
	Vector3(0, -1, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]

var _pipes: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 0xB17E
	for i in 4:
		_spawn_pipe()

func _spawn_pipe() -> void:
	var d: int = _rng.randi_range(0, 5)
	var start: Vector3 = Vector3(_rng.randf_range(-0.6, 0.6),
		_rng.randf_range(-0.6, 0.6), _rng.randf_range(-0.6, 0.6))
	_pipes.append({
		"pts": PackedVector3Array([start, start + DIRS[d] * 0.001]),
		"dir": d,
		"len": 0.0,
		"max_len": _rng.randf_range(1.0, 2.6),
		"min_seg": _rng.randf_range(0.08, 0.35),
		"seg": 0.0,
		"w": _rng.randf_range(6.0, 11.0),
		"col": Color.from_hsv(_rng.randf(), 0.55, 0.9),
		"alive": true,
	})

func _proj(p: Vector3, size: Vector2) -> Vector2:
	var s: float = minf(size.x / 3.464, size.y / 4.0) * 0.94
	return Vector2(size.x, size.y) * 0.5 \
		+ Vector2((p.x - p.z) * 0.866, (p.x + p.z) * 0.5 - p.y) * s

func _frame(now: float, delta: float, size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.015, 0.015, 0.03), true)
	var step_total: float = minf(0.35 * delta, 0.05)
	var alive_count: int = 0
	for i in range(_pipes.size()):
		var pd: Dictionary = _pipes[i]
		if bool(pd["alive"]):
			var pts: PackedVector3Array = pd["pts"]
			pts[pts.size() - 1] = pts[pts.size() - 1] + DIRS[int(pd["dir"])] * step_total
			pd["len"] = float(pd["len"]) + step_total
			pd["seg"] = float(pd["seg"]) + step_total
			if float(pd["len"]) >= float(pd["max_len"]):
				pd["alive"] = false
			elif float(pd["seg"]) >= float(pd["min_seg"]) and _rng.randf() < delta * 1.1:
				var od: int = int(pd["dir"])
				var nd: int = od
				while nd == od or nd == (od ^ 1):
					nd = _rng.randi_range(0, 5)
				pts.append(pts[pts.size() - 1])
				pd["dir"] = nd
				pd["seg"] = 0.0
				pd["min_seg"] = _rng.randf_range(0.08, 0.35)
			pd["pts"] = pts
			alive_count += 1
	while alive_count < TARGET_ALIVE and _pipes.size() < MAX_PIPES:
		_spawn_pipe()
		alive_count += 1
	while _pipes.size() > MAX_PIPES:
		_pipes.pop_front()
	for qd in _pipes:
		var pts2: PackedVector3Array = qd["pts"]
		if pts2.size() < 2:
			continue
		var col: Color = qd["col"]
		var w: float = float(qd["w"])
		var al: float = 1.0 if bool(qd["alive"]) else 0.8
		for s_i in range(pts2.size() - 1):
			var pa: Vector2 = _proj(pts2[s_i], size)
			var pb: Vector2 = _proj(pts2[s_i + 1], size)
			var seg_dir: Vector2 = pb - pa
			if seg_dir.length_squared() < 0.01:
				continue
			var nrm: Vector2 = seg_dir.normalized().orthogonal()
			draw_line(pa + nrm * w * 0.45, pb + nrm * w * 0.45,
				Color(col.r * 0.25, col.g * 0.25, col.b * 0.25, al), w * 1.35)
			draw_line(pa, pb, Color(col.r, col.g, col.b, al), w)
			draw_line(pa - nrm * w * 0.35, pb - nrm * w * 0.35,
				Color(1, 1, 1, 0.5 * al), w * 0.28)
		var head: Vector2 = _proj(pts2[pts2.size() - 1], size)
		draw_circle(head, w * 0.62, Color(col.r, col.g, col.b, al))
		if bool(qd["alive"]):
			draw_circle(head, w * 0.3, Color(1, 1, 1, 0.7))
