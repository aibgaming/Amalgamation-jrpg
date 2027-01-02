class_name CombatActor
extends CharacterBody3D
## Shared body for the player and enemies: health, stamina, attack playback, hit reactions, juggling.

signal hp_changed(value: float, maximum: float)
signal stamina_changed(value: float, maximum: float)
signal state_changed(state: State)
signal stunned(actor: CombatActor, in_air: bool)
signal died(actor: CombatActor)
signal struck(actor: CombatActor, hit: CombatHit)

enum State {
	FREE, ATTACK, DODGE, GUARD, HITSTUN, LAUNCHED, KNOCKDOWN, GRAPPLE,
	GUARD_BREAK, STUNNED, FINISHER, HELD, DEAD,
}

## Physics layer bits, named in project.godot.
const LAYER_WORLD := 1
const LAYER_PLAYER := 2
const LAYER_ENEMY := 4

var tuning: CombatTuning
var director: CombatDirector
var visual: CombatVisual

var actor_id: StringName = &"player"
var display_name := "Player"
var team := 0
var level := 1
var max_hp := 100.0
var hp := 100.0
var max_stamina := 100.0
var stamina := 100.0
## Final stats as used by Formulas.damage.
var stats: Dictionary = {}
var armor := 0
var weapon_power := 0
## Formula power of a move with damage 1.0.
var hit_power := 20.0
## Multiplier on all stamina damage dealt.
var stamina_power := 1.0
var weapon: StringName = &"sword"
var element: StringName = &"physical"
## Matchup types when defending.
var types: Array = [&"sword"]
var light := true
var body_radius := 0.4
var body_height := 1.8

var state := State.FREE
var state_time := 0.0
var state_length := 0.0
var facing := Vector3.FORWARD
var move: CombatMove
var target: CombatActor
var time_scale := 1.0

var _hitstop := 0.0
var _regen_wait := 0.0
var _struck_this_move: Dictionary = {}
var _hit_index := 0
var _air_hits := 0
var _spiked := false


func setup_body(radius: float, height: float) -> void:
	body_radius = radius
	body_height = height
	collision_layer = LAYER_PLAYER if team == 0 else LAYER_ENEMY
	collision_mask = LAYER_WORLD
	floor_snap_length = 0.3
	var shape := CapsuleShape3D.new()
	shape.radius = radius
	shape.height = height
	facing = -global_basis.z if is_inside_tree() else facing
	var node := CollisionShape3D.new()
	node.shape = shape
	node.position.y = height * 0.5
	add_child(node)


func _physics_process(raw_delta: float) -> void:
	if director == null:
		return
	if _hitstop > 0.0:
		_hitstop -= raw_delta
		if visual:
			visual.set_frozen(_hitstop > 0.0)
		return
	var delta := raw_delta * time_scale
	if visual:
		visual.time_scale = time_scale
	state_time += delta
	_regenerate(delta)
	_think(delta)
	_tick_state(delta)
	if state != State.HELD and state != State.FINISHER:
		_integrate(delta)
	_update_visual(delta)


# --- Overridable hooks -------------------------------------------------------

func _think(_delta: float) -> void:
	pass


func _tick_free(_delta: float) -> void:
	pass


func _on_state_finished() -> void:
	set_state(State.FREE)


func _stamina_regen_rate() -> float:
	return 0.0


func _on_stamina_empty(_hit: CombatHit) -> void:
	pass


## Gives subclasses the chance to dodge, guard or parry. Returns HIT to let the hit land.
func _try_defend(_hit: CombatHit) -> CombatDefs.Outcome:
	return CombatDefs.Outcome.HIT


func _on_attack_result(_victim: CombatActor, _hit: CombatHit, _outcome: CombatDefs.Outcome) -> void:
	pass


func affinity(_element: StringName) -> StringName:
	return &"normal"


