class_name CombatDirector
extends Node3D
## Runs the fight around the player: who is fighting, who may attack, projectiles, and the hand-off
## to the turn-based battle through Encounters. Created by the player.

signal enemy_defeated(enemy: CombatEnemy)
signal player_defeated
## True while any enemy is after the player.
signal fighting_changed(fighting: bool)
signal hit_reported(hit: CombatHit, outcome: CombatDefs.Outcome)
signal field_cleared

const MAX_ATTACKERS := 2
const COMBAT_BGM := &"combat"
const GROUP := &"combat_director"

@export var tuning: CombatTuning

var player: CombatPlayer
var enemies: Array[CombatEnemy] = []
var fx: CombatFx
var in_encounter := false
var fighting := false
## Turn off where another track should keep playing, such as scripted scenes.
var combat_music := true

var _attackers: Array[CombatEnemy] = []
var _witch_time := 0.0
var _calm_time := 0.0
var _calm_bgm: StringName = &""
var _request: EncounterRequest
var _in_battle: Array[CombatEnemy] = []
var _projectiles: Array[CombatProjectile] = []


func _init() -> void:
	tuning = CombatTuning.new()
	fx = CombatFx.new()


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	add_to_group(GROUP)
	fx.name = "Fx"
	add_child(fx)
	player.died.connect(func(_a: CombatActor) -> void: player_defeated.emit())
	Events.encounter_ended.connect(_on_encounter_ended)
	DevMode.register_tuning("Combat", tuning)
	# Enemies may have been placed before the player.
	for node in get_tree().get_nodes_in_group(&"enemies"):
		if node is CombatEnemy and (node as CombatEnemy).director == null and not _is_leaving(node):
			_adopt(node)


func _exit_tree() -> void:
	if _finishing or in_encounter:
		Menus.locked = false


## Called by every enemy; does nothing until a player exists.
static func register(enemy: CombatEnemy) -> void:
	for node in enemy.get_tree().get_nodes_in_group(GROUP):
		if not _is_leaving(node):
			(node as CombatDirector)._adopt(enemy)
			return


## After a scene change the old scene stays in the tree until the frame ends, and only its root
## is marked for deletion. Enemies that joined its director would freeze once it is gone.
static func _is_leaving(node: Node) -> bool:
	while node:
		if node.is_queued_for_deletion():
			return true
		node = node.get_parent()
	return false


func _adopt(enemy: CombatEnemy) -> void:
	enemy.director = self
	enemy.tuning = tuning
	enemy.hit_power = enemy.def.attack_power * tuning.enemy_power_mult
	enemy.max_stamina = enemy.def.stamina * tuning.enemy_stamina_mult
	enemy.set_stamina(enemy.max_stamina)
	enemies.append(enemy)
	enemy.died.connect(_on_enemy_died)
	enemy.tree_exited.connect(_on_enemy_left.bind(enemy))


## A battle also takes the whole field out of the tree, and those enemies come back.
func _on_enemy_left(enemy: CombatEnemy) -> void:
	if not in_encounter or enemy.is_queued_for_deletion():
		enemies.erase(enemy)
		release_attack_token(enemy)


func remove_enemy(enemy: CombatEnemy) -> void:
	release_attack_token(enemy)
	enemies.erase(enemy)
	if player and player.lock_target == enemy:
		player.lock_target = null
	enemy.queue_free()
	if enemies.is_empty():
		field_cleared.emit()


## Combat music takes over when an enemy notices the player and hands back a few seconds after.
func _update_fighting(delta: float) -> void:
	var active := enemies.any(func(e: CombatEnemy) -> bool: return e.is_alive() and e.is_aggroed())
	_calm_time = 0.0 if active else _calm_time + delta
	if active and not fighting:
		fighting = true
		fighting_changed.emit(true)
		_play_fight_music()
	elif fighting and _calm_time > 3.0:
		fighting = false
		fighting_changed.emit(false)
		_play_calm_music()


