extends RefCounted
class_name AdArt
## Loader for decoded After Dark artwork (assets/ad/<module>/index.json + sheet PNGs).
##
## Each sequence is one sheet PNG plus index.json metadata listing a tight
## bounding rect per frame. The original engine drew a frame by blitting that
## rect centred on the requested point (see the reference repo's all/ad.js
## Sequence.draw), so drawing here matches: same rect, same centring, same
## mirror semantics. Modules therefore render the shipped pixels, not a guess.

const ROOT := "res://assets/ad/"

static var _cache: Dictionary = {}

var module_name: String = ""
var _meta: Dictionary = {}
var _bmp_meta: Dictionary = {}
var _sheets: Dictionary = {}
var _atlases: Dictionary = {}


## Cached per module directory name (e.g. "baddog3").
static func for_module(mod: String) -> AdArt:
	if _cache.has(mod):
		return _cache[mod]
	var art := AdArt.new()
	art._load(mod)
	_cache[mod] = art
	return art


func _load(mod: String) -> void:
	module_name = mod
	var path := ROOT + mod + "/index.json"
	if not FileAccess.file_exists(path):
		push_error("AdArt: missing " + path)
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("AdArt: unreadable index.json in " + ROOT + mod)
		return
	# Two index formats exist in the ripped set: `sequences` (one sheet PNG per
	# animation, frames are sub-rects) and `bitmaps` (one PNG per picture, as
	# BORIS.AD). A module can have either, so accept both.
	var seqs: Variant = parsed.get("sequences", {})
	var bmps: Variant = parsed.get("bitmaps", {})
	if typeof(seqs) == TYPE_DICTIONARY:
		_meta = seqs
	if typeof(bmps) == TYPE_DICTIONARY:
		_bmp_meta = bmps
	if _meta.is_empty() and _bmp_meta.is_empty():
		push_error("AdArt: index.json has neither sequences nor bitmaps in " + ROOT + mod)
		return


func has_sequence(seq: String) -> bool:
	return _meta.has(seq)


func frame_count(seq: String) -> int:
	if not _meta.has(seq):
		return 0
	var frames: Array = _meta[seq]["frames"]
	return frames.size()


## The sequence's nominal sprite size (the sheet cell the frames are cut from).
func seq_size(seq: String) -> Vector2:
	if not _meta.has(seq):
		return Vector2.ZERO
	var m: Dictionary = _meta[seq]
	return Vector2(float(m.get("w", 0)), float(m.get("h", 0)))


## Draw a whole single-image bitmap (the `bitmaps` index format, e.g. BORIS.AD),
## anchored either at its bottom-centre (feet on `pos`) or at its centre.
## Mirroring matches the original: mirror about `pos.x`, not about the texture's
## own left edge. `scale` is the integer pixel scale the module used.
func draw_bitmap(
	cv: CanvasItem,
	id: String,
	pos: Vector2,
	flip: bool = false,
	scale: float = 1.0,
	anchor_middle: bool = false
) -> void:
	draw_bitmap_tinted(cv, id, pos, flip, scale, anchor_middle, Color.WHITE)


## As draw_bitmap(), with a modulate — used for Boris' Color-off grey.
func draw_bitmap_tinted(
	cv: CanvasItem,
	id: String,
	pos: Vector2,
	flip: bool,
	scale: float,
	anchor_middle: bool,
	modulate: Color
) -> void:
	var tex: Texture2D = _bitmap(id)
	if tex == null:
		return
	var s := scale if scale > 0.0 else 1.0
	var dest := Vector2(tex.get_width(), tex.get_height()) * s
	var top_left := Vector2(pos.x - dest.x / 2.0, pos.y - dest.y if not anchor_middle else pos.y - dest.y / 2.0)
	if flip:
		cv.draw_set_transform_matrix(Transform2D(Vector2(-1.0, 0.0), Vector2(0.0, 1.0), Vector2(pos.x, 0.0)))
		cv.draw_texture_rect(tex, Rect2(Vector2(-pos.x - dest.x / 2.0, top_left.y), dest), false, modulate)
		cv.draw_set_transform_matrix(Transform2D())
	else:
		cv.draw_texture_rect(tex, Rect2(top_left.round(), dest), false, modulate)


## Public accessor for a whole bitmap as a texture - for modules that need the
## pixels themselves (tinting them, cutting them up) rather than a blit.
func bitmap_texture(id: String) -> Texture2D:
	return _bitmap(id)


## Draw one picture out of a bitmap that holds several. MEADOW's 196x37 flower
## strip and NOCTURNE's eye sheet both ship as one PNG holding many cells and
## the original blitted one cell at a time (StretchBlt when the cell was
## scaled). AtlasTextures are cached per (bitmap, rect).
func draw_bitmap_region(cv: CanvasItem, id: String, src: Rect2, dest: Rect2, modulate: Color = Color.WHITE) -> void:
	var tex: Texture2D = _bitmap(id)
	if tex == null:
		return
	var key := "reg:" + id + ":" + str(src)
	var at: AtlasTexture
	if _atlases.has(key):
		at = _atlases[key]
	else:
		at = AtlasTexture.new()
		at.atlas = tex
		at.region = src
		_atlases[key] = at
	cv.draw_texture_rect(at, dest, false, modulate)


func _bitmap(id: String) -> Texture2D:
	var key := "bmp:" + id
	if _sheets.has(key):
		return _sheets[key]
	var tex: Texture2D = null
	var fname := str(_bmp_meta.get(id, {}).get("file", id + ".png"))
	var p := ROOT + module_name + "/" + fname
	if ResourceLoader.exists(p):
		tex = load(p)
	_sheets[key] = tex
	return tex