## Plain magic shots carry no element, so a "physical" affinity does not apply to them.
func affinity_to(from: CombatActor) -> StringName:
	if from.weapon == &"magic" and from.element == &"physical":
		return &"normal"
	return affinity(from.element)


# --- State -------------------------------------------------------------------

func set_state(next: State, length := 0.0) -> void:
	if state == State.DEAD:
		return
	state = next
	state_time = 0.0
	state_length = length
	if next != State.ATTACK:
		move = null
	state_changed.emit(next)


func is_alive() -> bool:
	return state != State.DEAD


func is_airborne() -> bool:
	return not is_on_floor()


func is_stunned() -> bool:
	return state == State.STUNNED


func center() -> Vector3:
	return global_position + Vector3.UP * body_height * 0.55


func face_towards(point: Vector3, weight_amount := 1.0) -> void:
	var dir := point - global_position
	dir.y = 0.0
	face_direction(dir, weight_amount)


func face_direction(dir: Vector3, weight_amount := 1.0) -> void:
	if dir.length_squared() < 0.0001:
		return
	var yaw := lerp_angle(atan2(-facing.x, -facing.z), atan2(-dir.x, -dir.z), clampf(weight_amount, 0.0, 1.0))
	facing = Vector3(-sin(yaw), 0.0, -cos(yaw))
	global_rotation.y = yaw


func flat_distance_to(other: CombatActor) -> float:
	var d := other.global_position - global_position
	d.y = 0.0
	return d.length()


func add_hitstop(seconds: float) -> void:
	_hitstop = maxf(_hitstop, seconds * tuning.hitstop_scale)
	if visual:
		visual.set_frozen(_hitstop > 0.0)


func set_hp(value: float) -> void:
	hp = clampf(value, 0.0, max_hp)
	hp_changed.emit(hp, max_hp)


func set_stamina(value: float) -> void:
	stamina = clampf(value, 0.0, max_stamina)
	stamina_changed.emit(stamina, max_stamina)


func spend_stamina(amount: float) -> void:
	_regen_wait = tuning.stamina_regen_delay
	set_stamina(stamina - amount)


func _regenerate(delta: float) -> void:
	if _regen_wait > 0.0:
		_regen_wait -= delta
		return
	var rate := _stamina_regen_rate()
	if rate > 0.0 and stamina < max_stamina:
		set_stamina(stamina + rate * delta)


func _tick_state(delta: float) -> void:
	match state:
		State.FREE:
			_tick_free(delta)
		State.ATTACK:
			_tick_attack(delta)
		State.HITSTUN, State.GUARD_BREAK, State.KNOCKDOWN:
			_slow_down(delta, 14.0)
			if state_time >= state_length:
				_on_state_finished()
		State.LAUNCHED:
			if is_on_floor() and velocity.y <= 0.1 and state_time > 0.1:
				_land_from_launch()
		State.STUNNED:
			_slow_down(delta, 10.0)
			if state_time >= state_length:
				_on_state_finished()
		State.DEAD:
			_slow_down(delta, 8.0)


func _land_from_launch() -> void:
	director.fx.sound(&"land", global_position)
	if _spiked and director:
		director.ground_slam(self)
	_spiked = false
	_air_hits = 0
	set_state(State.KNOCKDOWN, 0.7)


func _slow_down(delta: float, rate: float) -> void:
	var flat := Vector3(velocity.x, 0.0, velocity.z).move_toward(Vector3.ZERO, rate * delta)
	velocity.x = flat.x
	velocity.z = flat.z


func _gravity_scale() -> float:
	match state:
		State.LAUNCHED:
			if _spiked:
				return 2.0
			return 0.75 + _air_hits * tuning.juggle_decay
		State.STUNNED:
			# Rise at a normal pace after a launch, then hang.
			if velocity.y > 0.5:
				return 0.75
			return tuning.air_stun_gravity if state_time < tuning.air_stun_time else 1.0
		State.ATTACK:
			# Hang in place during air attacks so strings connect.
			return 0.3 if velocity.y <= 1.0 and move and not move.spike else 1.0
		State.GRAPPLE:
			return 0.0
	return 1.0


