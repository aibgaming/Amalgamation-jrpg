class_name SightLines
extends RefCounted
## Everything a city draws, as triangles, so a camera can tell what would stand in its way.
## Many drawn things, such as beams and awnings, have no collider, so physics alone cannot say.

var _parts: Array = []


func _init(city: Node3D) -> void:
	_collect(city)


## People move and fade out by themselves, so they are left out.
func _collect(node: Node) -> void:
	for c in node.get_children():
		if c is WorldFigure or c is CharacterBody3D or c is WorldInteractable or c is Camera3D:
			continue
		if c is MeshInstance3D and c.mesh:
			var faces: TriangleMesh = c.mesh.generate_triangle_mesh()
			if faces:
				var at: Transform3D = c.global_transform
				_parts.append([at.affine_inverse(), faces, (at * c.mesh.get_aabb()).grow(0.1)])
		_collect(c)


func clear(a: Vector3, b: Vector3) -> bool:
	for p: Array in _parts:
		if (p[2] as AABB).intersects_segment(a, b) or (p[2] as AABB).has_point(a):
			var inv: Transform3D = p[0]
			if not (p[1] as TriangleMesh).intersect_segment(inv * a, inv * b).is_empty():
				return false
	return true
