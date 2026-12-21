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

func _ready() -> void:
	for k in Registry.MODULES:
		if Registry.MODULES[k]["status"] == "implemented":
			_all.append(k)
	_all.sort()
	_build_ui()
	var start := Settings.last_module()
	_select(start if start in _all else (_all[0] if not _all.is_empty() else ""))

func _build_ui() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for m in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		margin.add_theme_constant_override(m, 12)
	add_child(margin)
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 12)
	margin.add_child(hbox)

	# --- left: search + module list -------------------------------------
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(260, 0)
	hbox.add_child(left)
	var search := LineEdit.new()
	search.placeholder_text = "Search modules…"
	search.text_changed.connect(_on_search)
	left.add_child(search)
	_list = ItemList.new()
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.select_mode = ItemList.SELECT_SINGLE
	_list.item_selected.connect(func(i: int): _select(_shown[i]))
	left.add_child(_list)
	_filter("")

	# --- center: live preview --------------------------------------------
	var center := VBoxContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(center)
	_title = Label.new()
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(_title)
	var pcontainer := SubViewportContainer.new()
	pcontainer.stretch = true
	pcontainer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pcontainer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.add_child(pcontainer)
	_preview_root = SubViewport.new()
	_preview_root.size = Vector2i(960, 540)
	_preview_root.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	pcontainer.add_child(_preview_root)

	# --- right: settings ---------------------------------------------------
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(300, 0)
	hbox.add_child(right)
	right.add_child(_h("Settings"))
	right.add_child(_h("Playback speed"))
	var speed_row := HBoxContainer.new()
	right.add_child(speed_row)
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

	right.add_child(_h("Monitors"))
	var mon_opt := OptionButton.new()
	for i in DisplayServer.get_screen_count():
		mon_opt.add_item("Monitor %d · %s" % [i + 1, str(DisplayServer.screen_get_size(i))])
	mon_opt.item_selected.connect(func(i: int):
		_cur_monitor = i
		_sync_monitor_controls())
	right.add_child(mon_opt)
	_mon_opt = mon_opt

	var res_row_lbl := Label.new()
	res_row_lbl.text = "Resolution:"
	right.add_child(res_row_lbl)
	var res_opt := OptionButton.new()
	_res_opt = res_opt
	for preset in ["native (default)", "1920x1080", "2560x1440", "3440x1440", "5440x1440"]:
		res_opt.add_item(preset)
	res_opt.item_selected.connect(func(i: int):
		var v := res_opt.get_item_text(i).split(" ")[0]
		Settings.set_monitor_resolution(_cur_monitor, v))
	right.add_child(res_opt)

	var mod_row_lbl := Label.new()
	mod_row_lbl.text = "Module on this monitor:"
	right.add_child(mod_row_lbl)
	var mod_opt := OptionButton.new()
	_mod_opt = mod_opt
	mod_opt.item_selected.connect(func(i: int):
		Settings.set_monitor_module(_cur_monitor, mod_opt.get_item_text(i)))
	right.add_child(mod_opt)
	_sync_monitor_controls()

	var ss := CheckButton.new()
	ss.text = "Auto-cycle (slideshow)"
	ss.button_pressed = Settings.slideshow()
	ss.toggled.connect(func(on: bool): Settings.set_value("slideshow", on))
	right.add_child(ss)
	var interval := SpinBox.new()
	interval.min_value = 5.0
	interval.max_value = 600.0
	interval.step = 5.0
	interval.suffix = " s"
	interval.value = Settings.slide_interval()
	interval.value_changed.connect(func(v: float): Settings.set_value("slide_interval", v))
	right.add_child(interval)

	right.add_child(_sep())
	var launch := Button.new()
	launch.text = "▶ Run as wallpaper"
	launch.pressed.connect(_launch_wallpaper)
	right.add_child(launch)
	var hint := Label.new()
	hint.text = "In wallpaper mode:\nF5 / → / Space = next\n← = previous\nEsc / Q = quit"
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(hint)

	var note := Label.new()
	note.text = "Per-module settings arrive per module;\nglobal speed applies to all."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(note)

func _h(text: String) -> Label:
	var l := Label.new()
	l.text = text
	var f := ThemeDB.fallback_font
	if f:
		l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", 16)
	return l

func _sep() -> Control:
	var s := HSeparator.new()
	return s

func _filter(query: String) -> void:
	_list.clear()
	_shown.clear()
	var q := query.strip_edges().to_lower()
	for n in _all:
		if q.is_empty() or n.contains(q):
			_shown.append(n)
			_list.add_item(n)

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
	_mod_opt.clear()
	for n in _all:
		_mod_opt.add_item(n)
	var assigned := Settings.monitor_module(_cur_monitor)
	if assigned.is_empty():
		assigned = _selected
	if not assigned.is_empty() and assigned in _all:
		_mod_opt.select(_all.find(assigned))

func _select(name: String) -> void:
	if name.is_empty() or not name in _all:
		return
	_selected = name
	Settings.set_last_module(name)
	_title.text = name
	if name not in _inst_cache:
		_inst_cache[name] = load(Registry.scene_path(name))
	if _preview_inst != null:
		_preview_root.remove_child(_preview_inst)
		_preview_inst.queue_free()
	_preview_inst = _inst_cache[name].instantiate()
	if "speed_scale" in _preview_inst:
		_preview_inst.speed_scale = Settings.speed()
	_preview_root.add_child(_preview_inst)

func _launch_wallpaper() -> void:
	if _selected.is_empty():
		return
	var exe := OS.get_executable_path()
	var proj := ProjectSettings.globalize_path("res://")
	OS.create_process(exe, PackedStringArray(["--path", proj, "res://scenes/main.tscn", "--", _selected]))
