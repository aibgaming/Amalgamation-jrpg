class_name WorldProwler
extends Node3D
## Simple wandering enemy used only until the real-time combat scene exists.
## Touching it starts a battle.

var enemy_id: StringName
var level := 1
var spawn_id: StringName
var group_id: StringName
var _home := Vector3.ZERO
var _t := randf() * 10.0


func _ready() -> void:
	add_to_group("prowler")
	_home = position
	add_child(Assets.enemy_model(enemy_id))


func _enter_tree() -> void:
	if GameState.is_defeated(spawn_id):
		queue_free()


func _process(delta: float) -> void:
	_t += delta
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null or Encounters.is_active():
		return
	var to := player.global_position - global_position
	var goal := _home + Vector3(sin(_t * 0.4), 0, cos(_t * 0.53)) * 1.5
	if to.length() < 9.0:
		goal = player.global_position
	var d := goal - global_position
	d.y = 0
	if d.length() > 0.1:
		position += d.normalized() * minf(d.length(), delta * (3.6 if to.length() < 9.0 else 1.0))
		rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.z), minf(1.0, delta * 8.0))
	if to.length() < 1.3:
		var r := EncounterRequest.new()
		for p: WorldProwler in get_tree().get_nodes_in_group("prowler"):
			if p.group_id == group_id:
				r.add_enemy(p.enemy_id, p.level, 1.0, p.spawn_id)
		r.character_id = GameState.leader_id()
		r.arena = GameState.location
		Encounters.start(r)
