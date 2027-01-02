class_name WorldExplorer
extends CharacterBody3D
## Town movement and orbit camera, with the rest of the party trailing behind.

const WALK := 2.0
const RUN := 6.8
## Each companion's place: metres to the side of the leader, and how far back on the trail.
const PLACES: Array[Vector2] = [Vector2(-1.4, 0.6), Vector2(1.5, 0.9), Vector2(-2.6, 1.4), Vector2(2.7, 1.7)]
## Metres between trail points.
const STEP := 0.25
## In narrow places everyone falls in behind: metres back on the trail for each companion.
const FILE_GAP := 0.95

var camera: Camera3D
var figure: WorldFigure
var yaw := 0.0
var pitch := -0.2
var distance := 6.0
var frozen := false
var followers: Array[WorldFigure] = []
var _trail: Array[Vector3] = []
## 0 walking abreast, 1 in single file.
var _file := 0.0
var _narrow_for := 0.0
var _cam_pos := Vector3.ZERO
var _swoop := 1.0
var _shape: SphereShape3D
var _last_yaw := 0.0


func _ready() -> void:
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1 | WorldKit.RAIL
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.7
	cs.shape = cap
	cs.position.y = 0.87
	add_child(cs)
	_shape = SphereShape3D.new()
	_shape.radius = 0.25
	var ids := WorldBridge.walkers()
	figure = _walker(ids[0])
	add_child(figure)
	for i in range(1, ids.size()):
		var f := _walker(ids[i])
		f.top_level = true
		add_child(f)
		f.global_position = global_position
		followers.append(f)
	camera = Camera3D.new()
	camera.top_level = true
	camera.fov = 62.0
	camera.far = 600.0
	add_child(camera)
	add_ink(camera)
	camera.make_current()
	_snap_camera()


## The ink outline drawn over everything a camera sees.
static func add_ink(cam: Camera3D) -> void:
	var quad := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(2, 2)
	quad.mesh = qm
	var m := ShaderMaterial.new()
	m.shader = load("res://game/world/shaders/ink_outline.gdshader")
	m.render_priority = 100
	quad.material_override = m
	quad.extra_cull_margin = 16384.0
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	quad.position.z = -1.0
	cam.add_child(quad)


## Heroes walk through towns with their weapons put away.
func _walker(id: String) -> WorldFigure:
	var f := WorldFigure.make(id)
	f.visual.set_weapon("none")
	return f


## Drop the camera in from above, continuing the world map's zoom.
func swoop_in() -> void:
	_swoop = 0.0


func face(target_yaw: float) -> void:
	yaw = target_yaw
	figure.rotation.y = target_yaw
	_trail.clear()
	var back := Basis(Vector3.UP, target_yaw)
	for i in 30:
		_trail.append(global_position + back.z * i * STEP)
	for i in followers.size():
		var place := PLACES[i % 4]
		followers[i].global_position = _beside(_trail[roundi(place.y / STEP)], back.x * place.x)
		followers[i].global_rotation.y = target_yaw
	_snap_camera()


func _snap_camera() -> void:
	_cam_pos = _camera_target()
	_place_camera(1.0)


func _pivot() -> Vector3:
	return global_position + Vector3.UP * 1.55 + Basis(Vector3.UP, yaw).x * 0.45


func _camera_target() -> Vector3:
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	return _pivot() + b.z * distance


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and not frozen and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)):
		yaw -= event.relative.x * 0.0035
		pitch = clampf(pitch - event.relative.y * 0.003, -1.1, 0.45)


func _physics_process(delta: float) -> void:
	var v := Vector2.ZERO
	if not frozen and _swoop >= 1.0:
		v = Controls.move_vector()
		var look := Controls.camera_vector()
		if look != Vector2.ZERO:
			yaw -= look.x * delta * 2.8
			pitch = clampf(pitch - look.y * delta * 2.0, -1.1, 0.45)
	var dir := Basis(Vector3.UP, yaw) * Vector3(v.x, 0, v.y)
	var target := dir.normalized() * (RUN if v.length() > 0.6 else WALK)
	var flat := Vector3(velocity.x, 0, velocity.z).lerp(target, 1.0 - exp(-12.0 * delta))
	velocity = Vector3(flat.x, velocity.y - 22.0 * delta, flat.z)
	if is_on_floor() and velocity.y < 0.0:
		velocity.y = -1.0
	move_and_slide()
	if flat.length() > 0.4:
		figure.rotation.y = lerp_angle(figure.rotation.y, atan2(-flat.x, -flat.z), 1.0 - exp(-14.0 * delta))
		if v.y > -0.5 and v.y < 0.5:
			yaw -= v.x * delta * 0.7
	figure.speed = Vector2(velocity.x, velocity.z).length()
	# Lean into the turn, and let the view widen at full speed.
	var turn := wrapf(figure.rotation.y - _last_yaw, -PI, PI) / maxf(delta, 0.001)
	_last_yaw = figure.rotation.y
	figure.rotation.z = lerpf(figure.rotation.z, clampf(turn * figure.speed * 0.012, -0.2, 0.2), 1.0 - exp(-9.0 * delta))
	if _swoop >= 1.0:
		camera.fov = lerpf(camera.fov, 62.0 + 6.0 * smoothstep(4.0, RUN, figure.speed), 1.0 - exp(-5.0 * delta))
	_follow(delta)


