class_name CombatEnemy
extends CombatActor
## Field enemy: notices the player, circles, takes turns attacking, and can be stunned.
## Instance field_enemy.tscn and set enemy_id, level, spawn_id and group_id before adding it.

signal alert_changed(mode: Mode)

enum Mode { IDLE, SUSPICIOUS, COMBAT, RETURN }

## Guardians are twice as tall as a person. Bosses listed here differ.
const BOSS_SIZE := {&"ovi": 1.0}

@export var enemy_id: StringName = &"stray"
## Marks this enemy as beaten in GameState.
@export var spawn_id: StringName = &""
## Enemies sharing a group notice the player together and join the same battle.
@export var group_id: StringName = &""

var def: EnemyDef
var pattern: Dictionary = {}
var mode := Mode.IDLE
var home := Vector3.ZERO
## 0 to 1; full means the enemy has noticed the player.
var awareness := 0.0
var sight_range := 11.0
var sight_angle := 110.0
## Hears footsteps this close, even from behind.
var hearing_range := 3.5
var leash := 28.0
var ai_enabled := true

var _wait := 1.0
var _string: Array = []
var _string_index := 0
var _strafe := 1.0
var _strafe_time := 0.0
var _guard_time := 0.0
var _flinches_in_row := 0
var _flinch_age := 0.0
var _air_stun := false
var _wander := Vector3.ZERO
var _wander_time := 0.0


func _init() -> void:
	team = 1


func _ready() -> void:
	add_to_group(&"enemies")
	def = Db.enemy(enemy_id)
	pattern = CombatLibrary.pattern(def)
	actor_id = enemy_id
	display_name = def.name
	stats = def.stats_at(level)
	max_hp = stats[&"hp"]
	hp = max_hp
	max_stamina = def.stamina
	stamina = max_stamina
	types = def.types
	weapon = StringName(def.types[0])
	light = def.weight == &"light"
	sight_range = def.aggro_range
	var size := float(BOSS_SIZE.get(enemy_id, 2.0)) if def.weight == &"boss" else float(pattern.scale)
	setup_body(0.42 * size, 1.8 * size)
	visual = CombatVisual.create(Assets.enemy_model(enemy_id), size, def.tint)
	add_child(visual)
	visual.set_weapon(weapon)
	visual.foe = true
	home = global_position
	_strafe = 1.0 if randf() < 0.5 else -1.0
	_wait = randf_range(0.4, 1.2)
	CombatDirector.register(self)


func affinity(of: StringName) -> StringName:
	return def.affinities.get(of, &"normal")


func is_aggroed() -> bool:
	return mode == Mode.COMBAT


func can_deathblow() -> bool:
	return Rules.can_deathblow(def, level, GameState.party_level())


func is_air_stunned() -> bool:
	return is_stunned() and _air_stun and is_airborne()


func aggro(spread := true) -> void:
	if mode == Mode.COMBAT or not is_alive():
		return
	_set_mode(Mode.COMBAT)
	awareness = 1.0
	if spread:
		director.fx.sound(&"aggro", global_position)
	Events.enemy_aggroed.emit(self)
	_wait = randf_range(0.5, 1.1)
	if visual and state == State.FREE:
		visual.play_action(&"alert", 0.4)
	if spread:
		director.spread_aggro(self)


func _set_mode(next: Mode) -> void:
	mode = next
	alert_changed.emit(next)


func _physics_process(raw_delta: float) -> void:
	# The player may have been replaced, for example by a scene that respawns it.
	if not is_instance_valid(director):
		director = null
		CombatDirector.register(self)
	super(raw_delta)


# --- Senses and decisions ----------------------------------------------------

func _think(delta: float) -> void:
	_wait = maxf(_wait - delta, 0.0)
	_flinch_age += delta
	if _flinch_age > 1.2:
		_flinches_in_row = 0
	if not ai_enabled or state == State.DEAD or director.player == null:
		return
	var player := director.player
	if mode != Mode.COMBAT:
		_sense(player, delta)
	elif not player.is_alive() or home.distance_to(global_position) > leash:
		_set_mode(Mode.RETURN)
		awareness = 0.0


func _sense(player: CombatPlayer, delta: float) -> void:
	if mode == Mode.RETURN:
		return
	var offset := player.global_position - global_position
	var distance := offset.length()
	offset.y = 0.0
	var seen := distance < sight_range and rad_to_deg(facing.angle_to(offset)) < sight_angle * 0.5 \
			and director.has_line_of_sight(self, player)
	var heard := distance < hearing_range
	if seen or heard:
		awareness += delta * lerpf(3.5, 0.9, clampf(distance / sight_range, 0.0, 1.0))
		if mode == Mode.IDLE:
			_set_mode(Mode.SUSPICIOUS)
	else:
		awareness = maxf(awareness - delta * 0.4, 0.0)
		if mode == Mode.SUSPICIOUS and awareness <= 0.0:
			_set_mode(Mode.IDLE)
	if awareness >= 1.0:
		aggro()


