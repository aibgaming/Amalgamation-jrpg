class_name DialogueBox
extends CanvasLayer
## Plays a scene from the story files: slanted ink panel, typewriter text, choices, and
## the speaker live beside it. A line may set "mood": angry, hurt, closed, smile or shout.

signal finished(scene_id: String)

static var _scenes: Dictionary = {}

var lines: Array = []
var index := -1
var scene_id := ""
var _old_bgm: StringName
var _panel: DialoguePanel
var _stages: Array[SpeakerStage] = []
var _who := ""
## Someone the camera already shows up close, who needs no portrait.
var on_camera := ""
## Lines fly past while skipping, so nobody is brought on stage until it stops.
var _skipping := false


class DialoguePanel:
	extends Control
	var speaker := ""
	var accent := Color.WHITE
	var text := ""
	var shown := 0.0
	var choices: Array = []
	var choice := 0
	var choice_slide := 0.0
	## Two slots, so the last speaker can leave while the next one arrives.
	var faces: Array = [{"tex": null, "a": 0.0}, {"tex": null, "a": 0.0}]
	var front := 0
	var leaving := false
	var slip := 1.0
	var hold := 0.0
	var t := 0.0
	var enter := 0.0
	var font: Font = ThemeDB.fallback_font

	func _process(delta: float) -> void:
		t += delta
		enter = clampf(enter + delta * (-8.0 if leaving else 5.0), 0.0, 1.0)
		slip = minf(1.0, slip + delta * 7.0)
		for i in 2:
			faces[i]["a"] = move_toward(faces[i]["a"], 1.0 if i == front and not leaving else 0.0, delta * 5.0)
		_type(delta)
		choice_slide = lerpf(choice_slide, choice, minf(1.0, delta * 18.0))
		queue_redraw()

	## Letters arrive in a steady run, with a breath after a comma or a full stop.
	func _type(delta: float) -> void:
		if done() or leaving:
			return
		hold -= delta
		if hold > 0.0:
			return
		var before := int(shown)
		shown = minf(text.length(), shown + delta * 58.0)
		for i in range(before, int(shown)):
			if i + 1 < text.length() and text[i + 1] == " " and text[i] in ".,!?":
				hold = 0.07 if text[i] == "," else 0.16
				shown = i + 1
				break

	## Each row fits the longest answer.
	func choice_rect(i: int) -> Rect2:
		var y := size.y - 190.0 - 40.0 - choices.size() * 50.0 + i * 50.0
		return Rect2(size.x * 0.46, y, choice_width() + 34.0, 42.0)

	func choice_width() -> float:
		var w := 300.0
		for c: Dictionary in choices:
			w = maxf(w, font.get_string_size(c["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x)
		return w

	func done() -> bool:
		return shown >= text.length()

	func _draw() -> void:
		var s := size
		var e := 1.0 - pow(1.0 - enter, 3.0)
		var y := s.y - 190.0 * e
		for i: int in [1 - front, front]:
			var tex: Texture2D = faces[i]["tex"]
			var a: float = faces[i]["a"]
			if tex == null or a <= 0.0:
				continue
			var ease_a := 1.0 - pow(1.0 - a, 3.0)
			var ph := 560.0
			var pw := ph * tex.get_width() / tex.get_height()
			# A small nod while the words are arriving.
			var nod := sin(t * 11.0) * 2.5 if i == front and not done() and hold <= 0.0 else 0.0
			draw_texture_rect(tex, Rect2(14 - (1.0 - ease_a) * 170.0, s.y - ph + 6 + nod, pw, ph), false, Color(1, 1, 1, ease_a))
		var x0 := s.x * 0.13 + (1.0 - slip) * (1.0 - slip) * 26.0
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
			var first := choice_rect(0).position
			var wide := choice_width()
			var hy := first.y + choice_slide * 50.0
			for i in choices.size():
				var p := first + Vector2(14.0 if i == choice else 0.0, i * 50.0)
				if i != choice:
					draw_colored_polygon(PackedVector2Array([p + Vector2(-14, 0), p + Vector2(wide + 30, -4), p + Vector2(wide + 20, 36), p + Vector2(-6, 34)]), Color(0.04, 0.035, 0.07, 0.9))
			draw_colored_polygon(PackedVector2Array([Vector2(first.x - 30, hy - 4), Vector2(first.x + wide + 62, hy - 12), Vector2(first.x + wide + 48, hy + 40), Vector2(first.x - 16, hy + 38)]), accent)
			for i in choices.size():
				var p := first + Vector2(14.0 if i == choice else 0.0, i * 50.0)
				draw_string(font, p + Vector2(10, 27), choices[i]["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color("0b0912") if i == choice else Color.WHITE)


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
	_panel.hold = 0.0
	_panel.slip = 0.0
	_panel.choice_slide = 0.0
	_panel.choices = l.get("choices", [])
	_panel.choice = 0
	_show_speaker("ovi" if who == "masked" else who, l.get("mood", "auto"))


## Name shown on the current line.
func voice() -> String:
	return _panel.speaker


func typing() -> bool:
	return not _panel.done() and _panel.hold <= 0.0


## Two small stages take turns, so the speaker who leaves stays alive until gone.
func _show_speaker(who: String, mood: String) -> void:
	if _skipping:
		return
	if who == _who:
		if who != "" and not _stages.is_empty() and _stages[_panel.front].who == StringName(who):
			_stages[_panel.front].speak(StringName(who), mood)
		return
	_who = who
	if who == on_camera:
		who = "narrator"
	_panel.front = 1 - _panel.front
	var face: Dictionary = _panel.faces[_panel.front]
	face["a"] = 0.0
	if not SpeakerStage.has_model(StringName(who)):
		face["tex"] = Assets.splash(StringName(who), &"portrait") if who != "narrator" else null
		return
	while _stages.size() < 2:
		var s := SpeakerStage.new()
		add_child(s)
		s.rest()
		_stages.append(s)
	_stages[_panel.front].speak(StringName(who), mood)
	face["tex"] = _stages[_panel.front].get_texture()


func _process(_delta: float) -> void:
	for i in _stages.size():
		if i != _panel.front and _panel.faces[i]["a"] <= 0.0 and _stages[i].process_mode != PROCESS_MODE_DISABLED:
			_stages[i].rest()


func _close() -> void:
	set_process_unhandled_input(false)
	remove_from_group("world_modal")
	if _old_bgm != &"":
		Audio.play_bgm(_old_bgm)
	_panel.leaving = true
	_panel.choices = []
	create_tween().tween_callback(queue_free).set_delay(0.22)
	finished.emit(scene_id)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_mouse(event)
		return
	if WorldBridge.is_cancel(event):
		# Skip: still honours flags, and stops at the next choice.
		get_viewport().set_input_as_handled()
		if _panel.choices.is_empty():
			_skipping = true
			_next()
			while is_processing_unhandled_input() and _panel.choices.is_empty():
				_next()
			_skipping = false
			_panel.shown = _panel.text.length()
			if is_processing_unhandled_input():
				var l: Dictionary = lines[index]
				var who: String = l.get("who", "narrator")
				_show_speaker("ovi" if who == "masked" else who, l.get("mood", "auto"))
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


## Click to read on, or click an answer.
func _mouse(event: InputEventMouse) -> void:
	var on_choice := -1
	if not _panel.choices.is_empty() and _panel.done():
		var p := (_panel.make_input_local(event) as InputEventMouse).position
		for i in _panel.choices.size():
			if _panel.choice_rect(i).has_point(p):
				on_choice = i
		if on_choice >= 0 and on_choice != _panel.choice:
			_panel.choice = on_choice
			Audio.play_sfx(&"ui_move")
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		if on_choice >= 0 or _panel.choices.is_empty() or not _panel.done():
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