func _follow(delta: float) -> void:
	if _trail.is_empty() or _trail[0].distance_to(global_position) > STEP:
		_trail.push_front(global_position)
		if _trail.size() > 40:
			_trail.pop_back()
	# Look a little ahead, so the line forms before the way narrows.
	var flat := Vector3(velocity.x, 0, velocity.z)
	_narrow_for = 0.5 if _is_narrow(global_position) or (flat.length() > 0.5 and _is_narrow(_beside(global_position, flat * 0.3))) else _narrow_for - delta
	_file = move_toward(_file, 1.0 if _narrow_for > 0.0 else 0.0, delta * 3.0)
	for i in followers.size():
		var f := followers[i]
		# Fan out to the sides so nobody stands between the camera and the leader.
		var place := PLACES[i % 4]
		var back := lerpf(place.y, (i + 1) * FILE_GAP, _file)
		var idx := mini(roundi(back / STEP), _trail.size() - 1)
		var from := _trail[idx]
		var want := _beside(from, Basis(Vector3.UP, yaw).x * lerpf(place.x, signf(place.x) * 0.3, _file))
		# Easing toward a moving spot trails behind it by speed / 7, so aim ahead by that much.
		var lead := flat / 7.0
		if lead.length() > 0.05:
			want = _beside(want, lead)
		var before := f.global_position
		var next := before.lerp(want, 1.0 - exp(-7.0 * delta))
		# Nobody leaves the walkway: what the trail cannot reach in a straight line is out of bounds.
		var inside := _beside(from, next - from)
		if inside.distance_to(next) > 0.02:
			next = before.move_toward(inside, (flat.length() + 5.0) * delta)
		f.global_position = next
		var d := f.global_position - before
		f.speed = d.length() / maxf(delta, 0.001)
		if f.speed > 0.4:
			f.global_rotation.y = lerp_angle(f.global_rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-10.0 * delta))


## True where three people do not fit side by side.
func _is_narrow(at: Vector3) -> bool:
	var side := figure.global_basis.x.normalized()
	var room := 0.0
	for s: float in [-1.0, 1.0]:
		room += _beside(at, side * 2.0 * s).distance_to(at)
	return room < 3.4


## Step sideways from the trail, stopping short of walls and railings.
func _beside(from: Vector3, offset: Vector3) -> Vector3:
	if not is_inside_tree():
		return from
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _shape
	q.transform.origin = from + Vector3.UP * 0.8
	q.motion = offset
	q.collision_mask = 1 | WorldKit.RAIL
	return from + offset * get_world_3d().direct_space_state.cast_motion(q)[0]


func _process(delta: float) -> void:
	_cam_pos = _cam_pos.lerp(_camera_target(), 1.0 - exp(-16.0 * delta))
	if _swoop < 1.0:
		_swoop = minf(1.0, _swoop + delta / 2.4)
	_place_camera(delta)


func _place_camera(_delta: float) -> void:
	var pivot := _pivot()
	var pos := _cam_pos
	if is_inside_tree():
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = _shape
		q.transform = Transform3D(Basis.IDENTITY, pivot)
		q.motion = pos - pivot
		q.collision_mask = 1
		var hit := get_world_3d().direct_space_state.cast_motion(q)
		pos = pivot + (pos - pivot) * maxf(hit[0], 0.12)
	if _swoop < 1.0:
		var e := 1.0 - pow(1.0 - _swoop, 3.0)
		var high := pivot + Vector3(0, 130, 0) + Basis(Vector3.UP, yaw).z * 50.0
		pos = high.lerp(pos, e)
		camera.fov = lerpf(40.0, 62.0, e)
	camera.global_position = pos
	camera.look_at(pivot, Vector3.UP if absf((pivot - pos).normalized().y) < 0.99 else Vector3.FORWARD)
