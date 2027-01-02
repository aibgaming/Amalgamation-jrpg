class_name PixelArrival
extends CanvasLayer
## Second half of the world map zoom: the 3D city starts as chunky pixels and sharpens.


static func play(parent: Node, accent: Color) -> void:
	var p := PixelArrival.new()
	p.layer = 5
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://game/world/shaders/pixelate.gdshader")
	m.set_shader_parameter("block", 40.0)
	m.set_shader_parameter("flash", accent)
	r.material = m
	p.add_child(r)
	parent.add_child(p)
	var tw := p.create_tween().set_parallel()
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("block", v), 40.0, 1.0, 1.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("flash", Color(accent, v)), 1.0, 0.0, 0.5)
	tw.chain().tween_callback(p.queue_free)
