extends "res://scripts/module_base.gd"
## Hula Twins — replays the shipped HULA.AD recording: the movie's 1090 steps
## blit the real hula-girl sprite frames onto the recorded 671x407 stage,
## played at the original tempo (~6 steps/s) instead of procedural drawing.

const STAGE := Vector2(671.0, 407.0)
const STEPS_PER_SEC := 6.0
const AD_DIR := "res://assets/ad/hula/"

var _index: Dictionary = {}      # seq ("17000") -> {w,h,count,frames:[{x,y,w,h}...]}
var _frames_map: Dictionary = {} # frame_id ("668") -> [seq, frame_in_sheet]
var _steps: Array = []           # movie steps; each a list of cells [fid,a,b,x,y]
var _art: AdArt
var _tex: Dictionary = {}        # seq -> cached sheet Texture2D
var _step: int = 0
var _acc: float = 0.0

func _ready() -> void:
	if FileAccess.file_exists(AD_DIR + "index.json"):
		var idx: Variant = JSON.parse_string(FileAccess.get_file_as_string(AD_DIR + "index.json"))
		if typeof(idx) == TYPE_DICTIONARY:
			_index = idx.get("sequences", {})
	if FileAccess.file_exists(AD_DIR + "movie.json"):
		var mv: Variant = JSON.parse_string(FileAccess.get_file_as_string(AD_DIR + "movie.json"))
		if typeof(mv) == TYPE_DICTIONARY:
			_frames_map = mv.get("frames", {})
			_steps = mv.get("steps", [])
	_art = AdArt.for_module("hula")

func _tex_for(seq: String) -> Texture2D:
	if not _tex.has(seq):
		_tex[seq] = _art.bitmap_texture(seq)
	return _tex[seq]

func _cell_rect(cell: Array) -> PackedStringArray:
	# Returns [seq, frame] strings for a cell, trusting frames[fid] over a,b.
	var out: PackedStringArray = ["17000", "0"]
	var fid: String = str(int(cell[0]))
	var mapped: Variant = _frames_map.get(fid, null)
	if mapped != null and typeof(mapped) == TYPE_ARRAY and (mapped as Array).size() >= 2:
		out[0] = str(int((mapped as Array)[0]))
		out[1] = str(int((mapped as Array)[1]))
	return out

func _frame(now: float, delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK, true)
	if _steps.is_empty():
		return
	_acc += delta * STEPS_PER_SEC
	_step = int(_acc) % _steps.size()
	var s: float = minf(size.x / STAGE.x, size.y / STAGE.y)
	var offset: Vector2 = (size - STAGE * s) * 0.5
	for cell_v in (_steps[_step] as Array):
		var cell: Variant = cell_v
		if typeof(cell) != TYPE_ARRAY or (cell as Array).size() < 5:
			continue
		var cell_a: Array = cell
		var want: PackedStringArray = _cell_rect(cell_a)
		var seq: String = want[0]
		var frame_i: int = int(want[1])
		if not _index.has(seq):
			continue
		var frames: Array = _index[seq]["frames"]
		if frames.is_empty():
			continue
		frame_i = clampi(frame_i, 0, frames.size() - 1)
		var f: Dictionary = frames[frame_i]
		var src := Rect2(float(f["x"]), float(f["y"]), float(f["w"]), float(f["h"]))
		var dest := Rect2(offset + Vector2(float(cell_a[3]), float(cell_a[4])) * s,
			Vector2(float(f["w"]), float(f["h"])) * s)
		var tex: Texture2D = _tex_for(seq)
		if tex == null:
			continue
		draw_texture_rect_region(tex, dest, src)
