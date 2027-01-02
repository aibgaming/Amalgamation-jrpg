class_name CombatPlayer
extends CombatActor
## The field character: the party leader in real time. Instance player.tscn; it brings its own
## camera, HUD and director, and enemies find it on their own.
## Reads devices by default; tests and cutscenes can drive it with
## press(), guard_held and move_input instead (set use_device_input to false).

signal weapon_changed(weapon: StringName)
signal combo_changed(hits: int)
signal perfect_dodged
signal parried(enemy: CombatActor)
signal guard_broken
signal move_started(move: CombatMove)

## Shares of the deathblow at which the weapon goes in and comes out.
const FINISHER_IN := 0.15
const FINISHER_OUT := 0.55
const BUFFER_TIME := 0.22
## Stick tilt up to which the character walks.
const WALK_INPUT := 0.5
const COMBO_RESET := 1.6
const ACTIONS: Array[StringName] = [
	&"attack_light", &"attack_heavy", &"dodge", &"jump", &"grapple", &"engage",
	&"guard", &"lock_on", &"weapon_next", &"weapon_prev", &"leader_next",
]

## Turn off in towns: movement, jump and camera still work.
@export var combat_enabled := true
## Turn off during dialogue and cutscenes: the character stands still.
@export var input_enabled := true
@export var with_camera := true
## Footstep sound of the current ground: step_stone, step_metal, step_sand, step_grass or step_wood.
@export var step_sound: StringName = &"step_stone"
@export var with_hud := true

var use_device_input := true
var camera: CombatCamera
var hud: CombatHud
## Shows the story guest walking behind the leader.
var companion: CombatCompanion
var member: PartyMember
## World-space stick direction, length 0 to 1.
var move_input := Vector3.ZERO
var guard_held := false
var jump_held := false
var gliding := false
var lock_target: CombatActor
var combo_hits := 0
var counter_time := 0.0
var riposte_time := 0.0
var invulnerable_time := 0.0

var _buffer: StringName = &""
var _buffer_age := 0.0
var _combo := ""
var _combo_idle := 0.0
var _combo_timer := 0.0
var _guard_age := 99.0
var _since_last_guard := 99.0
var _parry_window := 0.0
var _dodge_dir := Vector3.FORWARD
var _dodge_perfect := false
var _air_dodged := false
var _grapple_target: CombatEnemy
var _grapple_pulls_self := false
var _grapple_wait := 0.0
var _finisher_target: CombatActor
var _finisher_hit := false
var _finisher_struck := false
var _finisher_sounded := false
var _stride := 0.0
var _was_airborne := false
var _fall_speed := 0.0
var _pace := 0.0
var _skidded := false
var _warned_low := false
var _finisher_from := Vector3.ZERO


func _init() -> void:
	team = 0
	actor_id = &"player"


func _ready() -> void:
	add_to_group(&"player")
	setup_body(0.38, 1.8)
	director = CombatDirector.new()
	director.name = "Director"
	director.player = self
	tuning = director.tuning
	add_child(director)
	if with_camera:
		camera = CombatCamera.new()
		camera.name = "Camera"
		add_child(camera)
		camera.follow(self, director.fx)
		camera.make_current()
	if with_hud:
		hud = CombatHud.new()
		hud.name = "Hud"
		add_child(hud)
		hud.setup(self)
	set_leader(GameState.leader_id())
	set_stamina(max_stamina)
	companion = CombatCompanion.new()
	companion.leader = self
	add_child(companion)
	Events.party_changed.connect(_on_party_changed)
	Events.field_leader_changed.connect(set_leader)


func set_leader(id: StringName) -> void:
	if GameState.member(id) == null or actor_id == id and visual:
		return
	actor_id = id
	member = GameState.member(id)
	display_name = member.def().name
	var ratio := stamina / max_stamina
	max_stamina = member.def().stamina
	set_stamina(ratio * max_stamina)
	if visual:
		visual.queue_free()
	visual = CombatVisual.create(Assets.character_model(id), 1.0, Color.WHITE)
	add_child(visual)
	equip_type(member.weapon_type())


## Fights with a weapon type this hero can use. The best owned weapon of that type sets its power.
func equip_type(type: StringName) -> void:
	weapon = type
	_combo = ""
	visual.set_weapon(type)
	refresh_stats()
	weapon_changed.emit(type)


