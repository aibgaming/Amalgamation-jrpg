class_name CombatFx
extends Node3D
## Combat effects: sparks, rings, flashes and sounds. Shake and rumble go through Feedback.

signal punch_requested(amount: float)
signal flash_requested(color: Color, seconds: float)
signal cinematic_requested(target: CombatActor, seconds: float, in_air: bool)

const RING := preload("res://game/combat/shaders/impact_ring.gdshader")
const MARK_PIXEL := 0.005
## Distance from the camera at which a warning mark has its full size.
const MARK_RANGE := 9.0

var _marks: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_delta: float) -> void:
	# Close to the lens a mark would fill the screen, so it shrinks to keep its apparent size.
	var lens := get_viewport().get_camera_3d()
	_marks = _marks.filter(func(m: Variant) -> bool: return is_instance_valid(m))
	for mark: Label3D in _marks:
		if lens:
			mark.pixel_size = MARK_PIXEL * clampf(lens.global_position.distance_to(mark.global_position) / MARK_RANGE, 0.08, 1.0)


func sound(id: StringName, at: Vector3, volume := 1.0) -> void:
	Audio.play_sfx_at(id, at, volume, 0.06)


func swing(actor: CombatActor, move: CombatMove) -> void:
	if String(move.id).ends_with("_dodge"):
		Audio.play_sfx(&"dodge_counter")
	sound(StringName("swing_%s_%s" % [actor.weapon, "heavy" if move.heavy else "light"]), actor.center(), 0.8)


func on_hit(hit: CombatHit, outcome: CombatDefs.Outcome) -> void:
	var at := hit.victim.center() - hit.direction * hit.victim.body_radius
	var by_player := hit.attacker.team == 0
	match outcome:
		CombatDefs.Outcome.HIT:
			var color := Color.WHITE if by_player else Color("ff4060")
			if hit.matchup > 0:
				color = Color("ffe14d")
			sparks(at, color, 14 if hit.move.heavy else 7, 7.0 if hit.move.heavy else 4.5)
			if hit.victim.visual:
				hit.victim.visual.flash(Color.WHITE, 0.08)
			Feedback.shake(hit.move.shake if by_player else hit.move.shake + 0.2)
			Feedback.rumble(0.3, 0.7 if hit.move.heavy else 0.25, 0.16 if hit.move.heavy else 0.08)
			sound(StringName("hit_%s" % hit.attacker.weapon), at)
			if hit.move.heavy:
				sound(&"heavy_hit", at, 0.8)
			if hit.victim.types.has(&"armored"):
				sound(&"hit_armor", at, 0.7)
			if hit.victim.state == CombatActor.State.LAUNCHED and hit.move.launch > 0.0:
				sound(&"launch", at)
		CombatDefs.Outcome.BLOCKED:
			sparks(at, Color("ffb060"), 6, 4.0)
			Feedback.shake(0.12)
			Feedback.rumble(0.4, 0.2, 0.1)
			Audio.play_sfx(&"block")
		CombatDefs.Outcome.PARRIED:
			sparks(at, Color("fff2b0"), 22, 9.0)
			ring(at, 1.6, Color("fff2b0"), true)
			flash_requested.emit(Color(1, 1, 1, 0.18), 0.08)
			punch_requested.emit(4.0)
			Feedback.shake(0.25)
			Feedback.rumble(1.0, 0.5, 0.14)
			Audio.play_sfx(&"parry")
		CombatDefs.Outcome.GUARD_BROKEN:
			ring(at, 2.2, Color("ff4060"), true)
			Feedback.shake(0.6)
			Feedback.rumble(1.0, 1.0, 0.4)
			Audio.play_sfx(&"guard_break")


func stun(actor: CombatActor, in_air: bool) -> void:
	Feedback.impact(&"stun")
	ring(actor.center(), 3.0, Color("ffe14d"))
	sparks(actor.center(), Color("ffe14d"), 24, 8.0)
	if in_air:
		Feedback.shake(0.85)
	punch_requested.emit(7.0)
	Audio.play_sfx(&"stun")


func perfect_dodge(actor: CombatActor) -> void:
	ring(actor.center(), 2.4, Color("7df9ff"))
	flash_requested.emit(Color(0.3, 0.8, 1.0, 0.22), 0.25)
	punch_requested.emit(-5.0)
	Feedback.rumble(0.6, 0.1, 0.2)
	Audio.play_sfx(&"perfect_dodge")


## Red mark over an enemy whose attack cannot be guarded, shown until just before it lands.
func peril(actor: CombatActor) -> void:
	var mark := Label3D.new()
	mark.text = "!"
	mark.font_size = 220
	mark.outline_size = 40
	mark.modulate = Color("ff2040")
	mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	mark.no_depth_test = true
	mark.pixel_size = MARK_PIXEL
	_marks.append(mark)
	actor.add_child(mark)
	mark.position.y = actor.body_height + 0.6
	var tween := mark.create_tween()
	tween.tween_property(mark, "scale", Vector3.ONE, 0.12).from(Vector3.ONE * 2.2)
	tween.tween_interval(maxf(actor.move.startup - 0.2, 0.2))
	tween.tween_property(mark, "modulate:a", 0.0, 0.1)
	tween.parallel().tween_property(mark, "outline_modulate:a", 0.0, 0.1)
	tween.tween_callback(mark.queue_free)
	Feedback.rumble(0.2, 0.0, 0.1)
	Audio.play_sfx(&"peril")


func grapple(from: CombatActor, to: CombatActor) -> void:
	var line := CombatGrappleLine.new()
	line.from = from
	line.to = to
	add_child(line)
	Feedback.rumble(0.5, 0.2, 0.12)
	Audio.play_sfx(&"grapple")


