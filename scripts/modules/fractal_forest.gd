extends "res://scripts/module_base.gd"
## Fractal Forest — FRACTAL.AD, ported from the decoded fractal.js reference.
##
## FRACTAL.AD's own description: "FRACTAL FOREST (tm) Use Fractal Forest to grow
## your own desktop forest. Try Fractal Forest and Meadow together in Multimodule
## for a very calming effect! Concept and original Mac version by Scott Armitage."
##
## Its controls are Num. of Trees, Type (Maple, Elm, Pine, Poplar, Sapling,
## Random), Season (Spring, Summer, Fall, Winter) and Seasons Last (10 sec. to
## Forever). Each kind of tree is a TREEDATA resource — 24 little-endian words
## in the vendored index.json's "trees" — read here, as the reference reads
## them, as branching: how many branches, how deep, how wide they fan, how hard
## they reach up, how much shorter each generation is. Checked against the real
## module under Wine (8-bit display, defaults Num. of Trees 20 of 100, Type
## Random, Spring, Seasons Last 1 min.): there is no ground, just black;
## seventeen trees go up one after another, about one a second, back ones
## first, their feet scattered from 43% to 90% of the way down the screen and
## the farther ones smaller (about 85 to 190 pixels tall at 768 lines). Crowns
## are broad and made of small specks: round maples, umbrella elms, conical
## pines, narrow poplars, small sparse saplings. Still inferred: the TREEDATA
## reading, so the exact tree shapes; colours and the seasons (the 8-bit grab
## cannot show the module's colours).

@export var params := {"trees": "some", "type": "random", "season": "spring", "seasons_last": "1 min."}

const ART := "fractal"
const COUNTS := ["one", "few", "some", "many"]
## The slider's default (20 of 100) planted seventeen trees in the capture.
const HOW_MANY := [1.0, 6.0, 17.0, 30.0]
const TYPES := ["maple", "elm", "pine", "poplar", "sapling", "random"]
const SEASONS := ["spring", "summer", "fall", "winter"]
const LASTS := ["10 sec.", "30 sec.", "1 min.", "5 min.", "10 min.", "30 min.", "1 hour", "1 day", "1 week", "forever"]
const LENGTH := [10.0, 30.0, 60.0, 300.0, 600.0, 1800.0, 3600.0, 86400.0, 604800.0, INF]
const LEAVES := {
	"spring": ["#8ad05a", "#a8e070", "#f4c0d8", "#ffffff"],
	"summer": ["#2e7a24", "#3c9030", "#1e5a18"],
	"fall": ["#e0701c", "#c8341a", "#f0b82a", "#9a5a1a"],
	"winter": [],
}

var _rng := RandomNumberGenerator.new()
var _trees_data: Dictionary = {}   # kind -> the 24 TREEDATA words
var _count := 17
var _type := "random"
var _season_idx := 0
var _length := 60.0
var _w := 0
var _h := 0
var _planted := false
var _t := 0.0
var _growth := 0.0
var _trees: Array = []
var _falling: Array = []


func _ready() -> void:
	_rng.seed = 0xCAFEF00D
	_load_trees()
	_count = int(HOW_MANY[_choice(COUNTS, params.get("trees", "some"), 2)])
	_type = str(TYPES[_choice(TYPES, params.get("type", "random"), 5)])
	_season_idx = _choice(SEASONS, params.get("season", "spring"), 0)
	_length = float(LENGTH[_choice(LASTS, params.get("seasons_last", "1 min."), 2)])


func _choice(names: Array, val: Variant, dflt: int) -> int:
	var i := names.find(str(val).strip_edges().to_lower())
	return i if i >= 0 else dflt


## TREEDATA comes straight out of the vendored index.json — never hand-rolled.
func _load_trees() -> void:
	_trees_data = {}
	var f := FileAccess.open("res://assets/ad/%s/index.json" % ART, FileAccess.READ)
	if f == null:
		return
	var data: Variant = JSON.parse_string(f.get_as_text())
	f = null
	if typeof(data) != TYPE_DICTIONARY:
		return
	var trees: Variant = (data as Dictionary).get("trees", {})
	if typeof(trees) != TYPE_DICTIONARY:
		return
	for kind in trees:
		_trees_data[str(kind)] = trees[kind]


## One TREEDATA word by position — the arrays are read through a variable index,
## never a literal one.
func _num(arr: Array, i: int) -> float:
	var ei := 0
	for v in arr:
		if ei == i:
			return float(v)
		ei += 1
	return 0.0


