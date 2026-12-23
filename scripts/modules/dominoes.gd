extends "res://scripts/module_base.gd"
## Port of After Dark's Dominoes (DOMINOES.AD), from the reference JS
## (after-dark-ref all/modules/dominoes.js, checked against an 8-bit capture
## of the module running at default settings).
##
## Plays a game of dominoes so you don't have to. The hands are never shown:
## each tile in turn flies in face down from off the edge of the screen, slows
## into its place at an end of the chain and turns face up, about a second and
## a half a tile. The chain starts anywhere and winds about the screen - it
## turns a corner now and then, not only at the edges, the new tile tucked
## against the side of the last one, flush with its end - with doubles laid
## across. Tiles are drawn at their own size, about 116 px apart along the
## chain. A horizontal half shows a 2 or 3 as a "\" and a 6 as three across;
## an upright half is the same turned a quarter. When nobody can go the table
## is cleared and it deals again.
##
## The play behind it (two hands of seven and a boneyard, doubles and heavy
## tiles first) is this port's, as in the reference - how often it turns is a
## guess. Type picks the tile set: Wood, Ivory, B&W or Random.

const SPEEDS: Array = ["slow", "medium", "fast"]
## How fast a tile flies in (px a second), and the rest between tiles.
const FLY: Array = [330.0, 550.0, 950.0]
const REST: Array = [0.9, 0.45, 0.2]
const TYPES: Array = ["wood", "ivory", "b&w", "random"]
const SETS: Array = ["wood", "ivory", "bw"]
## DOMINO_METRIC: across, a tile is 119x61 with its face 113x55 inset 3.
const LONG: float = 119.0
const SHORT: float = 61.0
const INSET: float = 3.0
const FACE_L: float = 113.0
const FACE_S: float = 55.0
## Where tiles sit, which leaves their shadow edges showing between them.
const STEP_L: float = 116.0
const STEP_S: float = 58.0
## Chance a tile turns a corner instead of running straight on.
const TURN: float = 0.3
## Pips on a half of a tile lying across: u along the tile, v across it.
const PIPS: Array = [[], [[0.5, 0.5]], [[0.22, 0.22], [0.78, 0.78]],
	[[0.22, 0.22], [0.5, 0.5], [0.78, 0.78]],
	[[0.22, 0.22], [0.78, 0.22], [0.22, 0.78], [0.78, 0.78]],
	[[0.22, 0.22], [0.78, 0.22], [0.5, 0.5], [0.22, 0.78], [0.78, 0.78]],
	[[0.22, 0.25], [0.5, 0.25], [0.78, 0.25], [0.22, 0.75], [0.5, 0.75], [0.78, 0.75]]]
## Indices into a direction pair.
const IX: int = 0
const IY: int = 1

@export var params: Dictionary = {"speed": 1, "type": "wood"}

var _art: AdArt
var _rng := RandomNumberGenerator.new()
var _speed: int = 1
var _type: String = "wood"
var _set: String = "wood"
var _sc: float = 1.0
var _last_size: Vector2 = Vector2.ZERO
var _dealt: bool = false
## Two hands of seven and the boneyard, as tiles {"a": int, "b": int}.
var _hands: Array = [[], []]
var _bone: Array = []
## Placed tiles: {"x","y","w","h","up","a","b"}.
var _chain: Array = []
## Empty means no ends yet (the JS's null).
var _ends: Array = []
var _turn: int = 0
var _passes: int = 0
## {} when nothing is flying, else {"tile","spot","from","t","time"}.
var _anim: Dictionary = {}
var _pause: float = 0.6
var _over: bool = false

func _ready() -> void:
	_rng.seed = 0xD0DE5
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_art = AdArt.for_module("dominoes")
	_speed = clampi(int(params.get("speed", 1)), 0, FLY.size() - 1)
	_type = str(params.get("type", "wood")).to_lower()
	if not TYPES.has(_type):
		_type = "wood"

