class_name CombatCompanion
extends Node3D
## The story guest, walking at the leader's side where the camera shows them, or in the leader's
## footsteps where there is no room. Takes no part in field fights: enemies do not see them, and
## they stand further off until the danger is over.

const SIDE := 1.55
const FIGHT_SIDE := 3.6
const GAP := 1.9
## Closer to the lens than this, the guest dissolves from view.
const FADE_FROM := 2.6
const FADE_TO := 1.7
const MAX_STEPS := 60
const STEP := 0.25

var leader: CombatPlayer
var shown: StringName = &""

var _visual: CombatVisual
var _steps: Array[Vector3] = []
var _velocity := Vector3.ZERO
var _facing := Vector3.FORWARD
## 1 for the right of the screen, -1 for the left.
var _side := 1.0
var _probe := SphereShape3D.new()
var _faded := 0.0


func _ready() -> void:
	top_level = true
	_probe.radius = 0.35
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
		_faded = 0.0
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
	var goal := _goal()
	if here.distance_to(global_position) > 18.0:
		# Left behind by a grapple or a fall: catch up out of sight.
		global_position = goal
	var way := goal - global_position
	var wanted := Vector3.ZERO
	if way.length() > 0.15:
		# Matching the leader's pace first keeps the place beside them while running.
		var pace := Vector3(leader.velocity.x, 0.0, leader.velocity.z)
		wanted = (pace + way * 4.0).limit_length(leader.tuning.run_speed * 1.35)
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
	_fade(delta)


func _goal() -> Vector3:
	var away := FIGHT_SIDE if leader.director.fighting else SIDE
	for side: float in [_side, -_side]:
		var spot: Variant = _beside(side * away)
		if spot != null:
			_side = side
			return spot
	if _steps.is_empty() or leader.global_position.distance_to(global_position) < GAP:
		return global_position
	return _steps[mini(int(GAP / STEP), _steps.size() - 1)]


## The place beside the leader as the camera sees it, or null where a wall or a drop is in the way.
func _beside(offset: float) -> Variant:
	var view := leader.camera.flat_basis() if leader.camera else leader.global_basis
	var space := get_world_3d().direct_space_state
	var start := leader.global_position + Vector3.UP * 0.9
	# A little further into the picture than the leader, so the lens never passes through them.
	var motion := view.x * offset - view.z * 0.5
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _probe
	query.transform = Transform3D(Basis.IDENTITY, start)
	query.motion = motion
	query.collision_mask = CombatActor.LAYER_WORLD
	if space.cast_motion(query)[0] < 0.95:
		return null
	var point := start + motion
	var drop := 2.0 if not leader.is_airborne() else 12.0
	var floor_query := PhysicsRayQueryParameters3D.create(point, point + Vector3.DOWN * drop, CombatActor.LAYER_WORLD)
	var ground := space.intersect_ray(floor_query)
	return ground.position if not ground.is_empty() else null


func _fade(delta: float) -> void:
	var lens := get_viewport().get_camera_3d()
	var wanted := 0.0
	if lens:
		var chest := global_position + Vector3.UP * 1.1
		wanted = clampf(inverse_lerp(FADE_FROM, FADE_TO, lens.global_position.distance_to(chest)), 0.0, 1.0)
	var next := move_toward(_faded, wanted, delta * 5.0)
	if next != _faded:
		_faded = next
		_visual.set_dissolve(_faded)
		_visual.visible = _faded < 0.98
