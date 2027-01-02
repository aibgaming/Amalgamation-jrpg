class_name BattleVfx
extends Node3D
## Effects built from flat shards in code. One shape per element, no textures.

var _aura: CPUParticles3D
var _ring: MeshInstance3D
var _ring_mat: StandardMaterial3D


func _ready() -> void:
	_aura = _particles(Color.WHITE, 26, 0.9)
	_aura.one_shot = false
	_aura.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_aura.emission_ring_axis = Vector3.UP
	_aura.emission_ring_radius = 0.8
	_aura.emission_ring_inner_radius = 0.6
	_aura.emission_ring_height = 0.1
	_aura.direction = Vector3.UP
	_aura.spread = 6.0
	_aura.initial_velocity_min = 1.0
	_aura.initial_velocity_max = 2.6
	_aura.gravity = Vector3.ZERO
	_aura.emitting = false
	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.72
	torus.outer_radius = 0.78
	torus.rings = 6
	torus.ring_segments = 4
	_ring.mesh = torus
	_ring_mat = _flat(Color.WHITE)
	_ring.material_override = _ring_mat
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.hide()
	add_child(_ring)


func _process(delta: float) -> void:
	_ring.rotation.y += delta * 1.4


## The glow under a hero while an action is only highlighted.
func aura(actor: BattleActor, color: Color) -> void:
	_ring.show()
	_ring.global_position = actor.global_position + Vector3.UP * 0.03
	_ring_mat.albedo_color = color
	_aura.global_position = actor.global_position
	_aura.color = color
	_aura.emitting = true


func aura_off() -> void:
	_ring.hide()
	_aura.emitting = false


func burst(at: Vector3, color: Color, amount := 18, speed := 6.0) -> void:
	var p := _particles(color, amount, 0.45)
	p.position = at
	p.explosiveness = 1.0
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -7, 0)
	p.emitting = true
	_expire(p, 1.0)


func slash(at: Vector3, color: Color, size := 1.0) -> void:
	var tilt := randf_range(-0.9, 0.9)
	for k in 2:
		var m := _prism(Vector3(0.16 - k * 0.07, 3.4 * size, 0.02), color if k == 0 else Color.WHITE, at)
		m.rotation.z = tilt + PI * 0.3
		_face_camera(m, 0.05 * k)
		var t := m.create_tween().set_parallel()
		m.scale = Vector3(1.6, 0.1, 1)
		t.tween_property(m, "scale", Vector3(1.0, 1.0, 1), 0.07)
		t.chain().tween_property(m, "scale", Vector3(0.0, 1.25, 1), 0.16)
		t.chain().tween_callback(m.queue_free)
	burst(at, color, 12, 7.0)


func shot(from: Vector3, to: Vector3, color: Color) -> void:
	var m := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.035, 0.035, from.distance_to(to))
	m.mesh = box
	m.material_override = _flat(color.lerp(Color.WHITE, 0.5))
	add_child(m)
	m.look_at_from_position((from + to) * 0.5, to)
	m.create_tween().tween_property(m, "scale", Vector3(0, 0, 1), 0.14)
	_expire(m, 0.2)
	burst(to, color, 6, 4.0)


