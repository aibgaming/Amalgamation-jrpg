class_name UiKit
extends RefCounted
## The game's drawing language. Everything is cut paper: ink shards with one
## hot accent, joined along a slanted seam, with a shifted "afterimage" behind
## whatever is selected.

const INK := Color("0d0c12")
const INK_SOFT := Color("1d1b26")
const PAPER := Color("f2ebdd")
const ASH := Color("8f8a94")
const ALERT := Color("ff2e4d")
const HEAL := Color("7dff9b")
## Every shard leans by this much: x shift per unit of height.
const LEAN := 0.24

const ELEMENT_COLORS := {
	"fire": Color("ff5a36"), "ice": Color("6fd6ff"), "wind": Color("5fdc6a"),
	"volt": Color("ffd400"), "light": Color("fff3b8"), "dark": Color("a45cff"), "almighty": Color("ffffff"),
}
const AFFINITY_TEXT := {
	"weak": "WEAK", "resist": "RESIST", "null": "NULL", "drain": "DRAIN", "repel": "REPEL",
	"normal": "", "unknown": "?", "": "",
}
const AILMENT_COLORS := {
	"burn": Color("ff5a36"), "freeze": Color("6fd6ff"), "confuse": Color("ff7ad9"), "poison": Color("b06bff"), "shock": Color("ffd400"), "sleep": Color("7fa8ff"),
}

## Screens are laid out on a sheet this tall and scaled to the window.
const SHEET_HEIGHT := 1080.0

static var _font: Font


## Fits a full-screen control to the window while keeping the 1080-line layout.
static func fit(c: Control) -> void:
	var view := c.get_viewport_rect().size
	var k := view.y / SHEET_HEIGHT
	c.set_anchors_preset(Control.PRESET_TOP_LEFT)
	c.scale = Vector2(k, k)
	c.size = view / k


static func font() -> Font:
	if _font == null:
		_font = load("res://game/ui/fonts/merge_display.ttf")
	return _font


static func element_color(skill: BattleSkill, fallback: Color) -> Color:
	if skill == null:
		return fallback
	if skill.kind == &"heal":
		return HEAL
	return ELEMENT_COLORS.get(String(skill.element), fallback)


## Frame-rate independent ease toward a target.
static func damp(from: float, to: float, rate: float, delta: float) -> float:
	return lerpf(to, from, exp(-rate * delta))


static func damp2(from: Vector2, to: Vector2, rate: float, delta: float) -> Vector2:
	return to.lerp(from, exp(-rate * delta))


## Interface time keeps running at full speed through hit-stop and slow motion.
static func real(delta: float) -> float:
	return minf(delta / maxf(Engine.time_scale, 0.01), 0.1)


## A leaning panel. pos is the top left of its upright box.
static func shard_points(pos: Vector2, size: Vector2, lean := LEAN, cut := 0.0) -> PackedVector2Array:
	var dx := size.y * lean
	var pts := PackedVector2Array([
		pos + Vector2(dx, 0), pos + Vector2(size.x + dx, 0),
		pos + Vector2(size.x, size.y), pos + Vector2(0, size.y),
	])
	if cut > 0.0:
		# Slice the far corner so panels read as torn from a bigger sheet.
		pts[2] = pos + Vector2(size.x - cut, size.y)
		pts.insert(2, pos + Vector2(size.x + cut * lean, size.y - cut))
	return pts


static func shard(ci: CanvasItem, pos: Vector2, size: Vector2, color: Color, lean := LEAN, cut := 0.0) -> void:
	if size.x <= 1.0 or size.y <= 1.0 or color.a <= 0.0:
		return
	ci.draw_colored_polygon(shard_points(pos, size, lean, minf(cut, size.y * 0.6)), color)


static func text_width(s: String, size: int) -> float:
	return font().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