func _play_fight_music() -> void:
	if combat_music:
		if Audio.current_bgm != COMBAT_BGM:
			_calm_bgm = Audio.current_bgm
		Audio.play_bgm(COMBAT_BGM)
		Audio.set_intensity(1.0)


func _play_calm_music() -> void:
	if not combat_music:
		return
	if _calm_bgm:
		Audio.play_bgm(_calm_bgm)
	else:
		Audio.set_intensity(0.0)


func _physics_process(delta: float) -> void:
	_update_fighting(delta)
	if _witch_time > 0.0:
		_witch_time -= delta
		if _witch_time <= 0.0:
			_set_enemy_time(1.0)


## Freezes the fighters while the battle transition plays.
func set_paused(paused: bool) -> void:
	var mode := Node.PROCESS_MODE_DISABLED if paused else Node.PROCESS_MODE_INHERIT
	player.process_mode = mode
	for enemy in enemies:
		enemy.process_mode = mode


# --- Queries -----------------------------------------------------------------

func hostiles_of(actor: CombatActor) -> Array[CombatActor]:
	var out: Array[CombatActor] = []
	if actor.team == 0:
		for enemy in enemies:
			if enemy.can_be_hit():
				out.append(enemy)
	elif player and player.can_be_hit():
		out.append(player)
	return out


func nearest_hostile(actor: CombatActor, radius: float) -> CombatActor:
	var best: CombatActor = null
	for other in hostiles_of(actor):
		var d := actor.global_position.distance_to(other.global_position)
		if d < radius:
			radius = d
			best = other
	return best


## Soft targeting: prefers enemies close to the aimed direction, then close ones.
func pick_target(actor: CombatActor, aim: Vector3, radius: float) -> CombatActor:
	var best: CombatActor = null
	var best_score := INF
	aim.y = 0.0
	for other in hostiles_of(actor):
		var offset := other.global_position - actor.global_position
		offset.y *= 0.5
		var distance := offset.length()
		if distance > radius:
			continue
		offset.y = 0.0
		var angle := aim.angle_to(offset) if aim.length() > 0.01 and offset.length() > 0.01 else 0.0
		var score := distance + angle * 3.0
		if score < best_score:
			best_score = score
			best = other
	return best


func has_line_of_sight(from: CombatActor, to: CombatActor) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from.center(), to.center(), CombatActor.LAYER_WORLD)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func separation(enemy: CombatEnemy) -> Vector3:
	var push := Vector3.ZERO
	for other in enemies:
		if other == enemy or not other.is_alive():
			continue
		var away := enemy.global_position - other.global_position
		away.y = 0.0
		var gap := away.length() - enemy.body_radius - other.body_radius
		if gap < 1.0 and away.length() > 0.01:
			push += away.normalized() * (1.0 - gap) * 3.0
	return push


## True when an enemy attack is about to land on the actor within `window` seconds.
func hit_incoming(actor: CombatActor, window: float) -> bool:
	for enemy in enemies:
		if enemy.state != CombatActor.State.ATTACK or enemy.move == null:
			continue
		var until := enemy.move.startup - enemy.state_time
		if until > window or enemy.state_time > enemy.move.startup + enemy.move.active:
			continue
		match enemy.move.kind:
			CombatMove.Kind.MELEE:
				if enemy.in_arc(actor, enemy.move.reach, enemy.move.arc, 0.6):
					return true
			CombatMove.Kind.BURST:
				if enemy.burst_point(enemy.move).distance_to(actor.center()) <= enemy.move.radius + 0.6:
					return true
	for shot in _projectiles:
		if is_instance_valid(shot) and shot.team != actor.team and shot.time_to(actor) <= window:
			return true
	return false


# --- Turn taking and aggro ---------------------------------------------------

func request_attack_token(enemy: CombatEnemy) -> bool:
	if in_encounter or _attackers.size() >= MAX_ATTACKERS:
		return false
	if not _attackers.has(enemy):
		_attackers.append(enemy)
	return true


func release_attack_token(enemy: CombatEnemy) -> void:
	_attackers.erase(enemy)


