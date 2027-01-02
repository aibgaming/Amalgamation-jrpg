class_name WorldLoader
extends CanvasLayer
## Loads a place's models in the background, then opens it. A small spinning
## circle appears in the bottom right corner when that takes longer than a moment.

const PATIENCE := 0.35
const CHARACTERS := "res://assets/characters/"

## Keeps the latest place's resources alive, so building the scene finds them ready.
static var _kept := {}

var _paths: Array[String] = []
var _then: Callable
var _age := 0.0
var _after := -1
var _ring: Ring


class Ring:
	extends Control
	var t := 0.0
	var show_a := 0.0
	var accent := Color("ffd400")

	func _draw() -> void:
		var c := size - Vector2(62, 62)
		draw_circle(c, 27.0, Color(UiKit.INK, 0.8 * show_a))
		draw_arc(c, 18.0, 0, TAU, 40, Color(1, 1, 1, 0.16 * show_a), 5.0, true)
		var head := t * 6.5
		var span := 1.5 + sin(t * 3.0) * 0.9
		draw_arc(c, 18.0, head - span, head, 28, Color(accent, show_a), 5.0, true)


## Everything heavy that opening `place` will ask for.
static func assets_for(place: StringName) -> Array[String]:
	var out: Array[String] = [Db.location(place).scene]
	for id: StringName in WorldBridge.JOIN_ORDER + [&"elin"]:
		out.append(CHARACTERS + "%s/%s.tscn" % [id, id])
	if WorldData.PLACES[place].get("dungeon", &"") == &"":
		out.append("res://game/combat/player.tscn")
	else:
		out.append(Townsfolk.SCENE)
		for k: String in Townsfolk.KINDS:
			out.append(Townsfolk.DIR + "%s/%s.glb" % [k, k])
	return out


## Starts loading early, for example while the party is still running.
static func request(place: StringName) -> void:
	for p in assets_for(place):
		if not _kept.has(p) and ResourceLoader.exists(p):
			ResourceLoader.load_threaded_request(p)


## Calls `then` once the place is loaded.
static func open(tree: SceneTree, place: StringName, then: Callable) -> WorldLoader:
	request(place)
	var l := WorldLoader.new()
	l.layer = 100
	l.process_mode = Node.PROCESS_MODE_ALWAYS
	l._then = then
	var wanted := assets_for(place)
	for p: String in _kept.keys():
		if p not in wanted:
			_kept.erase(p)
	for p in wanted:
		if not _kept.has(p) and ResourceLoader.exists(p):
			l._paths.append(p)
	l._ring = Ring.new()
	l._ring.accent = WorldData.accent(place)
	l._ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	l._ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_child(l._ring)
	tree.root.add_child(l)
	return l


func _process(delta: float) -> void:
	_age += delta
	_ring.t += delta
	var visible_now := _age > PATIENCE and _after < 0
	_ring.show_a = move_toward(_ring.show_a, 1.0 if visible_now else 0.0, delta * 6.0)
	_ring.queue_redraw()
	if _after >= 0:
		_after += 1
		if _after > 2 and _ring.show_a <= 0.0:
			queue_free()
		return
	for p: String in _paths.duplicate():
		match ResourceLoader.load_threaded_get_status(p):
			ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				continue
			ResourceLoader.THREAD_LOAD_LOADED:
				_kept[p] = ResourceLoader.load_threaded_get(p)
		_paths.erase(p)
	if _paths.is_empty():
		_after = 0
		if _then.is_valid():
			_then.call()
