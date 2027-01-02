class_name MapOverlay
extends Control
## Crisp layer over the pixel map: city brackets, the route being considered,
## speed lines during the dash, and the control hint.

var map: WorldMap
var t := 0.0
var rush := 0.0
var rush_dir := Vector2.RIGHT
var _hot: Dictionary = {}
var _hint := 0.0


func _process(delta: float) -> void:
	t += delta
	for id in WorldData.ORDER:
		_hot[id] = UiKit.damp(_hot.get(id, 0.0), 1.0 if id == map.focus and not map.leaving() else 0.0, 16.0, delta)
	_hint = move_toward(_hint, 0.0 if map.leaving() else 1.0, delta * 4.0)
	queue_redraw()


func _draw() -> void:
	var z := map.zoom()
	if z < 6.0 and not map.leaving():
		_route(z)
		for id in WorldData.ORDER:
			_city(id, z)
	if rush > 0.01:
		_speed_lines()
	if _hint > 0.0:
		_draw_hint()


func _route(z: float) -> void:
	var pts := map.route
	if pts.size() < 2:
		return
	var gap := 26.0 / z
	var d := fmod(t * 26.0, gap)
	var total := WorldMap.length_of(pts)
	while d < total:
		var p := map.to_screen(WorldMap.sample(pts, d))
		draw_circle(p, 6.5, UiKit.INK)
		draw_circle(p, 4.0, WorldData.accent(map.focus))
		d += gap


func _city(id: StringName, z: float) -> void:
	var c := map.to_screen(WorldMap.place_pos(id) + Vector2(0, -20))
	var open := WorldBridge.is_unlocked(id)
	var h: float = _hot[id]
	var accent := WorldData.accent(id) if open else UiKit.ASH
	var half := Vector2(50, 44) * z * (1.16 - 0.16 * h + sin(t * 5.0) * 0.015)
	if h > 0.02:
		var arm := 12.0 * z * 0.6
		for sx: float in [-1.0, 1.0]:
			for sy: float in [-1.0, 1.0]:
				var k := c + half * Vector2(sx, sy)
				for pass_i in 2:
					var w := 11.0 if pass_i == 0 else 5.0
					var col := Color(UiKit.INK if pass_i == 0 else accent, h)
					draw_line(k + Vector2(sx * w * 0.5, 0), k - Vector2(sx * arm, 0), col, w)
					draw_line(k + Vector2(0, sy * w * 0.5), k - Vector2(0, sy * arm), col, w)
	if map.overview:
		var bob := sin(t * 4.0 + c.x) * 3.0 - h * 8.0
		var tip := map.to_screen(WorldMap.place_pos(id) + Vector2(0, -58)) + Vector2(0, bob)
		tip.y = maxf(tip.y, 46.0)
		var s := 9.0 + h * 4.0
		for pass_i in 2:
			var g := s + (4.0 if pass_i == 0 else 0.0)
			draw_colored_polygon(PackedVector2Array([tip + Vector2(0, g * 1.3), tip + Vector2(-g, -g * 0.4), tip + Vector2(0, -g * 1.2), tip + Vector2(g, -g * 0.4)]), UiKit.INK if pass_i == 0 else accent)


func _speed_lines() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = int(t * 30.0)
	var c := size * 0.5
	var side := rush_dir.orthogonal()
	for i in 22:
		var off := r.randf_range(90.0, 520.0) * (1.0 if i % 2 else -1.0)
		var along := r.randf_range(-720.0, 720.0)
		var a := c + side * off + rush_dir * along
		var l := rush_dir * r.randf_range(90.0, 340.0) * rush
		var w := r.randf_range(1.5, 5.0)
		draw_colored_polygon(PackedVector2Array([a + side * w, a - l, a - side * w, a + l * 0.1]), Color(1, 1, 1, 0.5 * rush))


func _draw_hint() -> void:
	var key := Controls.label(&"map")
	var s := "%s  Close map     Click or choose a city" % key if map.overview else "%s  Map view     Click a city to travel" % key
	if Controls.using_gamepad:
		s = "%s  Close map     A  Travel" % key if map.overview else "%s  Map view" % key
	var w := UiKit.text_width(s, 18) + 44.0
	var at := Vector2((size.x - w) * 0.5, size.y - 52.0 + (1.0 - _hint) * 60.0)
	UiKit.shard(self, at, Vector2(w, 34), Color(UiKit.INK, 0.86))
	UiKit.text(self, at + Vector2(26, 24), s, 18, UiKit.PAPER)
