extends Control
## Before Light app shell: module browser + live preview + settings.
## Built programmatically; no .tscn layout needed beyond the root node.

const Registry := preload("res://scripts/registry.gd")
const Settings := preload("res://scripts/settings.gd")

var _all: Array[String] = []          # implemented module names, sorted
var _shown: Array[String] = []        # after search filter
var _selected: String = ""
var _preview_root: SubViewport = null
var _preview_inst: Node = null
var _list: ItemList = null
var _title: Label = null
var _inst_cache: Dictionary = {}      # name -> PackedScene
var _cur_monitor := 0
var _mon_opt: OptionButton = null
var _res_opt: OptionButton = null
var _mod_opt: OptionButton = null
var _mod_section: VBoxContainer = null   # per-module params controls (rebuilt on select)

func _ready() -> void:
	for k in Registry.MODULES:
		if Registry.MODULES[k]["status"] == "implemented":
			_all.append(k)
	_all.sort()
	_build_ui()
	var start := Settings.last_module()
	_select(start if start in _all else (_all[0] if not _all.is_empty() else ""))

func _build_ui() -> void:
	theme = Win95Theme.build()
	var shell := PanelContainer.new()
	shell.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(shell)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 0)
	shell.add_child(vbox)
	vbox.add_child(_build_titlebar())

	var margin := MarginContainer.new()
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for m in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		margin.add_theme_constant_override(m, 10)
	vbox.add_child(margin)
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 12)
	margin.add_child(hbox)
	hbox.add_child(_build_list())
	hbox.add_child(_build_monitor())
	hbox.add_child(_build_settings())
	_filter("")
	_sync_monitor_controls()


## The window is borderless, so this bar also handles dragging and maximizing.
func _build_titlebar() -> Control:
	var bar := PanelContainer.new()
	var grad := StyleBoxTexture.new()
	grad.texture = Win95Theme.title_gradient()
	grad.content_margin_left = 8
	grad.content_margin_right = 3
	grad.content_margin_top = 3
	grad.content_margin_bottom = 3
	bar.add_theme_stylebox_override("panel", grad)
	bar.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed:
			if ev.double_click:
				_toggle_maximized()
			else:
				get_window().start_drag())
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 2)
	bar.add_child(row)
	var caption := Label.new()
	caption.text = "Before Light"
	caption.add_theme_color_override("font_color", Color.WHITE)
	var bold := FontVariation.new()
	bold.base_font = theme.default_font
	bold.variation_embolden = 0.6
	caption.add_theme_font_override("font", bold)
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(caption)
	row.add_child(_caption_button("min", func(): get_window().mode = Window.MODE_MINIMIZED))
	row.add_child(_caption_button("max", _toggle_maximized))
	row.add_child(_caption_button("close", func(): get_tree().quit()))
	return bar


func _toggle_maximized() -> void:
	var w := get_window()
	w.mode = Window.MODE_WINDOWED if w.mode == Window.MODE_MAXIMIZED else Window.MODE_MAXIMIZED