## Branches for one tree, from its TREEDATA numbers; each knows its generation.
func _grow(d: Array, x: float, y: float, height: float) -> Array:
	var most := int(_num(d, 0))
	var fewest := maxi(1, int(_num(d, 1)))
	if most < fewest:
		most = fewest
	var ctx := {
		"leaf_from": int(_num(d, 2)),
		"depth": maxi(3, int(_num(d, 3)) if _num(d, 3) > 0.0 else 5),
		"spread": _num(d, 4) * PI / 180.0,
		"up": _num(d, 5) / 100.0,
		"ratio": _num(d, 8) / 100.0,
		"len_var": _num(d, 9) / 100.0,
		"trunk": _num(d, 10) / 100.0,
	}
	var width_base := maxf(2.0, height * (_num(d, 6) if _num(d, 6) > 0.0 else 15.0) / 900.0)
	var out: Array = []
	_branch(out, ctx, x, y, -PI / 2.0, height * float(ctx["trunk"]) * 0.24, 0, width_base, most, fewest)
	return out


func _branch(out: Array, ctx: Dictionary, x0: float, y0: float, ang: float, length: float,
		gen: int, width: float, most: int, fewest: int) -> void:
	var x1 := x0 + cos(ang) * length
	var y1 := y0 + sin(ang) * length
	out.append({"x0": x0, "y0": y0, "x1": x1, "y1": y1, "gen": gen, "w": width,
		"leaf": gen >= int(ctx["leaf_from"])})
	if gen >= int(ctx["depth"]):
		return
	var n := fewest + _rng.randi_range(0, most - fewest)
	for i in n:
		var off := 0.0 if n == 1 else (float(i) / float(n - 1) - 0.5) * float(ctx["spread"])
		# Pull back toward straight up by the tree's upward reach.
		var a := ang + off + _rng.randf_range(-0.15, 0.15)
		a = a + (-PI / 2.0 - a) * float(ctx["up"]) * 0.2
		var cl := length * (float(ctx["ratio"]) + _rng.randf_range(-float(ctx["len_var"]), float(ctx["len_var"])))
		_branch(out, ctx, x1, y1, a, cl, gen + 1, width * 0.68, most, fewest)
	# The strong-leadered trees carry the trunk on up the middle.
	if float(ctx["up"]) > 0.8 and gen < int(ctx["depth"]) - 1:
		_branch(out, ctx, x1, y1, -PI / 2.0 + _rng.randf_range(-0.05, 0.05), length * 0.85,
			gen + 1, width * 0.8, most, fewest)


func _plant() -> void:
	var names := ["maple", "elm", "pine", "poplar", "sapling"]
	_trees = []
	for i in _count:
		var kind: String = str(names[_rng.randi_range(0, 4)]) if _type == "random" else _type
		# As captured: feet scattered from 43% to 90% of the way down, the higher
		# ones farther off and smaller — grow() falls short of its height, hence the 1.6.
		var far := 1.0 if _count == 1 else _rng.randf()
		var ground := float(_h) * (0.43 + 0.47 * far)
		var height := float(_h) * (0.11 + 0.14 * far) * 1.6 * (0.6 if kind == "sapling" else 1.0)
		var x := float(_w) / 2.0 if _count == 1 else _rng.randf_range(float(_w) * 0.03, float(_w) * 0.97)
		var back := 0.55 + 0.45 * far
		var d: Array = _trees_data.get(kind, [])
		var parts: Array = _grow(d, x, ground, height) if not d.is_empty() else []
		_trees.append({"kind": kind, "parts": parts, "back": back, "ground": ground,
			"leaves": _leafy(parts, d, height), "start": 0.0})
	# Painted from the back forward, one tree after another.
	_trees.sort_custom(func(a, b): return float(a["ground"]) < float(b["ground"]))
	var k := 0
	for t in _trees:
		t["start"] = float(k) * 0.7
		k += 1
	_planted = true
	_growth = 0.0


## Where the leaves go: clusters at the ends of the leafy branches. Leaves are
## specks, a couple of pixels, at the tips of the leafy branches.
func _leafy(parts: Array, d: Array, height: float) -> Array:
	var size := maxf(0.8, height / 150.0) * minf(8.0, _num(d, 12) if _num(d, 12) > 0.0 else 6.0) / 7.0
	var out: Array = []
	for p in parts:
		if not bool(p["leaf"]):
			continue
		for i in 6:
			out.append({"x": float(p["x1"]) + _rng.randf_range(-size, size) * 4.0,
				"y": float(p["y1"]) + _rng.randf_range(-size, size) * 4.0,
				"r": size * _rng.randf_range(0.6, 1.2), "pick": _rng.randf(), "gen": int(p["gen"])})
	return out


