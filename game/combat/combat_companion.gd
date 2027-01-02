class_name CombatCompanion
extends Node3D
## The story guest, walking in the leader's footsteps. Takes no part in field fights: enemies do
## not see them, and they stop further back until the danger is over.

const GAP := 1.9
const FIGHT_GAP := 5.0
const MAX_STEPS := 60
const STEP := 0.25

var leader: CombatPlayer
var shown: StringName = &""

var _visual: CombatVisual
var _steps: Array[Vector3] = []
var _velocity := Vector3.ZERO
var _facing := Vector3.FORWARD


func _ready() -> void:
	top_level = true
	Events.party_changed.connect(refresh)
	refresh()


func refresh() -> void:
	var guest: Variant = GameState.get(&"guest")
	var id: StringName = guest if guest else &""
	if id in GameState.active or not GameState.members.has(id):
		id = &""
	if id == shown:
		return
	shown = id
	if _visual:
		_visual.queue_free()
		_visual = null
	if id:
		_visual = CombatVisual.create(Assets.character_model(id), 1.0, Color.WHITE)
		add_child(_visual)
		_visual.set_weapon(GameState.member(id).weapon_type())
		_steps.clear()
		_facing = leader.facing
		global_position = leader.global_position - leader.facing * GAP


func _physics_process(delta: float) -> void:
	if _visual == null or delta <= 0.0:
		return
	var here := leader.global_position
	if _steps.is_empty() or _steps[0].distance_to(here) > STEP:
		# Footsteps are only taken on the ground, so jumps are not copied.
		if not leader.is_airborne():
			_steps.push_front(here)
			if _steps.size() > MAX_STEPS:
				_steps.pop_back()
	var gap := FIGHT_GAP if leader.director.fighting else GAP
	var goal := global_position
	if here.distance_to(global_position) > gap and not _steps.is_empty():
		goal = _steps[mini(int(gap / STEP), _steps.size() - 1)]
	if here.distance_to(global_position) > 18.0:
		# Left behind by a grapple or a fall: catch up out of sight.
		global_position = goal
	var way := goal - global_position
	var wanted := Vector3.ZERO
	if way.length() > 0.15:
		wanted = way.normalized() * clampf(way.length() * 4.0, 1.2, leader.tuning.run_speed * 1.15)
	_velocity = _velocity.lerp(wanted, 1.0 - exp(-10.0 * delta))
	if way.length() <= 0.15 and _velocity.length() < 0.3:
		_velocity = Vector3.ZERO
	global_position += _velocity * delta
	var look := _velocity if _velocity.length() > 0.5 else here - global_position
	look.y = 0.0
	if look.length() > 0.1:
		var yaw := lerp_angle(atan2(-_facing.x, -_facing.z), atan2(-look.x, -look.z), 1.0 - exp(-9.0 * delta))
		_facing = Vector3(-sin(yaw), 0.0, -cos(yaw))
		global_rotation = Vector3(0.0, yaw, 0.0)
	var flat := Vector3(_velocity.x, 0.0, _velocity.z)
	_visual.set_locomotion(CombatActor.State.FREE, flat, _facing, false, delta, not leader.director.fighting)
