class_name TurnIcons
extends Control
## Each icon is two fused halves. Pressing a turn breaks one half away and
## leaves the other flickering: still a whole action, but the last of it.

const R := 30.0
const STEP := 62.0

var full := 0
var half := 0
var color := UiKit.PAPER
var hostile := false
var _time := 0.0
var _pop := 0.0
var _shards: Array[Dictionary] = []
var _broken := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func begin(p_hostile: bool, p_color: Color) -> void:
	hostile = p_hostile
	color = UiKit.ALERT if hostile else p_color
	full = 0
	half = 0


func set_icons(p_full: int, p_half: int, reason := "") -> void:
	var before := full * 2 + half
	var after := p_full * 2 + p_half
	if after < before and reason != "start":
		for i in mini(before - after, 8):
			_shards.append({"pos": Vector2(-STEP * maxi(0, full + half - 1 - i / 2), 0), "vel": Vector2(randf_range(-160, 160), randf_range(-320, -80)), "spin": randf_range(-9, 9), "t": 0.0, "side": i % 2})
		_broken = 1.0 if reason in ["null", "miss", "drain", "repel", "lost"] else 0.0
	full = p_full
	half = p_half
	_pop = 1.0


func _process(delta: float) -> void:
	delta = UiKit.real(delta)
	_time += delta
	_pop = UiKit.damp(_pop, 0.0, 10.0, delta)
	_broken = UiKit.damp(_broken, 0.0, 5.0, delta)
	for s in _shards:
		s.t += delta
		s.vel.y += 1100.0 * delta
		s.pos += s.vel * delta
	_shards = _shards.filter(func(s: Dictionary) -> bool: return s.t < 0.7)
	queue_redraw()


func _half(c: Vector2, side: int, col: Color, angle := 0.0, r := R) -> void:
	var lean := Vector2(r * 0.2, 0)
	var pts := PackedVector2Array([Vector2(0, -r) + lean, Vector2(0, r) - lean, Vector2(-r * 0.8 if side == 0 else r * 0.8, 0)])
	for i in 3:
		pts[i] = c + pts[i].rotated(angle)
	draw_colored_polygon(pts, col)


func _draw() -> void:
	var n := full + half
	var w := STEP * n + 40
	if n > 0:
		UiKit.shard(self, Vector2(-w + 24, 8), Vector2(w, 18), Color(UiKit.INK, 0.75))
	for i in n:
		var shake := Vector2(randf_range(-6, 6), randf_range(-4, 4)) * _broken
		var c := Vector2(-STEP * i, 0) + shake
		var is_half := i < half
		var r := R * (1.0 + 0.25 * _pop * (1.0 if i == 0 else 0.35))
		_half(c + Vector2(4, 5), 1, UiKit.INK, 0, r)
		if is_half:
			var blink := 0.55 + 0.45 * sin(_time * 9.0)
			_half(c + Vector2(3, 0), 1, color.lerp(UiKit.PAPER, blink), 0, r)
		else:
			_half(c + Vector2(4, 5), 0, UiKit.INK, 0, r)
			_half(c + Vector2(-2, 0), 0, UiKit.PAPER, 0, r)
			_half(c + Vector2(2, 0), 1, color, 0, r)
	for s in _shards:
		_half(s.pos, s.side, Color(color if s.side == 1 else UiKit.PAPER, 1.0 - s.t / 0.7), s.spin * s.t)
