class_name CharacterVisual
extends Node3D
## Look and motion of one character. See assets/characters/README.md for the contract.
## Faces -Z, origin between the feet, clips play in place.

signal hit_frame(clip: StringName, index: int)
signal clip_finished(clip: StringName)

## Tiles of the face sheet in order. Eyes and mouth are picked separately, so they can move on their own.
const EXPRESSIONS := [
	"neutral", "angry", "hurt", "closed", "smile", "shout",
	"half", "look_l", "look_r", "smirk", "wide", "sad",
]
const TILE_CLOSED := 3
const TILE_HALF := 6
const TILE_LOOK_L := 7
const TILE_LOOK_R := 8
## Mouth tiles used while talking: closed, ah, oh, ee.
const TALK := [0, 7, 8, 10, 7, 0, 10, 8]
## Seconds into a blink, and the eye tile shown until then.
const BLINK := [[0.035, TILE_HALF], [0.11, TILE_CLOSED], [0.16, TILE_HALF]]
const CEL := preload("res://assets/characters/common/cel.gdshader")
const OUTLINE := preload("res://assets/characters/common/outline.gdshader")
const VEIL := preload("res://assets/characters/common/veil.gdshader")
const WEAPON_DIR := "res://assets/characters/weapons/"
## Spring settings by what a "Sway…" bone carries: stiffness, drag, gravity. First match wins.
const SPRINGS := [
	["CoatBell", Vector3(7.0, 0.6, 0.3)],      # a hooped skirt keeps its shape, wind never lifts it
	["Coat", Vector3(2.2, 0.45, 0.6)],
	["Hair", Vector3(3.2, 0.35, 0.15)],
	["Veil", Vector3(1.3, 0.55, 0.35)],
	["Blusher", Vector3(3.0, 0.55, 0.35)],
	["Curl", Vector3(1.8, 0.25, 0.8)],
	["", Vector3(1.6, 0.45, 1.0)],
]
const SOCKETS := {
	"weapon_r": "WeaponR", "weapon_l": "WeaponL", "hand_l": "LeftHand", "hand_r": "RightHand",
	"head": "Head", "chest": "UpperChest", "hips": "Hips", "root": "Root",
}

@export var model_id := ""
@export var default_weapon := ""
## Blinks and picks a face for each clip unless set_expression() was called.
@export var auto_expression := true

var anim: AnimationPlayer
var skeleton: Skeleton3D
var weapon := "none"
var current_clip := &""

