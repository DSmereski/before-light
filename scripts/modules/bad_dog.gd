extends "res://scripts/module_base.gd"
## Bad Dog! — BADDOG3.AD (1994, After Dark 3.0), ported from the module itself.
##
## Its own description: "Watch out! There's a precocious puppy loose on your
## desktop. Don't worry, he's had all his shots and he doesn't really trash
## anything on your computer. Or at least, we don't think he does..."
## Programming by Paul Meyer. Art and Dog concept by Laurence Arcadias.
##
## The module had no choreography resource — the choreography *was* the code
## (PerformCables, PerformAppearInHole, PerformPeekaboo, PerformBiteFolder,
## DecideRunAway). This is that code ported: he runs on, shakes himself, sniffs
## about, digs (the dirt piles up and stays), stands up and claws a hole in the
## screen, dives in, comes up with a cable in his teeth, noses the waste basket
## on from the edge of the screen and later knocks it over.
##
## Recorded pace: 14 fps, 9.5 px a frame while running, black desktop behind
## (the original drew onto whatever was on screen). "Discipline" scales how much
## mischief he gets up to and how much mess he's allowed to leave behind.

@export var params := {
	"discipline": 2,          # 0 Lax, 1 Easygoing, 2 Moderate, 3 Strict, 4 Dictatorial
	"backdrop": "",           # image path to run over (e.g. your wallpaper); empty = plain black
	"freeze_motion": false,
	"shuffle_behaviors": true,
	"debug": 0,               # 0 All, 3 Trash, 4 Inside Desk, 7 Good, 8 Non-desktop
}

const ART := "baddog3"
const FPS := 14.0
const RUN := 9.5  # pixels a frame while running

const MISCHIEF := [0.8, 0.65, 0.5, 0.35, 0.2]
const MESS := [14, 10, 7, 4, 2]
const CATEGORY := {3: "trash", 4: "inside", 6: "dig", 7: "good", 8: "inside"}

var _rng := RandomNumberGenerator.new()
var _backdrop_src: String = ""
var _backdrop_tex: Texture2D = null
var _sys_wp: String = ""
var _sys_wp_checked := false

var _mischief: float = 0.5
var _mess: int = 7
var _freeze := false
var _shuffle := true
var _only: String = ""

var _size := Vector2.ZERO
var _marks: Array = []          # each entry: Array of sprites (dirt piles, holes)
var _basket: Variant = null     # {"x":..,"y":..} or null
var _frames: Array = []         # current act: Array of frames, each an Array of sprites
var _pending: Dictionary = {}
var _f := 0
var _acc := 0.0
var _turn := 0
var _inside: Variant = null
var _rest := 1.0


func _ready() -> void:
	_rng.seed = 0xBAD606
	_read_params()


func _read_params() -> void:
	var d := clampi(int(params.get("discipline", 2)), 0, 4)
	_mischief = float(MISCHIEF[d])
	_mess = int(MESS[d])
	_freeze = bool(params.get("freeze_motion", false))
	_shuffle = bool(params.get("shuffle_behaviors", true))
	var dbg := clampi(int(params.get("debug", 0)), 0, 8)
	_only = str(CATEGORY.get(dbg, ""))


func _frame(now: float, delta: float, size: Vector2) -> void:
	if size != _size:
		_reset(size)
	# Fixed 14 fps clock, exactly as the original stepped itself: tick first,
	# then draw whatever frame the clock landed on.
	_acc += delta
	while _acc >= 1.0 / FPS:
		_acc -= 1.0 / FPS
		if not _frames.is_empty():
			_f += 1
			if _f >= _frames.size():
				_finish()
		else:
			_rest -= 1.0 / FPS
			if _rest <= 0.0:
				_next()
	_draw_backdrop(size)
	var art := AdArt.for_module(ART)
	# Everything he has already wrecked stays on screen, oldest trimmed off first.
	for m in _marks:
		for s in m:
			_art_draw(art, s)
	var hides: bool = bool(_pending.get("hides_basket", false)) and not _frames.is_empty()
	if _basket != null and not hides:
		_art_draw(art, _basket_sprite())
	if _f < _frames.size():
		for s in _frames[_f]:
			_art_draw(art, s)


func _reset(size: Vector2) -> void:
	_size = size
	_marks = []
	_basket = null
	_frames = []
	_pending = {}
	_f = 0
	_inside = null
	_rest = 1.0
	_read_params()


func _basket_sprite() -> Array:
	return ["6000", 5, float(_basket["x"]), float(_basket["y"]), false]


func _art_draw(art: AdArt, s: Array) -> void:
	art.draw_frame(self, str(s[0]), int(s[1]), Vector2(float(s[2]), float(s[3])), bool(s[4]))


