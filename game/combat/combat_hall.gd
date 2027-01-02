class_name CombatHall
extends Node3D
## The training hall around the test arena: floor marks, panelled walls, lights and a banner for
## each weapon. Only looks; the arena builds what can be bumped into.

const HALF := 21.5
const HEIGHT := 5.0
const INK := Color("0e0c1a")
const GOLD := Color("ffd400")
const RED := Color("ff2e4d")
const WEAPONS := ["sword", "lance", "axe", "gauntlet", "magic"]


static func floor_material() -> ShaderMaterial:
	return _shader("hall_floor")


static func wall_material() -> ShaderMaterial:
	return _shader("hall_wall")


## Boxes to climb: brighter than the walls, so they stand out.
static func box_material(top: float) -> ShaderMaterial:
	var out := _shader("hall_wall")
	out.set_shader_parameter(&"base", Color("54468c"))
	out.set_shader_parameter(&"second", Color("6a58ab"))
	out.set_shader_parameter(&"accent", GOLD)
	out.set_shader_parameter(&"panel", 1.5)
	out.set_shader_parameter(&"top", top)
	return out


static func _shader(file: String) -> ShaderMaterial:
	var out := ShaderMaterial.new()
	out.shader = load("res://game/combat/shaders/%s.gdshader" % file)
	return out


func _ready() -> void:
	_build_light()
	for i in 4:
		_build_side(Basis(Vector3.UP, i * PI / 2.0))
	if DisplayServer.get_name() != "headless":
		for i in WEAPONS.size():
			_build_banner(WEAPONS[i], Vector3((i - 2) * 6.6, 2.75, -HALF + 0.12))


func _build_light() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ShaderMaterial.new()
	sky_material.shader = load("res://game/battle/shaders/sky.gdshader")
	sky_material.set_shader_parameter(&"top", Color("120d2b"))
	sky_material.set_shader_parameter(&"horizon", Color("5a2a78"))
	sky_material.set_shader_parameter(&"accent", RED)
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("b4b0ea")
	environment.ambient_light_energy = 0.62
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-56, 35, 0)
	sun.light_color = Color("fff1d8")
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 45.0
	add_child(sun)


## One side of the hall, seen from the middle looking along -Z.
func _build_side(turn: Basis) -> void:
	_bar(turn, Vector3(0, HEIGHT - 0.1, -HALF + 0.1), Vector3(43, 0.34, 0.3), INK, 0.0)
	_bar(turn, Vector3(0, HEIGHT - 0.32, -HALF + 0.16), Vector3(43, 0.09, 0.16), GOLD, 1.0)
	_bar(turn, Vector3(0, 0.16, -HALF + 0.1), Vector3(43, 0.32, 0.25), INK, 0.0)
	for i in 6:
		var x := (i - 2.5) * 6.6
		_bar(turn, Vector3(x, 2.5, -HALF + 0.15), Vector3(0.55, 5.0, 0.5), INK, 0.0)
		_bar(turn, Vector3(x, 2.6, -HALF + 0.42), Vector3(0.1, 3.4, 0.06), RED if i % 2 else GOLD, 1.0)


func _bar(turn: Basis, at: Vector3, size: Vector3, color: Color, glow: float) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	if glow > 0.0:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.transform = Transform3D(turn, turn * at)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _build_banner(weapon: String, at: Vector3) -> void:
	var paper := SubViewport.new()
	paper.size = Vector2i(384, 512)
	paper.transparent_bg = true
	paper.render_target_update_mode = SubViewport.UPDATE_ONCE
	var art := Control.new()
	art.size = Vector2(384, 512)
	art.draw.connect(_draw_banner.bind(art, weapon))
	paper.add_child(art)
	add_child(paper)
	var material := StandardMaterial3D.new()
	material.albedo_texture = paper.get_texture()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	var quad := QuadMesh.new()
	quad.size = Vector2(3.0, 4.0)
	quad.material = material
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.position = at
	add_child(node)


func _draw_banner(art: Control, weapon: String) -> void:
	var color := CombatDefs.weapon_color(StringName(weapon))
	art.draw_colored_polygon(PackedVector2Array([Vector2(30, 0), Vector2(384, 0), Vector2(352, 430),
		Vector2(270, 400), Vector2(180, 512), Vector2(110, 424), Vector2(0, 456)]), INK)
	art.draw_colored_polygon(PackedVector2Array([Vector2(44, 0), Vector2(370, 0), Vector2(340, 408),
		Vector2(266, 380), Vector2(180, 486), Vector2(114, 402), Vector2(16, 432)]), color.darkened(0.12))
	for row in 12:
		for column in 14:
			var dot := Vector2(58 + column * 24 + (row % 2) * 12 - row * 1.6, 14 + row * 20)
			if dot.x < 350.0:
				art.draw_circle(dot, 8.5 * (1.0 - row / 12.0), color.darkened(0.4))
	art.draw_circle(Vector2(194, 210), 104, INK)
	UiKit.glyph(art, Vector2(194, 210), 66, weapon, UiKit.PAPER)
	UiKit.text(art, Vector2(188, 372), weapon.capitalize(), 50, UiKit.PAPER, 1, 12, INK)
