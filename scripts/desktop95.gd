class_name Desktop95
extends Node2D
## The Windows 95 desktop this app shows as "the screen" — a port of the
## reference's AfterDark.desktop() (after-dark-ref all/ad.js, "desktop"
## section), which paints one because a page cannot read the pixels behind it:
## "Spotlight, Punch Out, Puzzle and Can of Worms all start from 'your
## desktop' - they shine a light on it, punch it out, shuffle it and eat it."
##
## The original modules captured the real Windows desktop; the reference draws
## this one (teal, the six stock icons, My Computer behind, Notepad in front,
## the taskbar with its clock) and the modules cut it up. Same here: paint()
## draws it into any CanvasItem, and DesktopSource renders it offscreen into an
## Image for the modules that need pixels rather than a picture.
##
## Sizes are the reference's own fixed pixel values (28 px taskbar, 32 px icons,
## 360x230 and 400x260 windows), so it reads as a 1994 screen at any window
## size. The one thing that cannot match: the reference sets 'MS Sans Serif'
## and 'Fixedsys'; this uses the project's font at the same sizes.

@export var canvas_size := Vector2(1024, 768)

const TEAL := Color8(0, 128, 128)
const SILVER := Color8(192, 192, 192)
const SHADOW := Color8(128, 128, 128)
const WHITE := Color8(255, 255, 255)
const BLACK := Color8(0, 0, 0)
const NAVY := Color8(0, 0, 128)
const TITLE_BLUE := Color8(16, 132, 208)
const BAR := 28.0

## name -> the rectangles of each stock icon, at 32x32 (from the reference's ICONS).
const ICON_COMPUTER := [
	[4, 2, 24, 19, 192, 192, 192], [4, 20, 24, 1, 0, 0, 0], [27, 2, 1, 19, 0, 0, 0],
	[7, 5, 18, 12, 0, 128, 128], [12, 21, 8, 3, 192, 192, 192], [2, 24, 28, 6, 192, 192, 192],
	[2, 29, 28, 1, 0, 0, 0], [20, 26, 7, 1, 128, 128, 128],
]
const ICON_NETWORK := [
	[2, 14, 12, 10, 192, 192, 192], [4, 16, 8, 6, 0, 0, 128], [2, 25, 12, 3, 128, 128, 128],
	[18, 14, 12, 10, 192, 192, 192], [20, 16, 8, 6, 0, 0, 128], [18, 25, 12, 3, 128, 128, 128],
	[10, 2, 12, 10, 192, 192, 192], [12, 4, 8, 6, 0, 0, 128], [10, 13, 12, 3, 128, 128, 128],
	[8, 30, 16, 1, 0, 0, 0], [16, 16, 1, 14, 0, 0, 0],
]
const ICON_BIN := [
	[8, 6, 16, 24, 192, 192, 192], [6, 4, 20, 3, 128, 128, 128], [10, 9, 1, 19, 128, 128, 128],
	[14, 9, 1, 19, 128, 128, 128], [18, 9, 1, 19, 128, 128, 128], [22, 9, 1, 19, 128, 128, 128],
	[8, 30, 16, 1, 0, 0, 0],
]
const ICON_INBOX := [
	[6, 6, 20, 13, 255, 255, 128], [6, 6, 20, 1, 128, 128, 0], [2, 18, 28, 10, 0, 0, 128],
	[4, 20, 24, 6, 64, 64, 192],
]
const ICON_BRIEFCASE := [
	[3, 10, 26, 18, 128, 64, 0], [4, 11, 24, 3, 192, 128, 64], [11, 5, 10, 2, 64, 32, 0],
	[11, 5, 2, 5, 64, 32, 0], [19, 5, 2, 5, 64, 32, 0], [14, 17, 4, 3, 255, 255, 0],
]
const ICON_FOLDER := [
	[3, 8, 12, 4, 192, 192, 0], [3, 11, 26, 17, 255, 255, 128], [3, 27, 26, 1, 128, 128, 0],
	[28, 11, 1, 17, 128, 128, 0],
]
const ICON_DRIVE := [
	[2, 12, 28, 12, 192, 192, 192], [2, 23, 28, 1, 128, 128, 128], [29, 12, 1, 12, 128, 128, 128],
	[24, 19, 3, 2, 0, 255, 0],
]
const ICON_FLOPPY := [
	[6, 4, 20, 22, 0, 0, 0], [11, 4, 10, 8, 192, 192, 192], [9, 15, 14, 9, 255, 255, 255],
]
const ICON_PRINTER := [
	[9, 3, 14, 10, 255, 255, 255], [3, 13, 26, 10, 192, 192, 192], [3, 22, 26, 2, 128, 128, 128],
	[8, 24, 16, 4, 255, 255, 255],
]
const ICONS := {
	"computer": ICON_COMPUTER, "network": ICON_NETWORK, "bin": ICON_BIN, "inbox": ICON_INBOX,
	"briefcase": ICON_BRIEFCASE, "folder": ICON_FOLDER, "drive": ICON_DRIVE,
	"floppy": ICON_FLOPPY, "printer": ICON_PRINTER,
}

