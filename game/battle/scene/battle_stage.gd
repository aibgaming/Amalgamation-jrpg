class_name BattleStage
extends Node3D
## The arena: a slab of ground under a printed sky, with the place's own paper set around it.

## place -> [ground, line, sky top, sky horizon, sky accent]
const LOOKS := {
	&"kilowatt": ["1c1a2e", "ff2e93", "0d0a20", "5b1a6b", "19d3e6"],
	&"substation_zero": ["1c1a6c", "19d3e6", "07061c", "1c1560", "ff2e93"],
	&"windrow": ["48803a", "f4edc8", "3f8fc4", "f6e8b8", "ffffff"],
	&"hollow_granary": ["74421f", "ffd27a", "2e0f08", "7a2f12", "ffb84a"],
	&"ochre": ["94582f", "2b2459", "2b2459", "ff9a4d", "ffd58a"],
	&"annealing_works": ["5e1a1e", "ffb23d", "2c0810", "b5301f", "ff9a3d"],
	&"undertow": ["86502f", "f2ebde", "2c8fc4", "bfe9ee", "ffffff"],
	&"drowned_terminal": ["125a66", "9ff0e0", "06222c", "0f5a68", "4fe0b0"],
	&"seam": ["7468ad", "e9ddff", "efeaf8", "b79cff", "ffffff"],
}
## A kind of land on its own stands for its city.
const CITIES := {&"neopunk": &"kilowatt", &"grass": &"windrow", &"desert": &"ochre", &"ocean": &"undertow"}

var _sets := StageSets.new()
var _time := 0.0


func build(place: StringName) -> void:
	place = CITIES.get(place, place)
	if not LOOKS.has(place):
		place = &"kilowatt"
	var look: Array = LOOKS[place]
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
	_sets.build(self, place, Color(look[3]))


func _process(delta: float) -> void:
	_time += delta
	for i in _sets.moving.size():
		var node := _sets.moving[i]
		var motion: Vector2 = node.get_meta(&"motion")
		node.rotate_object_local(Vector3.BACK, motion.x * delta)
		node.position.y = node.get_meta(&"home").y + sin(_time * 0.7 + i * 1.7) * motion.y
