class_name ResultScreen
extends Control
## What you won, over the finisher. Counts up, and one press finishes the count.

signal done

var result: EncounterResult
var accent := UiKit.PAPER
var _t := 0.0
var _open := 0.0
var _rows: Array[Dictionary] = []
var _closing := false


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	hide()


func open(p_result: EncounterResult, color: Color) -> void:
	result = p_result
	accent = color
	for entry: Dictionary in result.level_report:
		if entry.id not in GameState.active:
			continue
		var m := GameState.member(entry.id)
		_rows.append({"id": entry.id, "name": m.def().name.get_slice(" ", 0), "color": m.def().color,
			"xp": entry.xp, "old": entry.old_level, "new": entry.new_level, "skills": entry.skills,
			"ratio": float(m.xp) / Formulas.xp_to_next(m.level), "face": Assets.splash(entry.id, &"face")})
	show()


func handle(event: InputEvent) -> bool:
	if not visible or _closing:
		return false
	if UiInput.pressed(event, "confirm", false) or event.is_action_pressed(&"skip_animation") or UiInput.clicked(event):
		if _t < 1.5:
			_t = 1.5
		else:
			_closing = true
			done.emit()
		return true
	return false


func _process(delta: float) -> void:
	if not visible:
		return
	delta = UiKit.real(delta)
	_t += delta
	_open = UiKit.damp(_open, 1.0, 9.0, delta)
	queue_redraw()


func _draw() -> void:
	if result == null:
		return
	var x := 110.0 - (1.0 - _open) * 900.0
	var count := clampf(_t / 1.2, 0.0, 1.0)
	UiKit.rot(self, Vector2(x, 250), -0.05)
	UiKit.text(self, Vector2(9, 9), "VICTORY", 190, accent)
	UiKit.text(self, Vector2.ZERO, "VICTORY", 190, UiKit.PAPER, 0, 18)
	UiKit.rot_end(self)
	var line := "%d XP   %d CREDITS" % [roundi(result.xp * count), roundi(result.money * count)]
	UiKit.shard(self, Vector2(x, 300), Vector2(620, 62), accent)
	UiKit.text(self, Vector2(x + 44, 347), line, 44, UiKit.INK)
	var y := 392.0
	for i in _rows.size():
		_draw_row(_rows[i], Vector2(x - i * 24.0 + 40.0, y), count, clampf(_open * 1.6 - i * 0.14, 0.0, 1.0))
		y += 98.0
	if not result.items.is_empty():
		var names: Array[String] = []
		for id: StringName in result.items:
			names.append("%s ×%d" % [_item_name(id), result.items[id]])
		var text := "  ·  ".join(names)
		UiKit.shard(self, Vector2(x - 70, y + 6), Vector2(UiKit.text_width(text, 30) + 90, 50), UiKit.PAPER)
		UiKit.text(self, Vector2(x - 24, y + 42), text, 30, UiKit.INK)
	if _t > 1.5:
		var blink := 0.8 + 0.2 * sin(_t * 5.0)
		UiKit.text(self, Vector2(x - 20, size.y - 60), "Continue", 34, Color(UiKit.PAPER, blink), 0, 8)


func _item_name(id: StringName) -> String:
	for table: StringName in [&"items", &"weapons", &"gear"]:
		if Db.has_def(table, id):
			return Db.tables[table][id].name
	return String(id)


func _draw_row(r: Dictionary, pos: Vector2, count: float, late: float) -> void:
	pos.x -= (1.0 - late) * 300.0
	UiKit.shard(self, pos, Vector2(640, 84), Color(UiKit.INK, 0.94 * late), UiKit.LEAN, 16)
	UiKit.shard(self, pos, Vector2(8, 84), r.color)
	if r.face:
		draw_texture_rect(r.face, Rect2(pos + Vector2(26, -6), Vector2(90, 90)), false)
	var up: bool = r.new > r.old and count >= 1.0
	UiKit.text(self, pos + Vector2(130, 40), r.name, 32, UiKit.PAPER)
	UiKit.text(self, pos + Vector2(620, 42), "LV %d" % (r.new if up else r.old), 34, r.color if up else UiKit.PAPER, 2)
	var ratio: float = r.ratio * count if r.new == r.old else (r.ratio if up else count)
	UiKit.bar(self, pos + Vector2(126, 58), Vector2(470, 8), ratio, 0.0, r.color)
	if up:
		UiKit.shard(self, pos + Vector2(310, 8), Vector2(170, 36), r.color)
		UiKit.text(self, pos + Vector2(399, 36), "LEVEL UP", 28, UiKit.INK, 1)
		if not r.skills.is_empty():
			var learned := "New: " + ", ".join(r.skills.map(func(s: StringName) -> String: return Db.skill(s).name))
			UiKit.shard(self, pos + Vector2(672, 18), Vector2(UiKit.text_width(learned, 28) + 56, 46), UiKit.PAPER)
			UiKit.text(self, pos + Vector2(704, 51), learned, 28, UiKit.INK)
	else:
		UiKit.text(self, pos + Vector2(500, 40), "+%d" % roundi(r.xp * count), 26, UiKit.ASH, 2)