func _integrate(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= tuning.gravity * _gravity_scale() * delta
	# move_and_slide() uses the engine step, so scale velocity for slowed or hurried actors.
	var unscaled := velocity
	velocity *= time_scale
	var wanted := velocity
	move_and_slide()
	velocity = Vector3(
		velocity.x / time_scale if velocity.x != wanted.x else unscaled.x,
		velocity.y / time_scale if velocity.y != wanted.y else unscaled.y,
		velocity.z / time_scale if velocity.z != wanted.z else unscaled.z)


# --- Attacking ---------------------------------------------------------------

func start_move(next: CombatMove, at: CombatActor = null) -> void:
	set_state(State.ATTACK, next.total)
	move = next
	target = at
	_struck_this_move.clear()
	_hit_index = 0
	if target:
		face_towards(target.global_position)
	if next.rise > 0.0:
		velocity.y = next.rise
	elif is_airborne():
		velocity.y = maxf(velocity.y, 0.0) * 0.3
	if visual:
		visual.play_move(next)
	director.fx.swing(self, next)


func attack_phase() -> StringName:
	if state != State.ATTACK or move == null:
		return &"none"
	if state_time < move.startup:
		return &"startup"
	return &"active" if state_time < move.startup + move.active else &"recovery"


func _tick_attack(delta: float) -> void:
	var current := move
	var airborne := is_airborne()
	if state_time < current.startup + current.active:
		if is_instance_valid(target) and state_time < current.startup:
			face_towards(target.global_position, 14.0 * delta)
		_apply_lunge(current, airborne)
	else:
		_slow_down(delta, 30.0)

	# Each hit of a multi-hit move gets an equal slice of the active window.
	while move == current and _hit_index < current.hits \
			and state_time >= current.startup + current.active * _hit_index / current.hits:
		_hit_index += 1
		_struck_this_move.clear()
		_release_hit(current)
	if move == current and current.kind == CombatMove.Kind.MELEE and attack_phase() == &"active":
		_melee_hit(current)
	if move == current and state_time >= current.total:
		_on_state_finished()


func _apply_lunge(current: CombatMove, airborne: bool) -> void:
	var window := current.startup + current.active
	var speed := current.lunge / window
	var dir := facing
	if is_instance_valid(target):
		var gap := flat_distance_to(target) - body_radius - target.body_radius - 0.75
		# Stop short of the target, and stretch a little to reach one that is just out of range.
		var wanted := clampf(gap, 0.0, current.lunge * 1.6)
		speed = minf(wanted / maxf(window - state_time, 0.05), current.lunge * 1.6 / window * 1.5)
		if airborne and target.is_airborne() and current.rise <= 0.0 and not current.spike:
			var height_gap := target.global_position.y - global_position.y
			velocity.y = clampf(height_gap * 8.0, -8.0, 8.0)
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed


func _release_hit(current: CombatMove) -> void:
	match current.kind:
		CombatMove.Kind.MELEE:
			_melee_hit(current)
		CombatMove.Kind.PROJECTILE:
			director.spawn_projectiles(self, current, target)
		CombatMove.Kind.BURST:
			director.spawn_burst(self, current, burst_point(current))


func burst_point(current: CombatMove) -> Vector3:
	if current.reach <= 0.0:
		return center()
	if is_instance_valid(target):
		var offset := (target.center() - center()).limit_length(current.reach)
		return center() + offset
	return center() + facing * minf(current.reach, 4.0)


func _melee_hit(current: CombatMove) -> void:
	for victim: CombatActor in director.hostiles_of(self):
		if _struck_this_move.has(victim) or not in_arc(victim, current.reach, current.arc):
			continue
		_struck_this_move[victim] = true
		deliver(victim, current, victim.global_position - global_position)
		if move != current:
			return


func in_arc(victim: CombatActor, reach: float, arc: float, slack := 0.0) -> bool:
	var offset := victim.global_position - global_position
	if absf(offset.y) > 1.9 + slack + (body_height - 1.8):
		return false
	offset.y = 0.0
	var distance := offset.length() - victim.body_radius
	if distance > reach + slack:
		return false
	if distance < 0.5 or arc >= 360.0:
		return true
	return rad_to_deg(facing.angle_to(offset)) <= arc * 0.5 + slack * 10.0


## Builds the hit, resolves it on the victim and plays shared feedback.
func deliver(victim: CombatActor, with: CombatMove, direction: Vector3, ranged := false) -> CombatDefs.Outcome:
	var hit := CombatHit.build(self, victim, with, direction, ranged)
	var outcome := victim.receive_hit(hit)
	if outcome != CombatDefs.Outcome.IGNORED and outcome != CombatDefs.Outcome.EVADED:
		if not ranged:
			add_hitstop(with.hitstop)
		victim.add_hitstop(with.hitstop)
	director.report_hit(hit, outcome)
	_on_attack_result(victim, hit, outcome)
	return outcome


# --- Being hit ---------------------------------------------------------------

func can_be_hit() -> bool:
	return state not in [State.DEAD, State.FINISHER, State.HELD]


func receive_hit(hit: CombatHit) -> CombatDefs.Outcome:
	if not can_be_hit():
		return CombatDefs.Outcome.IGNORED
	var outcome := _try_defend(hit)
	if outcome != CombatDefs.Outcome.HIT:
		return outcome
	struck.emit(self, hit)
	set_hp(hp - hit.damage)
	var was_stunned := is_stunned()
	if not was_stunned:
		spend_stamina(hit.stamina)
	if hp <= 0.0 and _on_hp_empty(hit):
		return CombatDefs.Outcome.HIT
	if was_stunned:
		# Keep a stunned target in place so it stays available for the finisher.
		return CombatDefs.Outcome.HIT
	_react(hit)
	if stamina <= 0.0:
		_on_stamina_empty(hit)
	return CombatDefs.Outcome.HIT


## Returns true when the actor died and no further reaction should play.
func _on_hp_empty(_hit: CombatHit) -> bool:
	die()
	return true


func die() -> void:
	if state == State.DEAD:
		return
	set_state(State.DEAD)
	collision_layer = 0
	if visual:
		visual.play_action(&"death")
	died.emit(self)


func _flinches(_hit: CombatHit) -> bool:
	return true


func _react(hit: CombatHit) -> void:
	var push := hit.direction * hit.move.push
	if is_airborne() and light:
		_air_hits += 1
		_spiked = hit.move.spike
		velocity = Vector3(push.x * 0.3, 0.0, push.z * 0.3)
		if hit.move.spike:
			velocity.y = -24.0
		elif hit.move.launch > 0.0:
			velocity.y = hit.move.launch
		else:
			velocity.y = tuning.juggle_pop
		set_state(State.LAUNCHED)
		if visual:
			visual.play_action(&"air_hit")
		return
	if hit.move.launch > 0.0 and light:
		_air_hits = 0
		_spiked = false
		velocity = Vector3(push.x * 0.2, hit.move.launch, push.z * 0.2)
		set_state(State.LAUNCHED)
		if visual:
			visual.play_action(&"launched")
		return
	if not _flinches(hit):
		return
	velocity.x = push.x
	velocity.z = push.z
	set_state(State.HITSTUN, hit.move.hitstun * (1.3 if hit.move.heavy else 1.0))
	if visual:
		visual.play_action(&"hit_heavy" if hit.move.heavy else &"hit_light", state_length)


func _update_visual(_delta: float) -> void:
	if visual == null or state in [State.ATTACK, State.HITSTUN, State.DEAD]:
		return
	visual.set_locomotion(state, Vector3(velocity.x, 0.0, velocity.z).length(), velocity.y, is_airborne(), _is_calm())


func _is_calm() -> bool:
	return false
