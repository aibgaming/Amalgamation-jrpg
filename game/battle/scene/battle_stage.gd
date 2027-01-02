class_name BattleStage
extends Node3D
## The arena: a fused slab of ground under a printed sky, coloured by biome.

## biome -> [ground, line, sky top, sky horizon, sky accent, tower shape]
const LOOKS := {
	&"neopunk": ["1c1a2e", "ff2e93", "0d0a20", "5b1a6b", "19d3e6", "block"],
	&"grass": ["46693a", "f4edc8", "3f8fc4", "f6e8b8", "ffffff", "mill"],
	&"desert": ["b5713c", "2b2459", "2b2459", "ff9a4d", "ffd58a", "spire"],
	&"ocean": ["1f5660", "ff7f6b", "12324f", "4fc0b8", "ff9d8a", "mast"],
	&"seam": ["6d6594", "e9ddff", "efeaf8", "b79cff", "ffffff", "shard"],
}


func build(biome: StringName) -> void:
	var look: Array = LOOKS.get(biome, LOOKS[&"neopunk"])
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sky := ShaderMaterial.new()
	sky.shader = preload("res://game/battle/shaders/sky.gdshader")
	sky.set_shader_parameter("top", Color(look[2]))
	sky.set_shader_parameter("horizon", Color(look[3]))
	sky.set_shader_parameter("accent", Color(look[4]))
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(look[3]).lerp(Color.WHITE, 0.5)
	env.ambient_light_energy = 0.45
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -38, 0)
	sun.light_color = Color("fff4e0")
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(64, 64)
	ground.mesh = plane
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://game/battle/shaders/ground.gdshader")
	mat.set_shader_parameter("base", Color(look[0]))
	mat.set_shader_parameter("line", Color(look[1]))
	ground.material_override = mat
	add_child(ground)
	_towers(look)


## A ring of flat silhouettes, far enough out to stay behind every shot.
func _towers(look: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(look[5])
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(look[2]).lerp(Color(look[0]), 0.45)
	var lit := mat.duplicate() as StandardMaterial3D
	lit.albedo_color = Color(look[1])
	for i in 34:
		var a := TAU * i / 34.0 + rng.randf_range(-0.05, 0.05)
		var h := rng.randf_range(3.0, 11.0)
		var w := rng.randf_range(1.6, 4.2)
		var node := Node3D.new()
		node.position = Vector3(sin(a), 0, -cos(a)) * rng.randf_range(24.0, 30.0)
		node.rotation.y = -a
		node.rotation.z = rng.randf_range(-0.05, 0.05)
		add_child(node)
		match look[5]:
			"spire", "shard":
				var p := PrismMesh.new()
				p.size = Vector3(w, h * 1.3, 1.0)
				p.left_to_right = rng.randf()
				_add(node, p, mat, Vector3(0, h * 0.6, 0))
			"mill":
				var hill := SphereMesh.new()
				hill.radius = w * 2.0
				hill.height = w * 1.6
				_add(node, hill, mat, Vector3(0, -0.4, 0))
				if i % 4 == 0:
					_add(node, _box(0.5, h, 0.5), mat, Vector3(0, h * 0.5, 0))
					for k in 4:
						var blade := _add(node, _box(0.35, 4.4, 0.1), lit, Vector3(0, h, 0.6))
						blade.rotation.z = k * PI / 4.0 + 0.3
			"mast":
				_add(node, _box(0.3, h * 1.1, 0.3), mat, Vector3(0, h * 0.5, 0))
				_add(node, _box(w, h * 0.35, 0.8), mat, Vector3(0, h * 0.15, 0))
				if i % 3 == 0:
					_add(node, _box(w * 0.8, 0.18, 0.2), lit, Vector3(0, h * 0.85, 0.2))
			_:
				_add(node, _box(w, h, 1.0), mat, Vector3(0, h * 0.5, 0))
				if i % 2 == 0:
					_add(node, _box(0.22, h * 0.6, 0.1), lit, Vector3(w * 0.32, h * 0.55, 0.6))
				if i % 5 == 0:
					_add(node, _box(w * 0.7, 0.5, 0.1), lit, Vector3(0, h * 0.8, 0.6))


func _box(x: float, y: float, z: float) -> Mesh:
	var m := BoxMesh.new()
	m.size = Vector3(x, y, z)
	return m


func _add(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi
