class_name CombatCamera
extends Camera3D
## Third-person follow camera with lock-on framing, collision and finisher close-ups.
## Shake is added by Feedback through h_offset and v_offset.

const MOUSE_SENSITIVITY := 0.0028
const STICK_SPEED := 2.9
## Sideways offset that keeps the target visible past the character.
const SHOULDER := 0.75
## Distance in a duel, and how far it opens up for a crowd or a target far away.
const DUEL_DISTANCE := 3.4
const WIDE_DISTANCE := 7.4
const DUEL_PITCH := -0.16
const WIDE_PITCH := -0.36
const SWINGS: Array[float] = [0.0, 0.4, -0.7, 0.8, -1.1, 1.2, -1.5]
const CROWD_RANGE := 9.0
const LOCK_ANGLE := 0.24
const PROBE_RADIUS := 0.25

var player: CombatPlayer
var distance := 5.6
var yaw := 0.0
var pitch := -0.32

var _punch := 0.0
## 0 in a close duel, 1 with the view opened up.
var _wide := 1.0
## Extra turn around a locked pair, to look along a wall that is too close behind.
var _swing := 0.0
var _rush := 0.0
## How far along the line to the wanted spot the camera sits, from 0 to 1.
var _reach := 1.0
var _probe := SphereShape3D.new()
var _elbow_room := SphereShape3D.new()
var _focus := Vector3.ZERO
var _cine_target: CombatActor
var _cine_time := 0.0
var _cine_air := false


func _ready() -> void:
	fov = 62.0
	_probe.radius = PROBE_RADIUS
	_elbow_room.radius = 0.7
	top_level = true
	process_mode = Node.PROCESS_MODE_ALWAYS


func follow(next: CombatPlayer, fx: CombatFx) -> void:
	player = next
	player.camera = self
	_focus = player.global_position + Vector3.UP * 1.5
	fx.punch_requested.connect(func(amount: float) -> void: _punch = amount)
	fx.cinematic_requested.connect(_on_cinematic)


func flat_basis() -> Basis:
	return Basis(Vector3.UP, yaw)


func _on_cinematic(target: CombatActor, seconds: float, in_air: bool) -> void:
	_cine_target = target
	_cine_time = seconds
	_cine_air = in_air


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var turn: Vector2 = event.relative * MOUSE_SENSITIVITY * float(Settings.value(&"camera_sensitivity"))
		if Settings.value(&"invert_y"):
			turn.y = -turn.y
		yaw -= turn.x
		pitch = clampf(pitch - turn.y, -1.2, 0.5)


## The mouse turns the camera during play and is free in menus, dialogue and the dev panel.
func _update_mouse() -> void:
	if not player.use_device_input or DisplayServer.get_name() == "headless":
		return
	var playing := player.input_enabled and not get_tree().paused and get_window().has_focus()
	var wanted := Input.MOUSE_MODE_CAPTURED if playing else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != wanted:
		Input.mouse_mode = wanted


func _exit_tree() -> void:
	if player and player.use_device_input:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _process(delta: float) -> void:
	if player == null:
		return
	_update_mouse()
	if get_tree().paused:
		return
	var stick := Controls.camera_vector() * float(Settings.value(&"camera_sensitivity"))
	if Settings.value(&"invert_y"):
		stick.y = -stick.y
	yaw -= stick.x * STICK_SPEED * delta
	pitch = clampf(pitch - stick.y * STICK_SPEED * 0.7 * delta, -1.2, 0.5)

	var wanted_focus := player.global_position + Vector3.UP * 1.5
	var wanted_distance := distance + (1.4 if player.is_airborne() else 0.0)
	# Running sideways brings the view round behind the character, unless the camera is being moved.
	var sideways := player.velocity.dot(Basis(Vector3.UP, yaw).x)
	if player.lock_target == null and stick == Vector2.ZERO and player.use_device_input and absf(sideways) > 2.0:
		yaw -= sideways / 6.5 * 0.55 * delta
	var lock := player.lock_target
	if is_instance_valid(lock):
		var offset := lock.global_position - player.global_position
		var behind := atan2(-offset.x, -offset.z) + LOCK_ANGLE
		_swing = lerpf(_swing, _open_swing(behind), 1.0 - exp(-4.0 * delta))
		yaw = lerp_angle(yaw, behind + _swing, 1.0 - exp(-7.0 * delta))
		_wide = lerpf(_wide, _wanted_width(lock), 1.0 - exp(-2.6 * delta))
		pitch = lerpf(pitch, lerpf(DUEL_PITCH, WIDE_PITCH, _wide) + clampf(offset.y * 0.08, -0.2, 0.35), 1.0 - exp(-5.0 * delta))
		wanted_focus = wanted_focus.lerp(lock.center(), 0.3)
		wanted_distance = lerpf(DUEL_DISTANCE, WIDE_DISTANCE, _wide) + (1.4 if player.is_airborne() else 0.0)
	else:
		_swing = 0.0
		# Locking on starts from here, so the view moves in instead of jumping.
		_wide = clampf(inverse_lerp(DUEL_DISTANCE, WIDE_DISTANCE, distance), 0.0, 1.0)

	var roll := 0.0
	var look := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	wanted_focus += look.x * SHOULDER
	if _cine_time > 0.0 and is_instance_valid(_cine_target):
		_cine_time -= delta
		wanted_focus = (player.center() + _cine_target.center()) * 0.5
		wanted_distance = 2.8 if not _cine_air else 3.6
		look = Basis(Vector3.UP, player.rotation.y + 1.2) * Basis(Vector3.RIGHT, 0.12 if not _cine_air else 0.35)
		roll = 0.14
	# Height follows more softly than sideways movement, so jumps and stairs do not jolt the view.
	var height := lerpf(_focus.y, wanted_focus.y, 1.0 - exp(-8.0 * delta))
	_focus = _focus.lerp(wanted_focus, 1.0 - exp(-14.0 * delta))
	_focus.y = clampf(height, wanted_focus.y - 0.9, wanted_focus.y + 0.9)

	var back := look.z
	var end := _focus + back * wanted_distance
	end = _clear_view(player.global_position + Vector3.UP * 1.3, end, delta)

	# The view widens a little at full speed.
	var pace := Vector2(player.velocity.x, player.velocity.z).length()
	_rush = lerpf(_rush, clampf((pace - 4.0) / 3.0, 0.0, 1.0), 1.0 - exp(-4.0 * delta))
	_punch = move_toward(_punch, 0.0, absf(_punch) * 9.0 * delta + 0.5 * delta)
	fov = 62.0 + _rush * 4.0 - _punch
	global_transform = Transform3D(look * Basis(Vector3.BACK, roll), end)
	_fade_blockers(delta)