func slam(at: Vector3) -> void:
	ring(at + Vector3.UP * 0.1, 3.0, Color("ffd9a0"), true, true)
	sparks(at, Color("d8c0a0"), 18, 7.0)
	Feedback.shake(0.6)
	Feedback.rumble(0.4, 1.0, 0.25)
	Audio.play_sfx(&"slam")


func burst(at: Vector3, radius: float, color: Color) -> void:
	ring(at, radius, color)
	sparks(at, color, 16, radius * 2.5)


func kill(actor: CombatActor) -> void:
	sparks(actor.center(), Color("ff4060"), 26, 9.0)
	Feedback.shake(0.5)
	Feedback.rumble(0.7, 1.0, 0.3)
	Audio.play_sfx(&"kill")


func finisher_begin(from: CombatActor, to: CombatEnemy, in_air: bool) -> void:
	for mark: Variant in _marks:
		if is_instance_valid(mark):
			mark.queue_free()
	_marks.clear()
	if not Settings.skip_animations():
		cinematic_requested.emit(to, from.state_length, in_air)


## The weapon goes in. The game holds still for a moment on this frame.
func finisher_contact(actor: CombatEnemy) -> void:
	flash_requested.emit(Color(1, 1, 1, 0.3), 0.1)
	ring(actor.center(), 1.5, Color("ffe14d"), true)
	sparks(actor.center(), Color.WHITE, 16, 7.0)
	if actor.visual:
		actor.visual.flash(Color.WHITE, 0.1)
	Feedback.impact(&"deathblow")


## The weapon is torn out again.
func finisher_strike(actor: CombatEnemy, kills: bool, in_air: bool) -> void:
	flash_requested.emit(Color(1, 1, 1, 0.3) if not kills else Color(1, 0.1, 0.2, 0.35), 0.16)
	ring(actor.center(), 3.2 if in_air else 2.5, Color("ffe14d") if not kills else Color("ff2040"), true)
	sparks(actor.center(), Color.WHITE, 30, 11.0)
	sound(&"heavy_hit", actor.center())
	Feedback.shake(0.6)
	Feedback.rumble(0.6, 1.0, 0.25)


func battle_transition(ambushed: bool) -> void:
	# Kept soft, because the screen shatters right after.
	flash_requested.emit(Color(Color("ff3355") if ambushed else Color.WHITE, 0.4), 0.3)
	Feedback.rumble(0.5, 1.0, 0.3)
	Audio.play_sfx(&"battle_start")


# --- Small effect builders ---------------------------------------------------

static func glow_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


func sparks(at: Vector3, color: Color, count: int, speed: float) -> void:
	var burst_node := CPUParticles3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.025, 0.025, 0.2)
	mesh.material = glow_material(color)
	burst_node.mesh = mesh
	burst_node.amount = count
	burst_node.lifetime = 0.32
	burst_node.one_shot = true
	burst_node.explosiveness = 1.0
	burst_node.spread = 180.0
	burst_node.particle_flag_align_y = false
	burst_node.initial_velocity_min = speed * 0.5
	burst_node.initial_velocity_max = speed
	burst_node.angular_velocity_max = 400.0
	burst_node.gravity = Vector3(0, -9, 0)
	burst_node.scale_amount_min = 0.4
	burst_node.scale_amount_max = 1.2
	burst_node.position = at
	burst_node.emitting = true
	add_child(burst_node)
	burst_node.finished.connect(burst_node.queue_free)


## Low puff of dust at the feet, thrown along `drift`.
func dust(at: Vector3, count: int, drift := Vector3.ZERO) -> void:
	var puff := CPUParticles3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.16
	mesh.height = 0.2
	mesh.radial_segments = 8
	mesh.rings = 4
	mesh.material = _dust_material()
	puff.mesh = mesh
	puff.amount = count
	puff.lifetime = 0.45
	puff.one_shot = true
	puff.explosiveness = 0.9
	puff.direction = (drift * 0.3 + Vector3.UP * 0.4).normalized()
	puff.spread = 80.0
	puff.flatness = 0.8
	puff.initial_velocity_min = 0.8
	puff.initial_velocity_max = 2.4
	puff.damping_min = 3.0
	puff.damping_max = 5.0
	puff.gravity = Vector3(0, 0.6, 0)
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 0.5))
	shrink.add_point(Vector2(0.25, 1.0))
	shrink.add_point(Vector2(1, 0.0))
	puff.scale_amount_curve = shrink
	puff.position = at + Vector3.UP * 0.08
	puff.emitting = true
	add_child(puff)
	puff.finished.connect(puff.queue_free)


static func _dust_material() -> StandardMaterial3D:
	var material := glow_material(Color(0.86, 0.84, 0.9, 0.5))
	material.emission_enabled = false
	return material


## Thin ring that opens from `at`, turned to the camera or `flat` on the ground. Hard hits add `rays`.
func ring(at: Vector3, radius: float, color: Color, rays := false, flat := false) -> void:
	var material := ShaderMaterial.new()
	material.shader = RING
	material.set_shader_parameter(&"color", color)
	material.set_shader_parameter(&"rays", 1.0 if rays else 0.0)
	material.set_shader_parameter(&"turn", randf() * TAU)
	material.set_shader_parameter(&"facing", not flat)
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE * radius * 2.0
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = at
	if flat:
		node.rotation.x = -PI / 2.0
	add_child(node)
	var tween := node.create_tween()
	tween.tween_method(func(t: float) -> void: material.set_shader_parameter(&"progress", t), 0.0, 1.0, 0.34)
	tween.tween_callback(node.queue_free)
