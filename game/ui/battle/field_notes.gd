class_name FieldNotes
extends Control
## Everything the party has worked out about whoever is in this fight: known
## weaknesses, resistances and blocks, and how a boss's puzzle works. Anything
## not yet seen stays a question mark.

signal shown(unit: BattleUnit)
signal closed

const GROUPS := [
	["WEAK TO", [&"weak"]], ["RESISTS", [&"resist"]], ["BLOCKS", [&"null", &"drain", &"repel"]],
	["NORMAL", [&"normal"]], ["NOT TRIED", [&"unknown"]],
]
const TYPES: Array[StringName] = [&"fire", &"ice", &"wind", &"volt", &"light", &"dark", &"sword", &"lance", &"axe", &"gauntlet", &"magic"]
const LEFT := 800.0
const WIDE := 1010.0

var engine: BattleEngine
var active := false
var index := 0
var _units: Array[BattleUnit] = []
var _open := 0.0
var _swap := 0.0
var _way := 1.0
var _time := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	hide()


func open(p_engine: BattleEngine, start: BattleUnit = null) -> void:
	engine = p_engine
	_units = engine.living(engine.enemies) + engine.living(engine.party)
	index = maxi(0, _units.find(start))
	active = true
	_open = 0.0
	_swap = 0.0
	show()
	shown.emit(_units[index])


func close() -> void:
	active = false
	closed.emit()


func handle(event: InputEvent) -> bool:
	if not active:
		return false
	if event.is_action_pressed(&"battle_analyze") or UiInput.pressed(event, "cancel", false) \
			or UiInput.pressed(event, "confirm", false) or UiInput.clicked(event, MOUSE_BUTTON_RIGHT):
		close()
	elif UiInput.pressed(event, "left") or UiInput.pressed(event, "prev") or UiInput.clicked(event, MOUSE_BUTTON_WHEEL_UP):
		_turn(-1)
	elif UiInput.pressed(event, "right") or UiInput.pressed(event, "next") or UiInput.clicked(event, MOUSE_BUTTON_WHEEL_DOWN):
		_turn(1)
	elif UiInput.clicked(event):
		var tab := _tab_at(UiInput.at(self, event))
		if tab < 0:
			close()
		elif tab != index:
			_way = signf(tab - index)
			index = tab
			_swap = 0.0
			shown.emit(_units[index])
	# Nothing behind the notes should react while they are open.
	return true


func _turn(by: int) -> void:
	if _units.size() < 2:
		return
	_way = by
	index = wrapi(index + by, 0, _units.size())
	_swap = 0.0
	Audio.play_sfx(&"ui_page")
	shown.emit(_units[index])


func _process(delta: float) -> void:
	if not visible:
		return
	delta = UiKit.real(delta)
	_time += delta
	_open = UiKit.damp(_open, 1.0 if active else 0.0, 13.0, delta)
	_swap = UiKit.damp(_swap, 1.0, 10.0, delta)
	if not active and _open < 0.02:
		hide()
	queue_redraw()


## What the player knows about one type, or "unknown". Heroes know themselves.
static func known(u: BattleUnit, type: StringName) -> StringName:
	return u.reaction_to(type) if u.is_party or u.known.has(type) else &"unknown"


func _tab_rect(i: int) -> Rect2:
	var x := LEFT + 250.0
	for k in i:
		x += UiKit.text_width(_units[k].name, 24) + 46.0
	return Rect2(x, 46, UiKit.text_width(_units[i].name, 24) + 38.0, 40)


func _tab_at(p: Vector2) -> int:
	for i in _units.size():
		if _tab_rect(i).has_point(p):
			return i
	return -1


func _draw() -> void:
	if _units.is_empty():
		return
	var u := _units[index]
	var hue: Color = u.color if u.is_party else UiKit.ALERT
	var slide := (1.0 - _open) * 1300.0
	# The torn sheet, with the accent edge showing behind it.
	var edge := LEFT + slide
	UiKit.shard(self, Vector2(edge - 34, -10), Vector2(size.x, size.y + 20), Color(hue, 0.95), UiKit.LEAN * 0.6)
	UiKit.shard(self, Vector2(edge, -10), Vector2(size.x, size.y + 20), Color(UiKit.INK, 0.96), UiKit.LEAN * 0.6)
	draw_set_transform(Vector2(slide, 0))
	for i in _units.size():
		var r := _tab_rect(i)
		var on := i == index
		UiKit.shard(self, r.position, r.size, (_units[i].color if _units[i].is_party else UiKit.ALERT) if on else UiKit.INK_SOFT)
		UiKit.text(self, r.position + Vector2(r.size.x * 0.5 + 5, 29), _units[i].name, 24, UiKit.INK if on else UiKit.ASH, 1)
	# The page itself slides in from the side it was turned from.
	draw_set_transform(Vector2(slide + (1.0 - _swap) * 90.0 * _way, 0))
	var a := _swap
	var x := LEFT + 196.0
	UiKit.text(self, Vector2(x + 6, 196), u.name, 92, Color(hue, a))
	UiKit.text(self, Vector2(x, 190), u.name, 92, Color(UiKit.PAPER, a))
	var line := "LV %d   HP %d%%   " % [u.level, ceili(100.0 * u.hp / u.max_hp)]
	line += " / ".join(u.types.map(func(t: StringName) -> String: return String(t).to_upper()))
	UiKit.text(self, Vector2(x, 236), line, 28, Color(UiKit.ASH, a))
	var y := _draw_groups(u, Vector2(x - 8, 268), a)
	y = _draw_right_now(u, Vector2(x - 12, y + 12), a)
	if engine.gimmick and engine.gimmick.boss == u:
		_draw_puzzle(Vector2(x - 26, y + 16), hue, a)
	elif not u.is_party:
		_paragraph(Vector2(x - 26, y + 50), Db.enemy(u.def_id).description, 28, Color(UiKit.ASH, a))
	draw_set_transform(Vector2(slide, 0))
	UiKit.text(self, Vector2(LEFT + 60, size.y - 34), "%s  close     < >  turn the page" % Controls.label(&"battle_analyze"), 24, UiKit.ASH)
	draw_set_transform(Vector2.ZERO)


