class_name CombatVisual
extends Node3D
## Drives a CharacterVisual from combat states and fits its clips to the move timings. While a
## model is still a StandInVisual, a weapon bar and body tilt show what is happening instead.

## Names tried in order, because heroes and enemies have different clip lists.
const CLIPS := {
	&"hit_light": [&"hit_light", &"hit"], &"hit_heavy": [&"hit_heavy", &"hit"],
	&"launched": [&"launched", &"hit_heavy"], &"air_hit": [&"air_hit", &"hit_light"],
	&"knockdown": [&"slammed", &"knockdown"], &"getup": [&"getup"],
	&"stunned": [&"stunned", &"guard_break"], &"airborne": [&"airborne", &"fall"],
	&"guard_hit": [&"guard_hit", &"guard"], &"death": [&"death", &"down", &"knockdown"],
	&"rise": [&"rise", &"fall", &"airborne"], &"apex": [&"apex", &"fall", &"airborne"],
	&"fall": [&"fall", &"airborne"], &"fall_fast": [&"fall_fast", &"fall", &"airborne"],
	&"glide": [&"glide", &"fall", &"airborne"],
	&"tumble": [&"fall", &"airborne"],
	&"land_heavy": [&"land_heavy", &"land"],
	&"walk_b": [&"walk_b", &"walk"], &"strafe_l": [&"strafe_l", &"walk"], &"strafe_r": [&"strafe_r", &"walk"],
	&"guard_walk_f": [&"guard_walk_f", &"guard"], &"guard_walk_b": [&"guard_walk_b", &"guard"],
	&"guard_walk_l": [&"guard_walk_l", &"guard"], &"guard_walk_r": [&"guard_walk_r", &"guard"],
	&"guard_hit_heavy": [&"guard_hit_heavy", &"guard_hit", &"guard"],
}

## Metres per second each moving loop looks right at, unless its clip says otherwise.
const NATURAL_SPEED := {
	&"walk": 1.4, &"walk_b": 1.3, &"strafe_l": 1.4, &"strafe_r": 1.4, &"run": 3.6, &"sprint": 7.0,
	&"guard_walk_f": 1.6, &"guard_walk_b": 1.4, &"guard_walk_l": 1.4, &"guard_walk_r": 1.4,
}
## Rim light that lifts fighters off dark rooms. Enemies lean towards red.
const EDGE_LIGHT := 0.5
const FOE_EDGE := Color("ff4d7a")
## Share of the rim light in places that are bright already.
const BRIGHT_PLACES := {&"seam": 0.4, &"hollow_granary": 0.7}
const SEE_THROUGH := 0.62
const RUN_FROM := 2.7
const SPRINT_FROM := 5.2
## Dropping to a halt from above this speed plays the stop.
const STOP_FROM := 4.5

var model: Node3D
var time_scale := 1.0
## Drifting down under a parasol.
var gliding := false
var foe := false

var _stand_in: bool
var _frozen := false
var _clip_speed := 1.0
var _current: StringName = &""
var _hold := 0.0
## Clip speed to switch to once the hit lands, so wind-up and follow-through both fit.
var _after_speed := 1.0
var _after_in := -1.0
var _weapon_bar: MeshInstance3D
var _pivot: Node3D
var _trail: CombatTrail
var _pose: Tween
var _thin := 0.0
var _lit_place: StringName = &"?"
var _size := 1.0
## The playing one-shot only bridges two loops, and ends early once movement starts or stops.
var _soft := false
var _soft_moving := false
var _running_clip := false
var _started := false
var _moving_for := 0.0
var _last_state := CombatActor.State.FREE
var _last_flat := Vector3.ZERO
var _top_speed := 0.0
var _air_time := 0.0
var _tilt := Vector2.ZERO
var _wanted_tilt := Vector2.ZERO


static func create(from: Node3D, size: float, color: Color) -> CombatVisual:
	var out := CombatVisual.new()
	out.model = from
	out._size = size
	out._stand_in = from is StandInVisual
	out.add_child(from)
	if color != Color.WHITE and from.has_method(&"set_tint"):
		from.set_tint(color)
	if out._stand_in:
		out._build_stand_in(size, color)
	return out


