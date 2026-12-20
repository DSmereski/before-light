extends "res://scripts/module_base.gd"
## Einstein — columns of pseudo-math equations typed out and erased like dot-matrix output.

const COLS := 3
const CPS := 16.0
const HOLD := 2.0
const MAX_ROWS := 14
const LHS: Array[String] = [
	"∫ψ∇²φ dτ", "Σ 1/n²", "lim x→0 sin(x)/x", "∂²u/∂t²", "∮ E·dA",
	"ΔS ≥ 0", "√(a² + b²)", "Γ(n + 1)", "e^(iπ) + 1", "∇ × B",
	"det(A − λI)", "ζ(s)Π(1−p⁻ˢ)", "∂ρ/∂t + ∇·J", "Rμν − ½gR",
]
const RHS: Array[String] = [
	"3.14159·ℏ", "ζ(2) − γ", "0.57721·N", "kT ln Ω", "mc²√β",
	"n!·πⁿ/2", "α²·ln 2", "σ√(2π)", "λ/hc", "2^ℵ₀ − ω",
]
const INKS: Array[Color] = [
	Color(1.0, 0.78, 0.3), Color(0.4, 1.0, 0.5), Color(0.7, 0.85, 1.0),
]

var _cols: Array[Array] = [[], [], []]
var _rng := RandomNumberGenerator.new()
var _font: Font = ThemeDB.fallback_font

func _ready() -> void:
	_rng.randomize()

func _equation(maxlen: int) -> String:
	for attempt in 6:
		var s: String = LHS[_rng.randi_range(0, LHS.size() - 1)]
		if _rng.randf() < 0.8:
			s += " = " + RHS[_rng.randi_range(0, RHS.size() - 1)]
		if s.length() <= maxlen:
			return s
	var t: String = LHS[_rng.randi_range(0, LHS.size() - 1)]
	return t.substr(0, mini(t.length(), maxi(maxlen, 6)))

func _tdur(r: Dictionary) -> float:
	var s: String = r["text"]
	return float(s.length()) / CPS

func _life(r: Dictionary) -> float:
	var td := _tdur(r)
	return td + HOLD + td / 3.0

func _chars(r: Dictionary, now: float) -> int:
	var s: String = r["text"]
	var age: float = now - r["born"]
	var td: float = float(s.length()) / CPS
	if age < td:
		return mini(s.length(), int(age * CPS))
	if age < td + HOLD:
		return s.length()
	return maxi(0, s.length() - int((age - td - HOLD) * CPS * 3.0))

func _frame(now: float, _delta: float, size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.015, 0.015, 0.02), true)
	var fs: float = clampf(size.y * 0.03, 12.0, 40.0)
	var line_h: float = fs * 1.4
	var col_w: float = size.x / float(COLS)
	var adv: float = fs * 0.6
	var maxchars := maxi(6, int(col_w * 0.9 / maxf(adv, 1.0)))
	for j in COLS:
		var arr: Array = _cols[j]
		while arr.size() > 0:
			var f0: Dictionary = arr[0]
			if now - f0["born"] <= _life(f0):
				break
			arr.pop_front()
		if arr.is_empty():
			if now >= float(j) * 1.1:
				arr.append({"text": _equation(maxchars), "born": now})
		else:
			var last: Dictionary = arr[arr.size() - 1]
			if now - last["born"] >= _tdur(last) and arr.size() < MAX_ROWS:
				arr.append({"text": _equation(maxchars), "born": now})
		var x0: float = float(j) * col_w
		draw_rect(Rect2(x0 + 8.0, 0.0, col_w - 16.0, size.y), Color(0.04, 0.045, 0.06))
		draw_rect(Rect2(x0 + 8.0, 0.0, col_w - 16.0, size.y), Color(0.12, 0.13, 0.16), false, 1.0)
		var cnt: int = arr.size()
		for i in cnt:
			var r: Dictionary = arr[i]
			var vis: int = _chars(r, now)
			if vis <= 0:
				continue
			var s: String = r["text"]
			var y: float = size.y * 0.94 - float(cnt - 1 - i) * line_h
			var ink: Color = INKS[j % INKS.size()]
			var shown: String = s.substr(0, vis)
			draw_string(_font, Vector2(x0 + 24.0, y), shown, HORIZONTAL_ALIGNMENT_LEFT,
					-1.0, fs, ink)
			if vis < s.length():
				var wshown: float = _font.get_string_size(shown,
						HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs).x
				draw_rect(Rect2(x0 + 24.0 + wshown + 2.0, y - fs * 0.8, fs * 0.55, fs * 0.9),
						Color(ink.r, ink.g, ink.b, 0.5))
