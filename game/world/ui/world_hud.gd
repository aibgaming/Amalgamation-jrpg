class_name WorldHud
extends CanvasLayer
## Minimal field overlay: interact prompt, objective slip, and the arrival title card.

var _draw_node: HudDraw


class HudDraw:
	extends Control
	var prompt := ""
	var prompt_a := 0.0
	var objective := ""
	var obj_t := 0.0
	var title := ""
	var tag := ""
	var accent := Color.WHITE
	var second := Color.WHITE
	var title_t := -1.0
	var notice := ""
	var notice_t := 99.0
	var font: Font = ThemeDB.fallback_font

	func _process(delta: float) -> void:
		prompt_a = move_toward(prompt_a, 1.0 if prompt != "" else 0.0, delta * 8.0)
		obj_t += delta
		notice_t += delta
		if title_t >= 0.0:
			title_t += delta
			if title_t > 4.2:
				title_t = -1.0
		queue_redraw()

	func _draw() -> void:
		var s := size
		if objective != "" and title_t < 0.0:
			var ox := -300.0 * pow(1.0 - clampf(obj_t * 2.5, 0.0, 1.0), 3.0)
			var w := font.get_string_size(objective, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
			draw_colored_polygon(PackedVector2Array([Vector2(ox, 36), Vector2(ox + w + 74, 30), Vector2(ox + w + 60, 66), Vector2(ox, 70)]), Color(0.04, 0.035, 0.07, 0.85))
			draw_colored_polygon(PackedVector2Array([Vector2(ox, 36), Vector2(ox + 20, 35), Vector2(ox + 12, 69), Vector2(ox, 70)]), accent)
			draw_string(font, Vector2(ox + 36, 56), objective, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
		if prompt_a > 0.01 and title_t < 0.0:
			var w2 := font.get_string_size(prompt, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
			var c := Vector2(s.x * 0.5 - w2 * 0.5, s.y * 0.72 + (1.0 - prompt_a) * 14.0)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-26, -26), c + Vector2(w2 + 30, -30), c + Vector2(w2 + 20, 12), c + Vector2(-16, 12)]), Color(accent, prompt_a))
			draw_string(font, c, prompt, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.04, 0.035, 0.07, prompt_a))
		if notice_t < 3.0:
			var nx := -420.0 * (pow(1.0 - clampf(notice_t * 4.0, 0.0, 1.0), 3.0) + pow(clampf((notice_t - 2.6) * 2.5, 0.0, 1.0), 3.0))
			var nw := font.get_string_size(notice, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
			var ny := 96.0
			draw_colored_polygon(PackedVector2Array([Vector2(nx, ny), Vector2(nx + nw + 76, ny - 6), Vector2(nx + nw + 62, ny + 34), Vector2(nx, ny + 38)]), accent)
			draw_string(font, Vector2(nx + 34, ny + 23), notice, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("0b0912"))
		if title_t >= 0.0:
			_draw_title(s)

	func _draw_title(s: Vector2) -> void:
		var a := 1.0 - pow(1.0 - clampf(title_t * 2.2, 0.0, 1.0), 4.0)
		var b := pow(clampf((title_t - 3.5) * 2.0, 0.0, 1.0), 3.0)
		var off := (1.0 - a) * -s.x + b * s.x * 1.3
		var y := s.y * 0.6
		draw_colored_polygon(PackedVector2Array([Vector2(off - 60, y - 20), Vector2(off + s.x * 0.86, y - 104), Vector2(off + s.x * 0.8, y + 84), Vector2(off - 60, y + 128)]), accent)
		draw_colored_polygon(PackedVector2Array([Vector2(off * 1.2 - 60, y), Vector2(off * 1.2 + s.x * 0.8, y - 78), Vector2(off * 1.2 + s.x * 0.76, y + 60), Vector2(off * 1.2 - 60, y + 100)]), Color("0b0912"))
		draw_set_transform(Vector2(off * 1.35 + 90, y + 50), -0.065)
		var x := 0.0
		for i in title.length():
			var ch := title[i].to_upper()
			var big := 104 if i % 3 != 1 else 88
			draw_string(font, Vector2(x + 5, 6), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, big, accent)
			draw_string(font, Vector2(x, 0), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, big, Color.WHITE)
			x += font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x + 2.0
		draw_string(font, Vector2(6, 46), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, second)
		draw_set_transform(Vector2.ZERO)


func _init() -> void:
	layer = 10
	_draw_node = HudDraw.new()
	_draw_node.set_anchors_preset(Control.PRESET_FULL_RECT)
	_draw_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_draw_node)


func set_prompt(text: String) -> void:
	if text != "":
		_draw_node.prompt = text
	elif _draw_node.prompt != "":
		_draw_node.prompt = ""


func set_objective(text: String) -> void:
	if text != _draw_node.objective:
		_draw_node.objective = text
		_draw_node.obj_t = 0.0


func notice(text: String) -> void:
	_draw_node.notice = text
	_draw_node.notice_t = 0.0


func set_colors(accent: Color, second: Color) -> void:
	_draw_node.accent = accent
	_draw_node.second = second


func show_title(title: String, tag: String) -> void:
	_draw_node.title = title
	_draw_node.tag = tag
	_draw_node.title_t = 0.0


func title_showing() -> bool:
	return _draw_node.title_t >= 0.0
