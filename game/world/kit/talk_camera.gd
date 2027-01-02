class_name TalkCamera
extends Camera3D
## Glides in from behind the leader to a chest-up view of the townsperson speaking, and back
## again. Also moves their mouth and hands while their lines arrive.

const LENS := 36.0
const GLIDE := 0.5
## Metres from the face, and degrees to the side of the line between the two people.
const REACH: Array[float] = [1.8, 1.5, 1.2]
const ANGLES: Array[float] = [32.0, 44.0, 22.0, 58.0, 76.0, 96.0, 120.0]
## The leader stands at least this far from the person.
const ROOM := 1.35

var city: CityBase
var subject: WorldFigure
## Direction from the person to the lens, flat.
var side := Vector3.BACK
var reach := REACH[0]
## Rays to the person that nothing interrupts, out of RAYS.
var open_rays := 0
var box: DialogueBox
var _voice := ""
var _face := Vector3.ZERO
var _k := 0.0
var _from := Transform3D()
var _from_fov := 62.0
var _leaving := false
var _talking := false
var _hush := 0.0

const RAYS := 6


static func start(p_city: CityBase, who: WorldFigure, voice: String, dialogue: DialogueBox) -> TalkCamera:
	var c := TalkCamera.new()
	c.city = p_city
	c.subject = who
	c.box = dialogue
	c._voice = voice.to_lower()
	c.fov = LENS
	c.near = 0.05
	c.far = 600.0
	p_city.add_child(c)
	return c


func _ready() -> void:
	add_to_group("close_up")
	WorldExplorer.add_ink(self)
	var view: Camera3D = city.player.camera
	_from = view.global_transform
	_from_fov = view.fov
	_face = _head()
	_choose()
	subject.visual.set_gaze(Vector2.ZERO)
	# They face the leader, opened a little toward the lens.
	var to := city.player.global_position - subject.global_position
	city.turn(subject, Vector3(to.x, 0, to.z).normalized().slerp(side, 0.4))
	_place(0.0)
	make_current()


func _head() -> Vector3:
	var h := subject.visual.socket("head").global_position
	return h + Vector3.UP * 0.09


## The first spot in order of taste that sees the whole person, or else the one that sees most.
func _choose() -> void:
	var line := city.player.global_position - subject.global_position
	line.y = 0.0
	line = line.normalized() if line.length() > 0.05 else Vector3.BACK
	var lens := _from.origin - subject.global_position
	var near_side := 1.0 if line.cross(lens).y >= 0.0 else -1.0
	open_rays = -1
	for far: float in REACH:
		for a: float in ANGLES:
			for s: float in [near_side, -near_side]:
				var dir := line.rotated(Vector3.UP, deg_to_rad(a) * s)
				var seen := _sees(dir, far)
				if seen > open_rays:
					open_rays = seen
					side = dir
					reach = far
				if seen == RAYS:
					return


func _sees(dir: Vector3, far: float) -> int:
	var at := _face + dir * far
	var across := Vector3.UP.cross(dir)
	# A little behind the lens too, so it never sits inside something.
	var eye := at + dir * 0.2
	var n := 0
	for p: Vector3 in [_face, _face + across * 0.3 - Vector3.UP * 0.3, _face - across * 0.3 - Vector3.UP * 0.3, _face - Vector3.UP * 0.5]:
		if city.sight.clear(p, eye):
			n += 1
	# The edges of the picture close to the lens.
	for s: float in [-1.0, 1.0]:
		if city.sight.clear(_face + across * s * 0.45, at + across * s * 0.25):
			n += 1
	return n


func shot() -> Transform3D:
	var right := Vector3.UP.cross(side)
	var at := _face + side * reach + Vector3.DOWN * 0.04
	# The face sits right of centre and above the text box; the left is where heroes' portraits come in.
	return Transform3D(Basis(), at).looking_at(_face - right * reach * 0.085 + Vector3.DOWN * reach * 0.1, Vector3.UP)


func release() -> void:
	if _leaving:
		return
	_leaving = true
	_from = global_transform
	_from_fov = fov
	_k = 0.0
	_speak(false)


func _process(delta: float) -> void:
	if not is_instance_valid(subject) and not _leaving:
		release()
	_k = minf(1.0, _k + delta / GLIDE)
	if not _leaving:
		_face = _face.lerp(_head(), 1.0 - exp(-5.0 * delta))
		_act(delta)
	_place(smoothstep(0.0, 1.0, 1.0 - pow(1.0 - _k, 1.6)))
	if _leaving and _k >= 1.0:
		if current and is_instance_valid(city.player):
			city.player.camera.make_current()
		queue_free()


func _place(k: float) -> void:
	var to := shot() if not _leaving else _from
	var to_fov := LENS
	if _leaving:
		if not is_instance_valid(city.player):
			return
		to = city.player.camera.global_transform
		to_fov = city.player.camera.fov
	global_transform = Transform3D(Basis(_from.basis.get_rotation_quaternion().slerp(to.basis.get_rotation_quaternion(), k)), _from.origin.lerp(to.origin, k))
	fov = lerpf(_from_fov, to_fov, k)


## Hands and mouth move while this person's words arrive; otherwise they listen.
func _act(delta: float) -> void:
	var mine := is_instance_valid(box) and box.voice().to_lower() == _voice
	_speak(mine and box.typing())
	_hush = 0.9 if _talking else _hush - delta
	subject.acting = "talk" if _hush > 0.0 else "listen"


func _speak(on: bool) -> void:
	if on != _talking and is_instance_valid(subject):
		_talking = on
		subject.visual.set_talking(on)