func _caption_button(kind: String, action: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(24, 21)
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = {"min": "Minimize", "max": "Maximize", "close": "Close"}[kind]
	b.pressed.connect(action)
	b.draw.connect(_draw_caption.bind(b, kind))
	return b


func _draw_caption(b: Button, kind: String) -> void:
	if kind == "min":
		b.draw_rect(Rect2(7, 14, 8, 2), Color.BLACK)
	elif kind == "max":
		b.draw_rect(Rect2(6, 5, 12, 2), Color.BLACK)
		b.draw_rect(Rect2(6, 5, 1, 11), Color.BLACK)
		b.draw_rect(Rect2(17, 5, 1, 11), Color.BLACK)
		b.draw_rect(Rect2(6, 15, 12, 1), Color.BLACK)
	else:
		for k in 9:
			b.draw_rect(Rect2(7 + k, 6 + k, 2, 1), Color.BLACK)
			b.draw_rect(Rect2(15 - k, 6 + k, 2, 1), Color.BLACK)


func _build_list() -> Control:
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(230, 0)
	left.add_theme_constant_override("separation", 6)
	var search := LineEdit.new()
	search.placeholder_text = "Search savers"
	search.text_changed.connect(_on_search)
	left.add_child(search)
	_list = ItemList.new()
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.select_mode = ItemList.SELECT_SINGLE
	_list.item_selected.connect(func(i: int): _select(_shown[i]))
	left.add_child(_list)
	return left


## The preview sits in a 4:3 monitor, like the old Display Properties dialog.
func _build_monitor() -> Control:
	var center := VBoxContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.add_theme_constant_override("separation", 8)
	_title = _h("")
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(_title)
	var aspect := AspectRatioContainer.new()
	aspect.ratio = 4.0 / 3.0
	aspect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.add_child(aspect)
	var bezel := PanelContainer.new()
	bezel.add_theme_stylebox_override("panel", Win95Theme.raised(18, 18))
	aspect.add_child(bezel)
	var glass := PanelContainer.new()
	glass.add_theme_stylebox_override("panel", Win95Theme.sunken(Color.BLACK, 2, 2))
	bezel.add_child(glass)
	var pcontainer := SubViewportContainer.new()
	pcontainer.stretch = true
	glass.add_child(pcontainer)
	_preview_root = SubViewport.new()
	_preview_root.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	pcontainer.add_child(_preview_root)
	var launch := Button.new()
	launch.text = "Run full screen"
	launch.custom_minimum_size = Vector2(220, 36)
	launch.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	launch.pressed.connect(_launch_wallpaper)
	center.add_child(launch)
	var hint := Label.new()
	hint.text = "Space: next     Left arrow: previous     Esc: quit"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(hint)
	return center


func _build_settings() -> Control:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(310, 0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 7)
	scroll.add_child(right)

	_mod_section = VBoxContainer.new()
	_mod_section.add_theme_constant_override("separation", 6)
	right.add_child(_mod_section)

	right.add_child(_h("Playback"))
	var speed_row := HBoxContainer.new()
	var slider := HSlider.new()
	slider.min_value = 0.25
	slider.max_value = 3.0
	slider.step = 0.05
	slider.value = Settings.speed()
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value_changed.connect(func(v: float):
		Settings.set_value("speed", v)
		if _preview_inst != null and "speed_scale" in _preview_inst:
			_preview_inst.speed_scale = v)
	speed_row.add_child(slider)
	var speed_lbl := Label.new()
	speed_lbl.text = "%.2fx" % Settings.speed()
	slider.value_changed.connect(func(v: float): speed_lbl.text = "%.2fx" % v)
	speed_row.add_child(speed_lbl)
	right.add_child(_row("Speed", speed_row))
	var ss := CheckBox.new()
	ss.text = "Change saver automatically"
	ss.button_pressed = Settings.slideshow()
	ss.toggled.connect(func(on: bool): Settings.set_value("slideshow", on))
	right.add_child(ss)
	var interval := SpinBox.new()
	interval.min_value = 5.0
	interval.max_value = 600.0
	interval.step = 5.0
	interval.suffix = "s"
	interval.value = Settings.slide_interval()
	interval.value_changed.connect(func(v: float): Settings.set_value("slide_interval", v))
	right.add_child(_row("Every", interval))

	right.add_child(_h("Monitors"))
	_mon_opt = OptionButton.new()
	for i in DisplayServer.get_screen_count():
		var sz := DisplayServer.screen_get_size(i)
		_mon_opt.add_item("%d (%d x %d)" % [i + 1, sz.x, sz.y])
	_mon_opt.item_selected.connect(func(i: int):
		_cur_monitor = i
		_sync_monitor_controls())
	right.add_child(_row("Monitor", _mon_opt))
	_res_opt = OptionButton.new()
	for preset in ["native", "1920x1080", "2560x1440", "3440x1440", "5440x1440"]:
		_res_opt.add_item(preset)
	_res_opt.item_selected.connect(func(i: int):
		Settings.set_monitor_resolution(_cur_monitor, _res_opt.get_item_text(i)))
	right.add_child(_row("Resolution", _res_opt))
	_mod_opt = OptionButton.new()
	_mod_opt.add_item("Selected saver")
	for n in _all:
		_mod_opt.add_item(n.capitalize())
	_mod_opt.item_selected.connect(func(i: int):
		Settings.set_monitor_module(_cur_monitor, "" if i == 0 else _all[i - 1]))
	right.add_child(_row("Shows", _mod_opt))
	return scroll


func _row(text: String, control: Control) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var l := Label.new()
	l.text = text
	l.custom_minimum_size = Vector2(105, 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(l)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if control is OptionButton:
		control.clip_text = true
	row.add_child(control)
	return row


func _h(text: String) -> Label:
	var l := Label.new()
	l.text = text
	var bold := FontVariation.new()
	bold.base_font = theme.default_font
	bold.variation_embolden = 0.6
	l.add_theme_font_override("font", bold)
	return l

func _filter(query: String) -> void:
	_list.clear()
	_shown.clear()
	var q := query.strip_edges().to_lower().replace(" ", "_")
	for n in _all:
		if q.is_empty() or n.contains(q):
			_shown.append(n)
			_list.add_item(n.capitalize())

func _on_search(text: String) -> void:
	_filter(text)
	if _selected in _shown:
		_list.select(_shown.find(_selected))

func _sync_monitor_controls() -> void:
	if _res_opt == null or _mod_opt == null:
		return
	var cur_res := Settings.monitor_resolution(_cur_monitor)
	for i in _res_opt.item_count:
		if _res_opt.get_item_text(i).split(" ")[0] == cur_res:
			_res_opt.select(i)
			break
	# Monitor 1 always runs whatever is selected in the list.
	_mod_opt.disabled = _cur_monitor == 0
	var assigned := "" if _cur_monitor == 0 else Settings.monitor_module(_cur_monitor)
	_mod_opt.select(_all.find(assigned) + 1)

func _select(name: String) -> void:
	if name.is_empty() or not name in _all:
		return
	_selected = name
	Settings.set_last_module(name)
	_title.text = name.capitalize()
	if name in _shown:
		_list.select(_shown.find(name))
		_list.ensure_current_is_visible()
	if name not in _inst_cache:
		_inst_cache[name] = load(Registry.scene_path(name))
	if _preview_inst != null:
		_preview_root.remove_child(_preview_inst)
		_preview_inst.queue_free()
	_preview_inst = _inst_cache[name].instantiate()
	if "speed_scale" in _preview_inst:
		_preview_inst.speed_scale = Settings.speed()
	_preview_root.add_child(_preview_inst)
	Settings.apply_module_params(_preview_inst, name)
	_rebuild_module_controls()

func _launch_wallpaper() -> void:
	if _selected.is_empty():
		return
	var exe := OS.get_executable_path()
	if exe.get_file().to_lower().begins_with("godot"):
		# Running from the editor/dev binary: point it at this project explicitly.
		var proj := ProjectSettings.globalize_path("res://")
		OS.create_process(exe, PackedStringArray(["--path", proj, "res://scenes/main.tscn", "--", _selected]))
	else:
		# Running from the exported exe: its embedded PCK IS this project; passing
		# --path would resolve next to the self-extracted temp binary (no project)
		# and the child dies silently. Everything after `--` are user args.
		OS.create_process(exe, PackedStringArray(["--", _selected]))

## Rebuild the right-panel controls for the selected module's `params` dict.
func _rebuild_module_controls() -> void:
	if _mod_section == null:
		return
	for c in _mod_section.get_children():
		c.queue_free()
	if _preview_inst == null or not ("params" in _preview_inst):
		return
	if not (_preview_inst.params is Dictionary):
		return
	var params: Dictionary = _preview_inst.params
	if params.is_empty():
		return
	_mod_section.add_child(_h(_selected.capitalize() + " settings"))
	for key in params.keys():
		_mod_section.add_child(_param_row(key, params[key]))

## One settings row for a single param. Plain scalars get an inferred slider
## range; modules may instead use {"value": x, "min": a, "max": b, "step": s}.
func _param_row(key: String, raw) -> Control:
	var val = raw
	var vmin := -1.0
	var vmax := 1.0
	var vstep := 0.0
	var meta: bool = raw is Dictionary and raw.has("value")
	if meta:
		val = raw["value"]
		vmin = float(raw.get("min", -abs(float(val)) * 2.0 - 1.0))
		vmax = float(raw.get("max", abs(float(val)) * 2.0 + 1.0))
		vstep = float(raw.get("step", 0.0))
	var text := key.capitalize()
	if val is bool:
		var cb := CheckBox.new()
		cb.button_pressed = val
		cb.toggled.connect(func(on: bool): _set_param(key, on))
		return _row(text, cb)
	elif val is Color:
		var cp := ColorPickerButton.new()
		cp.color = val
		cp.color_changed.connect(func(c: Color): _set_param(key, c))
		return _row(text, cp)
	elif val is int or val is float:
		if not meta:
			var lim := maxf(2.0, absf(float(val)) * 2.0)
			vmin = -lim
			vmax = lim
		var hrow := HBoxContainer.new()
		if val is int:
			var sb := SpinBox.new()
			sb.min_value = vmin
			sb.max_value = vmax
			sb.step = 1.0 if vstep <= 0.0 else vstep
			sb.value = val
			sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sb.value_changed.connect(func(v: float): _set_param(key, int(v)))
			hrow.add_child(sb)
		else:
			var sl := HSlider.new()
			sl.min_value = vmin
			sl.max_value = vmax
			sl.step = 0.01 if vstep <= 0.0 else vstep
			sl.value = val
			sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var vl := Label.new()
			vl.text = "%.2f" % val
			sl.value_changed.connect(func(v: float):
				vl.text = "%.2f" % v
				_set_param(key, v))
			hrow.add_child(sl)
			hrow.add_child(vl)
		return _row(text, hrow)
	elif val is String:
		var le := LineEdit.new()
		le.text = val
		le.text_changed.connect(func(t: String): _set_param(key, t))
		return _row(text, le)
	return _row(text + " (unsupported)", Control.new())

func _set_param(key: String, value) -> void:
	if _selected.is_empty() or _preview_inst == null:
		return
	if not ("params" in _preview_inst) or not (_preview_inst.params is Dictionary):
		return
	var params: Dictionary = _preview_inst.params
	params[key] = value
	Settings.set_module_param(_selected, key, value)