func _tick_state(delta: float) -> void:
	if state == State.GUARD:
		_slow_down(delta, 20.0)
		_guard_time -= delta
		face_towards(director.player.global_position, 8.0 * delta)
		if _guard_time <= 0.0:
			set_state(State.FREE)
		return
	super(delta)
	if state == State.STUNNED and _air_stun and is_on_floor() and velocity.y <= 0.1 and state_time > 0.1:
		_air_stun = false


func _tick_free(delta: float) -> void:
	if not ai_enabled:
		_slow_down(delta, 20.0)
		return
	match mode:
		Mode.IDLE:
			_wander_about(delta)
		Mode.SUSPICIOUS:
			_slow_down(delta, 20.0)
			face_towards(director.player.global_position, 3.0 * delta)
		Mode.RETURN:
			_walk_to(home, def.move_speed * 1.3, delta)
			if flat_to(home) < 0.6:
				set_hp(max_hp)
				set_stamina(max_stamina)
				_set_mode(Mode.IDLE)
		Mode.COMBAT:
			_fight(delta)


func flat_to(point: Vector3) -> float:
	return Vector2(point.x - global_position.x, point.z - global_position.z).length()


func _wander_about(delta: float) -> void:
	_wander_time -= delta
	if _wander_time <= 0.0:
		_wander_time = randf_range(2.0, 4.5)
		_wander = home + Vector3(randf_range(-2.5, 2.5), 0.0, randf_range(-2.5, 2.5)) if randf() < 0.6 else Vector3.INF
	if _wander != Vector3.INF and flat_to(_wander) > 0.5:
		_walk_to(_wander, def.move_speed * 0.35, delta)
	else:
		_slow_down(delta, 12.0)


func _walk_to(point: Vector3, speed: float, delta: float) -> void:
	var dir := point - global_position
	dir.y = 0.0
	_steer(dir.normalized() * speed, delta)
	face_direction(dir, 8.0 * delta)


func _steer(wanted: Vector3, delta: float) -> void:
	wanted += director.separation(self)
	var flat := Vector3(velocity.x, 0.0, velocity.z).move_toward(wanted, 24.0 * delta)
	velocity.x = flat.x
	velocity.z = flat.z


func _fight(delta: float) -> void:
	var player := director.player
	var distance := flat_distance_to(player)
	face_towards(player.global_position, 9.0 * delta)
	if _wait <= 0.0 and _string.is_empty() and director.request_attack_token(self):
		_string = _choose_string(distance)
		_string_index = 0
	if not _string.is_empty():
		var next: CombatMove = pattern.moves[_string[_string_index]]
		if distance <= next.ai_range + player.body_radius:
			start_move(next, player)
			return
		_walk_to(player.global_position, def.move_speed * 1.25, delta)
		return
	_circle(player, distance, delta)


func _choose_string(distance: float) -> Array:
	var near: Array = []
	for option: Array in pattern.strings:
		if distance <= (pattern.moves[option[0]] as CombatMove).ai_range + 1.5:
			near.append(option)
	return (near if not near.is_empty() else pattern.strings as Array).pick_random()


func _circle(player: CombatActor, distance: float, delta: float) -> void:
	_strafe_time -= delta
	if _strafe_time <= 0.0:
		_strafe_time = randf_range(1.2, 2.8)
		_strafe = -_strafe if randf() < 0.5 else _strafe
	var to_player := (player.global_position - global_position)
	to_player.y = 0.0
	to_player = to_player.normalized()
	var wanted := to_player.cross(Vector3.UP) * _strafe * def.move_speed * 0.35
	var gap := distance - float(pattern.ring)
	if absf(gap) > 0.5:
		wanted += to_player * clampf(gap, -1.0, 1.0) * def.move_speed * (1.0 if gap > 2.0 else 0.6)
	_steer(wanted, delta)


func start_move(next: CombatMove, at: CombatActor = null) -> void:
	super(next, at)
	if next.perilous:
		director.fx.peril(self)


func _on_state_finished() -> void:
	if state == State.ATTACK and not _string.is_empty():
		_string_index += 1
		if _string_index < _string.size():
			var next: CombatMove = pattern.moves[_string[_string_index]]
			if flat_distance_to(director.player) <= next.ai_range + 1.5:
				start_move(next, director.player)
				return
		_finish_string()
	elif state == State.STUNNED:
		_air_stun = false
		set_stamina(max_stamina)
	set_state(State.FREE)


func _finish_string() -> void:
	_string = []
	_string_index = 0
	_wait = float(pattern.cooldown) * randf_range(0.8, 1.4)
	if director:
		director.release_attack_token(self)


func set_state(next: State, length := 0.0) -> void:
	if next not in [State.ATTACK, State.FREE]:
		_finish_string()
	super(next, length)


