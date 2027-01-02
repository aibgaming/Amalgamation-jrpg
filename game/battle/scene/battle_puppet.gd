class_name BattlePuppet
extends Node3D
## Jointed stand-in with the same play() surface as the real character scenes.
## Every pose is a target the joints ease toward, so clips always blend.

signal clip_finished(clip: String)

const POSES := {
	"stand": {"hips": [0, -0.06, 0, 0, 25, 0], "spine": [8, 0, 0], "head": [-4, -20, 0], "arm_r": [-20, 0, 20], "fore_r": [-60, 0, 0], "arm_l": [-25, 0, -18], "fore_l": [-75, 0, 0], "leg_r": [18, 0, 8], "shin_r": [-22, 0, 0], "leg_l": [-14, 0, -8], "shin_l": [-18, 0, 0], "weapon": [20, 0, 0]},
	"stand_b": {"hips": [0, -0.1, 0, 0, 25, 0], "spine": [12, 0, 0], "head": [-8, -20, 0], "arm_r": [-16, 0, 24], "fore_r": [-66, 0, 0], "arm_l": [-20, 0, -22], "fore_l": [-80, 0, 0], "leg_r": [24, 0, 8], "shin_r": [-34, 0, 0], "leg_l": [-10, 0, -8], "shin_l": [-30, 0, 0], "weapon": [25, 0, 0]},
	"windup": {"hips": [0, -0.24, 0.12, 0, 65, 0], "spine": [14, 30, 0], "head": [-4, -75, 0], "arm_r": [50, 0, 62], "fore_r": [-45, 0, 0], "arm_l": [-75, 0, -12], "fore_l": [-30, 0, 0], "leg_r": [48, 0, 14], "shin_r": [-50, 0, 0], "leg_l": [-36, 0, -12], "shin_l": [-26, 0, 0], "weapon": [70, 0, 0]},
	"strike": {"hips": [0, -0.28, -0.35, 0, -45, 0], "spine": [26, -40, 0], "head": [-16, 55, 0], "arm_r": [-98, 0, -30], "fore_r": [-6, 0, 0], "arm_l": [45, 0, -40], "fore_l": [-40, 0, 0], "leg_r": [-58, 0, 6], "shin_r": [-52, 0, 0], "leg_l": [52, 0, -6], "shin_l": [-14, 0, 0], "weapon": [-20, 0, 0]},
	"channel": {"hips": [0, 0.02, 0, 0, 12, 0], "spine": [-8, 0, 0], "head": [10, -8, 0], "arm_r": [-18, 0, 50], "fore_r": [-20, 0, 0], "arm_l": [-120, 0, -16], "fore_l": [-58, 0, 0], "leg_r": [8, 0, 8], "shin_r": [-8, 0, 0], "leg_l": [-10, 0, -8], "shin_l": [-10, 0, 0], "weapon": [60, 0, 0]},
	"release": {"hips": [0, -0.16, -0.18, 0, -30, 0], "spine": [18, -20, 0], "head": [-10, 35, 0], "arm_r": [30, 0, 40], "fore_r": [-30, 0, 0], "arm_l": [-95, 0, 6], "fore_l": [-4, 0, 0], "leg_r": [30, 0, 8], "shin_r": [-20, 0, 0], "leg_l": [-40, 0, -6], "shin_l": [-38, 0, 0], "weapon": [60, 0, 0]},
	"aim": {"hips": [0, -0.12, 0.04, 0, 75, 0], "spine": [2, 8, 0], "head": [0, -78, 0], "arm_l": [-88, 0, -78], "fore_l": [-2, 0, 0], "arm_r": [20, 0, 24], "fore_r": [-50, 0, 0], "leg_r": [18, 0, 14], "shin_r": [-24, 0, 0], "leg_l": [-16, 0, -14], "shin_l": [-16, 0, 0], "weapon": [40, 0, 0]},
	"recoil": {"hips": [0, -0.12, 0.12, 0, 75, 0], "spine": [-8, 8, 0], "head": [0, -78, 0], "arm_l": [-112, 0, -78], "fore_l": [-18, 0, 0], "arm_r": [20, 0, 24], "fore_r": [-50, 0, 0], "leg_r": [18, 0, 14], "shin_r": [-24, 0, 0], "leg_l": [-16, 0, -14], "shin_l": [-16, 0, 0], "weapon": [40, 0, 0]},
	"brace": {"hips": [0, -0.3, 0.08, 0, 40, 0], "spine": [24, -10, 0], "head": [-16, -30, 0], "arm_r": [-82, 0, -30], "fore_r": [-70, 0, 0], "arm_l": [-88, 0, 26], "fore_l": [-84, 0, 0], "leg_r": [46, 0, 12], "shin_r": [-68, 0, 0], "leg_l": [-40, 0, -14], "shin_l": [-52, 0, 0], "weapon": [-50, 0, 60]},
	"flinch": {"hips": [0, -0.14, 0.3, -12, 10, 0], "spine": [-26, 14, 6], "head": [-22, 0, 10], "arm_r": [30, 0, 52], "fore_r": [-40, 0, 0], "arm_l": [16, 0, -60], "fore_l": [-40, 0, 0], "leg_r": [34, 0, 8], "shin_r": [-50, 0, 0], "leg_l": [-20, 0, -8], "shin_l": [-20, 0, 0], "weapon": [30, 0, 0]},
	"kneel": {"hips": [0, -0.52, 0, 10, 10, 0], "spine": [36, 0, 0], "head": [32, 0, 0], "arm_r": [-28, 0, 10], "fore_r": [-20, 0, 0], "arm_l": [-24, 0, -10], "fore_l": [-26, 0, 0], "leg_r": [6, 0, 8], "shin_r": [-104, 0, 0], "leg_l": [-88, 0, -8], "shin_l": [-92, 0, 0], "weapon": [60, 0, 0]},
	"float": {"hips": [0, 0.1, 0, -72, 0, 8], "spine": [-24, 0, 0], "head": [-34, 0, 0], "arm_r": [60, 0, 60], "fore_r": [-20, 0, 0], "arm_l": [60, 0, -70], "fore_l": [-20, 0, 0], "leg_r": [10, 0, 14], "shin_r": [-40, 0, 0], "leg_l": [30, 0, -8], "shin_l": [-20, 0, 0], "weapon": [20, 0, 0]},
	"step_a": {"hips": [0, -0.02, 0, 0, 8, 0], "spine": [2, -10, 0], "head": [0, 4, 0], "arm_r": [30, 0, 10], "fore_r": [-16, 0, 0], "arm_l": [-28, 0, -10], "fore_l": [-22, 0, 0], "leg_r": [-30, 0, 2], "shin_r": [-8, 0, 0], "leg_l": [26, 0, -2], "shin_l": [-26, 0, 0], "weapon": [60, 0, 0]},
	"step_b": {"hips": [0, -0.02, 0, 0, -8, 0], "spine": [2, 10, 0], "head": [0, -4, 0], "arm_r": [-26, 0, 10], "fore_r": [-16, 0, 0], "arm_l": [30, 0, -10], "fore_l": [-22, 0, 0], "leg_r": [26, 0, 2], "shin_r": [-26, 0, 0], "leg_l": [-30, 0, -2], "shin_l": [-8, 0, 0], "weapon": [60, 0, 0]},
	"cheer": {"hips": [0, -0.02, 0, 0, -20, 0], "spine": [-8, 0, 0], "head": [-6, 18, 0], "arm_r": [-150, 0, 26], "fore_r": [-12, 0, 0], "arm_l": [14, 0, -44], "fore_l": [-90, 0, 0], "leg_r": [8, 0, 12], "shin_r": [-6, 0, 0], "leg_l": [-6, 0, -12], "shin_l": [-6, 0, 0], "weapon": [10, 0, 0]},
}
## clip -> [length, loop, [[time, pose], ...], stiffness]
const CLIPS := {
	"battle_idle": [1.8, true, [[0.0, "stand"], [0.9, "stand_b"]], 5.0],
	"ready_attack": [0.3, false, [[0.0, "windup"]], 15.0],
	"ready_skill": [0.3, false, [[0.0, "channel"]], 13.0],
	"ready_item": [0.3, false, [[0.0, "channel"]], 13.0],
	"ready_shoot": [0.3, false, [[0.0, "aim"]], 16.0],
	"ready_defend": [0.3, false, [[0.0, "brace"]], 15.0],
	"attack": [0.62, false, [[0.0, "windup"], [0.2, "strike"]], 30.0],
	"skill": [0.8, false, [[0.0, "windup"], [0.28, "strike"]], 30.0],
	"finisher": [0.9, false, [[0.0, "windup"], [0.32, "strike"]], 30.0],
	"cast": [0.8, false, [[0.0, "channel"], [0.3, "release"]], 24.0],
	"cast_big": [1.0, false, [[0.0, "channel"], [0.4, "release"]], 24.0],
	"item": [0.7, false, [[0.0, "channel"], [0.28, "release"]], 20.0],
	"shoot": [0.34, false, [[0.0, "aim"], [0.1, "recoil"], [0.17, "aim"]], 40.0],
	"guard_battle": [1.0, true, [[0.0, "brace"]], 15.0],
	"hit": [0.4, false, [[0.0, "flinch"]], 28.0],
	"down": [1.0, true, [[0.0, "kneel"]], 9.0],
	"low_hp": [1.0, true, [[0.0, "kneel"]], 9.0],
	"stunned": [1.4, true, [[0.0, "kneel"]], 7.0],
	"airborne": [1.0, true, [[0.0, "float"]], 9.0],
	"walk": [0.9, true, [[0.0, "step_a"], [0.45, "step_b"]], 9.0],
	"walk_slow": [1.2, true, [[0.0, "step_a"], [0.6, "step_b"]], 7.0],
	"victory": [1.2, false, [[0.0, "stand"], [0.2, "cheer"]], 11.0],
	"victory_loop": [1.0, true, [[0.0, "cheer"]], 11.0],
	"death": [0.7, false, [[0.0, "flinch"], [0.2, "kneel"]], 11.0],
	"getup": [0.5, false, [[0.0, "kneel"], [0.2, "stand"]], 9.0],
	"revive": [0.5, false, [[0.0, "kneel"], [0.2, "stand"]], 9.0],
}

