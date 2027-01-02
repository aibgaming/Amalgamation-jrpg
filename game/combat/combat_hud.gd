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
var _shown_stamina := 1.0
## 1 right after the weapon changed, then eases to 0.
var _swap := 0.0
## Where the weapon marker is drawn, sliding towards the held weapon.
var _marker := 0.0
var _combo_shown := 0
var _combo_alpha := 0.0
## 0 to 1 as the prompt and the lock-on ring open.
var _prompt_open := 0.0
var _lock_open := 0.0
var _locked_on: CombatActor
var _time := 0.0
## Eased gauges per enemy: {hp, strain, open}.
var _gauges := {}
var _faces := {}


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
	player.combo_changed.connect(func(n: int) -> void:
		if n > 0:
			_combo_shown = n
			_combo_pop = 1.0)
	player.weapon_changed.connect(func(_type: StringName) -> void:
		_swap = 1.0
		_busy = 1.0)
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
	_time += real
	_combo_pop = UiKit.damp(_combo_pop, 0.0, 11.0, real)
	_combo_alpha = UiKit.damp(_combo_alpha, 1.0 if player.combo_hits > 1 else 0.0, 14.0 if player.combo_hits > 1 else 6.0, real)
	_shown_stamina = UiKit.damp(_shown_stamina, player.stamina / player.max_stamina, 16.0, real)
	_swap = UiKit.damp(_swap, 0.0, 7.0, real)
	_marker = UiKit.damp(_marker, float(player.loadout().find([player.actor_id, player.weapon])), 16.0, real)
	_prompt_open = UiKit.damp(_prompt_open, 1.0, 14.0, real) if player.finisher_candidate() else 0.0
	if player.lock_target != _locked_on:
		_locked_on = player.lock_target
		_lock_open = 0.0
	_lock_open = UiKit.damp(_lock_open, 1.0, 10.0, real)
	_ease_gauges(real)
	for notice in _notices:
		notice.age += real
	_notices = _notices.filter(func(n: Dictionary) -> bool: return n.age < 0.8)
	var fighting := player.stamina < player.max_stamina or player.hp < player.max_hp * 0.99
	for enemy in player.director.enemies:
		fighting = fighting or enemy.is_aggroed()
	_busy = move_toward(_busy, 1.0 if fighting else 0.0, real * (5.0 if fighting else 0.8))
	_canvas.queue_redraw()


func _ease_gauges(real: float) -> void:
	for enemy: Variant in _gauges.keys():
		if not is_instance_valid(enemy) or not player.director.enemies.has(enemy):
			_gauges.erase(enemy)
	for enemy in player.director.enemies:
		var hp := enemy.hp / enemy.max_hp
		var gauge: Dictionary = _gauges.get_or_add(enemy, {"hp": hp, "strain": 0.0, "open": 0.0})
		gauge.hp = move_toward(gauge.hp, hp, real * 0.5) if gauge.hp > hp else hp
		gauge.strain = UiKit.damp(gauge.strain, 1.0 - enemy.stamina / enemy.max_stamina, 14.0, real)
		gauge.open = UiKit.damp(gauge.open, 1.0 if enemy.is_aggroed() or enemy.is_stunned() else 0.0, 9.0, real)


func _draw_hud() -> void:
	var size := _canvas.size
	if _flash.a > 0.0:
		_canvas.draw_rect(Rect2(Vector2.ZERO, size), _flash)
	if player.director.in_encounter:
		return
	# The deathblow close-up is kept clear of marks and numbers.
	var closeup := player.director.is_finishing()
	if not closeup:
		for enemy in player.director.enemies:
			_draw_enemy(enemy)
		_draw_notices()
	if player.combat_enabled and _busy > 0.01:
		_canvas.draw_set_transform(Vector2(128.0 - (1.0 - _busy) * 90.0, size.y - 96.0))
		_canvas.modulate.a = 1.0
		_draw_player()
		_canvas.draw_set_transform(Vector2.ZERO)
	if not closeup and _combo_alpha > 0.02 and _combo_shown > 1:
		_draw_combo(size)
	_draw_prompt(size)


## Slanted bar, the shape used across the HUD.
func _bar(at: Vector2, length: float, height: float, ratio: float, color: Color, alpha := 1.0) -> void:
	if length < 1.0:
		return
	var slant := Vector2(height * 0.7, -height)
	var back := PackedVector2Array([at, at + Vector2(length, 0), at + Vector2(length, 0) + slant, at + slant])
	_canvas.draw_colored_polygon(back, Color(0.04, 0.04, 0.08, 0.65 * alpha))
	if ratio > 0.005:
		var fill := length * clampf(ratio, 0.0, 1.0)
		_canvas.draw_colored_polygon(PackedVector2Array([
			at, at + Vector2(fill, 0), at + Vector2(fill, 0) + slant, at + slant]), Color(color, alpha))


func _text(at: Vector2, text: String, font_size: int, color: Color, centered := false) -> void:
	var font := UiKit.font()
	if centered:
		at.x -= font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x * 0.5
	_canvas.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 6, Color(0.03, 0.03, 0.07, color.a * 0.9))
	_canvas.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


