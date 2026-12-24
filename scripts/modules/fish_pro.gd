extends "res://scripts/module_base.gd"
## Fish.pro — the FISHPRO sheet set (assets/ad/fishpro, the reference named by
## docs/ref_mapping.json): seventeen fish, each one its own animated strip.
## The original put them on a black screen and let them swim right to left;
## each fish here plays its own frames while it crosses, so the wag, the turn
## and the body come from the shipped pixels instead of a drawn-on triangle.
## Size comes from the sheet itself — the small 41 px fish and the long 577 px
## one share the screen exactly as they did there. Bigger fish cross faster.
##
## The earlier version here drew procedural polygon fish and never touched the
## artwork; the sheets are used now.

@export var fish_count := 30

const ART := "fishpro"
## Sheet playback rate: the strips were authored at roughly this cadence.
const FPS := 10.0
## One body-width per second, plus a little spread between individuals.
const SPEED_LO := 0.9
const SPEED_HI := 1.3
## Bob amplitude as a share of screen height.
const BOB := 0.012

var _rng := RandomNumberGenerator.new()
var _art: AdArt
var _seqs: PackedStringArray = PackedStringArray()
var _fish: Array = []
var _last_size: Vector2 = Vector2.ZERO


func _ready() -> void:
	_rng.seed = 0xF12A
	_art = AdArt.for_module(ART)
	var p := "res://assets/ad/%s/index.json" % ART
	if FileAccess.file_exists(p):
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
		if typeof(data) == TYPE_DICTIONARY:
			var seqs: Variant = (data as Dictionary).get("sequences", {})
			if typeof(seqs) == TYPE_DICTIONARY:
				for id in seqs:
					var sid := str(id)
					if _art.frame_count(sid) > 0:
						_seqs.append(sid)
	_seqs.sort()


## One fish: a sheet, a lane, a crossing speed and a phase for the bob.
func _spawn(seq: String, anywhere: bool, size: Vector2) -> Dictionary:
	var w: float = maxf(1.0, float(_art.seq_size(seq).x))
	return {
		"seq": seq,
		"w": w,
		"sp": w * _rng.randf_range(SPEED_LO, SPEED_HI),
		"x": (_rng.randf() if anywhere else 1.0 + w / maxf(1.0, size.x)),
		"y": _rng.randf_range(0.06, 0.94),
		"ph": _rng.randf_range(0.0, TAU),
		"bob_f": _rng.randf_range(0.4, 1.2),
		"frame": _rng.randf() * float(_art.frame_count(seq)),
	}


func _reset(size: Vector2) -> void:
	_fish = []
	for i in maxi(1, fish_count):
		_fish.append(_spawn(_seqs[_rng.randi_range(0, _seqs.size() - 1)], true, size))


func _frame(now: float, delta: float, size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK, true)
	if _art == null or _seqs.is_empty():
		return
	if size != _last_size or _fish.is_empty():
		_last_size = size
		_reset(size)
	for i in _fish.size():
		var f: Dictionary = _fish[i]
		var x: float = float(f["x"]) - float(f["sp"]) / maxf(1.0, size.x) * delta
		if x < -(float(f["w"]) / maxf(1.0, size.x)):
			f = _spawn(str(f["seq"]), false, size)
			x = float(f["x"])
		f["x"] = x
		f["frame"] = float(f["frame"]) + FPS * delta
		var y: float = clampf(float(f["y"]) + sin(now * float(f["bob_f"]) + float(f["ph"])) * BOB, 0.02, 0.98)
		_art.draw_frame(self, str(f["seq"]), int(f["frame"]), Vector2(x, y) * size)