## Rim light in the second colour of the current place, which is only known once its scene stands.
func _light_edges() -> void:
	_lit_place = GameState.location
	if not model.has_method(&"set_backlight"):
		return
	var place: Dictionary = WorldData.PLACES.get(_lit_place, {})
	var color: Color = place.get("second", Color("b9c4ff"))
	if foe:
		color = color.lerp(FOE_EDGE, 0.6)
	model.call(&"set_backlight", color, EDGE_LIGHT * float(BRIGHT_PLACES.get(_lit_place, 1.0)))


func _build_stand_in(size: float, _color: Color) -> void:
	_pivot = Node3D.new()
	_pivot.position = Vector3(0.0, 1.1 * size, 0.0)
	add_child(_pivot)
	_weapon_bar = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.07, 0.07, 1.3) * size
	_weapon_bar.mesh = box
	_weapon_bar.position = Vector3(0.25 * size, 0.0, -0.95 * size)
	_pivot.add_child(_weapon_bar)
	_pivot.rotation = Vector3(0.9, -0.5, 0.0)


func _ready() -> void:
	_trail = CombatTrail.new()
	add_child(_trail)


func set_weapon(type: StringName) -> void:
	model.set_weapon(type)
	_current = &""
	if _trail:
		_trail.color = CombatDefs.weapon_color(type)
	if _stand_in:
		var size: Vector3 = {
			&"sword": Vector3(0.06, 0.12, 1.2), &"lance": Vector3(0.06, 0.06, 2.2),
			&"axe": Vector3(0.08, 0.45, 1.3), &"gauntlet": Vector3(0.28, 0.28, 0.35),
			&"magic": Vector3(0.3, 0.3, 0.3),
		}.get(type, Vector3(0.06, 0.12, 1.2))
		var scale_by: float = _pivot.position.y / 1.1
		(_weapon_bar.mesh as BoxMesh).size = size * scale_by
		_weapon_bar.position.z = -(0.35 + size.z * 0.5) * scale_by
		(_weapon_bar.mesh as BoxMesh).material = CombatFx.glow_material(CombatDefs.weapon_color(type))


func flash(color: Color, seconds: float) -> void:
	model.flash(color, seconds)


func set_dissolve(amount: float) -> void:
	model.set_dissolve(amount)


## Dissolves most of the body while it blocks the view, and brings it back afterwards.
func see_through(on: bool, delta: float) -> void:
	var next := move_toward(_thin, SEE_THROUGH if on else 0.0, delta * 4.0)
	if next != _thin:
		_thin = next
		set_dissolve(_thin)


func set_frozen(frozen: bool) -> void:
	_frozen = frozen
	_apply_speed()
	if _pose and _pose.is_valid():
		if frozen:
			_pose.pause()
		else:
			_pose.play()


func _apply_speed() -> void:
	if model.anim:
		model.anim.speed_scale = 0.0 if _frozen else _clip_speed * time_scale


func _process(delta: float) -> void:
	if _lit_place != GameState.location:
		_light_edges()
	if _frozen:
		return
	_hold -= delta * time_scale
	if not _stand_in:
		_tilt = _tilt.lerp(_wanted_tilt, 1.0 - exp(-10.0 * delta * time_scale))
		model.rotation.x = _tilt.x
		model.rotation.z = _tilt.y
	if _after_in > 0.0:
		_after_in -= delta * time_scale
		if _after_in <= 0.0:
			_clip_speed = _after_speed
	_apply_speed()
	if _pose and _pose.is_valid():
		_pose.set_speed_scale(time_scale)


## Plays the first clip the model has. With a length, the clip is stretched to fit it.
func play_action(action: StringName, length := 0.0, blend := 0.08) -> void:
	_after_in = -1.0
	_soft = false
	_trail.stop()
	_hold = length if length > 0.0 else 0.3
	if _stand_in:
		_pose_action(action, _hold)
		return
	for clip: StringName in CLIPS.get(action, [action]):
		if model.has_clip(clip):
			_clip_speed = 1.0
			var info: Dictionary = model.clip_info(clip)
			if length > 0.0 and not info.get("loop", false):
				_clip_speed = clampf(float(info.length) / length, 0.4, 3.0)
			model.play(clip, blend)
			_current = clip
			_apply_speed()
			return


