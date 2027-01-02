class_name CombatRoster
extends CanvasLayer
## Character picker for the test arena. Offers every playable character, including ones who have
## not joined yet. The party is put back as it was when the arena is left.

signal picked(id: StringName)

## Party before the first pick, as {order, guests}. Empty while nothing was changed.
static var _before := {}

var ids: Array[StringName] = []
var selected := 0

var _canvas: Control
var _open := 0.0
var _closing := false
var _focus: Array[float] = []
var _art := {}


func _init() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	ids.assign(Db.ids(&"characters"))


func _ready() -> void:
	selected = maxi(ids.find(GameState.leader_id()), 0)
	for id in ids:
		_focus.append(0.0)
		var path := "res://assets/splash/%s/portrait.png" % id
		if ResourceLoader.exists(path):
			_art[id] = load(path)
	_canvas = Control.new()
	_canvas.draw.connect(_draw_cards)
	_canvas.gui_input.connect(_on_mouse)
	add_child(_canvas)
	UiKit.fit(_canvas)
	get_viewport().size_changed.connect(func() -> void: UiKit.fit(_canvas))
	get_tree().paused = true
	Menus.locked = true
	Audio.play_sfx(&"ui_open")


func _exit_tree() -> void:
	if not _closing:
		_release()


func _release() -> void:
	_closing = true
	get_tree().paused = false
	Menus.locked = false


func choose(index: int) -> void:
	if _closing:
		return
	selected = index
	Audio.play_sfx(&"ui_confirm")
	put_in_front(ids[index])
	picked.emit(ids[index])
	_release()


func cancel() -> void:
	if not _closing:
		Audio.play_sfx(&"ui_cancel")
		_release()


## Makes a character the field leader. Someone on the bench takes the last party place.
static func put_in_front(id: StringName) -> void:
	if _before.is_empty():
		_before = {"order": GameState.active.duplicate(), "guests": [], "guest": GameState.get(&"guest"), "someone": GameState.members.values()[0]}
	if GameState.member(id) == null:
		GameState.members[id] = PartyMember.create(id, GameState.party_level())
		_before.guests.append(id)
	if not GameState.member(id).is_alive():
		GameState.member(id).restore()
	if id not in GameState.active:
		if GameState.active.size() >= Rules.PARTY_SIZE:
			GameState.active.pop_back()
		GameState.active.append(id)
	if GameState.get(&"guest") == id:
		GameState.set(&"guest", &"")
	GameState.set_leader(id)


static func restore_party() -> void:
	# A new or loaded game has other members, and its party must be left alone.
	if not _before.is_empty() and _before.someone in GameState.members.values():
		GameState.active.assign(_before.order)
		GameState.set(&"guest", _before.guest)
		for id: StringName in _before.guests:
			GameState.members.erase(id)
		Events.party_changed.emit()
	_before = {}


# --- Input -------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if _closing:
		return
	var step := 0
	if event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"move_left"):
		step = -1
	elif event.is_action_pressed(&"ui_right") or event.is_action_pressed(&"move_right"):
		step = 1
	elif event.is_action_pressed(&"ui_accept"):
		choose(selected)
	elif event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"map"):
		cancel()
	else:
		return
	if step:
		_select(posmod(selected + step, ids.size()))
	get_viewport().set_input_as_handled()


func _select(index: int) -> void:
	if index != selected:
		selected = index
		Audio.play_sfx(&"ui_move")


func _on_mouse(event: InputEvent) -> void:
	if not event is InputEventMouse:
		return
	for i in ids.size():
		if _card(i).has_point((event as InputEventMouse).position):
			_select(i)
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				choose(i)
			return


# --- Drawing -----------------------------------------------------------------

func _process(delta: float) -> void:
	var real := UiKit.real(delta)
	_open = UiKit.damp(_open, 0.0 if _closing else 1.0, 16.0 if _closing else 9.0, real)
	for i in ids.size():
		_focus[i] = UiKit.damp(_focus[i], 1.0 if i == selected else 0.0, 13.0, real)
	if _closing and _open < 0.02:
		queue_free()
	_canvas.queue_redraw()


## Upright box of a card at rest. The picture leans out of it on both sides.
func _card(i: int) -> Rect2:
	var gap := 26.0
	var wide := minf(330.0, (_canvas.size.x - 320.0) / ids.size() - gap)
	var left := (_canvas.size.x - (wide + gap) * ids.size() + gap) * 0.5 - 70.0
	return Rect2(left + i * (wide + gap), 250.0, wide, 600.0)


func _draw_cards() -> void:
	var size := _canvas.size
	_canvas.draw_rect(Rect2(Vector2.ZERO, size), Color(UiKit.INK, 0.82 * _open))
	var slide := (1.0 - _open) * -500.0
	UiKit.shard(_canvas, Vector2(-60 + slide, 84), Vector2(820, 92), UiKit.ALERT)
	UiKit.text(_canvas, Vector2(90 + slide, 152), "Choose a character", 60, UiKit.PAPER)
	for i in ids.size():
		_draw_card(i)
	var hint := "%s / %s  Move     %s  Choose     %s  Back" % (
		["D-Left", "D-Right", "A", "B"] if Controls.using_gamepad else ["A", "D", "Enter", "Esc"])
	UiKit.text(_canvas, Vector2(size.x * 0.5, size.y - 60), hint, 28, Color(UiKit.PAPER, _open), 1)


func _draw_card(i: int) -> void:
	var def := Db.character(ids[i])
	var focus := _focus[i]
	var box := _card(i)
	# Cards arrive one after another.
	var arrive := clampf(_open * (1.0 + ids.size() * 0.18) - i * 0.18, 0.0, 1.0)
	box.position.y += (1.0 - arrive) * 420.0 - focus * 34.0
	var fade := arrive * _open
	var color: Color = def.color
	UiKit.shard(_canvas, box.position + Vector2(-12, 12), box.size, Color(color, fade * (0.35 + 0.65 * focus)))
	var frame := UiKit.shard_points(box.position, box.size)
	_canvas.draw_colored_polygon(frame, Color(UiKit.INK_SOFT.lerp(color, 0.22 * focus), fade))
	if _art.has(ids[i]):
		var art: Texture2D = _art[ids[i]]
		# Show head and chest, a little closer on the chosen card.
		var high := lerpf(0.66, 0.6, focus)
		var wide := high * art.get_height() * (box.size.x + box.size.y * UiKit.LEAN) / box.size.y / art.get_width()
		var uv := PackedVector2Array()
		for point in frame:
			uv.append(Vector2(0.5 + (((point.x - box.position.x) / (box.size.x + box.size.y * UiKit.LEAN)) - 0.5) * wide,
				0.02 + (point.y - box.position.y) / box.size.y * high))
		_canvas.draw_colored_polygon(frame, Color(Color(0.5, 0.5, 0.58).lerp(Color.WHITE, focus), fade), uv, art)
	var foot := box.position + Vector2(-16, box.size.y - 96)
	UiKit.shard(_canvas, foot, Vector2(box.size.x, 92), Color(UiKit.INK, 0.9 * fade))
	UiKit.text(_canvas, foot + Vector2(34, 42), def.name, 34, Color(UiKit.PAPER, fade))
	var weapons := PackedStringArray(def.weapon_types.map(func(t: Variant) -> String: return String(t).capitalize()))
	UiKit.text(_canvas, foot + Vector2(24, 78), " / ".join(weapons), 26, Color(color.lightened(0.2), fade))
