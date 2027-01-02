class_name Shatter
extends CanvasLayer
## Breaks the current picture into shards that fly apart over whatever comes next.

const COLUMNS := 9
const ROWS := 5
const SECONDS := 0.85

var _texture: Texture2D
var _shards: Array[Dictionary] = []
var _time := 0.0
var _first := true
var _art := Control.new()
var _accent := Color.WHITE


## Freezes the screen as it is now. Null when nothing is being drawn.
static func capture(parent: Node, accent: Color) -> Shatter:
	if DisplayServer.get_name() == "headless" or Settings.skip_animations():
		return null
	var image := parent.get_viewport().get_texture().get_image()
	if image == null or image.is_empty():
		return null
	var s := Shatter.new()
	s._texture = ImageTexture.create_from_image(image)
	s._accent = accent
	parent.add_child(s)
	return s


func _init() -> void:
	layer = 94
	process_mode = PROCESS_MODE_ALWAYS
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.draw.connect(_draw_art)
	add_child(_art)


func _ready() -> void:
	_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var size := get_viewport().get_visible_rect().size
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var points: Array = []
	for y in ROWS + 1:
		var row: Array[Vector2] = []
		for x in COLUMNS + 1:
			var p := Vector2(float(x) / COLUMNS, float(y) / ROWS)
			if x > 0 and x < COLUMNS:
				p.x += rng.randf_range(-0.4, 0.4) / COLUMNS
			if y > 0 and y < ROWS:
				p.y += rng.randf_range(-0.4, 0.4) / ROWS
			row.append(p)
		points.append(row)
	for y in ROWS:
		for x in COLUMNS:
			var a: Vector2 = points[y][x]
			var b: Vector2 = points[y][x + 1]
			var c: Vector2 = points[y + 1][x + 1]
			var d: Vector2 = points[y + 1][x]
			for tri: Array in ([[a, b, c], [a, c, d]] if (x + y) % 2 == 0 else [[a, b, d], [b, c, d]]):
				var uv := PackedVector2Array(tri)
				var centre: Vector2 = (tri[0] + tri[1] + tri[2]) / 3.0
				var out := (centre - Vector2(0.5, 0.5)) * size
				var local := PackedVector2Array()
				for p: Vector2 in tri:
					local.append((p - centre) * size)
				_shards.append({"uv": uv, "at": centre * size, "local": local,
					"go": out.normalized() * rng.randf_range(500, 1100) + out * 1.6,
					"spin": rng.randf_range(-5.0, 5.0), "late": out.length() / size.length() * 0.22,
					"flash": rng.randf() < 0.16})


func _process(delta: float) -> void:
	# Opening the battle makes one long frame, which must not eat the break.
	if _first:
		_first = false
		return
	_time += minf(delta / maxf(Engine.time_scale, 0.01), 1.0 / 30.0)
	if _time > SECONDS:
		queue_free()
	_art.queue_redraw()


func _draw_art() -> void:
	for s in _shards:
		var t := maxf(0.0, _time - 0.06 - s.late)
		var ease_t := t * t * 2.4 + t * 0.35
		var shrink := clampf(1.0 - t * 1.1, 0.0, 1.0)
		if shrink <= 0.0:
			continue
		# A hairline gap opens first, so the glass visibly cracks before it flies.
		var turn := Transform2D(s.spin * ease_t, Vector2.ONE * shrink * 0.985, 0.0, s.at + s.go * ease_t)
		var points: PackedVector2Array = turn * s.local
		var tint := Color.WHITE.lerp(_accent, 0.75 if s.flash else 0.0)
		_art.draw_colored_polygon(points, tint, s.uv, _texture)
		_art.draw_polyline(points, Color(1, 1, 1, 0.5 * shrink), 1.5)