func play_move(move: CombatMove) -> void:
	_hold = move.total
	_soft = false
	_wanted_tilt = Vector2.ZERO
	var tip := _trail_source(move)
	if tip:
		_trail.start(move.startup * 0.6, move.active + move.startup * 0.4 + 0.05, tip)
	else:
		_trail.stop()
	if _stand_in:
		_pose_move(move)
		return
	var clip := move.clip
	if not model.has_clip(clip):
		clip = &"attack_heavy" if move.heavy and model.has_clip(&"attack_heavy") else &"light_1"
	if not model.has_clip(clip):
		return
	var info: Dictionary = model.clip_info(clip)
	var hits: Array = info.get("hits", [])
	var contact: float = hits[0][0] if not hits.is_empty() else float(info.length) * 0.35
	_clip_speed = clampf(contact / move.startup, 0.2, 5.0)
	_after_speed = clampf((float(info.length) - contact) / (move.active + move.recovery), 0.2, 5.0)
	_after_in = move.startup
	model.play(clip, 0.06)
	_current = clip
	_apply_speed()


func play_dodge(direction: Vector3, facing: Vector3, length: float) -> void:
	var forward := direction.dot(facing)
	var side := direction.dot(facing.cross(Vector3.UP))
	var clip := &"dodge_f" if forward > 0.0 else &"dodge_b"
	if absf(side) > absf(forward):
		clip = &"dodge_r" if side > 0.0 else &"dodge_l"
	play_action(clip, length, 0.04)


## Picks the looping clip for states that have no one-shot playing, and the short clips between
## them: landing, stopping, raising and lowering the guard. Calm characters lower their weapon.
func set_locomotion(state: CombatActor.State, velocity: Vector3, facing: Vector3, airborne: bool,
		delta: float, calm := false) -> void:
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	var speed := flat.length()
	var fell_for := _air_time
	_air_time = _air_time + delta if airborne else 0.0
	_lean(state, flat, facing, delta)
	if not _stand_in:
		# Air rushing past lifts hair and cloth.
		model.set_wind((-velocity * 0.45).limit_length(4.0))
	var was := _last_state
	_last_state = state
	_moving_for = _moving_for + delta if speed > 0.3 else 0.0
	# Clips that end in a stance survive slowing down; moving off always cuts them.
	if _hold > 0.0 and not (_soft and (speed > 1.0 and not _soft_moving or speed < 1.0 and _soft_moving and _running_clip)):
		return
	_soft = false
	_hold = 0.0
	if state == CombatActor.State.FREE and not airborne:
		if fell_for > 0.25 and _land(fell_for, speed):
			return
		if was == CombatActor.State.GUARD and speed < 1.0 and _play_between(&"guard_end", speed):
			return
		if _top_speed > STOP_FROM and speed < 1.0:
			_top_speed = 0.0
			if _play_between(&"run_stop", speed):
				return
		_top_speed = speed if speed > _top_speed else move_toward(_top_speed, speed, 8.0 * delta)
		if speed > RUN_FROM * _size and _moving_for < 0.12 and not _started:
			_started = true
			if _play_between(&"run_start", speed):
				return
		_started = _started and speed > 0.3
	else:
		_top_speed = 0.0
		if state == CombatActor.State.GUARD and was == CombatActor.State.FREE and _play_between(&"guard_start", speed):
			return

	var action := &"idle"
	match state:
		CombatActor.State.GUARD:
			action = StringName("guard_walk_" + _heading(flat, facing)) if speed > 0.3 else &"guard"
		CombatActor.State.STUNNED: action = &"stunned"
		CombatActor.State.LAUNCHED: action = &"airborne" if velocity.y > -3.0 else &"tumble"
		CombatActor.State.KNOCKDOWN: action = &"getup"
		CombatActor.State.GRAPPLE, CombatActor.State.HELD, CombatActor.State.FINISHER, \
		CombatActor.State.GUARD_BREAK, CombatActor.State.DODGE:
			return
		_:
			# Steps and slopes lift the body for a moment, which is not a fall.
			if airborne and (_air_time > 0.1 or velocity.y > 1.0):
				action = _air_action(velocity.y)
			elif speed > 0.3:
				action = _ground_action(flat, facing, speed)
			elif calm and model.has_clip(&"relax"):
				action = &"relax"
	_loop(action, speed)


