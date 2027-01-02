extends Node
## Owns the single visible game scene under /root/Boot/Stage.

signal scene_changed(path: String)

const TITLE := "res://game/ui/title.tscn"
const WORLD_MAP := "res://game/world/world_map.tscn"
const COMBAT_ARENA := "res://game/combat/arena.tscn"
const FALLBACK := "res://game/core/launcher.tscn"

## Loaded in the background after the title so the first battle does not stutter.
const WARM: Array[String] = ["res://game/battle/battle.tscn", WORLD_MAP]

var stage: Node
var current: Node
var curtain := Curtain.new()
var travelling := false
var _warm: Dictionary = {}           ## path -> Resource once loaded, null while loading


## Every label uses the game's own font. This is not a project setting because a fresh
## copy of the project opens before the font has been imported.
func _init() -> void:
	var font: Font = load("res://game/ui/fonts/merge_display.ttf")
	ThemeDB.fallback_font = font
	ThemeDB.get_default_theme().default_font = font


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	add_child(curtain)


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


## Changes scene behind a wipe. The scene and any extra resources load in the background,
## and a small loading circle shows if that takes a while. Ignored while another change runs.
func travel(path: String, accent := Color("ffd400"), extra: Array[String] = []) -> void:
	await _travel(path, accent, extra, show_scene.bind(path))


func travel_to(id: StringName, accent := Color("ffd400"), extra: Array[String] = []) -> void:
	await _travel(Db.location(id).scene, accent, extra, go_to_location.bind(id))


func _travel(path: String, accent: Color, extra: Array[String], swap: Callable) -> void:
	if travelling:
		return
	travelling = true
	get_tree().paused = true
	var loading: Array[String] = []
	for p: String in [path] + extra:
		if p not in loading and ResourceLoader.exists(p) and ResourceLoader.load_threaded_request(p) == OK:
			loading.append(p)
	await curtain.close(accent)
	# Keeps the resources alive until the scene is built from them.
	var held: Array[Resource] = []
	for p in loading:
		while ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await get_tree().process_frame
		held.append(ResourceLoader.load_threaded_get(p))
	get_tree().paused = false
	swap.call()
	# The first frames of a new scene are the slow ones; keep them hidden.
	for i in 3:
		await get_tree().process_frame
	held.clear()
	travelling = false
	await curtain.open()


## Loads resources in the background and keeps them, to avoid a stutter on first use.
func warm(paths: Array) -> void:
	for path: String in paths:
		if not _warm.has(path) and ResourceLoader.exists(path) and ResourceLoader.load_threaded_request(path) == OK:
			_warm[path] = null
	set_process(true)


func _process(_delta: float) -> void:
	var waiting := false
	for path: String in _warm:
		if _warm[path] == null:
			if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				waiting = true
			else:
				_warm[path] = ResourceLoader.load_threaded_get(path)
				return
	set_process(waiting)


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
