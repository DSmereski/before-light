extends Node
## Entry point router.
## No args (or "app")  -> app shell (browser + preview + settings).
## -- <module>         -> wallpaper mode for that module
##                       (hotkeys: F5/Right/Space next, Left prev, Esc/Q quit).

const Registry := preload("res://scripts/registry.gd")
const Settings := preload("res://scripts/settings.gd")

var _app_mode := false
var _modules: Array[String] = []
var _idx := 0
var _current: Node = null
var _extra_windows: Array[Window] = []
var _slide_t := 0.0

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var mod := ""
	if not args.is_empty():
		mod = args[0]
	else:
		# Exported exe without `--`: the wrapper consumes the bare token as a
		# scene path (e.g. `BeforeLight.exe bad_dog`), so it never reaches
		# user args. Match any raw argv token against registry names instead.
		for a in OS.get_cmdline_args():
			if Registry.MODULES.has(a):
				mod = a
				break
	if mod == "" or mod == "app":
		_app_mode = true
		get_window().mode = Window.MODE_WINDOWED
		get_window().size = Vector2i(1280, 800)
		add_child(preload("res://scenes/app.tscn").instantiate())
		print("Before Light boot ok | mode=app")
	else:
		_setup_wallpaper(mod)

func _setup_wallpaper(mod_name: String) -> void:
	for k in Registry.MODULES:
		if Registry.MODULES[k]["status"] == "implemented":
			_modules.append(k)
	_modules.sort()
	if Registry.scene_path(mod_name).is_empty() or mod_name not in _modules:
		push_error("Before Light: unknown or unimplemented module: " + mod_name)
		return
	_idx = _modules.find(mod_name)
	print("Before Light boot ok | mode=wallpaper | module=%s" % mod_name)
	_rebuild_windows()

## One borderless window per monitor; each uses its native size unless overridden.
func _rebuild_windows() -> void:
	for w in _extra_windows:
		w.queue_free()
	_extra_windows.clear()
	var count := DisplayServer.get_screen_count()
	var root_mod := _module_for_screen(0)
	if _current != null:
		remove_child(_current)
		_current.queue_free()
	_apply_layout(get_window(), 0)
	_current = load(Registry.scene_path(root_mod)).instantiate()
	if "speed_scale" in _current:
		_current.speed_scale = Settings.speed()
	Settings.apply_module_params(_current, root_mod)
	add_child(_current)
	for i in range(1, count):
		var w := Window.new()
		add_child(w)
		w.borderless = true
		w.mode = Window.MODE_WINDOWED
		_apply_layout(w, i)
		var m := _module_for_screen(i)
		if not m.is_empty() and Registry.scene_path(m) != "":
			var inst: Node = load(Registry.scene_path(m)).instantiate()
			if "speed_scale" in inst:
				inst.speed_scale = Settings.speed()
			Settings.apply_module_params(inst, m)
			w.add_child(inst)
		_extra_windows.append(w)
	_slide_t = 0.0

## The primary screen always shows the saver that was launched (or cycled to);
## saved per-monitor assignments only apply to the other screens.
func _module_for_screen(i: int) -> String:
	if i == 0:
		return _modules[_idx]
	var assigned := Settings.monitor_module(i)
	return assigned if assigned in _modules else _modules[_idx]

func _apply_layout(win: Window, screen_idx: int) -> void:
	var pos := DisplayServer.screen_get_position(screen_idx)
	var override := Settings.monitor_resolution(screen_idx)
	if override == "native":
		if win == get_window():
			win.mode = Window.MODE_MAXIMIZED
			win.borderless = true
		else:
			win.size = DisplayServer.screen_get_size(screen_idx)
			win.position = pos
	else:
		var parts := override.split("x")
		if parts.size() == 2:
			win.mode = Window.MODE_WINDOWED
			win.borderless = true
			win.size = Vector2i(int(parts[0]), int(parts[1]))
			win.position = pos

func _process(delta: float) -> void:
	if _app_mode or _modules.is_empty():
		return
	if Settings.slideshow():
		_slide_t += delta
		if _slide_t >= Settings.slide_interval():
			_idx = (_idx + 1) % _modules.size()
			_rebuild_windows()

func _input(event: InputEvent) -> void:
	if _app_mode:
		return
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_F5, KEY_RIGHT, KEY_SPACE:
			_idx = (_idx + 1) % _modules.size()
			_rebuild_windows()
		KEY_LEFT:
			_idx = (_idx - 1 + _modules.size()) % _modules.size()
			_rebuild_windows()
		KEY_ESCAPE, KEY_Q:
			get_tree().quit()
