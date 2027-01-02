class_name Curtain
extends CanvasLayer
## Slanted ink bars that close over the screen and open again, with a small loading
## circle in the corner when the wait is long. Owned by SceneRouter.

const INK := Color("0b0912")
const BARS := 7
## Seconds covered before the loading circle appears.
const PATIENCE := 0.4

var accent := Color("ffd400")
var closed := false
## Fades to the plain accent colour instead of the bars, for the world map's zoom. Resets after opening.
var flash := false
var _art := Control.new()
var _amount := 0.0
var _opening := false
var _covered_for := 0.0
var _spin := 0.0
var _tween: Tween


func _init() -> void:
	layer = 95
	process_mode = PROCESS_MODE_ALWAYS
	_art.mouse_filter = Control.MOUSE_FILTER_STOP
	_art.draw.connect(_draw_art)
	add_child(_art)
	hide()


func _ready() -> void:
	_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func close(color: Color, seconds := 0.38) -> void:
	accent = color
	_opening = false
	_hold(true)
	_covered_for = 0.0
	show()
	await _slide(_amount, 1.0, seconds)


## Closed at once, for cuts that already hide the screen some other way.
func close_now(color: Color) -> void:
	accent = color
	_hold(true)
	_covered_for = 0.0
	show()
	_set_amount(1.0)


func open(seconds := 0.45) -> void:
	_opening = true
	_hold(false)
	await _slide(1.0, 0.0, seconds)
	if not closed:
		flash = false
		hide()


## Buttons pressed while the screen is covered must not reach the scene behind it.
func _hold(on: bool) -> void:
	closed = on
	get_viewport().gui_disable_input = on
	_art.mouse_filter = Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE


func _slide(from: float, to: float, seconds: float) -> void:
	if _tween:
		_tween.kill()
	_set_amount(from)
	if Settings.skip_animations():
		seconds = minf(seconds, 0.12)
	_tween = create_tween().set_ignore_time_scale()
	_tween.tween_method(_set_amount, from, to, seconds)
	await _tween.finished


func _set_amount(v: float) -> void:
	_amount = v
	_art.queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	var real := delta / maxf(Engine.time_scale, 0.01)
	_covered_for = _covered_for + real if _amount >= 1.0 else 0.0
	if _covered_for > PATIENCE:
		_spin += real * 5.0
		_art.queue_redraw()


func _draw_art() -> void:
	var size := _art.size
	var h := size.y / BARS
	if flash:
		_art.draw_rect(Rect2(Vector2.ZERO, size), Color(accent, _amount))
	for i in 0 if flash else BARS:
		var t := clampf(_amount * 1.6 - i * 0.1, 0.0, 1.0)
		if t <= 0.0:
			continue
		t = 1.0 - pow(1.0 - t, 3.0)
		var w := (size.x + 320.0) * t
		var x := size.x + 160.0 - w if _opening else -160.0
		for layer_i in 2:
			var extra := 40.0 if layer_i == 0 else 0.0
			var a := x - (extra if _opening else 0.0)
			var b := x + w + (0.0 if _opening else extra)
			_art.draw_colored_polygon(PackedVector2Array([
				Vector2(a + 50, i * h - 1), Vector2(b + 50, i * h - 1),
				Vector2(b, (i + 1) * h + 1), Vector2(a, (i + 1) * h + 1)]), accent if layer_i == 0 else INK)
	if _covered_for > PATIENCE:
		var at := size - Vector2(56, 56)
		var fade := clampf((_covered_for - PATIENCE) * 4.0, 0.0, 1.0)
		if flash:
			_art.draw_circle(at, 28, Color(INK, 0.85 * fade), true, -1.0, true)
		_art.draw_arc(at, 18, 0, TAU, 40, Color(1, 1, 1, 0.16 * fade), 5.0, true)
		_art.draw_arc(at, 18, _spin, _spin + PI * 0.6, 20, Color(accent, fade), 5.0, true)
		_art.draw_arc(at, 18, _spin + PI, _spin + PI * 1.25, 12, Color(1, 1, 1, fade), 5.0, true)
