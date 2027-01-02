class_name SceneTear
extends ColorRect
## Rips the last frame in two to show the scene behind it. Call SceneTear.play()
## in the same frame as the scene change, before the new scene is drawn.

const RIP := 0.16
const PART := 0.42

var _time := 0.0
var _first := true


static func play(parent: Node, glow: Color) -> void:
	if DisplayServer.get_name() == "headless" or Settings.skip_animations():
		return
	var frame := parent.get_viewport().get_texture().get_image()
	if frame == null or frame.is_empty():
		return
	var layer := CanvasLayer.new()
	layer.layer = 95
	parent.add_child(layer)
	var tear := SceneTear.new()
	layer.add_child(tear)
	var mat := tear.material as ShaderMaterial
	mat.set_shader_parameter("page", ImageTexture.create_from_image(frame))
	mat.set_shader_parameter("aspect", float(frame.get_width()) / frame.get_height())
	mat.set_shader_parameter("glow", glow)


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	process_mode = PROCESS_MODE_ALWAYS
	set_anchors_preset(PRESET_FULL_RECT)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://game/ui/scene_tear.gdshader")
	material = mat


func _process(delta: float) -> void:
	# Loading the next scene makes one long frame, which must not eat the rip.
	if _first:
		_first = false
		return
	_time += minf(UiKit.real(delta), 1.0 / 30.0)
	(material as ShaderMaterial).set_shader_parameter("amount",
		minf(_time / RIP, 1.0) + clampf((_time - RIP) / PART, 0.0, 1.0))
	if _time >= RIP + PART:
		get_parent().queue_free()
