class_name WorldFigure
extends Node3D
## A person in the world: the character scene for a named id, or a Townsfolk body
## dressed from `look` (see Townsfolk.make; "pose" is the clip played while standing). Faces -Z.

## Past this distance a figure's animation stops, to keep crowds cheap.
const SLEEP_RANGE := 45.0
## A body dissolves as the lens comes this close, so nobody fills the screen. Cameras in the
## group "close_up" are meant to be that near.
const LENS_FAR := 2.6
const LENS_NEAR := 1.7
## Metres per second each clip covers, for models whose clips.json does not say.
const GROUND_SPEED := {"walk": 0.95, "run": 3.6, "sprint": 7.0}

var id := ""
var speed := 0.0
## Clip that replaces the standing pose while set, such as "talk".
var acting := ""
var visual: CharacterVisual
var _pose := "relax"
var _clip := ""
var _faded := 0.0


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
	_clear_lens(cam)
	var want := acting if acting != "" else _pose
	if speed > 0.3:
		# The gap between the two limits keeps a steady speed from flickering between clips.
		var run_from := 2.4 if _clip in ["run", "sprint"] else 2.9
		want = "walk" if speed < run_from else ("run" if speed < 5.2 else "sprint")
		if want == "sprint" and visual.resolve(&"sprint") == &"":
			want = "run"
	if visual.anim:
		# Match the steps to the ground covered, so feet do not slide.
		var pace: float = visual.clip_info(want).get("speed", GROUND_SPEED.get(want, 0.0))
		visual.anim.speed_scale = clampf(speed / pace, 0.55, 1.7) if pace > 0.0 else 1.0
	if want == _clip:
		return
	_clip = want
	if not visual.play(want, 0.2) and not visual.play("relax", 0.2):
		visual.play("idle", 0.2)


func _clear_lens(cam: Camera3D) -> void:
	var fade := 0.0
	# In a conversation everyone but the person in view still gets out of the way.
	if cam and (not cam.is_in_group("close_up") or (cam is TalkCamera and cam.subject != self)):
		var p := cam.global_position
		var body := Vector3(global_position.x, clampf(p.y, global_position.y, global_position.y + 1.7), global_position.z)
		fade = 1.0 - smoothstep(LENS_NEAR, LENS_FAR, p.distance_to(body))
	if fade != _faded:
		_faded = fade
		visual.set_dissolve(fade)