func _air_action(rise: float) -> StringName:
	if gliding:
		return &"glide"
	if rise > 2.5:
		return &"rise"
	if rise > -2.5:
		return &"apex"
	return &"fall" if _air_time < 1.1 else &"fall_fast"


func _ground_action(flat: Vector3, facing: Vector3, speed: float) -> StringName:
	# A little slack keeps a speed near a limit from flipping between two clips.
	if model.has_clip(&"sprint") and speed > SPRINT_FROM * (0.88 if _current == &"sprint" else 1.0):
		return &"sprint"
	if speed > RUN_FROM * _size * (0.88 if _current in [&"run", &"sprint"] else 1.0):
		return &"run"
	return {"f": &"walk", "b": &"walk_b", "l": &"strafe_l", "r": &"strafe_r"}[_heading(flat, facing)]


## Direction of movement seen from the character: f, b, l or r.
func _heading(flat: Vector3, facing: Vector3) -> String:
	var ahead := flat.dot(facing)
	var side := flat.dot(facing.cross(Vector3.UP))
	if absf(side) > absf(ahead):
		return "r" if side > 0.0 else "l"
	return "f" if ahead >= 0.0 else "b"


func _land(fell_for: float, speed: float) -> bool:
	if speed > 2.0:
		return _play_between(&"land_run", speed)
	return _play_between(&"land_heavy" if fell_for > 1.1 else &"land", speed)


## A short clip that moving off, or stopping, cuts short. Returns false when the model lacks it.
func _play_between(action: StringName, speed: float) -> bool:
	if _stand_in:
		return false
	for clip: StringName in CLIPS.get(action, [action]):
		if model.has_clip(clip):
			play_action(action, float(model.clip_info(clip).get("length", 0.3)), 0.08)
			_soft = true
			_soft_moving = speed > 1.0
			_running_clip = action in [&"run_start", &"land_run"]
			return true
	return false


func _loop(action: StringName, speed: float) -> void:
	if _stand_in:
		if _current != action:
			_current = action
			_pose_action(action, 0.15)
		return
	for clip: StringName in CLIPS.get(action, [action]):
		if model.has_clip(clip):
			if _current != clip:
				_current = clip
				_clip_speed = 1.0
				model.play(clip, 0.15)
			if NATURAL_SPEED.has(clip):
				# Steps follow the ground speed, so feet do not slide.
				_clip_speed = clampf(speed / _natural_speed(clip), 0.55, 1.7)
			return


## Ground speed at which a clip's feet stay planted.
func _natural_speed(clip: StringName) -> float:
	var info: Dictionary = {} if _stand_in else model.clip_info(clip)
	return float(info.get("speed", NATURAL_SPEED[clip] * _size))


## Leans into turns and out of sudden starts and stops.
func _lean(state: CombatActor.State, flat: Vector3, facing: Vector3, delta: float) -> void:
	if _stand_in or delta <= 0.0:
		return
	var push := (flat - _last_flat) / delta
	_last_flat = flat
	var wanted := Vector2.ZERO
	if state in [CombatActor.State.FREE, CombatActor.State.GUARD]:
		wanted.x = clampf(-push.dot(facing) * 0.006, -0.14, 0.14)
		wanted.y = clampf(-push.dot(facing.cross(Vector3.UP)) * 0.008, -0.2, 0.2)
	_wanted_tilt = wanted