var _info := {}
var _mats: Array[ShaderMaterial] = []
var _inks: Array[ShaderMaterial] = []
var _face: ShaderMaterial
var _sockets := {}
var _weapon_nodes: Array[Node3D] = []
var _sidearm: Node3D
var _expr := "neutral"
var _expr_locked := false
var _blink := 2.0
var _glance := 3.0
var _glance_tile := 0
var _gaze := Vector2.ZERO
var _gaze_set := false
var _talking := false
var _talk := 0.0
var _eyes := -1
var _mouth := -1
var _springs: SpringBoneSimulator3D
var _wind := Vector3.ZERO
var _wind_time := randf() * 10.0
var _next_hit := 0
var _flash: Tween
var _built := false
var _weapon_forced := 0
var _backlight := Color(0, 0, 0, 0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_SCENE_INSTANTIATED:
		_build()


func _ready() -> void:
	_build()
	for s: Node in _sockets.values():
		if s.has_meta("bone"):
			(s as BoneAttachment3D).bone_name = s.get_meta("bone")
			s.remove_meta("bone")
	if current_clip == &"":
		for c in ["relax", "battle_idle", "idle"]:
			if play(c, 0.0):
				break


func _build() -> void:
	if _built or model_id == "":
		return
	_built = true
	var model := get_node("Model")
	var dir := model.scene_file_path.get_base_dir()
	anim = model.find_child("AnimationPlayer", true, false)
	skeleton = model.find_child("Skeleton3D", true, false)
	var f := FileAccess.get_file_as_string(dir + "/clips.json")
	if f != "":
		_info = JSON.parse_string(f)
	if anim:
		for c in anim.get_animation_list():
			if _info.has(String(c)) and _info[String(c)].loop:
				anim.get_animation(c).loop_mode = Animation.LOOP_LINEAR
		anim.animation_finished.connect(func(c: StringName) -> void: clip_finished.emit(c))
	_dress(model, dir + "/face.png")
	_add_springs()
	if default_weapon != "":
		set_weapon(default_weapon)


func _dress(node: Node, face_path := "") -> void:
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var m := ShaderMaterial.new()
			if mi.mesh.surface_get_material(s).resource_name == "veil":
				m.shader = VEIL
				mi.set_surface_override_material(s, m)
				_mats.append(m)
				continue
			m.shader = CEL
			m.set_shader_parameter("backlight", _backlight)
			var ink := ShaderMaterial.new()
			ink.shader = OUTLINE
			m.next_pass = ink
			if mi.mesh.surface_get_material(s).resource_name == "face" and ResourceLoader.exists(face_path):
				m.set_shader_parameter("use_face", true)
				m.set_shader_parameter("face_tex", load(face_path))
				_face = m
			mi.set_surface_override_material(s, m)
			_mats.append(m)
			_inks.append(ink)
		if mi.skin:
			mi.extra_cull_margin = 1.0


func _add_springs() -> void:
	if skeleton == null:
		return
	var loose: Array[int] = []
	var still: Array[int] = []
	for i in skeleton.get_bone_count():
		var n := skeleton.get_bone_name(i)
		if n.begins_with("Sway") and not skeleton.get_bone_name(skeleton.get_bone_parent(i)).begins_with("Sway"):
			(still if n.begins_with("SwayCoatBell") else loose).append(i)
	_springs = _simulate("Springs", loose)
	_simulate("StillSprings", still)


func _simulate(title: String, roots: Array[int]) -> SpringBoneSimulator3D:
	if roots.is_empty():
		return null
	var sim := SpringBoneSimulator3D.new()
	sim.name = title
	skeleton.add_child(sim)
	sim.setting_count = roots.size()
	for k in roots.size():
		var tail := roots[k]
		while not skeleton.get_bone_children(tail).is_empty():
			tail = skeleton.get_bone_children(tail)[0]
		sim.set_root_bone(k, roots[k])
		sim.set_end_bone(k, tail)
		sim.set_extend_end_bone(k, true)
		sim.set_end_bone_length(k, 0.12)
		sim.set_radius(k, 0.02)
		var part := skeleton.get_bone_name(roots[k]).trim_prefix("Sway")
		for rule: Array in SPRINGS:
			if part.begins_with(rule[0]):
				sim.set_stiffness(k, rule[1].x)
				sim.set_drag(k, rule[1].y)
				sim.set_gravity(k, rule[1].z)
				break
	return sim


## Plays `<weapon>_<clip>` when it exists, else `clip`. Returns false when neither does.
func play(clip: StringName, blend := 0.1, speed := 1.0) -> bool:
	var c := resolve(clip)
	if c == &"":
		return false
	if c == anim.current_animation and not anim.get_animation(c).loop_mode:
		anim.stop(true)
	anim.play(c, blend, speed)
	current_clip = c
	_next_hit = 0
	_show_weapon(clip)
	if auto_expression and not _expr_locked:
		_apply_expression(_face_for(String(clip)))
	return true


func resolve(clip: StringName) -> StringName:
	if clip == &"victory_loop":
		clip = &"victory_hold"      # Godot's importer strips "_loop" from names
	if anim == null:
		return &""
	var w := StringName(weapon + "_" + clip)
	if anim.has_animation(w):
		return w
	return clip if anim.has_animation(clip) else &""


func has_clip(clip: StringName) -> bool:
	return resolve(clip) != &""


func clip_info(clip: StringName) -> Dictionary:
	return _info.get(String(resolve(clip)), {})


## sword lance axe gauntlet magic none
func set_weapon(type: String) -> void:
	for n in _weapon_nodes:
		_forget(n)
		n.queue_free()
	_weapon_nodes.clear()
	weapon = type
	if type == "none" or type == "":
		weapon = "none"
		return
	_attach(type, "weapon_r")
	if type == "gauntlet":
		_attach("gauntlet_l", "weapon_l")


func _attach(type: String, where: String) -> Node3D:
	var path := "%s%s_%s.glb" % [WEAPON_DIR, type, model_id]
	if not ResourceLoader.exists(path):
		return null
	var n: Node3D = load(path).instantiate()
	_dress(n)
	socket(where).add_child(n)
	if type != "sidearm":
		_weapon_nodes.append(n)
	return n


func _forget(n: Node) -> void:
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(s)
			_mats.erase(m)
			if m.next_pass:
				_inks.erase(m.next_pass)


## Bright edge that lifts a fighter off a dark background, weapons included. Strength 0 (the default) turns it off.
func set_backlight(color: Color, strength: float) -> void:
	_backlight = Color(color, strength)
	for m in _mats:
		if m.shader == CEL:
			m.set_shader_parameter("backlight", _backlight)


## Force the weapon on or off. Without this it hides itself for relaxed walking clips.
func set_weapon_visible(on: bool) -> void:
	_weapon_forced = 1 if on else -1
	for n in _weapon_nodes:
		n.visible = on


func _show_weapon(clip: StringName) -> void:
	var c := String(clip)
	if _weapon_forced == 0:
		if c == "relax":
			for n in _weapon_nodes:
				n.visible = false
		elif c != "run" and c != "sprint":
			for n in _weapon_nodes:
				n.visible = true
	var gun := c.begins_with("grapple_") or c.ends_with("shoot")
	if gun and _sidearm == null and skeleton and skeleton.find_bone("WeaponL") >= 0:
		_sidearm = _attach("sidearm", "weapon_l")
	if _sidearm:
		_sidearm.visible = gun
		if weapon == "gauntlet" and _weapon_nodes.size() > 1:
			_weapon_nodes[1].visible = not gun and _weapon_nodes[0].visible


## Picks one face and keeps it. "auto" hands control back to the clips.
func set_expression(expression: String) -> void:
	_expr_locked = expression != "auto"
	_apply_expression("neutral" if expression == "auto" else expression)


func _apply_expression(e: String) -> void:
	_expr = e if e in EXPRESSIONS else "neutral"
	_animate_face(0.0)


func _face_for(c: String) -> String:
	if c == "fall_fast":
		return "wide"
	if c == "curtsy" or c == "twirl":
		return "smile"
	if c == "shy":
		return "sad"
	if c.begins_with("victory") or c == "item" or c == "walk_slow":
		return "smile"
	if c.begins_with("hit") or c in ["down", "low_hp", "knockdown", "guard_break", "guard_hit", "guard_hit_heavy"]:
		return "hurt"
	if c.begins_with("heavy") or c in ["attack", "skill", "finisher", "deathblow", "air_slam", "dodge_counter", "cast_big", "launcher"]:
		return "shout"
	if c.begins_with("light") or c.begins_with("air_") or c.begins_with("ready_") or c.begins_with("guard_") or c in ["guard", "parry", "guard_battle", "shoot", "cast", "summon"]:
		return "angry"
	return "neutral"


func flash(color := Color.WHITE, time := 0.08) -> void:
	if _flash:
		_flash.kill()
	_flash = create_tween()
	_flash.tween_method(func(a: float) -> void:
		for m in _mats:
			m.set_shader_parameter("flash", Color(color, a)), 0.85, 0.0, maxf(time, 0.01)).set_ease(Tween.EASE_IN)


func set_tint(color: Color, amount := 0.6) -> void:
	for m in _mats:
		m.set_shader_parameter("tint", Color(color, amount))


func set_dissolve(amount: float) -> void:
	for m in _mats:
		m.set_shader_parameter("dissolve", amount)
	for m in _inks:
		m.set_shader_parameter("dissolve", amount)


## A node that follows a body part: weapon_r weapon_l weapon_tip hand_l hand_r head chest hips muzzle
func socket(where: String) -> Node3D:
	if _sockets.has(where):
		return _sockets[where]
	var n: Node3D
	if where == "muzzle" or where == "weapon_tip":
		n = Node3D.new()
		n.position = Vector3(0, 0.062, 0.27) if where == "muzzle" else Vector3(0, 0.95, 0)
		socket("weapon_l" if where == "muzzle" else "weapon_r").add_child(n)
	else:
		var bone: String = SOCKETS.get(where, where)
		if skeleton == null or skeleton.find_bone(bone) < 0:
			bone = skeleton.get_bone_name(0) if skeleton else ""
		var b := BoneAttachment3D.new()
		b.name = "Socket_" + where
		skeleton.add_child(b)
		# Binding before the skeleton is in the tree freezes that bone chain at rest (seen in Godot 4.8).
		if is_inside_tree():
			b.bone_name = bone
		else:
			b.set_meta("bone", bone)
		n = b
	_sockets[where] = n
	return n


func _process(delta: float) -> void:
	if anim == null:
		return
	if anim.is_playing() and anim.current_animation == current_clip:
		var hits: Array = _info.get(String(current_clip), {}).get("hits", [])
		while _next_hit < hits.size() and anim.current_animation_position >= hits[_next_hit][0]:
			_next_hit += 1
			hit_frame.emit(current_clip, _next_hit - 1)
	_animate_face(delta)
	_blow(delta)


## Where the eyes look: x towards the character's own left, y up, each -1 to 1. Vector2.ZERO looks ahead.
## Until this is called the eyes glance around by themselves.
func set_gaze(at: Vector2) -> void:
	_gaze = at
	_gaze_set = true


func set_talking(on: bool) -> void:
	_talking = on
	_talk = 0.0


## Wind on hair, veils and cloth, in world space. Around 1 is a breeze and 4 a storm.
func set_wind(wind: Vector3) -> void:
	_wind = wind


func _animate_face(delta: float) -> void:
	if _face == null:
		return
	var base := EXPRESSIONS.find(_expr)
	var eye := base
	var lip := base
	# Only open, resting eyes blink; a locked "closed" or "shout" stays as it was asked for.
	if auto_expression and base in [0, 1, 4, 9, 11]:
		_blink -= delta
		if base == 0:
			eye = _glancing(delta)
		if _blink < 0.0:
			for step: Array in BLINK:
				if -_blink < step[0]:
					eye = step[1]
					break
			if -_blink > BLINK[-1][0]:
				# Now and then two blinks in a row.
				_blink = 0.12 if randf() < 0.15 else randf_range(1.8, 5.0)
	if _talking:
		_talk += delta
		lip = TALK[int(_talk * 9.0) % TALK.size()]
	if eye != _eyes:
		_eyes = eye
		_face.set_shader_parameter("eyes", float(eye))
	if lip != _mouth:
		_mouth = lip
		_face.set_shader_parameter("mouth", float(lip))


func _glancing(delta: float) -> int:
	if _gaze_set:
		if absf(_gaze.x) < 0.35:
			return 0
		return TILE_LOOK_L if _gaze.x > 0.0 else TILE_LOOK_R
	_glance -= delta
	if _glance < 0.0:
		if _glance_tile == 0:
			_glance_tile = TILE_LOOK_L if randf() < 0.5 else TILE_LOOK_R
			_glance = randf_range(0.5, 1.3)
		else:
			_glance_tile = 0
			_glance = randf_range(2.5, 7.0)
	return _glance_tile


func _blow(delta: float) -> void:
	if _springs == null:
		return
	_wind_time += delta
	# Two slow waves that never line up, so a gust does not look like a loop.
	var gust := 0.55 + 0.3 * sin(_wind_time * 2.1) + 0.25 * sin(_wind_time * 3.7 + 1.3)
	_springs.external_force = _wind * gust