func spread_aggro(from: CombatEnemy) -> void:
	for other in enemies:
		var same_group := from.group_id and other.group_id == from.group_id
		if other != from and (same_group or other.global_position.distance_to(from.global_position) < 8.0):
			other.aggro(false)


func start_witch_time() -> void:
	_witch_time = tuning.witch_time
	_set_enemy_time(tuning.witch_time_scale)


func _set_enemy_time(scale_to: float) -> void:
	for enemy in enemies:
		enemy.time_scale = scale_to
	for shot in _projectiles:
		if is_instance_valid(shot) and shot.team != 0:
			shot.time_scale = scale_to


# --- Attacks that leave the body ---------------------------------------------

func spawn_projectiles(from: CombatActor, with: CombatMove, at: CombatActor) -> void:
	for i in with.projectile_count:
		var spread := (i - (with.projectile_count - 1) * 0.5) * 16.0
		var shot := CombatProjectile.new()
		shot.setup(from, with, at, spread)
		if from.team != 0 and _witch_time > 0.0:
			shot.time_scale = tuning.witch_time_scale
		_projectiles.append(shot)
		shot.tree_exiting.connect(func() -> void: _projectiles.erase(shot))
		add_child(shot)
		shot.global_position = from.center() + from.facing * 0.6


func spawn_burst(from: CombatActor, with: CombatMove, point: Vector3) -> void:
	fx.burst(point, with.radius, CombatDefs.weapon_color(from.weapon))
	for victim in hostiles_of(from):
		if victim.center().distance_to(point) <= with.radius + victim.body_radius:
			var away := victim.center() - point
			away.y = 0.0
			if away.length() < 0.3:
				away = victim.global_position - from.global_position
			from.deliver(victim, with, away, true)


## A spiked enemy hits the ground and shakes the stamina of everything around it.
func ground_slam(actor: CombatActor) -> void:
	fx.slam(actor.global_position)
	for other in enemies:
		if other != actor and other.can_be_hit() and not other.is_stunned() \
				and other.global_position.distance_to(actor.global_position) < 3.0:
			other.spend_stamina(12.0)
			if other.stamina <= 0.0:
				other._on_stamina_empty(null)


func report_hit(hit: CombatHit, outcome: CombatDefs.Outcome) -> void:
	fx.on_hit(hit, outcome)
	hit_reported.emit(hit, outcome)


func _on_enemy_died(actor: CombatActor) -> void:
	var enemy := actor as CombatEnemy
	release_attack_token(enemy)
	Encounters.field_kill(enemy.enemy_id, enemy.level, enemy.spawn_id)
	enemy_defeated.emit(enemy)
	fx.kill(enemy)
	var tween := enemy.create_tween()
	tween.tween_interval(0.5)
	tween.tween_method(enemy.visual.set_dissolve, 0.0, 1.0, 0.6)
	tween.tween_callback(remove_enemy.bind(enemy))


# --- Deathblow and battle hand-off -------------------------------------------

var _finishing: CombatEnemy


func stunned_enemy_near(from: CombatActor) -> CombatEnemy:
	var best: CombatEnemy = null
	var best_distance := INF
	for enemy in enemies:
		if not enemy.is_stunned():
			continue
		var allowed := tuning.air_engage_range if enemy.is_air_stunned() else tuning.engage_range
		var d := from.global_position.distance_to(enemy.global_position)
		if d <= allowed and d < best_distance:
			best_distance = d
			best = enemy
	return best


func begin_finisher(from: CombatPlayer, enemy: CombatEnemy) -> void:
	_finishing = enemy
	Menus.locked = true
	for other in enemies:
		if other != enemy:
			other.ai_enabled = false
			if other.state in [CombatActor.State.ATTACK, CombatActor.State.GUARD]:
				other.set_state(CombatActor.State.FREE)
	for shot in _projectiles.duplicate():
		shot.queue_free()
	fx.finisher_begin(from, enemy, enemy.was_air_stunned())


func is_finishing() -> bool:
	return is_instance_valid(_finishing)