var bulk := 1.0
var tint := Color.WHITE
var weapon_kind := "sword"
var _joints := {}
var _mats: Array[ShaderMaterial] = []
var _outlines: Array[ShaderMaterial] = []
var _clip := "battle_idle"
var _t := 0.0
var _speed := 1.0
var _done := false
var _flash := 0.0
var _hip_rest := Vector3.ZERO
var _phase := 0.0


func build(color: Color, weapon: String, p_bulk := 1.0) -> void:
	tint = color
	weapon_kind = weapon
	bulk = p_bulk
	_phase = randf() * 1.5
	var dark := color.darkened(0.78).lerp(Color("15131d"), 0.55)
	var cloth := _material(dark, color)
	var bright := _material(color, Color.WHITE)
	var skin := _material(Color("e6c3a5") if bulk < 1.2 else color.darkened(0.5), color)
	var b := bulk
	_hip_rest = Vector3(0, 0.95 * (1.0 + (b - 1.0) * 0.5), 0)
	var hips := _joint("hips", self, _hip_rest)
	_part(hips, _box(0.3 * b, 0.2, 0.2 * b), Vector3.ZERO, cloth)
	var spine := _joint("spine", hips, Vector3(0, 0.08, 0))
	_part(spine, _taper(0.13 * b, 0.21 * b, 0.48), Vector3(0, 0.25, 0), cloth)
	_part(spine, _box(0.4 * b, 0.07, 0.3 * b), Vector3(0, 0.14, 0), bright)
	_part(spine, _box(0.07, 0.4, 0.04), Vector3(0.07, 0.28, -0.16 * b), bright)
	var head := _joint("head", spine, Vector3(0, 0.56, 0))
	var skull := SphereMesh.new()
	skull.radius = 0.125
	skull.height = 0.29
	_part(head, skull, Vector3(0, 0.13, 0), skin)
	_part(head, _prism(0.3, 0.2, 0.26), Vector3(0, 0.24, 0.03), cloth, Vector3(-12, 0, 0))
	_part(head, _prism(0.1, 0.3, 0.1), Vector3(0.06, 0.2, 0.15), bright, Vector3(-120, 0, 0))
	for side in ["r", "l"]:
		var sx := 1.0 if side == "r" else -1.0
		var arm := _joint("arm_" + side, spine, Vector3(0.23 * b * sx, 0.45, 0))
		_part(arm, _taper(0.045 * b, 0.065 * b, 0.28), Vector3(0, -0.14, 0), cloth)
		var fore := _joint("fore_" + side, arm, Vector3(0, -0.28, 0))
		_part(fore, _taper(0.04 * b, 0.055 * b, 0.25), Vector3(0, -0.13, 0), cloth)
		var big_fist := weapon == "gauntlet"
		_part(fore, _box(0.2, 0.22, 0.2) if big_fist else _box(0.08, 0.1, 0.08), Vector3(0, -0.28, 0), bright if big_fist else skin)
		var leg := _joint("leg_" + side, hips, Vector3(0.1 * b * sx, -0.06, 0))
		_part(leg, _taper(0.06 * b, 0.1 * b, 0.44), Vector3(0, -0.22, 0), cloth)
		var shin := _joint("shin_" + side, leg, Vector3(0, -0.44, 0))
		_part(shin, _taper(0.045 * b, 0.07 * b, 0.42), Vector3(0, -0.21, 0), cloth)
		_part(shin, _box(0.1 * b, 0.07, 0.25), Vector3(0, -0.42, -0.05), bright)
	var grip := _joint("weapon", _joints.fore_r, Vector3(0, -0.3, 0))
	match weapon:
		"sword":
			_part(grip, _box(0.03, 0.08, 1.05), Vector3(0, 0, -0.56), bright)
			_part(grip, _box(0.14, 0.05, 0.04), Vector3(0, 0, -0.06), cloth)
		"lance":
			_part(grip, _box(0.035, 0.035, 1.9), Vector3(0, 0, -0.35), cloth)
			_part(grip, _prism(0.16, 0.42, 0.05), Vector3(0, 0, -1.48), bright, Vector3(-90, 0, 0))
		"axe":
			_part(grip, _box(0.045, 0.045, 1.2), Vector3(0, 0, -0.45), cloth)
			_part(grip, _prism(0.5, 0.36, 0.05), Vector3(0, -0.14, -0.9), bright, Vector3(0, 90, 0))
		"magic":
			for i in 3:
				_part(grip, _prism(0.1, 0.24, 0.05), Vector3(0.2 * cos(i * 2.1), 0.2 * sin(i * 2.1), -0.3), bright, Vector3(0, 0, i * 120))
	_apply_pose(1.0)


