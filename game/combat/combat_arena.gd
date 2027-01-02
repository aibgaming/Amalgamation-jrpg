class_name CombatArena
extends Node3D
## Training hall for real-time combat. Number keys 5 to 9 and 0 add enemies, Backspace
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
		add_child(CombatHelp.new())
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
	add_child(CombatHall.new())
	_block(Vector3(0, -0.5, 0), Vector3(44, 1, 44), CombatHall.floor_material())
	var wall := CombatHall.wall_material()
	for side in [Vector3(22, 2, 0), Vector3(-22, 2, 0)]:
		_block(side, Vector3(1, 6, 44), wall)
	for side in [Vector3(0, 2, 22), Vector3(0, 2, -22)]:
		_block(side, Vector3(44, 6, 1), wall)
	_block(Vector3(-12, 1, -10), Vector3(5, 2, 5), CombatHall.box_material(2.0))
	_block(Vector3(13, 1.5, 6), Vector3(3, 3, 3), CombatHall.box_material(3.0))


func _block(at: Vector3, size: Vector3, material: Material) -> void:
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
	mesh.material = material
	visual.mesh = mesh
	body.add_child(visual)
	add_child(body)