## A sprite: [sequence, frame index, x, y, flip].
func _spr(seq: String, i: int, x: float, y: float, flip: bool) -> Array:
	return [seq, i, x, y, flip]


func _new_out() -> Dictionary:
	# No "basket" key by default: an act that doesn't touch the waste basket must
	# leave the existing one alone, so presence of the key is what carries meaning.
	return {"frames": [], "mark": [], "inside": null, "hides_basket": false}


func _push(out: Dictionary, frame: Array) -> void:
	out["frames"].append(frame)


func _rand_f(a: float, b: float) -> float:
	return _rng.randf_range(a, b)


func _rand_i(a: int, b: int) -> int:
	return a + _rng.randi_range(0, b - a)


## Run from x0 to x1 along y; the dog faces the way he runs. One frame per
## RUN pixels of travel, which is how the original paced him.
func _run(out: Dictionary, x0: float, x1: float, y: float, extra: Array = []) -> float:
	var dir := 1.0 if x1 >= x0 else -1.0
	var n: int = maxi(1, int(round(absf(x1 - x0) / RUN)))
	for k in n + 1:
		var x: float = x0 if _freeze else lerpf(x0, x1, float(k) / float(n))
		var f: Array = [_spr("1001", 14 + (k % 8), x, y, dir < 0.0)]
		_push(out, extra + f if not extra.is_empty() else f)
	return dir


## Hold a set of frames on screen `times` times, optionally with `under` behind.
func _hold(
	out: Dictionary,
	seq: String,
	frames: Array,
	x: float,
	y: float,
	flip: bool,
	times: int,
	under: Array = []
) -> void:
	for t in maxi(1, times):
		for i in frames:
			var f: Array = [_spr(seq, int(i), x, y, flip)]
			_push(out, under + f if not under.is_empty() else f)


## Off the nearer side of the screen.
func _leave(out: Dictionary, x: float, y: float) -> void:
	var right: bool = x > _size.x / 2.0
	_run(out, x, _size.x + 60.0 if right else -60.0, y)


## Come in from a random side.
func _enter(out: Dictionary, x: float, y: float) -> float:
	var from_left: bool = _rand_f(0.0, 1.0) < 0.5
	return _run(out, -60.0 if from_left else _size.x + 60.0, x, y)


## Somewhere on screen for him to stand.
func _spot() -> Vector2:
	return Vector2(
		round(_rand_f(90.0, maxf(91.0, _size.x - 90.0))),
		round(_rand_f(70.0, maxf(71.0, _size.y - 70.0)))
	)


# ------------------------------------------------------------------ the acts

## Runs on, shakes himself, sniffs about, runs off.
func _act_shake(out: Dictionary) -> void:
	var p := _spot()
	var dir := _enter(out, p.x, p.y)
	_hold(out, "1002", [5, 5, 6, 6], p.x, p.y, dir < 0.0, _rand_i(6, 12))
	_leave(out, p.x, p.y)


func _act_sniff(out: Dictionary) -> void:
	var p := _spot()
	var dir := _enter(out, p.x, p.y)
	var x := p.x
	for k in _rand_i(20, 40):
		_push(out, [_spr("1000", int(k / 2) % 4, x, p.y, dir < 0.0)])
		if not _freeze:
			x += dir * 2.5
	_hold(out, "1000", [21, 21, 22, 22], x, p.y, dir < 0.0, _rand_i(3, 6))
	_leave(out, x, p.y)


func _act_bounce(out: Dictionary) -> void:
	var p := _spot()
	_enter(out, p.x, p.y)
	_hold(out, "1000", [16, 16, 17, 17, 18, 18, 19, 19], p.x, p.y, false, _rand_i(3, 6))
	_hold(out, "1001", [0, 1, 2, 3, 4, 5, 6, 7], p.x, p.y, false, 2)
	_leave(out, p.x, p.y)


## Digs: the dirt flies out behind him and piles up there.
func _act_dig(out: Dictionary) -> void:
	var p := _spot()
	var dir := _enter(out, p.x, p.y)
	var behind: float = p.x - dir * 52.0
	var base: float = p.y + 22.0
	var pile: Array = []
	for k in 60:
		var m := mini(8, 3 + int(k / 10))
		pile = [_spr("3001", m, behind, base, dir < 0.0)]
		if k > 20:
			pile.push_front(_spr("3001", mini(5, 3 + int((k - 20) / 12)), behind - dir * 38.0, base + 2.0, dir < 0.0))
		var spray: Array = []
		if k % 6 < 3:
			spray = [_spr("3001", 9 + (k % 3), behind - dir * 20.0, base - 22.0, dir < 0.0)]
		_push(out, pile + spray + [_spr("1002", [0, 1, 2, 3, 4][int(k / 2) % 5], p.x, p.y, dir < 0.0)])
	out["mark"] = pile
	_hold(out, "1000", [16, 16, 17, 17, 18, 18, 19, 19], p.x, p.y - 8.0, false, _rand_i(2, 4), pile)
	_leave(out, p.x, p.y)