const DESKTOP_ICONS := [
	["computer", "My Computer"], ["network", "Network Neighborhood"], ["inbox", "Inbox"],
	["bin", "Recycle Bin"], ["briefcase", "My Briefcase"], ["folder", "Letters"],
]
const LETTER := [
	"Dear Mom,", "", "The new computer is great. It has a", "screen saver with flying toasters and",
	"I have not done any work since Tuesday.", "", "Please send cookies.", "", "Love,", "Me",
]


func _draw() -> void:
	paint(self, canvas_size)


static func _font() -> Font:
	return ThemeDB.fallback_font


static func _text(ci: CanvasItem, s: String, pos: Vector2, size: int, col: Color, center_width: float = -1.0) -> void:
	var align := HORIZONTAL_ALIGNMENT_LEFT
	var width := -1.0
	if center_width > 0.0:
		align = HORIZONTAL_ALIGNMENT_CENTER
		width = center_width
	ci.draw_string(_font(), pos, s, align, width, size, col)


static func text_width(s: String, size: int) -> float:
	return _font().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x


## raised: the outer Win95 bevel — light top/left, dark bottom/right, with the
## second inner line the original draws.
static func bevel(ci: CanvasItem, x: float, y: float, w: float, h: float, raised: bool) -> void:
	ci.draw_rect(Rect2(x, y, w, h), SILVER, true)
	ci.draw_rect(Rect2(x, y, w - 1.0, 1), WHITE if raised else SHADOW, true)
	ci.draw_rect(Rect2(x, y, 1, h - 1), WHITE if raised else SHADOW, true)
	ci.draw_rect(Rect2(x, y + h - 1, w, 1), BLACK if raised else WHITE, true)
	ci.draw_rect(Rect2(x + w - 1, y, 1, h), BLACK if raised else WHITE, true)
	ci.draw_rect(Rect2(x + 1, y + h - 2, w - 2, 1), SHADOW if raised else SILVER, true)
	ci.draw_rect(Rect2(x + w - 2, y + 1, 1, h - 2), SHADOW if raised else SILVER, true)


static func icon(ci: CanvasItem, name: String, x: float, y: float) -> void:
	for r in ICONS.get(name, []):
		ci.draw_rect(Rect2(x + float(r[0]), y + float(r[1]), float(r[2]), float(r[3])),
			Color8(r[4], r[5], r[6]), true)


static func label(ci: CanvasItem, text: String, cx: float, y: float, col: Color, back: Color) -> void:
	var w := ceilf(text_width(text, 11)) + 4.0
	ci.draw_rect(Rect2(round(cx - w / 2.0), y, w, 13), back, true)
	_text(ci, text, Vector2(round(cx - w / 2.0), y), 11, col, w)


static func menu(ci: CanvasItem, items: Array, x: float, y: float) -> void:
	var mx := x
	for m in items:
		var s := str(m)
		_text(ci, s, Vector2(mx, y), 11, BLACK, -1.0)
		mx += ceilf(text_width(s, 11)) + 14.0


## A window: the bevel, the gradient title bar, the title, and the three
## caption buttons drawn out of rectangles like the reference does.
static func window95(ci: CanvasItem, x: float, y: float, w: float, h: float, title: String, active: bool) -> void:
	bevel(ci, x, y, w, h, true)
	var left := NAVY if active else SHADOW
	var right := TITLE_BLUE if active else SILVER
	ci.draw_polygon(
		PackedVector2Array([Vector2(x + 3, y + 3), Vector2(x + w - 3, y + 3),
			Vector2(x + w - 3, y + 21), Vector2(x + 3, y + 21)]),
		PackedColorArray([left, right, right, left]))
	_text(ci, title, Vector2(x + 7, y + 6), 11, WHITE if active else SILVER, -1.0)
	for i in 3:
		var bx := x + w - 55.0 + float(i) * 16.0 + (2.0 if i == 2 else 0.0)
		bevel(ci, bx, y + 5, 16, 14, true)
		if i == 0:
			ci.draw_rect(Rect2(bx + 4, y + 14, 6, 2), BLACK, true)
		elif i == 1:
			ci.draw_rect(Rect2(bx + 3, y + 7, 9, 2), BLACK, true)
			ci.draw_rect(Rect2(bx + 3, y + 7, 1, 8), BLACK, true)
			ci.draw_rect(Rect2(bx + 11, y + 7, 1, 8), BLACK, true)
			ci.draw_rect(Rect2(bx + 3, y + 15, 9, 1), BLACK, true)
		else:
			for k in 7:
				ci.draw_rect(Rect2(bx + 4 + float(k), y + 8 + float(k), 2, 1), BLACK, true)
				ci.draw_rect(Rect2(bx + 10 - float(k), y + 8 + float(k), 2, 1), BLACK, true)