func element(kind: String, actor: BattleActor, color: Color) -> void:
	var at := actor.center()
	var foot := Vector3(at.x, actor.global_position.y, at.z)
	match kind:
		"ice":
			for i in 7:
				var a := TAU * i / 7.0
				var m := _prism(Vector3(0.3, randf_range(1.4, 2.6), 0.3), color, foot + Vector3(cos(a), 0, sin(a)) * randf_range(0.2, 0.7))
				m.rotation = Vector3(sin(a) * 0.35, a, -cos(a) * 0.35)
				_grow(m, 0.08 + i * 0.015, 0.3)
		"volt":
			for i in 3:
				_bolt(foot + Vector3(randf_range(-1.2, 1.2), 8.0, randf_range(-0.5, 0.5)), at, color, i * 0.05)
		"wind":
			for i in 4:
				var m := MeshInstance3D.new()
				var torus := TorusMesh.new()
				torus.inner_radius = 0.7 + i * 0.16
				torus.outer_radius = torus.inner_radius + 0.07
				torus.rings = 9
				torus.ring_segments = 3
				m.mesh = torus
				m.material_override = _flat(color)
				m.position = foot + Vector3.UP * (0.3 + i * 0.5)
				m.rotation = Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3))
				add_child(m)
				m.create_tween().tween_property(m, "rotation:y", 9.0, 0.5)
				_grow(m, 0.1, 0.3)
		"light":
			for i in 3:
				var m := _prism(Vector3(0.9 - i * 0.28, 9.0, 0.05), color if i < 2 else Color.WHITE, foot + Vector3.UP * 4.0)
				_face_camera(m, i * 0.06)
				m.scale = Vector3(0.05, 1, 1)
				var t := m.create_tween()
				t.tween_property(m, "scale:x", 1.0, 0.1)
				t.tween_property(m, "scale:x", 0.0, 0.3)
				t.tween_callback(m.queue_free)
		"dark":
			for i in 10:
				var a := TAU * i / 10.0
				var dir := Vector3(cos(a), sin(a), randf_range(-0.4, 0.4))
				var m := _prism(Vector3(0.14, 1.1, 0.06), color, at + dir * 2.4)
				m.rotation.z = a + PI * 0.5
				var t := m.create_tween()
				t.tween_property(m, "position", at, 0.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
				t.tween_callback(m.queue_free)
		"fire":
			for i in 8:
				var m := _prism(Vector3(0.55, randf_range(1.3, 2.7), 0.1), color if i % 3 else Color("ffd27a"), foot + Vector3(randf_range(-0.8, 0.8), 0.3, randf_range(-0.5, 0.5)))
				_face_camera(m, 0)
				m.rotation.z += randf_range(-0.35, 0.35)
				var t := m.create_tween()
				m.scale = Vector3(1, 0.05, 1)
				t.tween_property(m, "scale", Vector3(0.8, 1.0, 1), 0.1 + randf() * 0.08)
				t.tween_property(m, "scale", Vector3(0.0, 1.5, 1), 0.28)
				t.parallel().tween_property(m, "position:y", 1.6, 0.28)
				t.tween_callback(m.queue_free)
	burst(at, color, 20, 7.0)


## Rising or falling chevrons for heals, buffs and debuffs.
func lift(actor: BattleActor, color: Color, up := true) -> void:
	for i in 6:
		var a := TAU * i / 6.0
		var base := actor.global_position + Vector3(cos(a) * 0.7, 0.3 if up else 2.2, sin(a) * 0.7)
		var m := _prism(Vector3(0.22, 0.34, 0.03), color, base)
		_face_camera(m, 0)
		if not up:
			m.rotation.z += PI
		var t := m.create_tween()
		t.tween_interval(i * 0.03)
		t.tween_property(m, "position:y", base.y + (1.7 if up else -1.7), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(m, "scale", Vector3.ZERO, 0.5).set_ease(Tween.EASE_IN)
		t.tween_callback(m.queue_free)


func _bolt(from: Vector3, to: Vector3, color: Color, delay: float) -> void:
	var prev := from
	for i in 6:
		var t := (i + 1) / 6.0
		var next := from.lerp(to, t) + (Vector3(randf_range(-0.5, 0.5), 0, randf_range(-0.3, 0.3)) if i < 5 else Vector3.ZERO)
		var m := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.1, 0.1, prev.distance_to(next) + 0.05)
		m.mesh = box
		m.material_override = _flat(color.lerp(Color.WHITE, 0.3))
		add_child(m)
		m.look_at_from_position((prev + next) * 0.5, next, Vector3.RIGHT)
		m.visible = false
		var tw := m.create_tween()
		tw.tween_interval(delay + 0.001)
		tw.tween_callback(m.show)
		tw.tween_property(m, "scale", Vector3(0, 0, 1), 0.28)
		tw.tween_callback(m.queue_free)
		prev = next


func _grow(m: Node3D, rise: float, fall: float) -> void:
	m.scale = Vector3.ONE * 0.05
	var t := m.create_tween()
	t.tween_property(m, "scale", Vector3.ONE, rise).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.12)
	t.tween_property(m, "scale", Vector3(0.02, 1.1, 0.02), fall)
	t.tween_callback(m.queue_free)


func _face_camera(m: Node3D, toward: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var z := m.rotation.z
	var dir := (cam.global_position - m.global_position).normalized()
	m.rotation = Vector3(0, atan2(dir.x, dir.z), z)
	m.global_position += dir * (0.5 + toward)


func _prism(size: Vector3, color: Color, at: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var p := PrismMesh.new()
	p.size = size
	m.mesh = p
	m.material_override = _flat(color)
	m.position = at
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


func _flat(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


func _particles(color: Color, amount: int, life: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var mesh := PrismMesh.new()
	mesh.size = Vector3(0.09, 0.2, 0.02)
	var mat := _flat(Color.WHITE)
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mesh.material = mat
	p.mesh = mesh
	p.amount = amount
	p.lifetime = life
	p.one_shot = true
	p.emitting = false
	p.color = color
	p.angle_min = -180
	p.angle_max = 180
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.5
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	p.scale_amount_curve = curve
	add_child(p)
	return p


func _expire(n: Node, seconds: float) -> void:
	get_tree().create_timer(seconds).timeout.connect(n.queue_free)
