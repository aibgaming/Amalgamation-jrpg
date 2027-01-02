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
	var ball := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	var size := 0.28 if move.heavy else 0.17
	mesh.radius = size
	mesh.height = size * 2.0
	mesh.material = CombatFx.glow_material(CombatDefs.weapon_color(source.weapon))
	ball.mesh = mesh
	add_child(ball)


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
