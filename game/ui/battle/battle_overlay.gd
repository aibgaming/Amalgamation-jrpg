class_name BattleOverlay
extends Control
## Everything that floats over the fight: target tags, damage numbers,
## callouts, the action name and the hint line.

var camera: Camera3D
var hint := ""
var _numbers: Array[Dictionary] = []
var _callouts: Array[Dictionary] = []
var _targets: Array[Dictionary] = []
var _focus := 0.0
var _title := ""
var _title_color := UiKit.PAPER
var _title_t := 9.0
## Shows the field notes prompt.
var help := false
## Hides the boss label behind the field notes.
var quiet := false
## What a boss is up to: see BossGimmick.status().
var boss_status := {}
var _help_open := 0.0
var _status_pop := 0.0
var _shown_status := {}
var _note := ""
var _note_t := 9.0
var _hint_open := 0.0
var _hint_text := ""
var _time := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


## entries: [{unit, node, affinity, accent}]
func set_targets(entries: Array[Dictionary]) -> void:
	_targets = entries
	_focus = 0.0


func number(world: Vector3, text: String, color: Color, big := false, tag := "") -> void:
	# What lands on the same spot at the same moment goes in a column.
	var under := _numbers.filter(func(n: Dictionary) -> bool: return n.t < 0.35 and n.w.distance_to(world) < 0.5).size()
	_numbers.append({"w": world, "text": text, "color": color, "big": big, "tag": tag, "t": 0.0,
		"off": Vector2(randf_range(-46, 46), randf_range(-26, 16) + under * 78.0), "tilt": randf_range(-0.12, 0.05)})


func callout(text: String, color: Color) -> void:
	_callouts.append({"text": text, "color": color, "t": 0.0})
	if _callouts.size() > 2:
		_callouts.pop_front()


func action_title(text: String, color: Color) -> void:
	_title = text
	_title_color = color
	_title_t = 0.0


func _process(delta: float) -> void:
	delta = UiKit.real(delta)
	_time += delta
	_title_t += delta
	_focus = UiKit.damp(_focus, 1.0, 16.0, delta)
	for n in _numbers:
		n.t += delta
	for c in _callouts:
		c.t += delta
	_numbers = _numbers.filter(func(n: Dictionary) -> bool: return n.t < 1.0)
	_callouts = _callouts.filter(func(c: Dictionary) -> bool: return c.t < 0.95)
	if hint != "":
		_hint_text = hint
	_hint_open = UiKit.damp(_hint_open, 1.0 if hint != "" else 0.0, 14.0, delta)
	_help_open = UiKit.damp(_help_open, 1.0 if help else 0.0, 14.0, delta)
	_note_t += delta
	if boss_status != _shown_status:
		_shown_status = boss_status
		_status_pop = 1.0
	_status_pop = UiKit.damp(_status_pop, 0.0, 5.0, delta)
	queue_redraw()


## A discovery, kept for the field notes.
func note(text: String) -> void:
	_note = text
	_note_t = 0.0


func help_rect() -> Rect2:
	return Rect2(28, size.y - 84, UiKit.text_width(_help_text(), 26) + 60, 48)


func _help_text() -> String:
	return "%s  Field notes" % Controls.label(&"battle_analyze")


func _screen(world: Vector3) -> Vector2:
	if camera == null or camera.is_position_behind(world):
		return Vector2(-999, -999)
	# The camera projects in viewport pixels; this control may be scaled.
	return get_global_transform().affine_inverse() * camera.unproject_position(world)


