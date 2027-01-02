class_name CutIn
extends Control
## The strip of eyes that tears across the screen just before a telling blow.

const LENGTH := 0.62

var _art: Texture2D
var _accent := UiKit.PAPER
var _t := LENGTH


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	hide()


func open(art: Texture2D, color: Color) -> void:
	_art = art
	_accent = color
	_t = 0.0
	show()


func _process(delta: float) -> void:
	if not visible:
		return
	_t += UiKit.real(delta) * Settings.animation_speed()
	if _t >= LENGTH:
		hide()
	queue_redraw()


func _draw() -> void:
	var enter := 1.0 - pow(1.0 - clampf(_t / 0.13, 0.0, 1.0), 3.0)
	var leave := clampf((_t - LENGTH + 0.12) / 0.12, 0.0, 1.0)
	draw_rect(Rect2(Vector2.ZERO, size), Color(UiKit.INK, 0.45 * enter * (1.0 - leave)))
	var w := size.x * 1.06
	var full := w * _art.get_height() / _art.get_width()
	var h := full * enter * (1.0 - leave)
	var at := Vector2(-size.x * 0.03 + (1.0 - enter) * size.x * 0.5 - _t * 46.0, size.y * 0.42 - h * 0.5)
	# The afterimage trails behind, out of step.
	draw_texture_rect(_art, Rect2(at + Vector2(70.0, 34.0) * enter, Vector2(w, h)), false, Color(_accent.darkened(0.45), 0.8))
	draw_texture_rect(_art, Rect2(at, Vector2(w, h)), false)
