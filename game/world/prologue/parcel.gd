class_name PrologueParcel
extends Control
## The parcel's label, held up to the screen.

var show_it := false
var _in := 0.0
var _t := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	get_viewport().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	UiKit.fit(self)


func _process(delta: float) -> void:
	_in = move_toward(_in, 1.0 if show_it else 0.0, delta * 2.2)
	if show_it:
		_t += delta
	queue_redraw()


func _draw() -> void:
	if _in <= 0.0:
		return
	var e := 1.0 - pow(1.0 - _in, 4.0)
	var c := Vector2(size.x * 0.73 + (1.0 - e) * 900.0, size.y * 0.47 + sin(_t * 1.3) * 6.0)
	draw_set_transform(c, 0.07 + (1.0 - e) * 0.5)
	var box := Vector2(760, 500)
	draw_rect(Rect2(-box * 0.5 + Vector2(22, 24), box), Color("ffd400"))
	draw_rect(Rect2(-box * 0.5 - Vector2(8, 8), box + Vector2(16, 16)), UiKit.INK)
	draw_rect(Rect2(-box * 0.5, box), Color("b98a58"))
	draw_rect(Rect2(-box * 0.5, Vector2(box.x, 70)), Color("cb9c68"))
	for s: Rect2 in [Rect2(-box.x * 0.5 + 92, -box.y * 0.5, 16, box.y), Rect2(-box.x * 0.5, box.y * 0.5 - 92, box.x, 16)]:
		draw_rect(s, Color("f0e2c0"))
	var label := Rect2(-205, -165, 530, 290)
	draw_rect(Rect2(label.position + Vector2(6, 8), label.size), Color(0, 0, 0, 0.25))
	draw_rect(label, UiKit.PAPER)
	draw_rect(Rect2(label.position, Vector2(label.size.x, 44)), UiKit.INK)
	UiKit.text(self, label.position + Vector2(20, 32), "Night Post", 28, Color("ffd400"))
	# Written out letter by letter.
	var pen := maxf(0.0, _t - 0.7) * 15.0
	var lines := ["Ivo Tarn", "Kilowatt"]
	for i in 2:
		var said := (lines[i] as String).substr(0, int(clampf(pen - i * 9.0, 0.0, 20.0)))
		UiKit.text(self, label.position + Vector2(34, 138 + i * 88), said, 84, Color("20264a"))
	UiKit.text(self, label.position + Vector2(label.size.x - 24, 268), "No sender", 24, Color("a04040"), 2)
	draw_set_transform(Vector2.ZERO)
