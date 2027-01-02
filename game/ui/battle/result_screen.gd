class_name ResultScreen
extends Control
## What you won, over the finisher. Counts up, and one press finishes the count.

signal done

const WORD := "VICTORY"
## Seconds the numbers take to count up.
const COUNT := 1.2

var result: EncounterResult
var accent := UiKit.PAPER
var _t := 0.0
var _open := 0.0
var _rows: Array[Dictionary] = []
var _closing := false
## Seconds since the level-ups landed; negative until the count is done.
var _up_t := -1.0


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
		if _t < COUNT:
			_t = COUNT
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
	if _up_t >= 0.0:
		_up_t += delta
	elif _t >= COUNT:
		_up_t = 0.0
		if _rows.any(func(r: Dictionary) -> bool: return r.new > r.old):
			Audio.play_sfx(&"level_up")
	_open = UiKit.damp(_open, 1.0, 9.0, delta)
	queue_redraw()


func _draw() -> void:
	if result == null:
		return
	var x := 110.0 - (1.0 - _open) * 900.0
	var count := clampf(_t / COUNT, 0.0, 1.0)
	# The letters are stamped down one after another.
	var at := 0.0
	for i in WORD.length():
		var land := exp(-maxf(0.0, _t - 0.06 * i) * 15.0)
		var ink := clampf((_t - 0.06 * i) * 12.0, 0.0, 1.0)
		var bob := sin(_t * 2.2 - i * 0.55) * 3.0 * (1.0 - land)
		UiKit.rot(self, Vector2(x + at - land * 30.0, 250 - at * 0.05 + bob - land * 40.0), -0.05 - land * 0.25, Vector2.ONE * (1.0 + land * 0.7))
		UiKit.text(self, Vector2(9, 9), WORD[i], 190, Color(accent, ink), 0, 0)
		UiKit.text(self, Vector2.ZERO, WORD[i], 190, Color(UiKit.PAPER, ink), 0, 18, Color(UiKit.INK, ink))
		UiKit.rot_end(self)
		at += UiKit.text_width(WORD[i], 190)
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
		# The tag slams on, and a flash of the hero's colour runs along the plate.
		var slam := exp(-maxf(0.0, _up_t) * 13.0)
		var sweep := clampf(_up_t / 0.35, 0.0, 1.0)
		if sweep < 1.0:
			UiKit.shard(self, pos + Vector2(540.0 * sweep, 0), Vector2(100, 84), Color(r.color, 0.8 * (1.0 - sweep)))
		UiKit.rot(self, pos + Vector2(399, 26), -slam * 0.2, Vector2.ONE * (1.0 + slam * 0.9))
		UiKit.shard(self, Vector2(-89, -18), Vector2(170, 36), r.color)
		UiKit.text(self, Vector2(0, 10), "LEVEL UP", 28, UiKit.INK, 1)
		UiKit.rot_end(self)
		if not r.skills.is_empty():
			var learned := "New: " + ", ".join(r.skills.map(func(s: StringName) -> String: return Db.skill(s).name))
			var out := 1.0 - exp(-maxf(0.0, _up_t - 0.25) * 11.0)
			pos.x -= (1.0 - out) * 90.0
			UiKit.shard(self, pos + Vector2(672, 18), Vector2(UiKit.text_width(learned, 28) + 56, 46), Color(UiKit.PAPER, out))
			UiKit.text(self, pos + Vector2(704, 51), learned, 28, Color(UiKit.INK, out))
	else:
		UiKit.text(self, pos + Vector2(500, 40), "+%d" % roundi(r.xp * count), 26, UiKit.ASH, 2)
