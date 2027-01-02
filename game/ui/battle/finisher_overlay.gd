class_name FinisherOverlay
extends Control
## The type and cut paper around a finisher: letterbox, names and the splash art.

var accent := UiKit.PAPER
var title := ""
var names: Array[Dictionary] = []
var splash: Texture2D
var compact := 0.0
var camera: Camera3D
var _t := 0.0
var _flash := 1.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	hide()


func open(color: Color, p_title: String, p_names: Array[Dictionary], art: Texture2D = null) -> void:
	accent = color
	title = p_title
	names = p_names
	splash = art
	_t = 0.0
	_flash = 1.0
	show()


func _process(delta: float) -> void:
	if not visible:
		return
	delta = UiKit.real(delta)
	_t += delta
	_flash = UiKit.damp(_flash, 0.0, 7.0, delta)
	queue_redraw()


func _draw() -> void:
	var enter := 1.0 - exp(-_t * 7.0)
	if splash:
		var h := size.y * 1.08
		var w := h * splash.get_width() / splash.get_height()
		var x := size.x * 0.68 - w * 0.5 + (1.0 - enter) * 500.0 - _t * 6.0
		# The afterimage slides in late, from the other side.
		draw_texture_rect(splash, Rect2(x - 46 - (1.0 - enter) * 900.0, 14, w, h), false, Color(accent.darkened(0.2), 0.55))
		draw_texture_rect(splash, Rect2(x, 0, w, h), false)
	var bar := 92.0 * enter * (1.0 - compact)
	draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(size.x, 0), Vector2(size.x, bar * 0.55), Vector2(0, bar)]), UiKit.INK)
	draw_colored_polygon(PackedVector2Array([Vector2(0, size.y), Vector2(size.x, size.y), Vector2(size.x, size.y - bar), Vector2(0, size.y - bar * 0.55)]), UiKit.INK)
	var fade := 1.0 - compact
	if fade > 0.02:
		UiKit.rot(self, Vector2(90 - (1.0 - enter) * 700.0 + _t * 10.0, size.y - 190), -0.05)
		UiKit.text(self, Vector2(10, 10), title, 170, Color(accent, fade))
		UiKit.text(self, Vector2.ZERO, title, 170, Color(UiKit.PAPER, fade), 0, 16, Color(UiKit.INK, fade))
		UiKit.rot_end(self)
		for i in names.size():
			var late := clampf(_t * 2.4 - 0.5 - i * 0.18, 0.0, 1.0)
			# The tag stays at hip height as its owner walks.
			var p := camera.unproject_position(names[i].node.global_position + Vector3.UP * 0.95) / get_global_transform_with_canvas().get_scale()
			var w2 := UiKit.text_width(names[i].name, 32) + 50.0
			UiKit.shard(self, p + Vector2(-w2 * 0.5, (1.0 - late) * 30.0), Vector2(w2, 44), Color(names[i].color, late * fade))
			UiKit.text(self, p + Vector2(5, 33 + (1.0 - late) * 30.0), names[i].name, 32, Color(UiKit.INK, late * fade), 1)
	if _flash > 0.02:
		draw_rect(Rect2(Vector2.ZERO, size), Color(UiKit.PAPER, _flash))
