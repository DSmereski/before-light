extends "res://scripts/module_base.gd"
## DOS Shell — a fake green-phosphor DOS session types commands and answers, forever.

const TYPE_CPS := 24.0
const OUT_LPS := 9.0
const PAUSE := 1.8
const BG := Color(0.012, 0.028, 0.016)
const FG_CMD := Color(0.35, 1.0, 0.45)
const FG_OUT := Color(0.18, 0.62, 0.28)
const MAX_HIST := 400

const SCRIPT := [
	{"cmd": "VER", "out": ["MS-DOS 6.22", "(C)Copyright Microsoft Corp 1981-1994."]},
	{"cmd": "DIR", "out": [
		" Volume in drive C is AFTER_DARK",
		" Directory of C:\\GAMES",
		"AFTER   DIR",
		"SCRENSAV EXE        45,312",
		"SETUP   EXE         98,112",
		"README  TXT          1,204",
		"AUTOEXEC BAT           512",
		"     5 file(s)        145,140 bytes",
		"     1 dir(s)  1,213,440,000 bytes free"]},
	{"cmd": "CD AFTER", "out": []},
	{"cmd": "MEM /C", "out": [
		"Memory type        Amount    Used     Free",
		"----------------  --------  -------  -------",
		"Conventional         640K     118K     522K",
		"Extended         15,360K   8,192K   7,168K",
		"Total            16,000K   8,310K   7,690K"]},
	{"cmd": "AFTERDARK.EXE /S", "out": [
		"Starting After Dark...",
		"Loading module: Starfield",
		"Loading module: Drunk Lines",
		"Press any key to configure..."]},
	{"cmd": "WIN", "out": ["Starting Windows...", "Bad command or file name"]},
	{"cmd": "HELP", "out": [
		 "For more information on a specific command, type HELP command-name",
		"COPY     Copies one or more files to another location.",
		"DIR      Displays a list of files and subdirectories.",
		"FORMAT   Formats a disk for use with MS-DOS.",
		"MD       Creates a directory.",
		"REN      Renames a single file.",
		"TYPE     Displays the contents of a text file."]},
	{"cmd": "EXIT", "out": ["Terminate batch job (Y/N)? Y", "Goodbye."]},
]

var _idx := 0
var _phase := 0
var _pt := 0.0
var _chars := 0
var _lines: Array[Dictionary] = []

func _add(t: String, c: int) -> void:
	_lines.append({"t": t, "c": c})
	if _lines.size() > MAX_HIST:
		_lines.pop_front()

func _frame(now: float, delta: float, size: Vector2) -> void:
	if size.y <= 0.0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), BG, true)
	var dt: float = minf(delta, 0.05)
	_pt += dt
	var entry: Dictionary = SCRIPT[_idx]
	var cmd: String = entry["cmd"]
	var out: Array = entry["out"]
	if _phase == 0:
		var need: int = cmd.length()
		var shown: int = clampi(int(_pt * TYPE_CPS), 0, need)
		if shown >= need:
			_add("C:\\GAMES>" + cmd, 0)
			_pt = 0.0
			_phase = 1
	elif _phase == 1:
		var want: int = mini(out.size(), int(_pt * OUT_LPS))
		while _chars < want:
			var line: String = out[_chars]
			_add(line, 1)
			_chars += 1
		if _chars >= out.size():
			_pt = 0.0
			_phase = 2
	else:
		if _pt >= PAUSE:
			_idx = (_idx + 1) % SCRIPT.size()
			_phase = 0
			_pt = 0.0
			_chars = 0
	var fs: int = clampi(int(size.y / 26.0), 10, 40)
	var lh: float = float(fs) * 1.35
	var pad: float = float(fs) * 0.8
	var vis: int = maxi(1, int((size.y - 2.0 * pad) / lh))
	var start: int = maxi(0, _lines.size() - vis)
	var f: Font = ThemeDB.fallback_font
	var y: float = size.y - pad
	for i in range(_lines.size() - 1, start - 1, -1):
		var ln: Dictionary = _lines[i]
		var txt: String = ln["t"]
		var col: int = ln["c"]
		draw_string(f, Vector2(pad, y), txt, -1, HORIZONTAL_ALIGNMENT_LEFT, fs,
			FG_CMD if col == 0 else FG_OUT)
		y -= lh
	if _phase == 0:
		var need2: int = cmd.length()
		var shown2: int = clampi(int(_pt * TYPE_CPS), 0, need2)
		var cur: String = "C:\\GAMES>" + cmd.substr(0, shown2)
		if fmod(now, 0.9) < 0.5:
			cur += "_"
		draw_string(f, Vector2(pad, y), cur, -1, HORIZONTAL_ALIGNMENT_LEFT, fs, FG_CMD)
	var step: int = maxi(3, int(size.y / 240.0))
	var sy2: int = 0
	while sy2 < int(size.y):
		draw_line(Vector2(0, sy2), Vector2(size.x, sy2), Color(0, 0, 0, 0.05), 1.0)
		sy2 += step