# --- Being hit ---------------------------------------------------------------

func _stamina_regen_rate() -> float:
	if state in [State.STUNNED, State.LAUNCHED, State.HELD]:
		return 0.0
	# Like posture, stamina recovers more slowly the more the enemy is hurt.
	return tuning.enemy_stamina_regen * lerpf(0.35, 1.0, hp / max_hp)


func _try_defend(hit: CombatHit) -> CombatDefs.Outcome:
	var in_front := facing.dot(-hit.direction) > 0.2
	if state == State.FREE and mode == Mode.COMBAT and ai_enabled and in_front \
			and not is_airborne() and not hit.move.heavy and randf() < float(pattern.guard_chance):
		_guard_time = 0.5
		set_state(State.GUARD)
	elif _flinches_in_row >= tuning.flinch_limit and ai_enabled and in_front and not is_airborne() \
			and not hit.move.heavy and state == State.HITSTUN:
		_flinches_in_row = 0
		_guard_time = 0.35
		set_state(State.GUARD)
		_wait = 0.0
	if state == State.GUARD and in_front and not hit.move.heavy:
		_guard_time = maxf(_guard_time, 0.35)
		set_hp(maxf(hp - hit.damage * 0.15, 1.0))
		spend_stamina(hit.stamina * 0.8)
		if visual:
			visual.play_action(&"guard_hit", 0.25)
		if stamina <= 0.0:
			_on_stamina_empty(hit)
			return CombatDefs.Outcome.GUARD_BROKEN
		return CombatDefs.Outcome.BLOCKED
	return CombatDefs.Outcome.HIT


func receive_hit(hit: CombatHit) -> CombatDefs.Outcome:
	if DevMode.one_hit_stun:
		hit.stamina = max_stamina
	var outcome := super(hit)
	if outcome != CombatDefs.Outcome.IGNORED:
		aggro()
	return outcome


func _flinches(hit: CombatHit) -> bool:
	_flinches_in_row += 1
	_flinch_age = 0.0
	if light:
		return true
	# Heavy enemies shrug off light hits until they are tired, and never drop a swing to one.
	if state == State.ATTACK:
		return hit.move.heavy and stamina < max_stamina * 0.35
	return hit.move.heavy or stamina < max_stamina * 0.35


## Weaker enemies die in the field. Others are stunned instead, so the fight moves to a battle.
func _on_hp_empty(hit: CombatHit) -> bool:
	if can_deathblow():
		die()
		return true
	set_hp(1.0)
	set_stamina(0.0)
	return false


func die() -> void:
	director.release_attack_token(self)
	super()


func be_parried(hit: CombatHit) -> void:
	spend_stamina(hit.stamina * tuning.parry_reflect)
	if stamina <= 0.0:
		_on_stamina_empty(hit)
	elif light or hit.move.heavy:
		set_state(State.HITSTUN, 0.55)
		if visual:
			visual.play_action(&"parried", 0.55)


func _on_stamina_empty(_hit: CombatHit) -> void:
	if state == State.STUNNED or state == State.DEAD:
		return
	_air_stun = is_airborne() or velocity.y > 2.0
	_air_hits = 0
	_spiked = false
	set_state(State.STUNNED, tuning.stun_time + (tuning.air_stun_time if _air_stun else 0.0))
	if _air_stun:
		velocity = Vector3(0.0, 2.2 if is_airborne() else velocity.y * 0.8, 0.0)
	else:
		velocity = Vector3.ZERO
	if visual:
		visual.play_action(&"stagger", 0.3)
	stunned.emit(self, _air_stun)
	director.fx.stun(self, _air_stun)
	Events.enemy_stunned.emit(self, _air_stun)


# --- Grapple and finisher hooks ----------------------------------------------

func reel_to(point: Vector3, speed: float) -> void:
	if state != State.HELD:
		set_state(State.HELD)
		if visual:
			visual.play_action(&"grappled")
	var offset := point - center()
	velocity = offset.limit_length(1.0) * speed
	global_position += offset.limit_length(speed * get_physics_process_delta_time())


func end_reel(lift: bool) -> void:
	if state != State.HELD:
		return
	velocity = Vector3.ZERO
	if stamina <= 0.0:
		_on_stamina_empty(null)
	elif lift:
		velocity.y = 4.0
		_spiked = false
		set_state(State.LAUNCHED)
	else:
		set_state(State.HITSTUN, 0.7)


func hold_for_finisher() -> void:
	var was_air := is_air_stunned()
	set_state(State.HELD)
	_air_stun = was_air
	velocity = Vector3.ZERO


func was_air_stunned() -> bool:
	return _air_stun


## Puts a survivor back on its feet, for example after the party flees a battle.
func recover(pause: float) -> void:
	set_stamina(max_stamina)
	_air_stun = false
	set_state(State.FREE)
	_wait = pause