func refresh_stats() -> void:
	var def := Db.weapon(member.weapon) if member.weapon else null
	if def == null or def.type != weapon:
		for id: StringName in GameState.owned(&"weapons"):
			var option := Db.weapon(id)
			if option.type == weapon and (def == null or def.type != weapon or option.power > def.power):
				def = option
	weapon_power = def.power if def else 0
	element = def.element if def else &"physical"
	stamina_power = def.stamina_damage if def else 1.0
	hit_power = tuning.player_hit_power
	stats = member.stats()
	armor = member.armor_value()
	types = member.def().types
	level = member.level
	max_hp = member.max_hp()
	hp = member.hp
	hp_changed.emit(hp, max_hp)


func _on_party_changed() -> void:
	if GameState.leader_id() != actor_id:
		set_leader(GameState.leader_id())
	else:
		refresh_stats()


func affinity(of: StringName) -> StringName:
	return member.affinity(of)


func set_hp(value: float) -> void:
	if value < hp and DevMode.god_mode:
		return
	# HP is shared with menus and battles, so it lives on the party member.
	member.change_hp(roundi(value) - member.hp)
	hp = member.hp
	hp_changed.emit(hp, max_hp)


func set_stamina(value: float) -> void:
	super(max_stamina if DevMode.infinite_stamina else value)


## Every weapon the party can field, as [hero id, weapon type] pairs.
func loadout() -> Array:
	var out := []
	for id: StringName in Db.ids(&"characters"):
		if id in GameState.active and GameState.member(id).is_alive():
			for type: Variant in GameState.member(id).def().weapon_types:
				out.append([id, StringName(type)])
	return out


func press(action: StringName) -> void:
	if not combat_enabled and action != &"jump" and action != &"leader_next":
		return
	match action:
		&"guard":
			_press_guard()
		&"lock_on":
			lock_target = null if lock_target else director.pick_target(self, facing, 22.0)
			if lock_target:
				Audio.play_sfx(&"lock_on")
		&"weapon_next":
			_cycle_weapon(1)
		&"weapon_prev":
			_cycle_weapon(-1)
		&"leader_next":
			_cycle_leader()
		_:
			_buffer = action
			_buffer_age = 0.0


func _can_swap() -> bool:
	return state in [State.FREE, State.GUARD, State.DODGE] or _can_cancel()


## Weapons are spread over the party, so changing weapon tags in whoever carries it.
func _cycle_weapon(step: int) -> void:
	var options := loadout()
	if not _can_swap() or options.size() < 2:
		return
	var next: Array = options[posmod(options.find([actor_id, weapon]) + step, options.size())]
	use_weapon(next[0], next[1])


func use_weapon(hero: StringName, type: StringName) -> void:
	if hero != actor_id:
		GameState.set_leader(hero)
	if weapon != type:
		equip_type(type)
	Audio.play_sfx(&"weapon_switch")


func _cycle_leader() -> void:
	if not _can_swap():
		return
	var heroes := GameState.active_members().filter(func(m: PartyMember) -> bool: return m.is_alive())
	if heroes.size() > 1:
		heroes.sort_custom(func(a: PartyMember, b: PartyMember) -> bool:
			return Db.ids(&"characters").find(a.id) < Db.ids(&"characters").find(b.id))
		GameState.set_leader(heroes[(heroes.find(member) + 1) % heroes.size()].id)


func _press_guard() -> void:
	# Mashing guard shrinks the parry window; waiting restores it.
	var calm := clampf(_since_last_guard / tuning.parry_spam_reset, 0.0, 1.0)
	_parry_window = lerpf(tuning.parry_window_min, tuning.parry_window, calm)
	_guard_age = 0.0
	_since_last_guard = 0.0


## Buttons are read even while a hit freezes the fighters, or presses made on impact would be lost.
func _physics_process(raw_delta: float) -> void:
	if use_device_input and director:
		_read_devices()
	super(raw_delta)


func _think(delta: float) -> void:
	_buffer_age += delta
	_guard_age += delta
	_since_last_guard += delta
	counter_time = maxf(counter_time - delta, 0.0)
	riposte_time = maxf(riposte_time - delta, 0.0)
	invulnerable_time = maxf(invulnerable_time - delta, 0.0)
	_grapple_wait = maxf(_grapple_wait - delta, 0.0)
	if _combo_timer > 0.0:
		_combo_timer -= delta
		if _combo_timer <= 0.0:
			_set_combo_hits(0)
	if state != State.ATTACK:
		_combo_idle += delta
		if _combo_idle > 0.35:
			_combo = ""
	if is_on_floor():
		_air_dodged = false
	if lock_target and (not is_instance_valid(lock_target) or not lock_target.is_alive()):
		lock_target = null
	_movement_sounds(delta)
	_consume_buffer()


