extends Node
## Owns the single visible game scene under /root/Boot/Stage.

signal scene_changed(path: String)

const TITLE := "res://game/ui/title.tscn"
const WORLD_MAP := "res://game/world/world_map.tscn"
const COMBAT_ARENA := "res://game/combat/arena.tscn"
const FALLBACK := "res://game/core/launcher.tscn"

var stage: Node
var current: Node


func _get_stage() -> Node:
	if not is_instance_valid(stage):
		stage = Node.new()
		stage.name = "Stage"
		get_tree().root.add_child(stage)
	return stage


## Replaces the current scene. A missing scene opens the launcher instead.
func show_scene(path: String) -> void:
	if not ResourceLoader.exists(path):
		push_warning("Scene not built yet: %s" % path)
		path = FALLBACK
	if is_instance_valid(current):
		current.queue_free()
	current = (load(path) as PackedScene).instantiate()
	_get_stage().add_child(current)
	scene_changed.emit(path)


func go_to_location(id: StringName) -> void:
	var def := Db.location(id)
	if def == null:
		return
	GameState.location = id
	show_scene(def.scene)
	Events.location_entered.emit(id)


func detach_current() -> Node:
	var node := current
	if is_instance_valid(node):
		node.get_parent().remove_child(node)
	current = null
	return node


## Puts a detached scene back, freeing whatever replaced it.
func restore(node: Node) -> void:
	if is_instance_valid(current):
		current.queue_free()
	current = node
	if is_instance_valid(node):
		_get_stage().add_child(node)
	else:
		show_scene(TITLE)