func _frame(now: float, delta: float, size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	if _art == null:
		return
	if size != _last_size or not _dealt:
		_last_size = size
		# Their own size at 1024x768; bigger only on a big screen.
		_sc = maxf(1.0, floori(minf(size.x, size.y) / 768.0))
		_deal()
		_dealt = true
	if not _anim.is_empty():
		var a: Dictionary = _anim
		a["t"] = float(a["t"]) + delta / float(a["time"])
		if float(a["t"]) >= 1.0:
			_chain.append(a["spot"])
			if (_hands[int(_turn)] as Array).is_empty():
				_finish()
			else:
				_turn = 1 - int(_turn)
			_anim = {}
			_pause = float(REST[_speed])
	else:
		_pause -= delta
		if _pause <= 0.0:
			if _over:
				_deal()
			else:
				_next_move(size)
	for spot in _chain:
		_face(spot, float(spot["x"]), float(spot["y"]))
	if not _anim.is_empty():
		# Steady, then slowing into place.
		var an: Dictionary = _anim
		var k: float = 1.0 - pow(1.0 - minf(1.0, float(an["t"])), 2.0)
		_back(an["spot"],
				float(an["from"]["x"]) + (float(an["spot"]["x"]) - float(an["from"]["x"])) * k,
				float(an["from"]["y"]) + (float(an["spot"]["y"]) - float(an["from"]["y"])) * k)

func _set_for_type() -> String:
	var idx: int = TYPES.find(_type)
	if idx >= 0 and idx < SETS.size():
		return str(SETS[idx])
	return "wood"

func _deal() -> void:
	_set = str(SETS[_rng.randi_range(0, 2)]) if _type == "random" else _set_for_type()
	var tiles: Array = []
	for a in range(7):
		for b in range(a, 7):
			tiles.append({"a": a, "b": b})
	_shuffle(tiles)
	_hands = [tiles.slice(0, 7), tiles.slice(7, 14)]
	_bone = tiles.slice(14)
	_chain = []
	_ends = []
	_turn = _rng.randi_range(0, 1)
	_passes = 0
	_anim = {}
	_pause = 0.6
	_over = false

func _shuffle(list: Array) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var t: Variant = list[i]
		list[i] = list[j]
		list[j] = t

## The rect a tile takes running along `dir` from point (x, y) on a line.
func _along(x: float, y: float, dir: Array, len: float, wid: float) -> Dictionary:
	var dx: float = float(dir[IX])
	var dy: float = float(dir[IY])
	if dx != 0.0:
		return {"x": x if dx > 0.0 else x - len, "y": y - wid / 2.0, "w": len, "h": wid}
	return {"x": x - wid / 2.0, "y": y if dy > 0.0 else y - len, "w": wid, "h": len}

func _free(r: Dictionary) -> bool:
	var m: float = 4.0 * _sc
	if float(r["x"]) < m or float(r["y"]) < m \
			or float(r["x"]) + float(r["w"]) > _last_size.x - m \
			or float(r["y"]) + float(r["h"]) > _last_size.y - m:
		return false
	for c in _chain:
		if float(r["x"]) < float(c["x"]) + float(c["w"]) - 2.0 \
				and float(c["x"]) < float(r["x"]) + float(r["w"]) - 2.0 \
				and float(r["y"]) < float(c["y"]) + float(c["h"]) - 2.0 \
				and float(c["y"]) < float(r["y"]) + float(r["h"]) - 2.0:
			return false
	return true

## Every way a tile can go on an end: straight on, or (not for a double) round
## a corner either way, tucked against the side of the end tile and flush with
## its end. Each is {"rect", "turn", "end"} - where the end is afterwards.
func _spots(end: Dictionary, dbl: bool) -> Array:
	var L: float = STEP_L * _sc
	var S: float = STEP_S * _sc
	var out: Array = []
	var d: Array = end["dir"]
	var r := _along(float(end["x"]), float(end["y"]), d, S if dbl else L, L if dbl else S)
	out.append({"rect": r, "turn": false, "end": {
			"x": float(end["x"]) + float(d[IX]) * float(r["w"]),
			"y": float(end["y"]) + float(d[IY]) * float(r["h"]),
			"dir": d, "last": r}})
	if not dbl:
		var last: Dictionary = end["last"]
		for d2 in [[float(d[IY]), float(d[IX])], [-float(d[IY]), -float(d[IX])]]:
			# Along d: the S nearest the end. Along d2: from the side of the last tile.
			if float(d[IX]) != 0.0:
				var line_x: float = float(end["x"]) - float(d[IX]) * S / 2.0
				var sy: float = float(last["y"]) + float(last["h"]) if float(d2[IY]) > 0.0 else float(last["y"])
				var rect := _along(line_x, sy, d2, L, S)
				out.append({"rect": rect, "turn": true, "end": {
						"x": line_x, "y": sy + float(d2[IY]) * L, "dir": d2, "last": rect}})
			else:
				var line_y: float = float(end["y"]) - float(d[IY]) * S / 2.0
				var sx: float = float(last["x"]) + float(last["w"]) if float(d2[IX]) > 0.0 else float(last["x"])
				var rect2 := _along(sx, line_y, d2, L, S)
				out.append({"rect": rect2, "turn": true, "end": {
						"x": sx + float(d2[IX]) * L, "y": line_y, "dir": d2, "last": rect2}})
	var kept: Array = []
	for o in out:
		if _free(o["rect"]):
			kept.append(o)
	return kept

## Pick where a tile goes on an end, or null if it cannot go there.
func _where(end: Dictionary, dbl: bool) -> Variant:
	var ok := _spots(end, dbl)
	if ok.is_empty():
		return null
	var straight: Array = []
	var turns: Array = []
	for o in ok:
		if bool(o["turn"]):
			turns.append(o)
		else:
			straight.append(o)
	if not straight.is_empty() and (turns.is_empty() or _rng.randf() > TURN):
		var zi := 0
		return straight[zi]
	return turns[_rng.randi_range(0, turns.size() - 1)]

## The plays a hand has: [{"i", "side"}], side -1 for the first tile.
func _options(hand: Array) -> Array:
	var out: Array = []
	for i in range(hand.size()):
		var t: Dictionary = hand[i]
		var dbl: bool = int(t["a"]) == int(t["b"])
		if _ends.is_empty():
			out.append({"i": i, "side": -1})
			continue
		for side in range(2):
			var v: int = int(_ends[side]["value"])
			if int(t["a"]) != v and int(t["b"]) != v:
				continue
			var spot: Variant = _where(_ends[side], dbl)
			if spot != null:
				out.append({"i": i, "side": side, "spot": spot})
	return out

func _next_move(size: Vector2) -> void:
	var p: int = int(_turn)
	var hand: Array = _hands[p]
	var opts := _options(hand)
	while opts.is_empty() and not _bone.is_empty():
		# Draw from the boneyard - out of sight - until it plays.
		hand.append(_bone.pop_back())
		opts = _options(hand)
	if opts.is_empty():
		_passes += 1
		if _passes >= 2:
			_finish()
			return
		_turn = 1 - p
		return
	_passes = 0
	# Doubles first, then the heaviest - a simple player.
	opts.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		var tx: Dictionary = hand[int(x["i"])]
		var ty: Dictionary = hand[int(y["i"])]
		var vx: int = (20 if int(tx["a"]) == int(tx["b"]) else 0) + int(tx["a"]) + int(tx["b"])
		var vy: int = (20 if int(ty["a"]) == int(ty["b"]) else 0) + int(ty["a"]) + int(ty["b"])
		return vy > vx)
	var ci := 0
	var choice: Dictionary = opts[ci]
	var tile: Dictionary = hand[int(choice["i"])]
	hand.remove_at(int(choice["i"]))
	var L: float = STEP_L * _sc
	var S: float = STEP_S * _sc
	var dbl: bool = int(tile["a"]) == int(tile["b"])
	var spot: Dictionary
	if _ends.is_empty():
		# The first tile goes down anywhere, across, with room round it.
		var cx: float = _rng.randf_range(size.x * 0.25, size.x * 0.75)
		var cy: float = _rng.randf_range(size.y * 0.2, size.y * 0.8)
		var rect: Dictionary = ({"x": cx - S / 2.0, "y": cy - L / 2.0, "w": S, "h": L} if dbl
				else {"x": cx - L / 2.0, "y": cy - S / 2.0, "w": L, "h": S})
		var half: float = float(rect["w"]) / 2.0
		_ends = [
			{"x": cx - half, "y": cy, "dir": [-1.0, 0.0], "value": int(tile["a"]), "last": rect},
			{"x": cx + half, "y": cy, "dir": [1.0, 0.0], "value": int(tile["b"]), "last": rect},
		]
		spot = {"x": rect["x"], "y": rect["y"], "w": rect["w"], "h": rect["h"], "up": dbl,
				"a": int(tile["a"]), "b": int(tile["b"])}
	else:
		var end: Dictionary = _ends[int(choice["side"])]
		var match_v: int = int(end["value"])
		var other: int = int(tile["b"]) if int(tile["a"]) == match_v else int(tile["a"])
		var at: Dictionary = choice["spot"]
		var rect2: Dictionary = at["rect"]
		var d: Array = at["end"]["dir"]
		var up: bool = float(rect2["h"]) > float(rect2["w"])
		# The matching half goes next to the chain: first along the way it runs.
		var first: bool = dbl or (float(d[IX]) + float(d[IY])) > 0.0
		spot = {"x": rect2["x"], "y": rect2["y"], "w": rect2["w"], "h": rect2["h"], "up": up,
				"a": match_v if first else other, "b": other if first else match_v}
		_ends[int(choice["side"])] = {"x": at["end"]["x"], "y": at["end"]["y"], "dir": d,
				"value": other, "last": rect2}
	# It flies in face down from somewhere off the edge of the screen.
	var edge: int = _rng.randi_range(0, 3)
	var fx := 0.0
	var fy := 0.0
	if edge == 0:
		fx = -float(spot["w"])
		fy = _rng.randf_range(-float(spot["h"]), size.y)
	elif edge == 1:
		fx = size.x
		fy = _rng.randf_range(-float(spot["h"]), size.y)
	elif edge == 2:
		fx = _rng.randf_range(-float(spot["w"]), size.x)
		fy = -float(spot["h"])
	else:
		fx = _rng.randf_range(-float(spot["w"]), size.x)
		fy = size.y
	var dist: float = sqrt(pow(float(spot["x"]) - fx, 2.0) + pow(float(spot["y"]) - fy, 2.0))
	_anim = {"tile": tile, "spot": spot, "from": {"x": fx, "y": fy}, "t": 0.0,
			"time": maxf(0.5, dist / (float(FLY[_speed]) * _sc))}

