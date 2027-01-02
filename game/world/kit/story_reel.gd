class_name StoryReel
extends Node
## A story sequence that plays by itself: a camera, captions and name cards, confirm to move on
## and cancel twice to skip. Subclasses write _run() and _finish().

const SKIP_WINDOW := 2.5

signal stepped

var art: EndingArt
var phase := ""
## Layer for full-screen art. The captions and name cards sit above whatever is added here.
var top := CanvasLayer.new()
var _place: CityBase
var _camera: Camera3D
var _move: Tween
var _asked := 0.0
var _leaving := false
var _timer: SceneTreeTimer


func _init() -> void:
	top.layer = 30
	add_child(top)


func _ready() -> void:
	_camera = Camera3D.new()
	_camera.add_to_group("close_up")
	_camera.fov = 52.0
	_camera.far = 600.0
	add_child(_camera)
	WorldExplorer.add_ink(_camera)
	art = EndingArt.new()
	top.add_child(art)
	_run()


func _run() -> void:
	pass


## Where to go at the end, or when skipped.
func _finish() -> void:
	pass


func _exit_tree() -> void:
	Menus.locked = false


func _process(delta: float) -> void:
	Menus.locked = true
	_asked = maxf(0.0, _asked - delta)
	art.skip_asked = _asked > 0.0


func _unhandled_input(event: InputEvent) -> void:
	if _leaving or SceneRouter.travelling:
		return
	var click: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if WorldBridge.is_cancel(event):
		get_viewport().set_input_as_handled()
		if _asked > 0.0:
			leave()
		else:
			_asked = SKIP_WINDOW
			Audio.play_sfx(&"ui_move")
	elif click or WorldBridge.is_confirm(event):
		get_viewport().set_input_as_handled()
		stepped.emit()


func leave() -> void:
	if _leaving:
		return
	_leaving = true
	_finish()


## Waits, unless the player moves on.
func _wait(seconds: float) -> void:
	var timer := get_tree().create_timer(seconds)
	timer.timeout.connect(_step_if.bind(timer))
	_timer = timer
	await stepped
	_timer = null


func _step_if(timer: SceneTreeTimer) -> void:
	if timer == _timer and is_inside_tree():
		stepped.emit()


func _open_place(id: StringName) -> void:
	if is_instance_valid(_place):
		_place.queue_free()
		await get_tree().process_frame
	_place = (load(Db.location(id).scene) as PackedScene).instantiate()
	_place.postcard = true
	add_child(_place)
	_camera.make_current()
	for i in 3:
		await get_tree().process_frame



## The camera move for the next shot, in place of the last one.
func _new_move() -> Tween:
	if _move:
		_move.kill()
	return create_tween()
