extends "res://scripts/module_base.gd"
## Nonsense — After Dark's grammar module: it builds absurd English sentences
## out of the shipped word lists (assets/ad/nonsense/index.json holds the real
## NONSENSE vocabulary: nouns with plurals, verb conjugation tables,
## determiners, prepositions, pronouns, modals, adjectives, adverbs...) and
## shows one sentence at a time on screen. The previous port drew morphing
## blobs with googly eyes and never touched the shipped data; this version
## actually uses the word lists the module ships with.

const ART_PATH := "res://assets/ad/nonsense/index.json"
const PERIOD := 6.0

var _nouns: Array[String] = []
var _verbs: Array[String] = []
var _be: Array[String] = []
var _mods: Array[String] = []
var _dets: Array[String] = []
var _pres: Array[String] = []
var _prons: Array[String] = []
var _adjs: Array[String] = []
var _advs: Array[String] = []
var _loaded := false


func _ready() -> void:
	_load_words()


func _load_words() -> void:
	if not FileAccess.file_exists(ART_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(ART_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var d: Dictionary = parsed
	for i in int(d.get("nouns", []).size()):
		_nouns.append(str(d["nouns"][i][0]))
	for i in int(d.get("verbs", []).size()):
		_verbs.append(str(d["verbs"][i][0]))   # third-person present form
	for i in int(d.get("be", []).size()):
		_be.append(str(d["be"][i][0]))
	for i in int(d.get("modals", []).size()):
		_mods.append(str(d["modals"][i][0]))
	for i in int(d.get("determiners", []).size()):
		_dets.append(str(d["determiners"][i][0]))
	for i in int(d.get("prepositions", []).size()):
		_pres.append(str(d["prepositions"][i]))
	for i in int(d.get("pronouns", []).size()):
		_prons.append(str(d["pronouns"][i]))
	for i in int(d.get("adjectives", []).size()):
		_adjs.append(str(d["adjectives"][i]))
	for i in int(d.get("adverbs", []).size()):
		_advs.append(str(d["adverbs"][i]))
	_loaded = _nouns.size() > 0 and _verbs.size() > 0


func _pick(list: Array[String], r: RandomNumberGenerator) -> String:
	if list.is_empty():
		return "THING"
	return list[r.randi_range(0, list.size() - 1)]


func _noun_phrase(r: RandomNumberGenerator) -> String:
	if r.randf() < 0.25 and _prons.size() > 0:
		return _pick(_prons, r).to_upper()
	var parts: Array[String] = [_pick(_dets, r).to_upper()]
	if r.randf() < 0.7:
		parts.append(_pick(_adjs, r).to_upper())
	parts.append(_pick(_nouns, r).to_upper())
	return " ".join(parts)


func _sentence(idx: int) -> String:
	var r := RandomNumberGenerator.new()
	r.seed = (0x9E3779B1 ^ idx) & 0xFFFFFFFF
	var s := _noun_phrase(r)
	if r.randf() < 0.25:
		s += " " + _pick(_mods, r).to_upper()
	if r.randf() < 0.3 and _be.size() > 0:
		s += " " + _pick(_be, r).to_upper()
	else:
		s += " " + _pick(_verbs, r).to_upper()
	if r.randf() < 0.55:
		if r.randf() < 0.4:
			s += " " + _pick(_advs, r).to_upper()
		s += " " + _pick(_dets, r).to_upper()
		if r.randf() < 0.5:
			s += " " + _pick(_adjs, r).to_upper()
		s += " " + _pick(_nouns, r).to_upper()
	if r.randf() < 0.35:
		s += " " + _pick(_pres, r).to_upper() + " " + _pick(_dets, r).to_upper()
		s += " " + _pick(_nouns, r).to_upper()
	return s.strip_edges() + "."


func _fit_font(font: Font, text: String, max_w: float, start_px: int) -> int:
	var fs: int = start_px
	while fs > 10:
		if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= max_w:
			break
		fs -= 2
	return maxi(fs, 10)


func _frame(now: float, _delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.02, 0.04), true)
	if not _loaded:
		return
	var idx: int = int(floorf(now / PERIOD))
	var local: float = fmod(now, PERIOD) / PERIOD
	var alpha: float = 1.0
	if local < 0.12:
		alpha = local / 0.12
	elif local > 0.88:
		alpha = (1.0 - local) / 0.12
	alpha = clampf(alpha, 0.0, 1.0)
	var font: Font = ThemeDB.fallback_font
	if font == null:
		return
	var text: String = _sentence(idx)
	var fs: int = _fit_font(font, text, size.x * 0.86, int(size.y * 0.11))
	var m: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var col := Color(0.95, 0.95, 0.88, 0.25 + 0.75 * alpha)
	draw_string(font, Vector2((size.x - m.x) * 0.5, size.y * 0.5 + m.y * 0.5),
			text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	# small caption so the viewer knows what they are reading
	draw_string(font, Vector2(size.x * 0.05, size.y * 0.94), "NONSENSE",
			HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(8, int(size.y * 0.02)),
			Color(0.5, 0.5, 0.45, 0.35))