static func paint(ci: CanvasItem, size: Vector2) -> void:
	var w := size.x
	var h := size.y
	if w <= 0.0 or h <= 0.0:
		return
	ci.draw_rect(Rect2(Vector2.ZERO, size), TEAL, true)

	# The stock icons down the left edge, each with its label on a teal plate.
	for i in DESKTOP_ICONS.size():
		var y := 10.0 + float(i) * 70.0
		if y + 50.0 > h - BAR:
			continue
		icon(ci, DESKTOP_ICONS[i][0], 22.0, y)
		var full: String = DESKTOP_ICONS[i][1]
		if full.length() > 12:
			label(ci, full.split(" ")[0], 38.0, y + 36.0, WHITE, TEAL)
			label(ci, " ".join(full.split(" ").slice(1)), 38.0, y + 49.0, WHITE, TEAL)
		else:
			label(ci, full, 38.0, y + 36.0, WHITE, TEAL)

	# My Computer, behind.
	var mx: float = round(w * 0.46)
	var my: float = round(h * 0.08)
	var mw := minf(360.0, round(w * 0.48))
	var mh := minf(230.0, round(h * 0.42))
	if mw > 160.0 and mh > 120.0:
		window95(ci, mx, my, mw, mh, "My Computer", false)
		menu(ci, ["File", "Edit", "View", "Help"], mx + 9.0, my + 26.0)
		ci.draw_rect(Rect2(mx + 4, my + 42, mw - 8.0, mh - 66.0), WHITE, true)
		ci.draw_rect(Rect2(mx + 4, my + 42, mw - 8.0, 1), SHADOW, true)
		ci.draw_rect(Rect2(mx + 4, my + 42, 1, mh - 66.0), SHADOW, true)
		var items := [["floppy", "3\u00bd Floppy (A:)"], ["drive", "(C:)"], ["drive", "Cd (D:)"],
			["folder", "Control Panel"], ["printer", "Printers"], ["folder", "Dial-Up"]]
		for j in items.size():
			var col := j % 4
			var row := int(j / 4)
			var ix := mx + 14.0 + float(col) * 82.0
			var iy := my + 50.0 + float(row) * 70.0
			if ix + 70.0 > mx + mw or iy + 50.0 > my + mh - 24.0:
				continue
			icon(ci, items[j][0], ix + 20.0, iy)
			_text(ci, items[j][1], Vector2(ix + 36.0, iy + 36.0), 11, BLACK, -1.0)
		bevel(ci, mx + 4, my + mh - 22.0, mw - 8.0, 18, false)
		_text(ci, "6 object(s)", Vector2(mx + 9.0, my + mh - 18.0), 11, BLACK, -1.0)

	# Notepad, in front.
	var nx: float = round(w * 0.2)
	var ny: float = round(h * 0.3)
	var nw := minf(400.0, round(w * 0.5))
	var nh := minf(260.0, round(h * 0.5))
	if nw > 140.0 and nh > 100.0:
		window95(ci, nx, ny, nw, nh, "LETTER.TXT - Notepad", true)
		menu(ci, ["File", "Edit", "Search", "Help"], nx + 9.0, ny + 26.0)
		ci.draw_rect(Rect2(nx + 4, ny + 42, nw - 8.0, nh - 46.0), WHITE, true)
		ci.draw_rect(Rect2(nx + 4, ny + 42, nw - 8.0, 1), SHADOW, true)
		ci.draw_rect(Rect2(nx + 4, ny + 42, 1, nh - 46.0), SHADOW, true)
		for j in LETTER.size():
			_text(ci, LETTER[j], Vector2(nx + 8.0, ny + 48.0 + float(j) * 15.0), 13, BLACK, -1.0)

	# The taskbar.
	var ty := h - BAR
	ci.draw_rect(Rect2(0, ty, w, BAR), SILVER, true)
	ci.draw_rect(Rect2(0, ty + 1, w, 1), WHITE, true)
	bevel(ci, 2, ty + 4, 54, 22, true)
	var quad := [[Color8(255, 0, 0), 0.0, 0.0], [Color8(0, 255, 0), 5.0, 0.0],
		[Color8(0, 0, 255), 0.0, 5.0], [Color8(255, 255, 0), 5.0, 5.0]]
	for q in quad:
		ci.draw_rect(Rect2(8.0 + q[1], ty + 9.0 + q[2], 4, 4), q[0], true)
	_text(ci, "Start", Vector2(21.0, ty + 9.0), 11, BLACK, -1.0)
	var tasks := [["My Computer", false], ["LETTER.TXT - Notepad", true]]
	for i in tasks.size():
		var bx := 62.0 + float(i) * 150.0
		if bx + 144.0 > w - 70.0:
			continue
		bevel(ci, bx, ty + 4, 144, 22, not tasks[i][1])
		_text(ci, tasks[i][0], Vector2(bx + 8.0, ty + 9.0), 11, BLACK, -1.0)
	bevel(ci, w - 66.0, ty + 4, 63, 22, false)
	var now := Time.get_datetime_dict_from_system()
	var hr := int(now["hour"]) % 12
	if hr == 0:
		hr = 12
	var mn := int(now["minute"])
	var clock := "%d:%02d %s" % [hr, mn, "AM" if int(now["hour"]) < 12 else "PM"]
	_text(ci, clock, Vector2(w - 56.0, ty + 9.0), 11, BLACK, -1.0)
