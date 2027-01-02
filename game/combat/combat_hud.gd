class_name CombatHud
extends CanvasLayer
## Minimal field HUD: health and stamina, weapon strip, enemy gauges, prompts and combo count.

var player: CombatPlayer

var _canvas: Control
var _flash := Color.TRANSPARENT
var _flash_rate := 1.0
var _shown_hp := 1.0
var _combo_pop := 0.0
var _busy := 0.0
var _notices: Array[Dictionary] = []


func setup(for_player: CombatPlayer) -> void:
	player = for_player
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 5
	_canvas = Control.new()
	_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_hud)
	add_child(_canvas)
	player.director.fx.flash_requested.connect(func(color: Color, seconds: float) -> void:
		_flash = color
		_flash_rate = color.a / seconds)
	player.combo_changed.connect(func(_n: int) -> void: _combo_pop = 1.0)
	player.director.hit_reported.connect(_on_hit)
	player.perfect_dodged.connect(func() -> void: _notice("PERFECT DODGE", Color("7df9ff"), player))
	player.guard_broken.connect(func() -> void: _notice("GUARD BREAK", Color("ff4060"), player))


func _on_hit(hit: CombatHit, outcome: CombatDefs.Outcome) -> void:
	if outcome == CombatDefs.Outcome.PARRIED:
		_notice("PARRY", Color("fff2b0"), hit.victim)
	elif outcome == CombatDefs.Outcome.HIT and hit.attacker == player and hit.matchup != 0:
		_notice("EFFECTIVE" if hit.matchup > 0 else "RESISTED",
			Color("ffe14d") if hit.matchup > 0 else Color("9aa4b8"), hit.victim)


func _notice(text: String, color: Color, on: CombatActor) -> void:
	# One notice of a kind at a time keeps long combos readable.
	_notices = _notices.filter(func(n: Dictionary) -> bool: return n.text != text)
	_notices.append({"text": text, "color": color, "at": on.center() + Vector3.UP * 1.1, "age": 0.0})


func _process(delta: float) -> void:
	var real := delta / maxf(Engine.time_scale, 0.01)
	_flash.a = maxf(_flash.a - _flash_rate * real, 0.0)
	_shown_hp = move_toward(_shown_hp, player.hp / player.max_hp, real * 0.4)
	_combo_pop = maxf(_combo_pop - real * 5.0, 0.0)
	for notice in _notices:
		notice.age += real
	_notices = _notices.filter(func(n: Dictionary) -> bool: return n.age < 0.8)
	var fighting := player.stamina < player.max_stamina or player.hp < player.max_hp * 0.99
	for enemy in player.director.enemies:
		fighting = fighting or enemy.is_aggroed()
	_busy = move_toward(_busy, 1.0 if fighting else 0.0, real * (5.0 if fighting else 0.8))
	_canvas.queue_redraw()


func _draw_hud() -> void:
	var size := _canvas.size
	if _flash.a > 0.0:
		_canvas.draw_rect(Rect2(Vector2.ZERO, size), _flash)
	if player.director.in_encounter:
		return
	for enemy in player.director.enemies:
		_draw_enemy(enemy)
	_draw_notices()
	if player.combat_enabled and _busy > 0.01:
		_canvas.draw_set_transform(Vector2(44.0 - (1.0 - _busy) * 60.0, size.y - 96.0))
		_canvas.modulate.a = 1.0
		_draw_player()
		_canvas.draw_set_transform(Vector2.ZERO)
	if player.combo_hits > 1:
		_draw_combo(size)
	_draw_prompt(size)


## Slanted bar, the shape used across the HUD.
func _bar(at: Vector2, length: float, height: float, ratio: float, color: Color, alpha := 1.0) -> void:
	var slant := Vector2(height * 0.7, -height)
	var back := PackedVector2Array([at, at + Vector2(length, 0), at + Vector2(length, 0) + slant, at + slant])
	_canvas.draw_colored_polygon(back, Color(0.04, 0.04, 0.08, 0.65 * alpha))
	if ratio > 0.005:
		var fill := length * clampf(ratio, 0.0, 1.0)
		_canvas.draw_colored_polygon(PackedVector2Array([
			at, at + Vector2(fill, 0), at + Vector2(fill, 0) + slant, at + slant]), Color(color, alpha))


