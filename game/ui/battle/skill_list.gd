class_name SkillList
extends Control
## Skills or items for the active character. Each row shows the cost and, once
## learned, how the living foes react to it.

signal hovered(skill: BattleSkill)
signal chosen(skill: BattleSkill)
signal cancelled

const ROW := Vector2(560, 56)
const STEP := 64.0
const VISIBLE := 7

var accent := UiKit.PAPER
var user: BattleUnit
var skills: Array[BattleSkill] = []
var reactions := {}
var title := "SKILL"
## id -> count, for items.
var counts := {}
var index := 0
var active := false
var _top := 0
var _open := 0.0
var _slide := {}
var _time := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	hide()


func open(p_user: BattleUnit, p_skills: Array[BattleSkill], p_reactions := {}, p_title := "SKILL", p_counts := {}, start := 0) -> void:
	user = p_user
	accent = user.color
	skills = p_skills
	reactions = p_reactions
	title = p_title
	counts = p_counts
	index = clampi(start, 0, maxi(0, skills.size() - 1))
	_top = clampi(index - VISIBLE + 1, 0, maxi(0, skills.size() - VISIBLE))
	_open = 0.0
	_slide.clear()
	active = true
	show()
	if not skills.is_empty():
		hovered.emit(skills[index])


func resume() -> void:
	active = true
	show()
	hovered.emit(skills[index])


func close() -> void:
	active = false


func move(by: int) -> void:
	if skills.is_empty():
		return
	index = wrapi(index + by, 0, skills.size())
	_top = clampi(_top, maxi(0, index - VISIBLE + 1), index)
	hovered.emit(skills[index])


func confirm() -> void:
	if not skills.is_empty() and user.can_use(skills[index]):
		chosen.emit(skills[index])


func handle(event: InputEvent) -> bool:
	if not active:
		return false
	if UiInput.pressed(event, "up"):
		move(-1)
	elif UiInput.pressed(event, "down"):
		move(1)
	elif UiInput.pressed(event, "confirm", false):
		confirm()
	elif UiInput.pressed(event, "cancel", false) or UiInput.clicked(event, MOUSE_BUTTON_RIGHT):
		active = false
		cancelled.emit()
	elif UiInput.clicked(event, MOUSE_BUTTON_WHEEL_UP):
		move(-1)
	elif UiInput.clicked(event, MOUSE_BUTTON_WHEEL_DOWN):
		move(1)
	elif event is InputEventMouse:
		return _mouse(event)
	else:
		return false
	return true


func _mouse(event: InputEventMouse) -> bool:
	var p := UiInput.at(self, event)
	var k := floori(p.y / STEP)
	if k < 0 or k >= mini(VISIBLE, skills.size() - _top):
		return false
	var left := _seam(k * STEP + ROW.y).x + 20.0
	if p.x < left or p.x > left + ROW.x + 30.0:
		return false
	var moved := _top + k != index
	if moved:
		index = _top + k
		hovered.emit(skills[index])
	if UiInput.clicked(event):
		confirm()
		return true
	return moved


func _process(delta: float) -> void:
	delta = UiKit.real(delta)
	_time += delta
	_open = UiKit.damp(_open, 1.0 if active else 0.0, 16.0, delta)
	for i in skills.size():
		_slide[i] = UiKit.damp(_slide.get(i, 0.0), 1.0 if i == index else 0.0, 22.0, delta)
	if not active and _open < 0.02:
		hide()
	queue_redraw()


func _draw() -> void:
	if user == null or _open < 0.02:
		return
	UiKit.text(self, Vector2(STEP * VISIBLE * UiKit.LEAN + 10 - (1.0 - _open) * 80, -22), title, 64, Color(accent, _open), 0, 10)
	if skills.is_empty():
		UiKit.shard(self, Vector2(90, 0), ROW, Color(UiKit.INK, 0.9 * _open))
		UiKit.text(self, Vector2(130, 40), "Nothing here", 32, Color(UiKit.ASH, _open))
		return
	for k in mini(VISIBLE, skills.size() - _top):
		_draw_row(_top + k, k)
	if skills.size() > VISIBLE:
		var h := STEP * VISIBLE * float(VISIBLE) / skills.size()
		var y := STEP * _top * float(VISIBLE) / skills.size() * 1.0
		draw_line(_seam(y), _seam(y + h), Color(accent, _open), 5.0, true)


func _seam(y: float) -> Vector2:
	return Vector2((STEP * VISIBLE - y) * UiKit.LEAN - 16.0, y)


func _draw_row(i: int, k: int) -> void:
	var s := skills[i]
	var on: float = _slide.get(i, 0.0)
	var late := clampf(_open * 1.8 - k * 0.1, 0.0, 1.0)
	var y := k * STEP
	var pos := Vector2(_seam(y + ROW.y).x + 20.0 + on * 26.0 - (1.0 - late) * 120.0, y)
	var size := Vector2(ROW.x + on * 30.0, ROW.y)
	var ok := user.can_use(s)
	var tint := UiKit.element_color(s, accent)
	if on > 0.03:
		UiKit.shard(self, pos + Vector2(10 + sin(_time * 3.1) * 2.0, 8) * on, size, Color(tint if ok else UiKit.ASH, 0.95 * late), UiKit.LEAN, 14)
	UiKit.shard(self, pos, size, Color(UiKit.INK.lerp(UiKit.PAPER if ok else UiKit.ASH, on), 0.92 * late), UiKit.LEAN, 14)
	var ink := Color((UiKit.PAPER if ok else UiKit.ASH).lerp(UiKit.INK, on), late)
	var chip := Vector2(pos.x + 44, pos.y + size.y * 0.5)
	var chip_color := tint if ok else UiKit.ASH
	if on > 0.5:
		draw_circle(chip, 21, Color(UiKit.INK, late), true, -1, true)
	UiKit.glyph(self, chip, 14, UiKit.skill_glyph(s, user), Color(chip_color, late))
	UiKit.text(self, Vector2(pos.x + 80, pos.y + 40), s.name, 34, ink)
	var react: String = reactions.get(s.id, "")
	if react != "":
		var tag: String = UiKit.AFFINITY_TEXT[react]
		UiKit.text(self, Vector2(pos.x + size.x - 124, pos.y + 37), tag, 24, Color(UiKit.ALERT if react == "weak" else ink, late), 2)
	var cost := "×%d" % counts[s.id] if counts.has(s.id) else s.cost_text(user)
	UiKit.text(self, Vector2(pos.x + size.x - 18, pos.y + 38), cost, 28, ink, 2)