## The point that draws the ribbon: a blade's tip, a fist, or nothing for spells.
func _trail_source(move: CombatMove) -> Node3D:
	if _stand_in:
		return _weapon_bar
	if move.style.begins_with("cast") or move.kind != CombatMove.Kind.MELEE:
		return null
	if move.style.begins_with("punch") or move.style in [&"uppercut", &"slam", &"kick"]:
		return model.socket(&"hand_l" if move.style == &"punch_l" else &"hand_r")
	return model.socket(&"weapon_tip")


# --- Stand-in poses ----------------------------------------------------------

func _new_pose() -> Tween:
	if _pose:
		_pose.kill()
	_pose = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	return _pose


func _pose_move(move: CombatMove) -> void:
	var back := Vector3(0.4, -1.9, 0.0)
	var through := Vector3(0.0, 1.6, 0.0)
	match move.style:
		&"slash_l":
			back.y = 1.9
			through.y = -1.6
		&"overhead", &"slam":
			back = Vector3(2.3, 0.0, 0.0)
			through = Vector3(-0.7, 0.0, 0.0)
		&"rising", &"uppercut", &"thrust_up", &"kick":
			back = Vector3(-1.0, 0.0, 0.0)
			through = Vector3(1.9, 0.0, 0.0)
		&"spin":
			back = Vector3(0.0, -0.6, 0.0)
			through = Vector3(0.0, TAU, 0.0)
		&"thrust", &"punch_r", &"punch_l", &"cast", &"cast_l":
			back = Vector3(0.0, 0.5 if move.style in [&"punch_l", &"cast_l"] else -0.5, 0.0)
			through = Vector3.ZERO
		&"cast_up":
			back = Vector3(0.3, 0.0, 0.0)
			through = Vector3(1.5, 0.0, 0.0)
	var poke := move.style in [&"thrust", &"punch_r", &"punch_l", &"cast", &"cast_l", &"thrust_up"]
	var tween := _new_pose()
	tween.tween_property(_pivot, "rotation", back, move.startup * 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(_pivot, "position:z", 0.5 if poke else 0.0, move.startup * 0.8)
	tween.parallel().tween_property(model, "rotation:x", 0.15, move.startup * 0.8)
	tween.tween_property(_pivot, "rotation", through, move.startup * 0.2 + move.active)
	tween.parallel().tween_property(_pivot, "position:z", -0.7 if poke else 0.0, move.startup * 0.2 + move.active)
	tween.parallel().tween_property(model, "rotation:x", -0.3, move.startup * 0.2 + move.active)
	tween.tween_property(_pivot, "rotation", Vector3(0.9, -0.5, 0.0), move.recovery).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(_pivot, "position:z", 0.0, move.recovery)
	tween.parallel().tween_property(model, "rotation:x", 0.0, move.recovery)


func _pose_action(action: StringName, length: float) -> void:
	var body := Vector3.ZERO
	var arm := Vector3(0.9, -0.5, 0.0)
	match action:
		&"run": body.x = -0.22
		&"guard", &"guard_hit": arm = Vector3(0.2, 1.3, 0.0)
		&"parry": arm = Vector3(0.9, 1.3, 0.0)
		&"hit_light", &"parried": body.x = 0.3
		&"hit_heavy", &"guard_break", &"stagger": body.x = 0.55
		&"launched", &"air_hit", &"airborne": body.x = 1.2
		&"knockdown", &"death", &"slammed": body.x = 1.5
		&"stunned": body = Vector3(-0.35, 0.0, 0.25)
		&"dodge_f": body.x = -0.6
		&"dodge_b": body.x = 0.4
		&"dodge_l": body.z = 0.6
		&"dodge_r": body.z = -0.6
		&"grapple_throw", &"grapple_pull", &"grapple_reel": arm = Vector3(0.0, 0.0, 0.0)
		&"deathblow": arm = Vector3(2.0, 0.0, 0.0)
	_current = action
	var tween := _new_pose().set_parallel()
	tween.tween_property(model, "rotation", body, minf(length, 0.12))
	tween.tween_property(_pivot, "rotation", arm, minf(length, 0.1))
	tween.tween_property(_pivot, "position:z", 0.0, 0.08)