func _frame(_now: float, delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var w := int(size.x)
	var h := int(size.y)
	if w != _w or h != _h:
		_w = w
		_h = h
		_planted = false
		_t = 0.0
		_falling = []
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK, true)
	if _trees_data.is_empty():
		return
	if not _planted:
		_plant()
	_t += delta
	if _t >= _length:
		_t = 0.0
		_season_idx = (_season_idx + 1) % 4
	_growth += delta
	var season: String = SEASONS[_season_idx]
	var p := minf(1.0, _t / minf(_length, 20.0))
	var colours: Array = LEAVES[season]
	# No ground: the trees stand on the black.
	for t in _trees:
		var tree: Dictionary = t
		var shade := float(tree["back"])
		# Each tree comes up in about half a second, a generation at a time.
		var grown := (_growth - float(tree["start"])) * 16.0
		if grown < 0.0:
			break
		var bark := Color(96.0 * shade / 255.0, 70.0 * shade / 255.0, 48.0 * shade / 255.0)
		for b in tree["parts"]:
			var br: Dictionary = b
			if int(br["gen"]) > int(grown):
				continue
			var k := minf(1.0, grown - float(br["gen"]))
			draw_line(Vector2(float(br["x0"]), float(br["y0"])),
				Vector2(float(br["x0"]) + (float(br["x1"]) - float(br["x0"])) * k,
					float(br["y0"]) + (float(br["y1"]) - float(br["y0"])) * k),
				bark, maxf(1.0, float(br["w"]) * shade))
		# Leaves: all of them in summer, coming in spring, going in fall.
		var show := p if season == "spring" else (1.0 if season == "summer" else ((1.0 - p * 0.9) if season == "fall" else 0.0))
		if not colours.is_empty():
			for lf in tree["leaves"]:
				var leaf: Dictionary = lf
				if int(leaf["gen"]) > int(grown) or float(leaf["pick"]) > show:
					continue
				var ci := int(floorf(float(leaf["pick"]) * 997.0)) % colours.size()
				var lc := Color(str(colours[ci]))
				draw_circle(Vector2(float(leaf["x"]), float(leaf["y"])), float(leaf["r"]),
					Color(lc.r, lc.g, lc.b, shade))
				if season == "fall" and _rng.randf() < delta * 0.02:
					_falling.append({"x": float(leaf["x"]), "y": float(leaf["y"]), "c": lc,
						"r": float(leaf["r"]) * 0.6, "v": _rng.randf_range(20.0, 50.0),
						"s": _rng.randf_range(0.0, 6.0)})
		if season == "winter" and grown >= 1.0:
			# Snow along the tops of the branches.
			var snow := Color(240.0 / 255.0, 244.0 / 255.0, 1.0, 0.9 * p)
			for s in tree["parts"]:
				var br2: Dictionary = s
				if int(br2["gen"]) <= int(grown) and int(br2["gen"]) > 0:
					draw_rect(Rect2(float(br2["x1"]) - float(br2["w"]), float(br2["y1"]) - 2.0,
						float(br2["w"]) * 2.0 + 2.0, 2.0), snow)
	var i := _falling.size() - 1
	while i >= 0:
		var f: Dictionary = _falling[i]
		f["y"] = float(f["y"]) + float(f["v"]) * delta
		f["x"] = float(f["x"]) + sin(_t * 2.0 + float(f["s"])) * 25.0 * delta
		if float(f["y"]) > float(h):
			_falling.remove_at(i)
		else:
			var fc: Color = f["c"]
			draw_rect(Rect2(float(f["x"]), float(f["y"]), float(f["r"]) * 2.0, float(f["r"])), fc)
		i -= 1
	if season == "winter":
		for j in 60:
			var sx := fposmod(float(j) * 97.3 + _t * 13.0 * (1.0 + j % 3), float(w))
			var sy := fposmod(float(j) * 53.1 + _t * 40.0 * (1.0 + j % 2), float(h))
			draw_rect(Rect2(sx, sy, 2.0, 2.0), Color.WHITE)