func finisher_contact(enemy: CombatEnemy) -> void:
	fx.finisher_contact(enemy)


func finisher_strike(_from: CombatPlayer, enemy: CombatEnemy) -> void:
	var kills := enemy.can_deathblow()
	fx.finisher_strike(enemy, kills, enemy.was_air_stunned())
	if kills:
		enemy.die()


func end_finisher(_from: CombatPlayer, enemy: CombatEnemy) -> void:
	_finishing = null
	Menus.locked = false
	for other in enemies:
		other.ai_enabled = true
	if is_instance_valid(enemy) and enemy.is_alive():
		start_battle(enemy, &"air_stun" if enemy.was_air_stunned() else &"ground_stun")


## The player's guard was broken and then hit: the enemy opens the battle.
func enemy_ambush(by: CombatActor) -> void:
	if by is CombatEnemy and by.is_alive():
		start_battle(by as CombatEnemy, &"ambushed")


func build_request(lead: CombatEnemy, opening: StringName) -> EncounterRequest:
	var request := EncounterRequest.new()
	request.opening = opening
	request.character_id = player.actor_id
	request.weapon_type = player.weapon
	request.arena = GameState.location
	request.is_boss = lead.def.weight == &"boss"
	request.can_escape = not request.is_boss
	if request.is_boss:
		request.bgm = &"boss"
	_in_battle = [lead]
	var others := enemies.filter(func(other: CombatEnemy) -> bool:
		return other != lead and other.is_alive() and (other.is_aggroed() or other.is_stunned()) \
				and other.global_position.distance_to(lead.global_position) <= tuning.join_radius)
	others.sort_custom(func(a: CombatEnemy, b: CombatEnemy) -> bool:
		return a.global_position.distance_squared_to(lead.global_position) \
				< b.global_position.distance_squared_to(lead.global_position))
	_in_battle.append_array(others.slice(0, tuning.max_battle_enemies - 1))
	for enemy in _in_battle:
		request.add_enemy(enemy.enemy_id, enemy.level,
			maxf(enemy.hp / enemy.max_hp, tuning.carry_hp_floor), enemy.spawn_id)
	return request


func start_battle(lead: CombatEnemy, opening: StringName) -> void:
	if in_encounter or Encounters.is_active():
		return
	in_encounter = true
	Menus.locked = true
	if not fighting:
		_calm_bgm = Audio.current_bgm if Audio.current_bgm != COMBAT_BGM else &""
	_request = build_request(lead, opening)
	fx.battle_transition(opening == &"ambushed")
	# Let the current physics step finish before the field is frozen.
	set_paused.call_deferred(true)
	var pause := 0.1 if Settings.skip_animations() else 0.35
	# On fx, because it keeps running while the fighters are frozen and ends with the scene.
	var tween := fx.create_tween().set_ignore_time_scale()
	tween.tween_interval(pause)
	tween.tween_callback(func() -> void:
		Menus.locked = false
		Encounters.start(_request))


func _on_encounter_ended(request: EncounterRequest, result: EncounterResult) -> void:
	if not in_encounter or request != _request:
		return
	in_encounter = false
	_request = null
	_attackers.clear()
	set_paused(false)
	for enemy in _in_battle:
		if not is_instance_valid(enemy):
			continue
		if result.outcome == &"victory":
			enemy_defeated.emit(enemy)
			remove_enemy(enemy)
		else:
			enemy.recover(2.5)
	_in_battle = []
	player.set_state(CombatActor.State.FREE)
	player.refresh_stats()
	player.set_stamina(player.max_stamina)
	player.invulnerable_time = 2.0
	# The battle changed the track. Pick up whichever one fits the field now.
	if combat_music and _calm_bgm:
		Audio.play_bgm(_calm_bgm)
	elif combat_music:
		Audio.play_bgm(COMBAT_BGM)
	if fighting and enemies.any(func(e: CombatEnemy) -> bool: return e.is_aggroed()):
		_play_fight_music()
	else:
		_play_calm_music()
		fighting = false
	if result.outcome == &"defeat":
		player_defeated.emit()