## Smallest turn from `behind` that leaves enough room for the camera.
func _open_swing(behind: float) -> float:
	var from := player.global_position + Vector3.UP * 1.3
	var reach := lerpf(DUEL_DISTANCE, WIDE_DISTANCE, _wide)
	var best := 0.0
	var best_score := -INF
	for turn: float in SWINGS:
		var look := Basis(Vector3.UP, behind + turn) * Basis(Vector3.RIGHT, pitch)
		var path := look.z * reach + look.x * SHOULDER
		var share := _free_share(from, from + path)
		var room := minf(share * reach, DUEL_DISTANCE)
		if _is_tight(from + path * share):
			room -= 1.2
		# Staying near the present side keeps the view from flipping between two equal ones.
		var score := room - absf(turn) * 0.7 - absf(turn - _swing) * 0.3
		if score > best_score:
			best_score = score
			best = turn
	return best


## Whether a wall is so near that the pillars and pipes on it could stand in the view.
func _is_tight(at: Vector3) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _elbow_room
	query.transform = Transform3D(Basis.IDENTITY, at)
	query.collision_mask = CombatActor.LAYER_WORLD
	return not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


## How far the locked view opens: for a big or distant target and for every other enemy close by.
func _wanted_width(lock: CombatActor) -> float:
	var apart := player.global_position.distance_to(lock.global_position)
	var width := clampf((apart - 3.0) / 6.0, 0.0, 1.0)
	width += maxf(lock.body_height - 1.9, 0.0) * 0.2
	for enemy in player.director.enemies:
		if enemy != lock and enemy.is_alive() and enemy.is_inside_tree():
			var gap := enemy.global_position.distance_to(player.global_position)
			width += 0.4 * (1.0 - smoothstep(CROWD_RANGE * 0.6, CROWD_RANGE, gap))
	return clampf(width, 0.0, 1.0)


## Lets the player see past enemies that stand at the lens or between it and the character.
func _fade_blockers(delta: float) -> void:
	var chest := player.global_position + Vector3.UP * 1.2
	var lens := global_position
	for enemy in player.director.enemies:
		if not enemy.is_alive() or enemy.visual == null or not enemy.is_inside_tree():
			continue
		var middle := enemy.center()
		var near := Geometry3D.get_closest_point_to_segment(middle, lens, chest)
		var share := lens.distance_to(near) / maxf(lens.distance_to(chest), 0.1)
		var in_way := share < 0.85 and near.distance_to(middle) < enemy.body_radius + 0.55
		var at_lens := lens.distance_to(middle) < enemy.body_radius + 1.6
		enemy.visual.see_through((in_way or at_lens) and not (_cine_time > 0.0 and enemy == _cine_target), delta)


## Moves the camera in front of any wall or pillar that would hide the character. It stays on
## the line from the character to the wanted spot, so the character keeps its place on screen.
func _clear_view(from: Vector3, wanted: Vector3, delta: float) -> Vector3:
	var free := _free_share(from, wanted)
	_reach = minf(free, lerpf(_reach, 1.0, 1.0 - exp(-6.0 * delta)))
	return from + (wanted - from) * _reach


## Share of the way from `from` to `wanted` that the camera can go before it meets a wall.
func _free_share(from: Vector3, wanted: Vector3) -> float:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _probe
	query.transform = Transform3D(Basis.IDENTITY, from)
	query.motion = wanted - from
	query.collision_mask = CombatActor.LAYER_WORLD
	return get_world_3d().direct_space_state.cast_motion(query)[0]
