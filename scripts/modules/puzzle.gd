extends "res://scripts/module_base.gd"
## Puzzle — an auto-playing sliding-tile puzzle: it scrambles itself with
## random legal moves, then replays the recorded moves in reverse to solve
## itself (a scramble replay is always solvable), holds, and starts over.
## Tiles slide smoothly between grid cells.

const N := 4
const SLIDE := 0.14
const SCRAMBLE_INTERVAL := 0.16
const SOLVE_INTERVAL := 0.10
const HOLD_SECONDS := 2.5
const PHASE_SCRAMBLE := 0
const PHASE_REPLAY := 1
const PHASE_HOLD := 2

var _font: Font = ThemeDB.fallback_font
var tiles: Array[int] = []
var blank_cell: int = N * N - 1
var rec_blank: Array[int] = []
var move_target: int = 14
var replay_idx: int = 0
var phase: int = PHASE_SCRAMBLE
var timer: float = 0.0
var hold_timer: float = 0.0
var anim: float = 1.0
var cur_cell: Array[Vector2] = []
var prev_cell: Array[Vector2] = []
var seq: int = 0
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var seeded: bool = false


func _new_cycle() -> void:
	seq += 1
	rng.seed = 20261220 + seq * 7919
	if tiles.size() != N * N:
		tiles.resize(N * N)
		cur_cell.resize(N * N)
		prev_cell.resize(N * N)
	for i in N * N:
		tiles[i] = i
		var c: Vector2 = Vector2(float(i % N), float(i / N))
		prev_cell[i] = c
		cur_cell[i] = c
	blank_cell = N * N - 1
	rec_blank.clear()
	move_target = 14 + int(rng.randf() * 10.0)
	replay_idx = move_target - 1
	phase = PHASE_SCRAMBLE
	timer = 0.0
	hold_timer = 0.0
	anim = 1.0
	seeded = true


func _neighbors(cell: int) -> Array[int]:
	var out: Array[int] = []
	var r: int = cell / N
	var c: int = cell % N
	if r > 0:
		out.append(cell - N)
	if r < N - 1:
		out.append(cell + N)
	if c > 0:
		out.append(cell - 1)
	if c < N - 1:
		out.append(cell + 1)
	return out


func _swap_with_blank(cell: int) -> void:
	var v: int = tiles[cell]
	tiles[blank_cell] = v
	tiles[cell] = 0
	prev_cell[v] = cur_cell[v]
	cur_cell[v] = Vector2(float(cell % N), float(cell / N))
	blank_cell = cell
	anim = 0.0


func _do_move() -> void:
	if phase == PHASE_SCRAMBLE:
		var opts: Array[int] = _neighbors(blank_cell)
		var pick: int = opts[int(rng.randf() * float(opts.size())) % maxi(opts.size(), 1)]
		rec_blank.append(blank_cell)
		_swap_with_blank(pick)
		if rec_blank.size() >= move_target:
			phase = PHASE_REPLAY
			replay_idx = rec_blank.size() - 1
	elif phase == PHASE_REPLAY:
		if replay_idx >= 0:
			# undo move k: the blank now sits where the tile went; swap it
			# back with the cell the blank occupied before that move.
			_swap_with_blank(rec_blank[replay_idx])
			replay_idx -= 1
		else:
			phase = PHASE_HOLD
			hold_timer = HOLD_SECONDS


func _frame(now: float, delta: float, size: Vector2) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	if not seeded:
		_new_cycle()
	if anim < 1.0:
		anim = minf(anim + delta / SLIDE, 1.0)
	if phase != PHASE_HOLD:
		timer -= delta
		if timer <= 0.0:
			_do_move()
			timer = SCRAMBLE_INTERVAL if phase == PHASE_SCRAMBLE else SOLVE_INTERVAL
	else:
		hold_timer -= delta
		if hold_timer <= 0.0:
			_new_cycle()
	var side: float = minf(size.x, size.y) * 0.62
	var origin: Vector2 = (size - Vector2(side, side)) * 0.5
	var cell: float = side / float(N)
	# board plate
	draw_rect(Rect2(origin - Vector2(cell * 0.12, cell * 0.12),
			Vector2(side + cell * 0.24, side + cell * 0.24)),
			Color(0.05, 0.06, 0.10, 0.85))
	var ease_t: float = 1.0 - pow(1.0 - clampf(anim, 0.0, 1.0), 2.0)
	for v in range(1, N * N):
		var gp: Vector2 = prev_cell[v].lerp(cur_cell[v], ease_t)
		var rect: Rect2 = Rect2(origin + gp * cell + Vector2(cell * 0.05, cell * 0.05),
				Vector2(cell * 0.9, cell * 0.9))
		var col: Color = Color.from_hsv(float(v) / float(N * N), 0.55, 0.85)
		draw_rect(rect, col)
		draw_rect(rect, Color(0.0, 0.0, 0.0, 0.35), false, 1.0)
		var fs: int = int(cell * 0.42)
		var txt: String = str(v)
		var ts: Vector2 = _font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		draw_string(_font, rect.position + Vector2((cell * 0.9 - ts.x) * 0.5,
				cell * 0.45), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs,
				Color(0.08, 0.08, 0.12))
	# status caption
	var label: String = "SCRAMBLING" if phase == PHASE_SCRAMBLE else ("SOLVING" \
			if phase == PHASE_REPLAY else "SOLVED!")
	var lfs: int = int(maxf(minf(size.x, size.y) * 0.02, 12.0))
	var lts: Vector2 = _font.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, lfs)
	draw_string(_font, Vector2(size.x * 0.5 - lts.x * 0.5, origin.y - lfs * 1.2),
			label, HORIZONTAL_ALIGNMENT_CENTER, -1, lfs, Color(0.7, 0.8, 1.0, 0.8))
	if now < 0.0:
		draw_circle(Vector2.ZERO, 1.0, Color.WHITE)