## The leader's face in a leaning frame, sliding up when another hero takes over.
func _draw_face() -> void:
	var path := "res://assets/splash/%s/face.png" % player.actor_id
	if not ResourceLoader.exists(path):
		return
	if not _faces.has(path):
		_faces[path] = load(path)
	var at := Vector2(-96.0, 62.0 + 40.0 * _swap)
	var wide := 74.0
	var high := 84.0
	var lean := Vector2(high * 0.2, -high)
	var frame := PackedVector2Array([at, at + Vector2(wide, 0), at + Vector2(wide, 0) + lean, at + lean])
	var back := Transform2D(0.0, Vector2(-5, 4)) * frame
	_canvas.draw_colored_polygon(back, Color(CombatDefs.weapon_color(player.weapon), _busy))
	_canvas.draw_colored_polygon(frame, Color(0.05, 0.05, 0.1, _busy))
	_canvas.draw_colored_polygon(frame, Color(1, 1, 1, _busy * (1.0 - _swap)),
		PackedVector2Array([Vector2(0, 1), Vector2(0.85, 1), Vector2(1, 0), Vector2(0.15, 0)]), _faces[path])


func _draw_player() -> void:
	_draw_face()
	var ratio := player.hp / player.max_hp
	_text(Vector2(-40.0 * _swap, 0), player.display_name, 20, Color(1, 1, 1, _busy * (1.0 - _swap * 0.8)))
	_bar(Vector2(0, 24), 260, 12, _shown_hp, Color("ff4060"), _busy)
	_bar(Vector2(0, 24), 260, 12, ratio, Color("f4f6ff") if ratio > 0.3 else Color("ff8095"), _busy)
	var tired := player.state == CombatActor.State.GUARD_BREAK
	_bar(Vector2(-8, 38), 220, 7, _shown_stamina,
		Color("ff4060") if tired else Color("38e0c8"), _busy)
	var options := player.loadout()
	for i in options.size():
		var type: StringName = options[i][1]
		var held: bool = options[i][0] == player.actor_id and type == player.weapon
		var color := CombatDefs.weapon_color(type)
		var near := clampf(1.0 - absf(_marker - i), 0.0, 1.0)
		_bar(Vector2(-12 + i * 30, 58), 24, 5.0 + 5.0 * near, 1.0, color if held else color.darkened(0.45), _busy)
	_text(Vector2(options.size() * 30 - 4 + 24.0 * _swap, 60), String(player.weapon).capitalize(), 15, Color(1, 1, 1, _busy * (0.8 - 0.7 * _swap)))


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
	var gauge: Dictionary = _gauges.get(enemy, {})
	if gauge.is_empty() or gauge.open < 0.02:
		return
	var open: float = gauge.open
	var wide := 84.0 * open
	at.x -= wide * 0.5
	_bar(at, wide, 5, gauge.hp, Color("fff0d0"), open)
	_bar(at, wide, 5, enemy.hp / enemy.max_hp, Color("ff4060"), open)
	# Stamina is what the player is really fighting, so its gauge fills up as the enemy weakens.
	var strain: float = gauge.strain
	var color := Color("ffb347").lerp(Color("ff5a2a"), strain)
	if enemy.is_stunned():
		color = Color("ffe14d") if fmod(Time.get_ticks_msec() / 120.0, 2.0) < 1.0 else Color.WHITE
	_bar(at + Vector2(-4, 9), wide, 6, strain, color, open)
	if player.lock_target == enemy:
		var center: Variant = _project(enemy.center())
		if center != null:
			# Three arcs close in on the target, then keep turning slowly.
			var radius := lerpf(46.0, 11.0, _lock_open)
			for i in 3:
				var from := _time * 0.9 + (1.0 - _lock_open) * 4.0 + i * TAU / 3.0
				_canvas.draw_arc(center, radius, from, from + 1.35, 10, Color(1, 1, 1, _lock_open), 2.5, true)
			_canvas.draw_circle(center, 3.0 * _lock_open, Color("ff4060"))


func _draw_notices() -> void:
	for notice in _notices:
		var spot: Variant = _project(notice.at)
		if spot != null:
			var t: float = notice.age / 0.8
			_text((spot as Vector2) + Vector2(0, -36.0 * t), notice.text, int(lerpf(30, 22, minf(t * 5.0, 1.0))),
				Color(notice.color, 1.0 - t * t), true)


func _draw_combo(size: Vector2) -> void:
	var at := Vector2(size.x - 190 + (1.0 - _combo_alpha) * 70.0, size.y * 0.4)
	_canvas.draw_set_transform(at, -0.12 - _combo_pop * 0.06, Vector2.ONE * (1.0 + _combo_pop * 0.45))
	_text(Vector2.ZERO, str(_combo_shown), 58, Color(Color("ffe14d").lerp(Color.WHITE, _combo_pop), _combo_alpha))
	_text(Vector2(8, 24), "HITS", 20, Color(1, 1, 1, _combo_alpha))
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
	at.y += (1.0 - _prompt_open) * 26.0
	var wide := 190.0 * _prompt_open
	_bar(at + Vector2(-wide * 0.5 - 12, 12), wide + 24, 34, 1.0, Color("ff2040") if "DEATH" in verb else Color("ffe14d"), _prompt_open)
	_text(at + Vector2(0, 2), "%s  %s" % [Controls.label(&"engage"), verb], 19, Color(1, 1, 1, _prompt_open), true)