func _finish() -> void:
	_over = true
	_pause = 3.0

## One bitmap stretched into a dest rect, exactly as the JS's drawImage.
func _blit(id: String, dest: Rect2) -> void:
	var tex := _art.bitmap_texture(id)
	if tex == null:
		return
	_art.draw_bitmap_region(self, id,
			Rect2(0.0, 0.0, float(tex.get_width()), float(tex.get_height())), dest)

func _face(spot: Dictionary, x: float, y: float) -> void:
	var up: bool = bool(spot["up"])
	var w := (SHORT if up else LONG) * _sc
	var h := (LONG if up else SHORT) * _sc
	_blit(_set + ("-facev" if up else "-faceh"), Rect2(x, y, w, h))
	var pip_tex := _art.bitmap_texture(_set + "-pip")
	if pip_tex == null:
		return
	var ps: float = float(pip_tex.get_width()) * _sc
	var fx: float = x + INSET * _sc
	var fy: float = y + INSET * _sc
	var hw := (FACE_S if up else FACE_L / 2.0) * _sc
	var hh := (FACE_L / 2.0 if up else FACE_S) * _sc
	var iu := 0
	var iv := 1
	for half in range(2):
		var n: int = int(spot["a"]) if half == 0 else int(spot["b"])
		if n < 0 or n >= PIPS.size():
			continue
		var ox: float = fx if up else fx + float(half) * hw
		var oy: float = fy + float(half) * hh if up else fy
		for p in PIPS[n]:
			# Upright, the pattern is turned a quarter.
			var u: float = float(p[iu])
			var v: float = float(p[iv])
			var px: float = (1.0 - v) if up else u
			var py: float = u if up else v
			_blit(_set + "-pip", Rect2(roundf(ox + px * hw - ps / 2.0),
					roundf(oy + py * hh - ps / 2.0), ps, ps))

func _back(spot: Dictionary, x: float, y: float) -> void:
	var up: bool = bool(spot["up"])
	var id := _set + ("-backv" if up else "-backh")
	var tex := _art.bitmap_texture(id)
	if tex == null:
		return
	_art.draw_bitmap_region(self, id, Rect2(0.0, 0.0, float(tex.get_width()), float(tex.get_height())),
			Rect2(roundf(x), roundf(y), float(tex.get_width()) * _sc, float(tex.get_height()) * _sc))
