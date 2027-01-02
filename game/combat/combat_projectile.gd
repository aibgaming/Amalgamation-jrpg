class_name CombatProjectile
extends Node3D
## A homing shot. Parrying one sends it back at its owner.

const LIFETIME := 2.2

var source: CombatActor
var move: CombatMove
var target: CombatActor
var team := 0
var velocity := Vector3.ZERO
var time_scale := 1.0

var _age := 0.0
var _moth: Node3D
var _phase := randf() * TAU
var _wings: Array[MeshInstance3D] = []
var _turn_rate := 3.0


func setup(from: CombatActor, with: CombatMove, at: CombatActor, spread_degrees: float) -> void:
	source = from
	move = with
	target = at
	team = from.team
	var aim := from.facing
	if is_instance_valid(at):
		aim = (at.center() - from.center()).normalized()
	velocity = aim.rotated(Vector3.UP, deg_to_rad(spread_degrees)) * with.projectile_speed
	# Player shots home hard so air strings connect; enemy shots can be sidestepped.
	_turn_rate = 9.0 if team == 0 else 1.1


func _ready() -> void:
	if source.actor_id == &"elin":
		_build_moth()
		return
	var ball := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	var size := 0.28 if move.heavy else 0.17
	mesh.radius = size
	mesh.height = size * 2.0
	mesh.material = CombatFx.glow_material(CombatDefs.weapon_color(source.weapon))
	ball.mesh = mesh
	add_child(ball)


## Elin's shots are folded paper moths: two beating wings that bank as they fly.
func _build_moth() -> void:
	_moth = Node3D.new()
	add_child(_moth)
	var size := 0.5 if move.heavy else 0.34
	for side: float in [-1.0, 1.0]:
		var mesh := ImmediateMesh.new()
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, CombatFx.glow_material(Color("f3e9ff") if side > 0.0 else Color("cda6ff")))
		for corner: Vector3 in [Vector3(0, 0, -0.5), Vector3(1.1, 0, -0.75), Vector3(0.75, 0, 0.1),
				Vector3(0, 0, -0.1), Vector3(0.75, 0, 0.1), Vector3(0.6, 0, 0.7)]:
			mesh.surface_add_vertex(Vector3(corner.x * side, corner.y, corner.z) * size)
		mesh.surface_end()
		var wing := MeshInstance3D.new()
		wing.mesh = mesh
		_moth.add_child(wing)
		_wings.append(wing)


func _process(_delta: float) -> void:
	if _moth == null:
		return
	if velocity.length() > 0.1 and absf(velocity.normalized().y) < 0.98:
		_moth.look_at(global_position + velocity)
	var beat := sin(_age * 34.0 + _phase) * 0.9 + 0.35
	_wings[0].rotation.z = -beat
	_wings[1].rotation.z = beat
	_moth.position.y = sin(_age * 11.0 + _phase) * 0.12


## Seconds until this shot could reach the actor, or INF when it is flying away.
func time_to(actor: CombatActor) -> float:
	var offset := actor.center() - global_position
	var closing := velocity.dot(offset.normalized())
	return maxf(offset.length() - actor.body_radius - 0.2, 0.0) / closing if closing > 1.0 else INF


func _physics_process(raw_delta: float) -> void:
	var delta := raw_delta * time_scale
	_age += delta
	if _age > LIFETIME or not is_instance_valid(source):
		queue_free()
		return
	if is_instance_valid(target) and target.can_be_hit():
		var wanted := (target.center() - global_position).normalized() * velocity.length()
		velocity = velocity.lerp(wanted, clampf(_turn_rate * delta, 0.0, 1.0)).normalized() * velocity.length()
	var from := global_position
	var to := from + velocity * delta
	for victim in source.director.hostiles_of(source):
		var closest := Geometry3D.get_closest_point_to_segment(victim.center(), from, to)
		if closest.distance_to(victim.center()) <= victim.body_radius + 0.45:
			_strike(victim)
			return
	var query := PhysicsRayQueryParameters3D.create(from, to, CombatActor.LAYER_WORLD)
	if not get_world_3d().direct_space_state.intersect_ray(query).is_empty():
		queue_free()
		return
	global_position = to


func _strike(victim: CombatActor) -> void:
	var outcome := source.deliver(victim, move, velocity, true)
	match outcome:
		CombatDefs.Outcome.EVADED, CombatDefs.Outcome.IGNORED:
			# Fly on past a dodging target instead of turning back into it.
			target = null
			global_position += velocity * get_physics_process_delta_time()
		CombatDefs.Outcome.PARRIED:
			target = source
			source = victim
			team = victim.team
			time_scale = 1.0
			velocity = (target.center() - global_position).normalized() * velocity.length() * 1.6
			_turn_rate = 9.0
			_age = 0.0
		_:
			queue_free()
