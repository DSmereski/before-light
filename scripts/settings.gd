extends Node
## Persistent app settings stored in user://before_light.cfg.
## Static-style usage: const Settings := preload("res://scripts/settings.gd")

static var _cfg: ConfigFile = null

static func _config() -> ConfigFile:
	if _cfg == null:
		_cfg = ConfigFile.new()
		_cfg.load("user://before_light.cfg")
	return _cfg

static func get_value(key: String, default_value):
	if _config().has_section_key("ui", key):
		return _config().get_value("ui", key)
	return default_value

static func set_value(key: String, value) -> void:
	_config().set_value("ui", key, value)
	_cfg.save("user://before_light.cfg")

static func speed() -> float:
	return float(get_value("speed", 1.0))

static func set_speed(v: float) -> void:
	set_value("speed", v)

## Per-screen resolution: "native" (default) or "WxH" override.
static func monitor_resolution(idx: int) -> String:
	return str(get_value("%d/resolution" % idx, "native"))

static func set_monitor_resolution(idx: int, value: String) -> void:
	set_value("%d/resolution" % idx, value)

## Per-screen module: empty = follow the launch target.
static func monitor_module(idx: int) -> String:
	return str(get_value("%d/module" % idx, ""))

static func set_monitor_module(idx: int, value: String) -> void:
	set_value("%d/module" % idx, value)

static func slideshow() -> bool:
	return bool(get_value("slideshow", false))

static func slide_interval() -> float:
	return float(get_value("slide_interval", 30.0))

static func last_module() -> String:
	return str(get_value("last_module", "starfield"))

static func set_last_module(name: String) -> void:
	set_value("last_module", name)

## Per-module parameter overrides (section "modules", key "<module>/<param>").
static func set_module_param(module_name: String, param: String, value) -> void:
	_config().set_value("modules", "%s/%s" % [module_name, param], value)
	_cfg.save("user://before_light.cfg")

## Apply saved overrides onto a module instance that exposes a `params` dict.
## Modules read their params every frame, so changes apply live.
static func apply_module_params(inst: Node, module_name: String) -> void:
	if inst == null or not ("params" in inst):
		return
	if not (inst.params is Dictionary):
		return
	var p: Dictionary = inst.params
	for key in p.keys():
		var k := "%s/%s" % [module_name, key]
		if _config().has_section_key("modules", k):
			p[key] = _config().get_value("modules", k)