func _movement_sounds(delta: float) -> void:
	var airborne := is_airborne()
	if _was_airborne and not airborne and state != State.GRAPPLE:
		Audio.play_sfx(&"land", 0.7, 0.05)
		var hard := clampf(_fall_speed / 20.0, 0.0, 1.0)
		director.fx.dust(global_position, 5 + int(hard * 9.0))
		if hard > 0.75:
			Feedback.shake(0.25)
			Feedback.rumble(0.3, 0.4, 0.12)
	if airborne:
		_fall_speed = maxf(-velocity.y, 0.0)
	# A puff at the heels when a run breaks off.
	var pace := Vector2(velocity.x, velocity.z).length()
	if state == State.FREE and not airborne and pace < _pace - 0.3 and pace > 3.0 and not _skidded:
		_skidded = true
		director.fx.dust(global_position + facing * 0.3, 5, facing)
	elif pace >= _pace:
		_skidded = false
	_pace = pace
	_was_airborne = airborne
	if state in [State.FREE, State.GUARD] and not airborne:
		_stride += Vector2(velocity.x, velocity.z).length() * delta
		if _stride > 2.1:
			_stride = 0.0
			Audio.play_sfx(step_sound, 0.5, 0.06)
	var low := stamina < max_stamina * 0.25
	if low and not _warned_low:
		Audio.play_sfx(&"low_stamina")
	_warned_low = low


func _read_devices() -> void:
	if not input_enabled:
		move_input = Vector3.ZERO
		guard_held = false
		jump_held = false
		return
	var stick := Controls.move_vector()
	var view := camera.flat_basis() if camera else Basis.IDENTITY
	move_input = view * Vector3(stick.x, 0.0, stick.y)
	jump_held = Input.is_action_pressed(&"jump")
	guard_held = combat_enabled and Input.is_action_pressed(&"guard")
	for action in ACTIONS:
		if Input.is_action_just_pressed(action):
			press(action)


func _can_act() -> bool:
	return state == State.FREE or state == State.GUARD or _can_cancel()


func _can_cancel() -> bool:
	return state == State.ATTACK and move != null and state_time >= move.cancel_at


func _consume_buffer() -> void:
	if _buffer.is_empty():
		return
	if _buffer_age > BUFFER_TIME:
		_buffer = &""
		return
	var action := _buffer
	var used := false
	match action:
		&"attack_light":
			used = _can_attack() and _attack("L")
		&"attack_heavy":
			used = _can_attack() and _attack("H")
		&"dodge":
			# A dodge may also cancel the wind-up of an attack, so the player is never locked in.
			var winding_up := attack_phase() == &"startup"
			used = (_can_act() or winding_up) and _start_dodge()
		&"jump":
			if _can_act() and is_on_floor():
				velocity.y = tuning.jump_velocity
				Audio.play_sfx(&"jump", 1.0, 0.05)
				set_state(State.FREE)
				if visual:
					visual.play_action(&"jump")
				used = true
		&"grapple":
			used = _can_act() and _start_grapple()
		&"engage":
			# The prompt shows as soon as an enemy is stunned, often in mid-swing, so it always answers.
			used = (_can_act() or state == State.ATTACK) and _start_finisher()
	if used:
		_buffer = &""


func _can_attack() -> bool:
	if counter_time > 0.0 and state == State.DODGE and state_time > 0.12:
		return true
	return _can_act()


# --- Attacks -----------------------------------------------------------------

func _attack(input: String) -> bool:
	var moves := CombatLibrary.moveset(weapon, actor_id)
	var aim := facing if move_input.length() < 0.2 else move_input
	var seek := lock_target if lock_target else director.pick_target(self, aim, 12.0 if weapon == &"magic" else 7.0)
	var key: String
	if counter_time > 0.0:
		key = "dodge"
		counter_time = 0.0
		_combo = ""
	elif riposte_time > 0.0 and input == "H":
		key = "riposte"
		riposte_time = 0.0
		_combo = ""
	else:
		var prefix := "a" if is_airborne() else ""
		# A launcher carries the player into the air, so strings restart when the ground state changes.
		if _combo.begins_with("a") != (prefix == "a"):
			_combo = ""
		key = (_combo if not _combo.is_empty() else prefix) + input
		if not moves.has(key):
			key = prefix + input
		_combo = key
	_combo_idle = 0.0
	if seek == null and move_input.length() > 0.2:
		face_direction(move_input)
	start_move(moves[key], seek)
	move_started.emit(move)
	return true