func _draw_groups(u: BattleUnit, at: Vector2, a: float) -> float:
	var y := at.y
	var row := 0
	for g: Array in GROUPS:
		var members := TYPES.filter(func(t: StringName) -> bool: return known(u, t) in g[1])
		if members.is_empty():
			continue
		var late := clampf(a * 1.6 - row * 0.12, 0.0, 1.0)
		var weak: bool = g[0] == "WEAK TO"
		var px := at.x - (y - at.y) * UiKit.LEAN * 0.6
		UiKit.text(self, Vector2(px, y + 37), g[0], 28, Color(UiKit.ALERT if weak else UiKit.PAPER, late))
		px += 150.0
		for t: StringName in members:
			var react := known(u, t)
			var tip := String(t).capitalize() if react not in [&"drain", &"repel"] else "%s (%ss)" % [String(t).capitalize(), react]
			var w := UiKit.text_width(tip, 22) + 66.0
			if px + w > LEFT + WIDE + 60.0:
				px = at.x + 150.0 - (y - at.y) * UiKit.LEAN * 0.6
				y += 52.0
			var back := UiKit.ALERT if weak else (UiKit.PAPER if react in [&"null", &"drain", &"repel"] else UiKit.INK_SOFT)
			var ink := UiKit.INK if react in [&"null", &"drain", &"repel"] else (UiKit.ASH if react == &"unknown" else UiKit.PAPER)
			UiKit.shard(self, Vector2(px + (1.0 - late) * 40.0, y), Vector2(w, 46), Color(back, late), UiKit.LEAN, 10)
			UiKit.glyph(self, Vector2(px + 32 + (1.0 - late) * 40.0, y + 23), 12, String(t), Color(ink, late))
			UiKit.text(self, Vector2(px + 53 + (1.0 - late) * 40.0, y + 32), tip, 22, Color(ink, late))
			px += w + 8.0
		y += 56.0
		row += 1
	return y


## Buffs, ailments and stance that will change the next hit.
func _draw_right_now(u: BattleUnit, at: Vector2, a: float) -> float:
	var now: Array[String] = []
	for stat: StringName in u.stages:
		if u.stages[stat] != 0:
			now.append("%s %s for %d" % [String(stat).capitalize(), "up" if u.stages[stat] > 0 else "down", u.stage_turns[stat]])
	if u.ailment:
		now.append("%s for %d" % [String(u.ailment).capitalize(), u.ailment_turns])
	if u.airborne:
		now.append("Airborne, weak to shots")
	if u.guarding:
		now.append("Defending")
	if now.is_empty():
		return at.y
	UiKit.text(self, at + Vector2(0, 30), "NOW", 28, Color(UiKit.PAPER, a))
	UiKit.text(self, at + Vector2(150, 30), "   ".join(now), 26, Color(UiKit.HEAL, a))
	return at.y + 44.0


func _draw_puzzle(at: Vector2, hue: Color, a: float) -> void:
	var g := engine.gimmick
	var y := at.y
	UiKit.text(self, Vector2(at.x, y + 44), "HOW IT FIGHTS", 44, Color(hue, a))
	y += 62.0
	y = _paragraph(Vector2(at.x, y + 26), g.clue(), 28, Color(UiKit.PAPER, a)) + 14.0
	var notes := g.notes()
	for id: StringName in notes:
		var have := g.knows(id)
		at.x -= 56.0 * UiKit.LEAN * 0.6
		UiKit.shard(self, Vector2(at.x, y), Vector2(38, 38), Color(hue if have else UiKit.INK_SOFT, a))
		UiKit.text(self, Vector2(at.x + 24, y + 29), "!" if have else "?", 28, Color(UiKit.INK if have else UiKit.ASH, a), 1)
		y = _paragraph(Vector2(at.x + 62, y + 29), notes[id] if have else "Something you have not seen yet.", 26, Color(UiKit.PAPER if have else UiKit.ASH, a)) + 16.0


## Wraps to the sheet. Returns the y below the last line.
func _paragraph(at: Vector2, words: String, px: int, color: Color) -> float:
	var room := LEFT + WIDE - at.x
	var line := ""
	for w in words.split(" "):
		if UiKit.text_width(line + w, px) > room:
			UiKit.text(self, at, line, px, color)
			at.y += px * 1.3
			line = ""
		line += w + " "
	UiKit.text(self, at, line, px, color)
	return at.y + px * 0.4