func _draw() -> void:
	for t in _targets:
		_draw_target(t)
	for n in _numbers:
		_draw_number(n)
	for c in _callouts:
		_draw_callout(c)
	_draw_title()
	_draw_status()
	_draw_note()
	if _help_open > 0.02:
		var r := help_rect()
		r.position.x -= (1.0 - _help_open) * 300.0
		UiKit.shard(self, r.position, r.size, Color(UiKit.INK, 0.88 * _help_open))
		UiKit.text(self, r.position + Vector2(32, 34), _help_text(), 26, Color(UiKit.PAPER, _help_open))
	if _hint_open > 0.02:
		var w := UiKit.text_width(_hint_text, 28) + 90
		UiKit.shard(self, Vector2(-40 - (1.0 - _hint_open) * 200, 40), Vector2(w, 46), Color(UiKit.INK, 0.88 * _hint_open))
		UiKit.text(self, Vector2(40 - (1.0 - _hint_open) * 200, 73), _hint_text, 28, Color(UiKit.PAPER, _hint_open))


func _draw_target(t: Dictionary) -> void:
	var node: Node3D = t.node
	if not is_instance_valid(node):
		return
	var u: BattleUnit = t.unit
	var h: float = t.get("height", 1.8)
	var c := _screen(node.global_position + Vector3.UP * h * 0.55)
	var top := _screen(node.global_position + Vector3.UP * h)
	var r := maxf(44.0, absf(top.y - c.y) * 1.05) * lerpf(1.6, 1.0, _focus)
	# Two mismatched brackets that lock together on the target.
	var gap := 0.5 + 0.12 * sin(_time * 4.0)
	for side in 2:
		var a := PI * side + (1.0 - _focus) * 1.2
		var col: Color = UiKit.PAPER if side == 0 else t.accent
		draw_arc(c, r, a + gap, a + PI - gap, 3, UiKit.INK, 15.0)
		draw_arc(c, r, a + gap, a + PI - gap, 3, col, 7.0)
	var pos := c + Vector2(r + 26, -58)
	pos.x = minf(pos.x, size.x - 330)
	UiKit.shard(self, pos, Vector2(290, 74), Color(UiKit.INK, 0.92 * _focus), UiKit.LEAN, 14)
	UiKit.text(self, pos + Vector2(32, 32), u.name, 27, Color(UiKit.PAPER, _focus))
	UiKit.text(self, pos + Vector2(284, 31), "LV %d" % u.level, 19, Color(UiKit.ASH, _focus), 2)
	UiKit.bar(self, pos + Vector2(22, 48), Vector2(250 * _focus, 8), float(u.hp) / u.max_hp, 0.0, t.accent)
	PartyStrip.draw_status(self, u, pos + Vector2(30, -18))
	if not u.known.is_empty() and not u.is_party:
		_draw_known(u, Vector2(minf(pos.x, size.x - 520), pos.y + 132))
	var tag: String = UiKit.AFFINITY_TEXT.get(t.affinity, "")
	if tag != "":
		var weak: bool = t.affinity == "weak"
		var w := UiKit.text_width(tag, 34) + 48
		UiKit.shard(self, pos + Vector2(4, 82), Vector2(w, 42), t.accent if weak else UiKit.PAPER)
		UiKit.text(self, pos + Vector2(4 + w * 0.5 + 5, 115), tag, 34, UiKit.INK, 1)


## Every reaction learned so far, as glyphs under the tag.
func _draw_known(u: BattleUnit, pos: Vector2) -> void:
	var x := pos.x
	for type: StringName in FieldNotes.TYPES:
		if not u.known.has(type):
			continue
		var react := u.reaction_to(type)
		UiKit.shard(self, Vector2(x, pos.y), Vector2(40, 40), {&"weak": UiKit.ALERT, &"normal": UiKit.INK_SOFT}.get(react, UiKit.ASH) as Color)
		UiKit.glyph(self, Vector2(x + 25, pos.y + 20), 12, String(type), UiKit.PAPER)
		x += 44


