class_name CombatGrappleLine
extends MeshInstance3D
## The hook line drawn while the player is in the grapple state.

var from: CombatActor
var to: CombatActor
var _age := 0.0


func _ready() -> void:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.025
	cylinder.bottom_radius = 0.025
	cylinder.height = 1.0
	cylinder.material = CombatFx.glow_material(Color("7df9ff"))
	mesh = cylinder


func _process(delta: float) -> void:
	_age += delta
	if not is_instance_valid(from) or not is_instance_valid(to) or from.state != CombatActor.State.GRAPPLE:
		queue_free()
		return
	var start := from.center()
	var end := start.lerp(to.center(), clampf(_age / 0.12, 0.0, 1.0))
	var along := end - start
	if along.length() < 0.05:
		return
	var up := along.normalized()
	var side := up.cross(Vector3.UP if absf(up.y) < 0.95 else Vector3.RIGHT).normalized()
	global_transform = Transform3D(side, up * along.length(), side.cross(up), (start + end) * 0.5)
