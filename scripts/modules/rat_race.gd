extends "res://scripts/module_base.gd"
## Rat Race — After Dark's rodent derby. The shipped art (assets/ad/ratrace)
## is a set of sprite sheets documented in its index.json:
##   1100: running right (frames 0-6), turning up (7-15), running up (16-23)
##   1101: turning left, standing up, curled;  1102: grooming;
##   1200 the starting gate, 1001 the finish post, 1300 track, 1400 tote board.
## Rats run around the oval; which frames to use depends on heading, exactly as
## the sheet says. The previous port drew procedural circle-mice and ignored
## every sprite; it also extended Node2D directly instead of module_base. This
## version draws the real sprites from the sheets via AdArt.

const MOUSE_COUNT := 5
const TRACK_STEPS := 72

var _art: AdArt


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_art = AdArt.for_module("ratrace")


func _track_pts(c: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(TRACK_STEPS + 1):
		var a: float = TAU * float(i) / float(TRACK_STEPS)
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


## Pick the frame run for a heading using the sheet layout from index.json:
## moving right -> 1100 frames 0..6 unmirrored; left -> same frames mirrored;
## up -> 1100 frames 16..23; down -> those mirrored.
func _gait_frame(t: float, vx: float, vy: float, phase: float) -> Dictionary:
	var gait: int = int(t * 8.0 + phase) % 7
	if absf(vx) >= absf(vy):
		if vx > 0.0:
			return {"frame": gait, "flip": false}
		return {"frame": gait, "flip": true}
	if vy < 0.0:
		return {"frame": 16 + gait, "flip": false}
	return {"frame": 16 + gait, "flip": true}


func _frame(now: float, _delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.06, 0.10), true)
	var c: Vector2 = size * 0.5
	var rx: float = maxf(size.x * 0.36, 20.0)
	var ry: float = maxf(size.y * 0.30, 20.0)
	var hw: float = maxf(minf(rx, ry) * 0.16, 6.0)
	draw_polyline(_track_pts(c, rx + hw, ry + hw), Color(0.30, 0.32, 0.42), 3.0)
	draw_polyline(_track_pts(c, maxf(rx - hw, 2.0), maxf(ry - hw, 2.0)),
			Color(0.30, 0.32, 0.42), 3.0)
	if _art == null or not _art.has_sequence("1100"):
		return
	var s: float = maxf(0.5, minf(size.x, size.y) / 768.0)
	for i in range(MOUSE_COUNT):
		var spd: float = 0.85 + float(i % 3) * 0.09
		var a: float = -now * spd * 0.6 + float(i) * TAU / float(MOUSE_COUNT)
		var p: Vector2 = c + Vector2(cos(a) * rx, sin(a) * ry)
		var vel: Vector2 = Vector2(-rx * sin(a), ry * cos(a))
		if vel.length() < 0.001:
			continue
		var g: Dictionary = _gait_frame(now, vel.x, vel.y, float(i) * 1.7)
		_art.draw_frame(self, "1100", int(g["frame"]), p, bool(g["flip"]), s)