## The boss's state, top centre, with one pip for each step of its puzzle.
func _draw_status() -> void:
	if boss_status.is_empty() or quiet:
		return
	var hue: Color = UiKit.ALERT if boss_status.hot else UiKit.HEAL
	var pips: int = boss_status.get("max", 0)
	var w := UiKit.text_width(boss_status.text, 32) + 96.0 + pips * 30.0
	var at := Vector2(size.x * 0.5 - w * 0.5, 96.0 - _status_pop * 10.0)
	UiKit.shard(self, at + Vector2(7, 7), Vector2(w, 54), Color(hue, 0.9))
	UiKit.shard(self, at, Vector2(w, 54), UiKit.INK.lerp(hue, _status_pop * 0.7))
	UiKit.glyph(self, at + Vector2(42, 27), 14, boss_status.glyph, hue)
	UiKit.text(self, at + Vector2(70, 39), boss_status.text, 32, UiKit.PAPER)
	for i in pips:
		var full: bool = i < boss_status.count
		UiKit.shard(self, at + Vector2(w - 24.0 - (pips - i) * 28.0, 17), Vector2(18, 20), hue if full else Color(UiKit.ASH, 0.35))


func _draw_note() -> void:
	if _note_t > 3.4:
		return
	var a := (1.0 - exp(-_note_t * 12.0)) * clampf((3.4 - _note_t) * 4.0, 0.0, 1.0)
	var w := maxf(UiKit.text_width(_note, 26), 260.0) + 90.0
	var at := Vector2(-20.0 - (1.0 - a) * 300.0, 200)
	UiKit.shard(self, at, Vector2(w, 84), Color(UiKit.PAPER, a))
	UiKit.text(self, at + Vector2(58, 34), "FIELD NOTE", 26, Color(UiKit.ALERT, a))
	UiKit.text(self, at + Vector2(50, 68), _note, 26, Color(UiKit.INK, a))


func _draw_number(n: Dictionary) -> void:
	var t: float = n.t
	var pop := 1.0 + 1.4 * exp(-t * 18.0)
	var fade := clampf((1.0 - t) * 4.0, 0.0, 1.0)
	var p: Vector2 = _screen(n.w) + n.off + Vector2(0, -70.0 * (1.0 - exp(-t * 5.0)))
	var size_px := 104 if n.big else 70
	UiKit.rot(self, p, n.tilt, Vector2.ONE * pop)
	if n.big:
		UiKit.text(self, Vector2(8, 8), n.text, size_px, Color(n.color, fade), 1, 14, Color(UiKit.INK, fade))
		UiKit.text(self, Vector2.ZERO, n.text, size_px, Color(UiKit.PAPER, fade), 1)
	else:
		UiKit.text(self, Vector2.ZERO, n.text, size_px, Color(n.color, fade), 1, 14, Color(UiKit.INK, fade))
	if n.tag != "":
		UiKit.text(self, Vector2(0, -size_px * 0.84), n.tag, 30, Color(n.color, fade), 1, 10, Color(UiKit.INK, fade))
	UiKit.rot_end(self)


func _draw_callout(c: Dictionary) -> void:
	var t: float = c.t
	var enter := 1.0 - exp(-t * 16.0)
	var leave := clampf((t - 0.7) * 5.0, 0.0, 1.0)
	var w := UiKit.text_width(c.text, 150) + 130
	var pos := Vector2(size.x - w * enter + 30 + leave * w, size.y * 0.27 + t * 8.0)
	UiKit.rot(self, pos, -0.09)
	UiKit.shard(self, Vector2(16, 16), Vector2(w + 90, 150), UiKit.PAPER)
	UiKit.shard(self, Vector2.ZERO, Vector2(w + 90, 150), UiKit.INK)
	UiKit.text(self, Vector2(74, 130), c.text, 150, c.color)
	UiKit.rot_end(self)


func _draw_title() -> void:
	if _title_t > 1.5 or _title == "":
		return
	var enter := 1.0 - exp(-_title_t * 15.0)
	var leave := clampf((_title_t - 1.25) * 4.0, 0.0, 1.0)
	var w := UiKit.text_width(_title, 54) + 120
	var pos := Vector2(-w * (1.0 - enter) - 30 - leave * w, 118)
	UiKit.shard(self, pos + Vector2(10, 9), Vector2(w, 72), _title_color)
	UiKit.shard(self, pos, Vector2(w, 72), UiKit.INK)
	UiKit.text(self, pos + Vector2(76, 56), _title, 54, UiKit.PAPER)