func combo_string() -> String:
	return _combo


func _on_attack_result(victim: CombatActor, _hit: CombatHit, outcome: CombatDefs.Outcome) -> void:
	if outcome == CombatDefs.Outcome.HIT:
		_set_combo_hits(combo_hits + 1)
		_combo_timer = COMBO_RESET
		if is_airborne() and victim.is_airborne() and move and move.rise <= 0.0:
			velocity.y = maxf(velocity.y, 1.5)


func _set_combo_hits(value: int) -> void:
	combo_hits = value
	combo_changed.emit(value)


func _is_calm() -> bool:
	return not director.fighting and lock_target == null and combo_hits == 0


# --- Movement ----------------------------------------------------------------

func _tick_state(delta: float) -> void:
	match state:
		State.GUARD:
			_tick_guard(delta)
		State.DODGE:
			_tick_dodge(delta)
		State.GRAPPLE:
			_tick_grapple(delta)
		State.FINISHER:
			_tick_finisher(delta)
		_:
			super(delta)


## Elin's open parasol carries her: holding jump turns a fall into a slow drift.
func _integrate(delta: float) -> void:
	gliding = jump_held and is_airborne() and state == State.FREE and velocity.y < 0.0 \
			and actor_id == &"elin" and weapon == &"magic"
	visual.gliding = gliding
	if gliding:
		velocity.y = maxf(velocity.y, -tuning.glide_speed)
	super(delta)
	if gliding:
		velocity.y = maxf(velocity.y, -tuning.glide_speed)


func _tick_free(delta: float) -> void:
	if guard_held and is_on_floor():
		set_state(State.GUARD)
		return
	_steer(delta, tuning.run_speed)
	# Walking while locked on keeps the enemy in view; running turns away freely.
	if lock_target and move_input.length() <= WALK_INPUT:
		face_towards(lock_target.global_position, 10.0 * delta)
	elif move_input.length() > 0.1:
		face_direction(move_input, 16.0 * delta)


func _tick_guard(delta: float) -> void:
	if not guard_held:
		set_state(State.FREE)
		return
	_steer(delta, tuning.guard_speed)
	var threat := lock_target if lock_target else director.nearest_hostile(self, 9.0)
	if threat:
		face_towards(threat.global_position, 14.0 * delta)


func _steer(delta: float, speed: float) -> void:
	var stopping := move_input.length() < 0.1
	var ground_rate := tuning.deceleration if stopping else tuning.acceleration
	var rate := ground_rate if is_on_floor() else tuning.air_control
	var flat := Vector3(velocity.x, 0.0, velocity.z).move_toward(move_input.limit_length(1.0) * speed, rate * delta)
	velocity.x = flat.x
	velocity.z = flat.z


func _start_dodge() -> bool:
	if stamina < tuning.dodge_stamina_cost * 0.5 or (is_airborne() and _air_dodged):
		return false
	_air_dodged = is_airborne()
	_dodge_dir = move_input.normalized() if move_input.length() > 0.2 else -facing
	_dodge_perfect = false
	set_state(State.DODGE, tuning.dodge_time)
	spend_stamina(tuning.dodge_stamina_cost)
	_combo = ""
	Audio.play_sfx(&"dodge", 1.0, 0.05)
	if is_on_floor():
		director.fx.dust(global_position, 7, -_dodge_dir)
	if visual:
		visual.play_dodge(_dodge_dir, facing, tuning.dodge_time)
	if director.hit_incoming(self, tuning.perfect_dodge_window):
		_perfect_dodge()
	return true


func _perfect_dodge() -> void:
	if _dodge_perfect:
		return
	_dodge_perfect = true
	counter_time = tuning.dodge_counter_window
	invulnerable_time = maxf(invulnerable_time, 0.5)
	set_stamina(stamina + tuning.dodge_stamina_cost)
	director.start_witch_time()
	director.fx.perfect_dodge(self)
	perfect_dodged.emit()
	Events.perfect_dodge_performed.emit(actor_id)


func _tick_dodge(_delta: float) -> void:
	var t := state_time / tuning.dodge_time
	var speed := tuning.dodge_speed * (1.0 - t * t * 0.8)
	velocity.x = _dodge_dir.x * speed
	velocity.z = _dodge_dir.z * speed
	if is_airborne():
		velocity.y = maxf(velocity.y, -1.0)
	if state_time >= tuning.dodge_time:
		set_state(State.FREE)


