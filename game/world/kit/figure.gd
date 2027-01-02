class_name WorldFigure
extends Node3D
## A person in the world: the character scene for a named id, or a Townsfolk body
## dressed from `look` (see Townsfolk.make; "pose" is the clip played while standing). Faces -Z.

## Past this distance a figure's animation stops, to keep crowds cheap.
const SLEEP_RANGE := 45.0

var id := ""
var speed := 0.0
## Clip that replaces the standing pose while set, such as "talk".
var acting := ""
var visual: CharacterVisual
var _pose := "relax"
var _clip := ""


static func make(p_id: String, look: Dictionary = {}, seed_value := -1) -> WorldFigure:
	var f := WorldFigure.new()
	f.id = p_id
	f._pose = look.get("pose", "relax")
	var path := "res://assets/characters/%s/%s.tscn" % [p_id, p_id]
	if p_id != "" and ResourceLoader.exists(path):
		f.visual = (load(path) as PackedScene).instantiate()
	else:
		f.visual = Townsfolk.make(look, seed_value)
	f.add_child(f.visual)
	return f


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if visual.anim:
		visual.anim.active = cam == null or cam.global_position.distance_to(global_position) < SLEEP_RANGE
	var want := "run" if speed > 3.2 else ("walk" if speed > 0.3 else (acting if acting != "" else _pose))
	if want == _clip:
		return
	_clip = want
	if not visual.play(want, 0.2) and not visual.play("relax", 0.2):
		visual.play("idle", 0.2)