## Stands up, claws a hole in the screen, dives in.
func _act_claw(out: Dictionary) -> void:
	var p := _spot()
	p.y = maxf(p.y, 110.0)
	var dir := _enter(out, p.x, p.y)
	var hx: float = p.x + dir * 6.0
	var hy: float = p.y - 40.0
	_hold(out, "1002", [7, 7, 8, 8], p.x, p.y - 4.0, dir < 0.0, 2)
	var hole: Array = []
	for k in 20:
		hole = [_spr("3001", 13 + mini(3, int(k / 5)), hx, hy + float(mini(3, int(k / 5)) * 6), false)]
		_push(out, hole + [_spr("1002", 12, p.x, p.y - 18.0, dir < 0.0)])
	_hold(out, "1001", [8, 9], p.x, p.y, dir < 0.0, 3, hole)
	_hold(out, "1002", [13, 13, 14, 14], hx, hy + 30.0, dir < 0.0, 1, hole)
	out["mark"] = hole
	out["inside"] = {"x": hx, "y": hy}


## Comes up out of his hole: peeks, has a cable in his teeth, goes back.
func _act_peek(out: Dictionary) -> void:
	var h: Dictionary = _inside if _inside is Dictionary else {"x": _size.x / 2.0, "y": _size.y / 2.0}
	var at: Array = []
	var hx: float = float(h["x"])
	var hy: float = float(h["y"]) + 30.0
	_hold(out, "2200", [0, 0, 0, 0, 1, 2, 3, 2, 1, 0, 0, 0], hx, hy - 6.0, false, _rand_i(2, 4), at)
	_hold(out, "2003", [0, 1, 2, 3, 4], hx, hy, false, 1, at)
	_hold(out, "2002", [0, 1, 2, 3, 3, 2, 1, 0], hx, hy, false, _rand_i(3, 5), at)
	_hold(out, "2000", [0, 1, 2, 3, 2, 1], hx, hy, false, 2, at)
	if _rand_f(0.0, 1.0) < 0.5:
		_hold(out, "2003", [4, 3, 2, 1, 0], hx, hy, false, 1, at)
		out["inside"] = h
	else:
		_hold(out, "1002", [14, 14, 13, 13], hx, hy, false, 1, at)
		_leave(out, hx, hy + 20.0)


## Noses the waste basket on from the edge of the screen.
func _act_basket(out: Dictionary) -> void:
	var y: float = round(_rand_f(_size.y * 0.55, maxf(_size.y * 0.55 + 1.0, _size.y - 50.0)))
	var stop: float = round(_rand_f(_size.x * 0.55, maxf(_size.x * 0.55 + 1.0, _size.x - 90.0)))
	var x: float = _size.x + 50.0
	while x > stop:
		var k: int = out["frames"].size()
		_push(out, [_spr("6000", 5, x - 40.0, y + 6.0, false), _spr("1000", int(k / 2) % 4, x + 10.0, y, true)])
		if not _freeze:
			x -= 3.0
	out["basket"] = {"x": x - 40.0, "y": y + 6.0}
	var b: Array = [_spr("6000", 5, x - 40.0, y + 6.0, false)]
	_hold(out, "1000", [20, 20, 20, 21, 21, 21], x + 10.0, y, true, _rand_i(3, 5), b)
	_run(out, x + 10.0, _size.x + 60.0, y - 10.0, b)