func play(clip: String, _blend := 0.1, speed := 1.0) -> bool:
	if not CLIPS.has(clip):
		return false
	_clip = clip
	_t = _phase if CLIPS[clip][1] else 0.0
	_speed = speed
	_done = false
	return true


func has_clip(clip: String) -> bool:
	return CLIPS.has(clip)


func clip_info(clip: String) -> Dictionary:
	if not CLIPS.has(clip):
		return {}
	var c: Array = CLIPS[clip]
	var at: float = c[2][1][0] + 0.05 if c[2].size() > 1 else 0.0
	return {"length": c[0], "loop": c[1], "hits": [[at, at + 0.1]]}


func flash(color: Color, time: float) -> void:
	_flash = time
	for m in _mats:
		m.set_shader_parameter("flash_color", color)


func set_dissolve(amount: float) -> void:
	for m in _mats + _outlines:
		m.set_shader_parameter("dissolve", amount)


func _process(delta: float) -> void:
	var c: Array = CLIPS[_clip]
	_t += delta * _speed
	if c[1]:
		_t = fmod(_t, c[0])
	elif _t >= c[0] and not _done:
		_done = true
		clip_finished.emit(_clip)
	_apply_pose(1.0 - exp(-float(c[3]) * _speed * delta))
	_flash = maxf(0.0, _flash - delta / maxf(Engine.time_scale, 0.01))
	for m in _mats:
		m.set_shader_parameter("flash", 0.85 if _flash > 0.0 else 0.0)