# --- Defence -----------------------------------------------------------------

func _stamina_regen_rate() -> float:
	if state == State.GUARD_BREAK:
		return tuning.player_stamina_regen * 2.0
	return tuning.player_stamina_regen * (tuning.guard_regen_mult if state == State.GUARD else 1.0)


func can_be_hit() -> bool:
	return super() and state != State.GRAPPLE


func _try_defend(hit: CombatHit) -> CombatDefs.Outcome:
	if state == State.DODGE and state_time <= tuning.dodge_iframes:
		if state_time <= tuning.perfect_dodge_window:
			_perfect_dodge()
		return CombatDefs.Outcome.EVADED
	if invulnerable_time > 0.0:
		return CombatDefs.Outcome.EVADED
	if hit.move.perilous or is_airborne():
		return CombatDefs.Outcome.HIT
	# A parry also works from neutral and out of attack recovery, as long as guard was just pressed.
	var may_parry := _can_act() and _guard_age <= _parry_window
	if may_parry:
		return _parry(hit)
	if state == State.GUARD and facing.dot(-hit.direction) > -0.2:
		return _block(hit)
	# An open hit already costs health, so it takes less stamina than a blocked one.
	hit.stamina *= 0.5
	return CombatDefs.Outcome.HIT


func _parry(hit: CombatHit) -> CombatDefs.Outcome:
	# A parry costs a little stamina but never breaks the guard.
	_regen_wait = tuning.stamina_regen_delay * 0.5
	set_stamina(maxf(stamina - hit.stamina * tuning.parry_stamina_cost, 1.0))
	riposte_time = tuning.riposte_window
	_since_last_guard = 99.0
	set_state(State.GUARD if guard_held else State.FREE)
	face_direction(-hit.direction)
	if visual:
		visual.play_action(&"parry", 0.25)
	if not hit.ranged and hit.attacker is CombatEnemy:
		(hit.attacker as CombatEnemy).be_parried(hit)
	parried.emit(hit.attacker)
	Events.parry_performed.emit(actor_id)
	return CombatDefs.Outcome.PARRIED


func _block(hit: CombatHit) -> CombatDefs.Outcome:
	spend_stamina(hit.stamina * tuning.guard_stamina_cost)
	set_hp(maxf(hp - hit.damage * tuning.guard_chip, 1.0))
	if stamina <= 0.0:
		_on_stamina_empty(hit)
		return CombatDefs.Outcome.GUARD_BROKEN
	velocity = hit.direction * (hit.move.push * 0.6 + 1.0)
	if visual:
		visual.play_action(&"guard_hit_heavy" if hit.move.heavy else &"guard_hit", 0.4 if hit.move.heavy else 0.2)
	return CombatDefs.Outcome.BLOCKED


func _on_stamina_empty(_hit: CombatHit) -> void:
	set_state(State.GUARD_BREAK, tuning.guard_break_time)
	if visual:
		visual.play_action(&"guard_break", tuning.guard_break_time)
	guard_broken.emit()


func receive_hit(hit: CombatHit) -> CombatDefs.Outcome:
	var open := state == State.GUARD_BREAK
	var outcome := super(hit)
	if outcome == CombatDefs.Outcome.HIT:
		_combo = ""
		_buffer = &""
		_set_combo_hits(0)
		# Losing the stamina war hands the enemy the first turn.
		if open and is_alive():
			director.enemy_ambush(hit.attacker)
	return outcome


## A fallen leader is replaced by the next standing hero; the field is only lost with the whole party.
func _on_hp_empty(_hit: CombatHit) -> bool:
	for next in GameState.active_members():
		if next.is_alive():
			GameState.set_leader(next.id)
			invulnerable_time = 1.5
			set_stamina(max_stamina)
			set_state(State.FREE)
			return true
	die()
	return true


## Puts a defeated player back on their feet, for example at a checkpoint.
func revive() -> void:
	state = State.FREE
	collision_layer = LAYER_PLAYER
	refresh_stats()
	set_stamina(max_stamina)
	invulnerable_time = 2.0


func _on_state_finished() -> void:
	if state == State.KNOCKDOWN or state == State.GUARD_BREAK:
		invulnerable_time = 0.6
	set_state(State.FREE)


# --- Grapple -----------------------------------------------------------------