func _sheet(seq: String) -> Texture2D:
	if _sheets.has(seq):
		return _sheets[seq]
	var tex: Texture2D = null
	var p := ROOT + module_name + "/" + seq + ".png"
	if ResourceLoader.exists(p):
		tex = load(p)
	_sheets[seq] = tex
	return tex


## Draw frame `idx` of `seq` centred on `centre`, optionally mirrored,
## optionally scaled (scale keeps the pixel size multiplied, never smoothed).
func draw_frame(
	cv: CanvasItem,
	seq: String,
	idx: int,
	centre: Vector2,
	flip: bool = false,
	scale: float = 1.0
) -> void:
	if not _meta.has(seq):
		return
	var frames: Array = _meta[seq]["frames"]
	if frames.is_empty():
		return
	var i: int = ((idx % frames.size()) + frames.size()) % frames.size()
	var f: Dictionary = frames[i]
	var tex: Texture2D = _sheet(seq)
	if tex == null:
		return
	var size := Vector2(float(f["w"]), float(f["h"]))
	var src := Rect2(float(f["x"]), float(f["y"]), size.x, size.y)
	var s := scale if scale > 0.0 else 1.0
	var dest_size := size * s
	# One AtlasTexture per (sequence, frame), cached: 4.8's draw_texture/draw_texture_rect
	# take no flip flags (they gained `transpose` instead), so a mirrored sprite is drawn
	# through an explicit x-mirrored transform matrix, exactly like the original's
	# translate(cx, cy) + scale(-1, 1) blit.
	var key := seq + ":" + str(i)
	var at: AtlasTexture
	if _atlases.has(key):
		at = _atlases[key]
	else:
		at = AtlasTexture.new()
		at.atlas = tex
		at.region = src
		_atlases[key] = at
	if flip:
		cv.draw_set_transform_matrix(Transform2D(Vector2(-1.0, 0.0), Vector2(0.0, 1.0), centre))
		cv.draw_texture_rect(at, Rect2(-dest_size * 0.5, dest_size), false)
		cv.draw_set_transform_matrix(Transform2D())
	else:
		cv.draw_texture_rect(at, Rect2((centre - dest_size * 0.5).round(), dest_size), false)


## The tight src rect of frame `idx` in `seq`, index normalised the way
## draw_frame normalises it. Returns Rect2() for unknown sequences.
func frame_rect(seq: String, idx: int) -> Rect2:
	if not _meta.has(seq):
		return Rect2()
	var frames: Array = _meta[seq]["frames"]
	if frames.is_empty():
		return Rect2()
	var i: int = ((idx % frames.size()) + frames.size()) % frames.size()
	var f: Dictionary = frames[i]
	return Rect2(float(f["x"]), float(f["y"]), float(f["w"]), float(f["h"]))


## Draw frame `idx` of `seq` into an arbitrary dest rect - non-uniform scale
## for the originals' squashed blits (flattened scenery) and fixed-size strips
## (Daredevil Dan's tank glass). Mirrored the same way draw_frame mirrors.
func draw_frame_stretched(
	cv: CanvasItem,
	seq: String,
	idx: int,
	dest: Rect2,
	flip: bool = false,
	modulate: Color = Color.WHITE
) -> void:
	if not _meta.has(seq):
		return
	var frames: Array = _meta[seq]["frames"]
	if frames.is_empty():
		return
	var i: int = ((idx % frames.size()) + frames.size()) % frames.size()
	var f: Dictionary = frames[i]
	var tex: Texture2D = _sheet(seq)
	if tex == null:
		return
	var src := Rect2(float(f["x"]), float(f["y"]), float(f["w"]), float(f["h"]))
	var key := seq + ":" + str(i)
	var at: AtlasTexture
	if _atlases.has(key):
		at = _atlases[key]
	else:
		at = AtlasTexture.new()
		at.atlas = tex
		at.region = src
		_atlases[key] = at
	if flip:
		var cx: float = dest.position.x + dest.size.x * 0.5
		cv.draw_set_transform_matrix(Transform2D(Vector2(-1.0, 0.0), Vector2(0.0, 1.0), Vector2(cx, 0.0)))
		cv.draw_texture_rect(at, Rect2(Vector2(-cx, dest.position.y), dest.size), false, modulate)
		cv.draw_set_transform_matrix(Transform2D())
	else:
		cv.draw_texture_rect(at, dest, false, modulate)


## Draw frame `idx` of `seq` centred on the local origin under an arbitrary
## transform matrix - for the originals that turn a sprite on the canvas (Bugs'
## single-heading species) or mirror it in both axes (its pre-rendered heading
## quadrants). Same AtlasTexture cache as draw_frame; native pixel size.
func draw_frame_xformed(cv: CanvasItem, seq: String, idx: int, xform: Transform2D) -> void:
	if not _meta.has(seq):
		return
	var frames: Array = _meta[seq]["frames"]
	if frames.is_empty():
		return
	var i: int = ((idx % frames.size()) + frames.size()) % frames.size()
	var f: Dictionary = frames[i]
	var tex: Texture2D = _sheet(seq)
	if tex == null:
		return
	var src := Rect2(float(f["x"]), float(f["y"]), float(f["w"]), float(f["h"]))
	var key := seq + ":" + str(i)
	var at: AtlasTexture
	if _atlases.has(key):
		at = _atlases[key]
	else:
		at = AtlasTexture.new()
		at.atlas = tex
		at.region = src
		_atlases[key] = at
	cv.draw_set_transform_matrix(xform)
	var size := Vector2(float(f["w"]), float(f["h"]))
	cv.draw_texture_rect(at, Rect2(-size * 0.5, size), false)
	cv.draw_set_transform_matrix(Transform2D())