func _apply_pose(weight: float) -> void:
	var name: String = CLIPS[_clip][2][0][1]
	for key: Array in CLIPS[_clip][2]:
		if _t >= key[0]:
			name = key[1]
	var pose: Dictionary = POSES[name]
	for j: String in _joints:
		var v: Array = pose.get(j, [0, 0, 0])
		var node: Node3D = _joints[j]
		var rot := Vector3(v[-3], v[-2], v[-1]) * PI / 180.0
		node.quaternion = node.quaternion.slerp(Quaternion.from_euler(rot), weight)
		if v.size() == 6:
			node.position = node.position.lerp(_hip_rest + Vector3(v[0], v[1], v[2]), weight)


func _joint(id: String, parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	_joints[id] = n
	return n


func _material(color: Color, rim: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://game/battle/shaders/battle_toon.gdshader")
	m.set_shader_parameter("albedo", color)
	m.set_shader_parameter("rim", rim)
	var o := ShaderMaterial.new()
	o.shader = preload("res://game/battle/shaders/outline.gdshader")
	m.next_pass = o
	_mats.append(m)
	_outlines.append(o)
	return m


func _part(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)


func _box(x: float, y: float, z: float) -> Mesh:
	var m := BoxMesh.new()
	m.size = Vector3(x, y, z)
	return m


func _prism(x: float, y: float, z: float) -> Mesh:
	var m := PrismMesh.new()
	m.size = Vector3(x, y, z)
	return m


func _taper(bottom: float, top: float, h: float) -> Mesh:
	var m := CylinderMesh.new()
	m.bottom_radius = bottom
	m.top_radius = top
	m.height = h
	m.radial_segments = 8
	m.rings = 1
	return m
