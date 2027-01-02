class_name ScreenWipe
extends CanvasLayer
## Slanted ink bars that close over the screen, then open again in the next scene.

static var _pending := false
static var _accent := Color.WHITE

var _bars: Bars


class Bars:
	extends Control
	var amount := 0.0
	var opening := false
	var accent := Color.WHITE

	func _draw() -> void:
		var n := 7
		var h := size.y / n
		for i in n:
			var local := clampf(amount * 1.6 - i * 0.1, 0.0, 1.0)
			local = 1.0 - pow(1.0 - local, 3.0)
			var w := (size.x + 320.0) * local
			var x := size.x + 160.0 - w if opening else -160.0
			for pass_i in 2:
				var extra := 40.0 if pass_i == 0 else 0.0
				var c := accent if pass_i == 0 else Color("0b0912")
				if local <= 0.0:
					continue
				var a := x - (extra if opening else 0.0)
				var b := x + w + (0.0 if opening else extra)
				draw_colored_polygon(PackedVector2Array([Vector2(a + 50, i * h - 1), Vector2(b + 50, i * h - 1), Vector2(b, (i + 1) * h + 1), Vector2(a, (i + 1) * h + 1)]), c)


static func cover(parent: Node, accent: Color, then: Callable) -> void:
	var w := _make(parent, accent, 0.0, false)
	_pending = true
	_accent = accent
	var tw := w.create_tween()
	tw.tween_method(w._set_amount, 0.0, 1.0, 0.45)
	tw.tween_callback(then)
	# When the scene stays, as after a defeat, the cover must not outlive the reveal.
	tw.tween_callback(w.queue_free)


static func reveal(parent: Node) -> void:
	if not _pending:
		return
	_pending = false
	var w := _make(parent, _accent, 1.0, true)
	var tw := w.create_tween()
	tw.tween_interval(0.1)
	tw.tween_method(w._set_amount, 1.0, 0.0, 0.5)
	tw.tween_callback(w.queue_free)


static func _make(parent: Node, accent: Color, amount: float, opening: bool) -> ScreenWipe:
	var w := ScreenWipe.new()
	w.layer = 90
	w._bars = Bars.new()
	w._bars.set_anchors_preset(Control.PRESET_FULL_RECT)
	w._bars.amount = amount
	w._bars.opening = opening
	w._bars.accent = accent
	w.add_child(w._bars)
	parent.add_child(w)
	return w


func _set_amount(v: float) -> void:
	_bars.amount = v
	_bars.queue_redraw()