func grapple_candidate() -> CombatEnemy:
	var aim := facing if move_input.length() < 0.2 else move_input
	var found := lock_target if lock_target else director.pick_target(self, aim, tuning.grapple_range)
	# The hook only works on enemies that have noticed the player.
	if found is CombatEnemy and (found as CombatEnemy).is_aggroed() \
			and center().distance_to(found.center()) <= tuning.grapple_range:
		return found
	return null


func _start_grapple() -> bool:
	if _grapple_wait > 0.0:
		return false
	var found := grapple_candidate()
	if found == null or not found.can_be_hit():
		return false
	_grapple_target = found
	# Light enemies fly to the player. Heavy ones pull the player in, and so does an enemy that is
	# already in the air while the player is not, so the hook always leads into an air combo.
	_grapple_pulls_self = not found.light or found.is_airborne() and is_on_floor()
	_grapple_wait = tuning.grapple_cooldown
	_combo = ""
	velocity = Vector3.ZERO
	face_towards(found.global_position)
	set_state(State.GRAPPLE, 0.8)
	director.fx.grapple(self, found)
	if visual:
		visual.play_action(&"grapple_throw", 0.15)
	return true


func _tick_grapple(_delta: float) -> void:
	if not is_instance_valid(_grapple_target) \
			or not (_grapple_target.can_be_hit() or _grapple_target.state == State.HELD):
		_end_grapple()
		return
	if state_time < 0.12:
		return
	var offset := _grapple_target.center() - center()
	var arrived := offset.length() <= tuning.grapple_stop_distance + _grapple_target.body_radius
	if arrived or state_time >= state_length:
		_end_grapple()
	elif _grapple_pulls_self:
		velocity = offset.normalized() * tuning.grapple_speed
		if _grapple_target.is_airborne():
			_grapple_target.velocity = Vector3.ZERO
	else:
		_grapple_target.reel_to(center() + facing * tuning.grapple_stop_distance, tuning.grapple_speed)


func _end_grapple() -> void:
	velocity = Vector3.ZERO
	if is_instance_valid(_grapple_target):
		_grapple_target.end_reel(is_airborne())
		if is_airborne():
			velocity.y = 3.0
	_grapple_target = null
	set_state(State.FREE)
	invulnerable_time = maxf(invulnerable_time, 0.15)


# --- Deathblow and battle start ----------------------------------------------

func finisher_candidate() -> CombatEnemy:
	return director.stunned_enemy_near(self)


func _start_finisher() -> bool:
	var found := finisher_candidate()
	if found == null:
		return false
	_finisher_target = found
	_finisher_hit = false
	_finisher_struck = false
	_finisher_sounded = false
	_finisher_from = global_position
	velocity = Vector3.ZERO
	face_towards(found.global_position)
	found.hold_for_finisher()
	set_state(State.FINISHER, _finisher_length())
	director.begin_finisher(self, found)
	if visual:
		visual.play_action(&"deathblow", state_length)
	return true


func _finisher_length() -> float:
	return 0.35 if Settings.skip_animations() else 1.25 / Settings.animation_speed()


func _tick_finisher(_delta: float) -> void:
	if use_device_input and Input.is_action_just_pressed(&"skip_animation"):
		state_time = state_length
	if not is_instance_valid(_finisher_target):
		set_state(State.FREE)
		return
	# The weapon goes in, holds, and is torn out, as in the deathblow clip.
	var hit_at := state_length * FINISHER_IN
	var strike_at := state_length * FINISHER_OUT
	var goal := _finisher_target.global_position \
			- facing * (_finisher_target.body_radius + body_radius + 0.6)
	if _finisher_target.is_airborne():
		goal.y = _finisher_target.global_position.y + 0.3
	else:
		goal.y = _finisher_target.global_position.y
	# The sound builds up for 0.2 seconds before its impact.
	if not _finisher_sounded and state_time >= hit_at - 0.2:
		_finisher_sounded = true
		Audio.play_sfx(&"deathblow")
	if state_time < hit_at:
		var t := clampf(state_time / hit_at, 0.0, 1.0)
		global_position = _finisher_from.lerp(goal, t * t)
		if _finisher_target.is_airborne():
			global_position.y += sin(t * PI) * 1.2
	elif not _finisher_hit:
		_finisher_hit = true
		global_position = goal
		director.finisher_contact(_finisher_target)
	elif state_time >= strike_at and not _finisher_struck:
		_finisher_struck = true
		director.finisher_strike(self, _finisher_target)
	if state_time >= state_length:
		var ended := _finisher_target
		_finisher_target = null
		invulnerable_time = 0.5
		set_state(State.FREE)
		director.end_finisher(self, ended)
