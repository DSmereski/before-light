extends "res://scripts/module_base.gd"
## Clocks — three floating analog faces showing real local time with smooth hands.

const FACES := 3
var _anchor: Array[Vector2] = []
var _phase: Array[float] = []
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 0xC10C
	for i in FACES:
		_anchor.append(Vector2(_rng.randf_range(0.14, 0.86), _rng.randf_range(0.22, 0.78)))
		_phase.append(_rng.randf() * TAU)

func _local_seconds_of_day() -> float:
	var d: Dictionary = Time.get_datetime_dict_from_system(false)
	var h: int = d["hour"]
	var m: int = d["minute"]
	var s: int = d["second"]
	var frac: float = fmod(Time.get_unix_time_from_system(), 1.0)
	return float(h) * 3600.0 + float(m) * 60.0 + float(s) + frac

func _face(c: Vector2, r: float, sod: float, tilt: float) -> void:
	draw_circle(c, r, Color(0.045, 0.05, 0.08, 0.94))
	draw_set_transform(c, tilt, Vector2.ONE)
	draw_circle(Vector2.ZERO, r, Color(0.55, 0.62, 0.8, 0.8), false, maxf(r * 0.035, 1.5))
	for t in 12:
		var a := float(t) / 12.0 * TAU
		var major := t % 3 == 0
		var w0: float = r * (0.72 if major else 0.82)
		var p0 := Vector2(cos(a), sin(a)) * w0
		var p1 := Vector2(cos(a), sin(a)) * r * 0.92
		draw_line(p0, p1, Color(0.75, 0.8, 0.95, 0.85), r * (0.035 if major else 0.018))
	var sec_f := fmod(sod, 60.0)
	var min_f := fmod(floorf(sod / 60.0), 12.0) + sec_f / 3600.0
	var hr_f := fmod(floorf(sod / 3600.0), 12.0) + min_f / 60.0
	var ha := hr_f / 12.0 * TAU - PI * 0.5
	var ma := min_f / 60.0 * TAU - PI * 0.5
	var sa := sec_f / 60.0 * TAU - PI * 0.5
	draw_line(Vector2.ZERO, Vector2(cos(ha), sin(ha)) * r * 0.52, Color(0.92, 0.94, 1.0), r * 0.06)
	draw_line(Vector2.ZERO, Vector2(cos(ma), sin(ma)) * r * 0.78, Color(0.85, 0.9, 1.0), r * 0.035)
	draw_line(Vector2(cos(sa), sin(sa)) * -r * 0.2, Vector2(cos(sa), sin(sa)) * r * 0.86,
			Color(1.0, 0.32, 0.28), r * 0.02)
	draw_circle(Vector2.ZERO, r * 0.05, Color(1.0, 0.85, 0.6))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _frame(now: float, _delta: float, size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.015, 0.015, 0.025), true)
	var sod := _local_seconds_of_day()
	var u := minf(size.x, size.y)
	for i in FACES:
		var a: Vector2 = _anchor[i]
		var ph: float = _phase[i]
		var bob := Vector2(sin(now * 0.31 + ph), cos(now * 0.23 + ph * 1.7)) * u * 0.02
		var r := u * (0.15 if i != 1 else 0.19)
		_face(a * size + bob, r, sod, 0.1 * sin(now * 0.17 + ph))
