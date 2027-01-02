class_name CommandMenu
extends Control
## Attack, Skill, Shoot and Defend as shards hanging off one slanted seam, with
## the lesser commands as small tags below. Emits hovered on every move so the
## character can ready the action before it is chosen.

signal hovered(command: String)
signal chosen(command: String)

const MAIN := ["attack", "skill", "shoot", "defend"]
const MINOR := ["item", "pass", "escape"]
const SHARD := Vector2(330, 74)
const STEP := 88.0

var accent := UiKit.PAPER
var index := 0
var disabled := {}
var notes := {}
var active := false
var _slide: Array[float] = []
var _open := 0.0
var _flash := 0.0
var _time := 0.0
var _all: Array = MAIN + MINOR


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_slide.resize(_all.size())
	_slide.fill(0.0)


func open(color: Color, p_disabled := {}, p_notes := {}, start := 0) -> void:
	accent = color
	disabled = p_disabled
	notes = p_notes
	index = start
	_open = 0.0
	_flash = 0.0
	_slide.fill(0.0)
	active = true
	show()
	hovered.emit(_all[index])


## Back from a submenu without replaying the entrance.
func resume() -> void:
	active = true
	show()
	hovered.emit(_all[index])


func close() -> void:
	active = false


func command() -> String:
	return _all[index]


func move(by: int) -> void:
	index = wrapi(index + by, 0, _all.size())
	hovered.emit(_all[index])


func confirm() -> void:
	if disabled.get(_all[index], false):
		return
	_flash = 1.0
	chosen.emit(_all[index])


func handle(event: InputEvent) -> bool:
	if not active:
		return false
	if UiInput.pressed(event, "up"):
		move(-1)
	elif UiInput.pressed(event, "down"):
		move(1)
	elif index >= MAIN.size() and UiInput.pressed(event, "left"):
		index = maxi(MAIN.size(), index - 1)
		hovered.emit(_all[index])
	elif index >= MAIN.size() and UiInput.pressed(event, "right"):
		index = mini(_all.size() - 1, index + 1)
		hovered.emit(_all[index])
	elif UiInput.pressed(event, "confirm", false):
		confirm()
	elif _shortcut(event):
		pass
	elif event is InputEventMouse:
		return _mouse(event)
	else:
		return false
	return true


## One button per command. The first press readies it, the second commits, so a
## stray press never spends a turn.
func _shortcut(event: InputEvent) -> bool:
	for i in _all.size():
		var action := StringName("battle_" + _all[i])
		if InputMap.has_action(action) and event.is_action_pressed(action):
			if index == i:
				confirm()
			else:
				index = i
				hovered.emit(_all[i])
			return true
	return false


## Pointing readies a command, a click commits it.
func _mouse(event: InputEventMouse) -> bool:
	if UiInput.clicked(event, MOUSE_BUTTON_WHEEL_UP):
		move(-1)
		return true
	if UiInput.clicked(event, MOUSE_BUTTON_WHEEL_DOWN):
		move(1)
		return true
	var i := _command_at(UiInput.at(self, event))
	if i < 0:
		return false
	var moved := i != index
	if moved:
		index = i
		hovered.emit(_all[i])
	if UiInput.clicked(event):
		confirm()
		return true
	return moved


func _command_at(p: Vector2) -> int:
	for i in MAIN.size():
		if Rect2(tall_at(i * STEP), i * STEP, SHARD.x + 74.0, SHARD.y).has_point(p):
			return i
	for i in MINOR.size():
		if _minor_rect(i).has_point(p):
			return MAIN.size() + i
	return -1


func _minor_rect(i: int) -> Rect2:
	var x := tall_at(STEP * MAIN.size()) - 4.0
	for k in i:
		x += _minor_width(k) + 12.0
	return Rect2(x, STEP * MAIN.size() + 10.0, _minor_width(i), 40)


func _minor_width(i: int) -> float:
	return UiKit.text_width(MINOR[i].to_upper(), 26) + 40.0


func _process(delta: float) -> void:
	delta = UiKit.real(delta)
	_time += delta
	_open = UiKit.damp(_open, 1.0 if active else 0.0, 14.0, delta)
	_flash = UiKit.damp(_flash, 0.0, 9.0, delta)
	for i in _slide.size():
		_slide[i] = UiKit.damp(_slide[i], 1.0 if i == index else 0.0, 20.0, delta)
	if not active and _open < 0.02:
		hide()
	queue_redraw()


func _draw() -> void:
	if _open < 0.02:
		return
	# The seam: one thin bright line every shard hangs from.
	var tall := STEP * MAIN.size() + 46.0
	var seam := (1.0 - pow(1.0 - _open, 2.0))
	var top := Vector2(tall * UiKit.LEAN - 14.0, -18.0)
	var bottom := Vector2(-22.0, tall - 18.0)
	draw_line(bottom, bottom.lerp(top, seam), accent, 4.0, true)
	for i in MAIN.size():
		_draw_main(i)
	_draw_minor()


func _draw_main(i: int) -> void:
	var on := _slide[i]
	var late := clampf(_open * 1.7 - i * 0.16, 0.0, 1.0)
	var y := i * STEP
	var x := (tall_at(y)) + on * 46.0 - (1.0 - late) * 160.0
	var size := Vector2(SHARD.x + on * 74.0, SHARD.y + on * 12.0)
	var pos := Vector2(x, y - on * 6.0)
	var dim: bool = disabled.get(MAIN[i], false)
	if on > 0.03:
		# The afterimage: the same shard from the other world, never quite aligned.
		var drift := Vector2(13.0 + sin(_time * 3.1) * 3.0, 9.0 + cos(_time * 2.3) * 2.0) * on
		UiKit.shard(self, pos + drift, size, Color(UiKit.PAPER, 0.9 * late), UiKit.LEAN, 20)
	var base := UiKit.INK.lerp(accent if not dim else UiKit.ASH, on)
	base = base.lerp(Color.WHITE, _flash * on)
	UiKit.shard(self, pos, size, Color(base, (0.9 + 0.1 * on) * late), UiKit.LEAN, 20)
	var ink := (UiKit.PAPER if not dim else UiKit.ASH).lerp(UiKit.INK, on)
	var font_size := int(46 + on * 14)
	var base_y := pos.y + size.y * 0.5 + font_size * 0.36
	UiKit.text(self, Vector2(pos.x + 46 + on * 8, base_y), MAIN[i].to_upper(), font_size, Color(ink, late))
	if notes.has(MAIN[i]):
		UiKit.text(self, Vector2(pos.x + size.x - 22, base_y - 2), str(notes[MAIN[i]]), 26, Color(ink, late), 2)


## Where the seam sits at a given height.
func tall_at(y: float) -> float:
	var tall := STEP * MAIN.size() + 46.0
	return lerpf(tall * UiKit.LEAN, 0.0, (y + SHARD.y) / tall)


func _draw_minor() -> void:
	for i in MINOR.size():
		var box := _minor_rect(i)
		var x := box.position.x
		var y := box.position.y
		var w := box.size.x
		var k := MAIN.size() + i
		var on := _slide[k]
		var label: String = MINOR[i].to_upper()
		var dim: bool = disabled.get(MINOR[i], false)
		UiKit.shard(self, Vector2(x, y - on * 5.0), Vector2(w, 40), Color(UiKit.INK.lerp(accent if not dim else UiKit.ASH, on), 0.9 * _open))
		UiKit.text(self, Vector2(x + w * 0.5 + 5, y + 29 - on * 5.0), label, 26, Color((UiKit.ASH if dim else UiKit.PAPER).lerp(UiKit.INK, on), _open), 1)