func _text(at: Vector2, text: String, font_size: int, color: Color, centered := false) -> void:
	var font := ThemeDB.fallback_font
	if centered:
		at.x -= font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x * 0.5
	_canvas.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 6, Color(0.03, 0.03, 0.07, color.a * 0.9))
	_canvas.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _draw_player() -> void:
	var ratio := player.hp / player.max_hp
	_text(Vector2(0, 0), player.display_name, 20, Color(1, 1, 1, _busy))
	_bar(Vector2(0, 24), 260, 12, _shown_hp, Color("ff4060"), _busy)
	_bar(Vector2(0, 24), 260, 12, ratio, Color("f4f6ff") if ratio > 0.3 else Color("ff8095"), _busy)
	var tired := player.state == CombatActor.State.GUARD_BREAK
	_bar(Vector2(-8, 38), 220, 7, player.stamina / player.max_stamina,
		Color("ff4060") if tired else Color("38e0c8"), _busy)
	var options := player.loadout()
	for i in options.size():
		var type: StringName = options[i][1]
		var held: bool = options[i][0] == player.actor_id and type == player.weapon
		var color := CombatDefs.weapon_color(type)
		_bar(Vector2(-12 + i * 30, 58), 24, 9 if held else 5, 1.0, color if held else color.darkened(0.45), _busy)
	_text(Vector2(options.size() * 30 - 4, 60), String(player.weapon).capitalize(), 15, Color(1, 1, 1, _busy * 0.8))


func _project(point: Vector3) -> Variant:
	var view := player.get_viewport().get_camera_3d()
	if view == null or view.is_position_behind(point):
		return null
	return view.unproject_position(point)


func _draw_enemy(enemy: CombatEnemy) -> void:
	if not is_instance_valid(enemy) or not enemy.is_alive():
		return
	var spot: Variant = _project(enemy.global_position + Vector3.UP * (enemy.body_height + 0.35))
	if spot == null:
		return
	var at: Vector2 = spot
	if enemy.mode == CombatEnemy.Mode.SUSPICIOUS:
		_text(at, "?", 30, Color(1, 0.9, 0.4, clampf(enemy.awareness + 0.3, 0.0, 1.0)), true)
		return
	if not enemy.is_aggroed() and not enemy.is_stunned():
		return
	at.x -= 42
	_bar(at, 84, 5, enemy.hp / enemy.max_hp, Color("ff4060"))
	# Stamina is what the player is really fighting, so its gauge fills up as the enemy weakens.
	var strain := 1.0 - enemy.stamina / enemy.max_stamina
	var color := Color("ffb347").lerp(Color("ff5a2a"), strain)
	if enemy.is_stunned():
		color = Color("ffe14d") if fmod(Time.get_ticks_msec() / 120.0, 2.0) < 1.0 else Color.WHITE
	_bar(at + Vector2(-4, 9), 84, 6, strain, color)
	if player.lock_target == enemy:
		var center: Variant = _project(enemy.center())
		if center != null:
			_canvas.draw_arc(center, 9, 0, TAU, 20, Color.WHITE, 2.0, true)
			_canvas.draw_circle(center, 3, Color("ff4060"))


func _draw_notices() -> void:
	for notice in _notices:
		var spot: Variant = _project(notice.at)
		if spot != null:
			var t: float = notice.age / 0.8
			_text((spot as Vector2) + Vector2(0, -36.0 * t), notice.text, int(lerpf(30, 22, minf(t * 5.0, 1.0))),
				Color(notice.color, 1.0 - t * t), true)


func _draw_combo(size: Vector2) -> void:
	var at := Vector2(size.x - 190, size.y * 0.4)
	_canvas.draw_set_transform(at, -0.12, Vector2.ONE * (1.0 + _combo_pop * 0.35))
	_text(Vector2.ZERO, str(player.combo_hits), 58, Color("ffe14d"))
	_text(Vector2(8, 24), "HITS", 20, Color.WHITE)
	_canvas.draw_set_transform(Vector2.ZERO)


func _draw_prompt(size: Vector2) -> void:
	if player.state == CombatActor.State.FINISHER or not player.combat_enabled:
		return
	var ready_to_engage := player.finisher_candidate()
	if ready_to_engage == null:
		return
	var verb := "DEATHBLOW" if ready_to_engage.can_deathblow() else "START BATTLE"
	if ready_to_engage.is_air_stunned():
		verb = "AIR DEATHBLOW" if ready_to_engage.can_deathblow() else "AERIAL STRIKE"
	var spot: Variant = _project(ready_to_engage.center())
	var at: Vector2 = spot if spot != null else size * Vector2(0.5, 0.7)
	at = at.clamp(Vector2(140, 80), size - Vector2(140, 80)) + Vector2(0, 54)
	var wide := 190.0
	_bar(at + Vector2(-wide * 0.5 - 12, 12), wide + 24, 34, 1.0, Color("ff2040") if "DEATH" in verb else Color("ffe14d"))
	_text(at + Vector2(0, 2), "%s  %s" % [Controls.label(&"engage"), verb], 19, Color.WHITE, true)