## Knocks it over: the lid rolls off and the rubbish spills.
func _act_knock(out: Dictionary) -> void:
	var b: Dictionary = _basket if _basket is Dictionary else {"x": _size.x * 0.7, "y": _size.y * 0.8}
	out["hides_basket"] = true
	var dir := _run(out, -60.0, float(b["x"]) - 50.0, float(b["y"]), [_spr("6000", 5, float(b["x"]), float(b["y"]), false)])
	var seqs := [[0, 0, 0], [1, 2, 0], [1, 3, 1], [1, 4, 1]]
	var spill: Array = []
	for k in 24:
		var s: Array = seqs[mini(3, int(k / 4))]
		if k < 4:
			spill = [_spr("6000", 0, float(b["x"]), float(b["y"]), false)]
		else:
			spill = [_spr("6000", 1, float(b["x"]) + 4.0, float(b["y"]) + 8.0, false)]
			if int(s[1]) != 0:
				spill.append(_spr("6000", int(s[1]), float(b["x"]) + 20.0 + float(k) * 2.0, float(b["y"]) + 10.0, false))
		if k >= 8:
			spill.push_front(_spr("3000", 1 if k >= 14 else 0, float(b["x"]) + 50.0, float(b["y"]) + 14.0, false))
		var dust: Array = []
		if k < 10:
			dust = [_spr("3000", 2 + mini(3, int(k / 3)), float(b["x"]), float(b["y"]) - 6.0, false)]
		_push(out, spill + dust + [_spr("1002", 10 + (k % 2), float(b["x"]) - 40.0, float(b["y"]), dir < 0.0)])
	out["mark"] = spill
	out["basket"] = null
	_leave(out, float(b["x"]) - 40.0, float(b["y"]))


## What he could do now, by category.
func _choices() -> Array:
	if _inside != null:
		return ["peek"]
	var good := ["shake", "sniff", "bounce"]
	var bad := ["dig", "claw"]
	if _basket == null:
		bad.append("basket")
	else:
		bad.append("knock")
	match _only:
		"trash":
			return ["knock"] if _basket != null else ["basket"]
		"inside":
			return ["claw"]
		"dig":
			return ["dig"]
		"good":
			return good
	return bad if _rand_f(0.0, 1.0) < _mischief else good


func _next() -> void:
	var list := _choices()
	var name: String
	if _shuffle or list.size() == 1:
		name = list[_rand_i(0, list.size() - 1)]
	else:
		name = list[_turn % list.size()]
		_turn += 1
	var out := _new_out()
	match name:
		"shake":
			_act_shake(out)
		"sniff":
			_act_sniff(out)
		"bounce":
			_act_bounce(out)
		"dig":
			_act_dig(out)
		"claw":
			_act_claw(out)
		"peek":
			_act_peek(out)
		"basket":
			_act_basket(out)
		"knock":
			_act_knock(out)
	_pending = out
	_frames = out["frames"]
	_f = 0
	_inside = null


func _finish() -> void:
	var out := _pending
	var mark: Array = out.get("mark", [])
	if not mark.is_empty():
		_marks.append(mark)
		while _marks.size() > _mess:
			_marks.pop_front()
	if out.has("basket"):
		_basket = out["basket"]
	if out.get("inside") != null:
		_inside = out["inside"]
	_frames = []
	_pending = {}
	_f = 0
	_rest = _rand_f(0.5, 2.5)

## Screen canvas: the original drew onto whatever the desktop showed; as a
## wallpaper we cannot see the real desktop, so `backdrop` names an image to
## stand in for it (file path or res://). Empty keeps the plain black fill.
func _draw_backdrop(size: Vector2) -> void:
	var src := str(params.get("backdrop", ""))
	if src.is_empty():
		src = _system_wallpaper()
	if src.is_empty():
		draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK, true)
		return
	if src != _backdrop_src:
		_backdrop_src = src
		_backdrop_tex = null
		if src.begins_with("res://") or src.begins_with("user://"):
			if ResourceLoader.exists(src):
				_backdrop_tex = load(src) as Texture2D
		elif FileAccess.file_exists(src):
			var img := Image.load_from_file(src)
			if img != null:
				_backdrop_tex = ImageTexture.create_from_image(img)
	if _backdrop_tex != null:
		# Cover the screen without distorting the picture (Windows "Fill").
		var ts := _backdrop_tex.get_size()
		var src_size := size / maxf(size.x / ts.x, size.y / ts.y)
		draw_texture_rect_region(_backdrop_tex, Rect2(Vector2.ZERO, size), Rect2((ts - src_size) * 0.5, src_size))
	else:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.1, 0.12), true)

## Current Windows desktop wallpaper path, from the registry.
## Cached forever; empty on non-Windows or when unreadable -> caller falls back.
func _system_wallpaper() -> String:
	if _sys_wp_checked:
		return _sys_wp
	_sys_wp_checked = true
	if OS.get_name() != "Windows":
		return _sys_wp
	var out: Array = []
	if OS.execute("reg", PackedStringArray(["query", "HKCU\\Control Panel\\Desktop", "/v", "Wallpaper"]), out) != 0 or out.is_empty():
		return _sys_wp
	for line in str(out[0]).split("\n"):
		var at := line.find("REG_SZ")
		if at >= 0:
			_sys_wp = line.substr(at + "REG_SZ".length()).strip_edges()
			break
	return _sys_wp
