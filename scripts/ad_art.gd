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
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("sequences"):
		push_error("AdArt: unreadable index.json in " + ROOT + mod)
		return
	_meta = parsed["sequences"]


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
