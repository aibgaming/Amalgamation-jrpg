class_name DialogueBox
extends CanvasLayer
## Plays a scene from the story files: slanted ink panel, typewriter text, choices.

signal finished(scene_id: String)

static var _scenes: Dictionary = {}

var lines: Array = []
var index := -1
var scene_id := ""
var _old_bgm: StringName
var _panel: DialoguePanel


class DialoguePanel:
	extends Control
	var speaker := ""
	var accent := Color.WHITE
	var text := ""
	var shown := 0.0
	var choices: Array = []
	var choice := 0
	var choice_slide := 0.0
	var portrait: Texture2D
	var t := 0.0
	var enter := 0.0
	var font: Font = ThemeDB.fallback_font

	func _process(delta: float) -> void:
		t += delta
		enter = minf(1.0, enter + delta * 6.0)
		shown = minf(text.length(), shown + delta * 55.0)
		choice_slide = lerpf(choice_slide, choice, minf(1.0, delta * 18.0))
		queue_redraw()

	func done() -> bool:
		return shown >= text.length()

	func _draw() -> void:
		var s := size
		var e := 1.0 - pow(1.0 - enter, 3.0)
		var y := s.y - 190.0 * e
		if portrait:
			var ph := 520.0
			var pw := ph * portrait.get_width() / portrait.get_height()
			draw_texture_rect(portrait, Rect2(40 - (1 - e) * 120, s.y - ph - 20, pw, ph), false)
		var x0 := s.x * 0.13
		var x1 := s.x * 0.9
		var w := sin(t * 1.7) * 4.0
		draw_colored_polygon(PackedVector2Array([Vector2(x0 - 46, y + 8 + w), Vector2(x1 + 30, y - 22), Vector2(x1 - 4, y + 148 - w), Vector2(x0 - 14, y + 164)]), accent)
		draw_colored_polygon(PackedVector2Array([Vector2(x0 - 30, y + 14), Vector2(x1 + 14, y - 10), Vector2(x1 - 18, y + 138), Vector2(x0 - 4, y + 150 + w)]), Color("0b0912"))
		if speaker != "":
			var nw := font.get_string_size(speaker, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x
			draw_set_transform(Vector2(x0 - 8, y + 6), -0.06)
			draw_colored_polygon(PackedVector2Array([Vector2(-18, -28), Vector2(nw + 34, -32), Vector2(nw + 22, 10), Vector2(-8, 8)]), Color.WHITE)
			draw_colored_polygon(PackedVector2Array([Vector2(-22, 2), Vector2(-8, 8), Vector2(nw + 22, 10), Vector2(nw + 18, 15), Vector2(-12, 14)]), accent)
			draw_string(font, Vector2(6, 0), speaker, HORIZONTAL_ALIGNMENT_LEFT, -1, 27, Color("0b0912"))
			draw_set_transform(Vector2.ZERO)
		draw_multiline_string(font, Vector2(x0 + 24, y + 54), text.substr(0, int(shown)), HORIZONTAL_ALIGNMENT_LEFT, x1 - x0 - 80, 25, 4, Color.WHITE)
		if done() and choices.is_empty():
			var a := Vector2(x1 - 52, y + 116 + sin(t * 6.0) * 4.0)
			draw_colored_polygon(PackedVector2Array([a, a + Vector2(20, 0), a + Vector2(10, 14)]), accent)
		if done() and not choices.is_empty():
			var cy := y - 40.0 - choices.size() * 50.0
			var hx := s.x * 0.56
			var hy := cy + choice_slide * 50.0
			draw_colored_polygon(PackedVector2Array([Vector2(hx - 30, hy - 4), Vector2(hx + 400, hy - 12), Vector2(hx + 386, hy + 40), Vector2(hx - 16, hy + 38)]), accent)
			for i in choices.size():
				var p := Vector2(hx + (14.0 if i == choice else 0.0), cy + i * 50.0)
				if i != choice:
					draw_colored_polygon(PackedVector2Array([p + Vector2(-14, 0), p + Vector2(360, -4), p + Vector2(350, 36), p + Vector2(-6, 34)]), Color(0.04, 0.035, 0.07, 0.88))
				draw_string(font, p + Vector2(10, 27), choices[i]["text"], HORIZONTAL_ALIGNMENT_LEFT, 360, 21, Color("0b0912") if i == choice else Color.WHITE)


static func scenes() -> Dictionary:
	if _scenes.is_empty():
		for place: String in WorldData.ORDER:
			var path := "res://game/world/story/%s.json" % place
			if FileAccess.file_exists(path):
				var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
				if d is Dictionary:
					_scenes.merge(d)
				else:
					push_error("Story file does not parse: " + path)
	return _scenes


static func play(parent: Node, id: String) -> DialogueBox:
	if not scenes().has(id):
		push_warning("No dialogue scene: " + id)
		return null
	var d := DialogueBox.new()
	d.scene_id = id
	d.lines = scenes()[id]
	d.layer = 20
	parent.add_child(d)
	return d


func _ready() -> void:
	add_to_group("world_modal")
	_panel = DialoguePanel.new()
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	_next()


func _next() -> void:
	index += 1
	if index >= lines.size():
		_close()
		return
	var l: Dictionary = lines[index]
	if l.has("if") and not WorldBridge.flag(l["if"]):
		_next()
		return
	if l.has("unless") and WorldBridge.flag(l["unless"]):
		_next()
		return
	if l.has("flag"):
		WorldBridge.set_flag(l["flag"])
	if l.has("bgm"):
		_old_bgm = Audio.current_bgm if _old_bgm == &"" else _old_bgm
		Audio.play_bgm(StringName(l["bgm"]))
	if not l.has("text"):
		_next()
		return
	var who: String = l.get("who", "narrator")
	var sp: Array = WorldData.SPEAKERS.get(who, [who, Color("e8e4f5")])
	_panel.speaker = "Elin" if who == "elin" and WorldBridge.flag("elin_named") else sp[0]
	_panel.accent = sp[1]
	_panel.text = l["text"]
	_panel.shown = 0.0
	_panel.choices = l.get("choices", [])
	_panel.choice = 0
	_panel.portrait = Assets.splash(&"ovi" if who == "masked" else StringName(who), &"portrait")


func _close() -> void:
	set_process_unhandled_input(false)
	remove_from_group("world_modal")
	if _old_bgm != &"":
		Audio.play_bgm(_old_bgm)
	finished.emit(scene_id)
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if WorldBridge.is_cancel(event):
		# Skip: still honours flags, and stops at the next choice.
		get_viewport().set_input_as_handled()
		if _panel.choices.is_empty():
			_next()
			while is_processing_unhandled_input() and _panel.choices.is_empty():
				_next()
			_panel.shown = _panel.text.length()
		return
	if not _panel.choices.is_empty() and _panel.done():
		if WorldBridge.is_down(event):
			_panel.choice = (_panel.choice + 1) % _panel.choices.size()
			Audio.play_sfx(&"ui_move")
		elif WorldBridge.is_up(event):
			_panel.choice = posmod(_panel.choice - 1, _panel.choices.size())
			Audio.play_sfx(&"ui_move")
	if WorldBridge.is_confirm(event):
		get_viewport().set_input_as_handled()
		advance()


func advance() -> void:
	if not _panel.done():
		_panel.shown = _panel.text.length()
		return
	if not _panel.choices.is_empty():
		var c: Dictionary = _panel.choices[_panel.choice]
		WorldBridge.set_flag(c.get("flag", ""))
		var extra: Array = c.get("then", [])
		if not extra.is_empty():
			lines = lines.slice(0, index + 1) + extra + lines.slice(index + 1)
	Audio.play_sfx(&"ui_confirm")
	_next()