## Draws with pos at the left (or centre, or right) of the baseline.
static func text(ci: CanvasItem, pos: Vector2, s: String, size: int, color: Color, align := 0, outline := 0, outline_color := INK) -> void:
	if align != 0:
		pos.x -= text_width(s, size) * (0.5 if align == 1 else 1.0)
	if outline > 0:
		ci.draw_string_outline(font(), pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, outline_color)
	ci.draw_string(font(), pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


static func bar(ci: CanvasItem, pos: Vector2, size: Vector2, ratio: float, ghost: float, color: Color, back := Color(1, 1, 1, 0.16)) -> void:
	shard(ci, pos, size, back)
	if ghost > ratio:
		shard(ci, pos, Vector2(size.x * ghost, size.y), ALERT)
	shard(ci, pos, Vector2(size.x * ratio, size.y), color)


static func rot(ci: CanvasItem, origin: Vector2, angle: float, scale := Vector2.ONE) -> void:
	ci.draw_set_transform(origin, angle, scale)


static func rot_end(ci: CanvasItem) -> void:
	ci.draw_set_transform(Vector2.ZERO)


## Small symbols for elements, weapons and support skills, drawn in code.
static func glyph(ci: CanvasItem, c: Vector2, r: float, kind: String, color: Color) -> void:
	var poly := func(pts: Array) -> void:
		var out := PackedVector2Array()
		for p: Vector2 in pts:
			out.append(c + p * r)
		ci.draw_colored_polygon(out, color)
	var line := func(pts: Array, w := 0.26) -> void:
		var out := PackedVector2Array()
		for p: Vector2 in pts:
			out.append(c + p * r)
		ci.draw_polyline(out, color, r * w, true)
	match kind:
		"fire":
			poly.call([Vector2(0.1, -1), Vector2(0.7, 0.0), Vector2(0.55, 0.7), Vector2(0, 1), Vector2(-0.6, 0.65), Vector2(-0.7, 0.0), Vector2(-0.3, -0.25), Vector2(-0.15, 0.1)])
		"ice":
			for i in 3:
				var d := Vector2.UP.rotated(i * PI / 3.0)
				line.call([d, -d], 0.24)
		"wind":
			line.call([Vector2(-0.9, -0.3), Vector2(0.4, -0.3), Vector2(0.75, -0.6), Vector2(0.4, -0.9)])
			line.call([Vector2(-0.9, 0.3), Vector2(0.7, 0.3), Vector2(0.95, 0.6), Vector2(0.6, 0.9)])
		"volt":
			poly.call([Vector2(0.35, -1), Vector2(-0.6, 0.15), Vector2(-0.05, 0.15), Vector2(-0.35, 1), Vector2(0.6, -0.2), Vector2(0.05, -0.2)])
		"light":
			for i in 4:
				var d := Vector2.UP.rotated(i * PI / 2.0)
				var s := d.orthogonal() * 0.24
				poly.call([d, s, -s])
		"dark":
			var pts := []
			for i in 15:
				pts.append(Vector2.from_angle(deg_to_rad(lerpf(50, 310, i / 14.0))))
			for i in range(1, 12):
				pts.append(Vector2(0.45, 0) + Vector2.from_angle(deg_to_rad(lerpf(284, 76, i / 12.0))) * 0.79)
			poly.call(pts)
		"sword":
			line.call([Vector2(-0.8, 0.8), Vector2(0.8, -0.8)], 0.28)
			line.call([Vector2(-0.75, 0.1), Vector2(-0.1, 0.75)], 0.24)
		"lance":
			line.call([Vector2(-0.9, 0.9), Vector2(0.4, -0.4)], 0.18)
			poly.call([Vector2(1, -1), Vector2(0.55, 0.0), Vector2(0.0, -0.55)])
		"axe":
			line.call([Vector2(-0.6, 1), Vector2(0.3, -0.9)], 0.22)
			poly.call([Vector2(0.0, -0.95), Vector2(0.95, -0.7), Vector2(0.95, 0.35), Vector2(-0.1, -0.2)])
		"gauntlet":
			poly.call([Vector2(-0.7, -0.5), Vector2(0.4, -0.75), Vector2(0.9, -0.2), Vector2(0.75, 0.5), Vector2(-0.1, 0.55), Vector2(-0.25, 0.95), Vector2(-0.8, 0.85)])
		"magic":
			poly.call([Vector2(0, -1), Vector2(0.5, 0), Vector2(0, 1), Vector2(-0.5, 0)])
		"armored":
			poly.call([Vector2(-0.8, -0.8), Vector2(0.8, -0.8), Vector2(0.7, 0.3), Vector2(0, 1), Vector2(-0.7, 0.3)])
		"shot":
			ci.draw_arc(c, r * 0.68, 0, TAU, 24, color, r * 0.2, true)
			line.call([Vector2(0, -1.05), Vector2(0, -0.35)], 0.2)
			line.call([Vector2(0, 0.35), Vector2(0, 1.05)], 0.2)
			line.call([Vector2(-1.05, 0), Vector2(-0.35, 0)], 0.2)
			line.call([Vector2(0.35, 0), Vector2(1.05, 0)], 0.2)
		"heal":
			line.call([Vector2(0, -0.85), Vector2(0, 0.85)], 0.5)
			line.call([Vector2(-0.85, 0), Vector2(0.85, 0)], 0.5)
		"buff":
			line.call([Vector2(-0.8, 0.1), Vector2(0, -0.7), Vector2(0.8, 0.1)], 0.34)
			line.call([Vector2(-0.8, 0.8), Vector2(0, 0.0), Vector2(0.8, 0.8)], 0.34)
		"debuff":
			line.call([Vector2(-0.8, -0.1), Vector2(0, 0.7), Vector2(0.8, -0.1)], 0.34)
			line.call([Vector2(-0.8, -0.8), Vector2(0, 0.0), Vector2(0.8, -0.8)], 0.34)
		_:
			line.call([Vector2(-0.7, 0), Vector2(0, -0.7), Vector2(0.7, 0), Vector2(0, 0.7), Vector2(-0.7, 0)], 0.24)


static func skill_glyph(skill: BattleSkill, user: BattleUnit) -> String:
	if skill.kind == &"heal":
		return "heal"
	if skill.kind == &"support":
		return "debuff" if skill.targets_enemies() else "buff"
	return String(BattleMath.attack_type_of(user, skill))
