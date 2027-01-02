class_name TravelConfirm
extends CanvasLayer
## "Travel to Ochre?" slip. Calls `yes` or `no` and removes itself.

const SIZE := Vector2(560, 218)
const BUTTON := Vector2(196, 54)

var place: StringName
var yes: Callable
var no: Callable
var _panel: Panel_


class Panel_:
	extends Control
	var place: StringName
	var sel := 0
	var t := 0.0
	var shown := 0.0
	var closing := false
	var glide := 0.0
	var heroes: Array[Texture2D] = []

	func origin() -> Vector2:
		return Vector2(size.x * 0.5 - SIZE.x * 0.5, size.y - SIZE.y - 54.0)

	func button(i: int) -> Rect2:
		return Rect2(origin() + Vector2(44 + i * 226, 138), BUTTON)

	func _process(delta: float) -> void:
		t += delta
		shown = move_toward(shown, 0.0 if closing else 1.0, delta * (9.0 if closing else 5.0))
		glide = UiKit.damp(glide, sel, 22.0, delta)
		queue_redraw()

	func _draw() -> void:
		var e := 1.0 - pow(1.0 - shown, 3.0)
		var accent := WorldData.accent(place)
		var o := origin() + Vector2(0, (1.0 - e) * 260.0)
		UiKit.shard(self, o + Vector2(-26, -14), SIZE + Vector2(20, 22), accent, 0.12, 20.0)
		UiKit.shard(self, o + Vector2(-14, -6), SIZE + Vector2(0, 8), UiKit.INK, 0.12, 20.0)
		UiKit.text(self, o + Vector2(44, 42), "Fast travel to", 20, UiKit.ASH)
		UiKit.text(self, o + Vector2(45, 89), Db.location(place).name, 46, accent)
		UiKit.text(self, o + Vector2(42, 86), Db.location(place).name, 46, Color.WHITE)
		UiKit.text(self, o + Vector2(44, 118), WorldData.PLACES[place]["tag"], 17, UiKit.PAPER)
		for i in heroes.size():
			var fr := 8 + int(t * 14.0 + i * 1.7) % 6
			var at := o + Vector2(SIZE.x - 88 - i * 52, 10)
			draw_texture_rect_region(heroes[i], Rect2(at, Vector2(72, 96)), Rect2(fr * 24, 64, 24, 32))
		var b := button(0).position + Vector2(glide * 226.0, (1.0 - e) * 260.0)
		UiKit.shard(self, b + Vector2(5, 6), BUTTON, Color(1, 1, 1, 0.9))
		UiKit.shard(self, b, BUTTON, accent)
		for i in 2:
			var r := button(i)
			var on := i == sel
			var at := r.position + Vector2(BUTTON.x * 0.5 + 6, 36 + (1.0 - e) * 260.0)
			if not on:
				UiKit.shard(self, r.position + Vector2(0, (1.0 - e) * 260.0), BUTTON, UiKit.INK_SOFT)
			UiKit.text(self, at, ["Let's go", "Not yet"][i], 25, UiKit.INK if on else Color.WHITE, 1)


static func ask(parent: Node, p: StringName, on_yes: Callable, on_no := Callable()) -> TravelConfirm:
	var c := TravelConfirm.new()
	c.place = p
	c.yes = on_yes
	c.no = on_no
	parent.add_child(c)
	return c


func _ready() -> void:
	layer = 40
	add_to_group("world_modal")
	_panel = Panel_.new()
	_panel.place = place
	_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	for id in WorldBridge.walkers():
		var path := "res://assets/environments/worldmap/%s.png" % id
		if ResourceLoader.exists(path):
			_panel.heroes.append(load(path))
	add_child(_panel)
	Audio.play_sfx(&"ui_open")


func _input(event: InputEvent) -> void:
	if _panel.closing:
		return
	if event is InputEventMouse:
		var p := (_panel.make_input_local(event) as InputEventMouse).position
		for i in 2:
			if _panel.button(i).grow(8).has_point(p):
				_select(i)
				if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
					answer(i == 0)
		if event is InputEventMouseButton:
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"move_left"):
		_select(0)
	elif event.is_action_pressed(&"ui_right") or event.is_action_pressed(&"move_right"):
		_select(1)
	elif WorldBridge.is_cancel(event):
		answer(false)
	elif WorldBridge.is_confirm(event):
		answer(_panel.sel == 0)
	else:
		return
	if is_inside_tree():
		get_viewport().set_input_as_handled()


func _select(i: int) -> void:
	if i != _panel.sel:
		_panel.sel = i
		Audio.play_sfx(&"ui_move")


func answer(go: bool) -> void:
	if _panel.closing:
		return
	_panel.closing = true
	remove_from_group("world_modal")
	Audio.play_sfx(&"ui_confirm" if go else &"ui_cancel")
	create_tween().tween_callback(queue_free).set_delay(0.16)
	var c := yes if go else no
	if c.is_valid():
		c.call()
