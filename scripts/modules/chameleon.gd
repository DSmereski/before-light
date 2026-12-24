extends "res://scripts/module_base.gd"
## Chameleon — CHAM.AD, ported from the shipped artwork.
##
## The module's whole resource is six animated sets of one green, yellow-faced
## chameleon with a curled tail (the ripped sheets assets/ad/cham 1000-1005;
## 1000 is his walk cycle, the rest his poses, 1005 an orange set). The old
## port drew a procedural polygon lizard and never touched a single one of
## those frames; this one plays them: he walks across the screen on the walk
## cycle, stops now and then to live through another pose set where he stands,
## turns round at the ends of his beat and goes back the other way.
##
## Frames are drawn centred, mirrored in x when he moves left (the art faces
## right), at the sheet's own size scaled up only on big screens — the same
## blitting every other port here uses.

const ART := "cham"
const SEQS: Array = ["1000", "1001", "1002", "1003", "1004", "1005"]
const WALK_SEQ := "1000"
## The rip's own playback rate.
const FPS := 10.0
## Pixels he advances per animation frame while walking.
const STEP_PX := 6.0
## How long a walk act lasts (animation frames) before he may stop.
const WALK_MIN := 25
const WALK_MAX := 90
## How long a pose act lasts once he settles into one.
const POSE_MIN := 20
const POSE_MAX := 80
## Chance his next act is a walk rather than a pose.
const WALK_CHANCE := 0.65

@export var params: Dictionary = {}

var _rng := RandomNumberGenerator.new()
var _art: AdArt
var _size := Vector2.ZERO
var _s: float = 1.0
var _acc: float = 0.0
var _frame_i: int = 0
var _left: int = 0
var _seq: String = WALK_SEQ
var _walking: bool = true
var _x: float = 0.0
var _y: float = 0.0
var _dir: float = -1.0

func _ready() -> void:
	_rng.seed = 0xC4A1
	_art = AdArt.for_module(ART)

func _frame(now: float, delta: float, size: Vector2) -> void:
	if size.y <= 0.0 or size.x <= 0.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK, true)
	if _art == null:
		return
	if size != _size:
		_size = size
		# The art's own size on a 768-tall screen; bigger only on a big one.
		_s = maxf(1.0, floori(minf(size.x, size.y) / 768.0))
		_x = _rand(_size.x * 0.2, _size.x * 0.8)
		_y = _rand(_size.y * 0.55, _size.y * 0.85)
		_dir = -1.0 if _rng.randf() < 0.5 else 1.0
		_pick_act()
		_acc = 0.0
	_acc += delta
	var stepped: bool = false
	while _acc >= 1.0 / FPS:
		_acc -= 1.0 / FPS
		_step_frame()
		stepped = true
	if stepped:
		_draw()

## One animation tick: advance the pose, and walk if this act is a walk.
func _step_frame() -> void:
	var count: int = maxi(1, _art.frame_count(_seq))
	_frame_i = (_frame_i + 1) % count
	if _walking:
		_x += _dir * STEP_PX * _s
		if _x < _size.x * 0.05 or _x > _size.x * 0.95:
			_dir = -_dir
	_left -= 1
	if _left <= 0:
		_pick_act()

## The next act: a walk along the screen, or a pose played where he stands.
func _pick_act() -> void:
	if _walking and _rng.randf() < WALK_CHANCE:
		_seq = WALK_SEQ
		_walking = true
		_left = _rand_i(WALK_MIN, WALK_MAX)
	else:
		_seq = str(SEQS[_rng.randi_range(0, SEQS.size() - 1)])
		if _seq == WALK_SEQ:
			_walking = true
			_left = _rand_i(WALK_MIN, WALK_MAX)
		else:
			_walking = false
			_left = _rand_i(POSE_MIN, POSE_MAX)
	_frame_i = 0

func _draw() -> void:
	# The art faces right; mirror him when he moves left.
	_art.draw_frame(self, _seq, _frame_i, Vector2(roundf(_x), roundf(_y)),
			_dir < 0.0, _s)

func _rand(a: float, b: float) -> float:
	return _rng.randf_range(a, b)

func _rand_i(a: int, b: int) -> int:
	return a + _rng.randi_range(0, b - a)
