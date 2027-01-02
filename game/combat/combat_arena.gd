class_name CombatArena
extends Node3D
## Grey-box test space for real-time combat. Number keys 5 to 9 and 0 add enemies, Backspace
## resets, and the map button picks the character. The picker also opens on arrival.

const SPAWN_KEYS := {
	KEY_5: &"stray", KEY_6: &"pike", KEY_7: &"hound", KEY_8: &"flicker", KEY_9: &"warden", KEY_0: &"mauler",
}
const START := Vector3(0, 0.1, 7)

## Set for a reset, which keeps the chosen character and skips the picker.
static var _resetting := false

var player: CombatPlayer
## Enemies placed at the start, as [id, position]. Tests clear it.
var layout: Array = [[&"stray", Vector3(-3, 0.1, -4)], [&"warden", Vector3(4, 0.1, -7)]]


func _ready() -> void:
	_build_room()
	player = (load("res://game/combat/player.tscn") as PackedScene).instantiate()
	player.position = START
	add_child(player)
	Audio.play_bgm(CombatDirector.COMBAT_BGM)
	Audio.set_intensity(0.0)
	player.director.player_defeated.connect(_on_defeat)
	for entry: Array in layout:
		spawn(entry[0], entry[1])
	if DisplayServer.get_name() != "headless":
		_build_help()
		if not _resetting:
			open_roster()
	_resetting = false
	if not SceneRouter.scene_changed.is_connected(_on_scene_changed):
		SceneRouter.scene_changed.connect(_on_scene_changed)


static func _on_scene_changed(path: String) -> void:
	if path != SceneRouter.COMBAT_ARENA:
		SceneRouter.scene_changed.disconnect(_on_scene_changed)
		CombatRoster.restore_party()


func open_roster() -> CombatRoster:
	var roster := CombatRoster.new()
	add_child(roster)
	return roster


func spawn(id: StringName, at: Vector3, level := 1) -> CombatEnemy:
	var enemy: CombatEnemy = (load("res://game/combat/field_enemy.tscn") as PackedScene).instantiate()
	enemy.enemy_id = id
	enemy.level = level
	enemy.position = at
	enemy.rotation.y = PI
	add_child(enemy)
	return enemy


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	var key: Key = (event as InputEventKey).physical_keycode
	if SPAWN_KEYS.has(key):
		spawn(SPAWN_KEYS[key], Vector3(randf_range(-6, 6), 0.1, randf_range(-8, -3)), GameState.party_level())
	elif key == KEY_BACKSPACE:
		_resetting = true
		SceneRouter.show_scene(SceneRouter.COMBAT_ARENA)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"map") and player.state == CombatActor.State.FREE and not player.director.in_encounter:
		get_viewport().set_input_as_handled()
		open_roster()


func _on_defeat() -> void:
	GameState.recover_from_defeat()
	await get_tree().create_timer(1.5).timeout
	player.global_position = START
	player.revive()


func _build_room() -> void:
	var sky := Environment.new()
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = Color("20243a")
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color("a8b4e0")
	sky.ambient_light_energy = 0.55
	var world := WorldEnvironment.new()
	world.environment = sky
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 35, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	add_child(sun)
	_block(Vector3(0, -0.5, 0), Vector3(44, 1, 44), Color("4a5070"))
	for side in [Vector3(22, 2, 0), Vector3(-22, 2, 0)]:
		_block(side, Vector3(1, 6, 44), Color("363b58"))
	for side in [Vector3(0, 2, 22), Vector3(0, 2, -22)]:
		_block(side, Vector3(44, 6, 1), Color("363b58"))
	_block(Vector3(-12, 1, -10), Vector3(5, 2, 5), Color("5d6590"))
	_block(Vector3(13, 1.5, 6), Vector3(3, 3, 3), Color("5d6590"))


func _block(at: Vector3, size: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = CombatActor.LAYER_WORLD
	body.position = at
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	var visual := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	# One-metre grid, so distances can be judged by eye.
	var material := StandardMaterial3D.new()
	var image := Image.create(64, 64, true, Image.FORMAT_RGB8)
	image.fill(color)
	image.fill_rect(Rect2i(0, 0, 64, 2), color.lightened(0.18))
	image.fill_rect(Rect2i(0, 0, 2, 64), color.lightened(0.18))
	image.generate_mipmaps()
	material.albedo_texture = ImageTexture.create_from_image(image)
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	mesh.material = material
	visual.mesh = mesh
	body.add_child(visual)
	add_child(body)


func _build_help() -> void:
	var layer := CanvasLayer.new()
	var label := Label.new()
	label.position = Vector2(20, 14)
	label.modulate.a = 0.75
	label.add_theme_font_size_override("font_size", 14)
	var lines := PackedStringArray()
	for pair: Array in [["Light", &"attack_light"], ["Heavy", &"attack_heavy"], ["Jump", &"jump"], ["Walk (hold)", &"walk"],
			["Dodge", &"dodge"], ["Guard / parry", &"guard"], ["Grapple", &"grapple"],
			["Deathblow / battle", &"engage"], ["Lock on", &"lock_on"], ["Next weapon", &"weapon_next"], ["Choose character", &"map"]]:
		lines.append("%s  %s" % [Controls.label(pair[1]), pair[0]])
	lines.append("5-0  Add enemy     Backspace  Reset")
	label.text = "\n".join(lines)
	layer.add_child(label)
	add_child(layer)
