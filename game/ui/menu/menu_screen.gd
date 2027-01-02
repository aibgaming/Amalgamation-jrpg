class_name MenuScreen
extends Control
## Base for full-screen menus: the torn backdrop, sections on the left, one
## working list in the middle, a hint line and a short notice.
## Subclasses override _on_section_hovered, _on_chosen and _on_cancelled.

signal closed

const PHOTOS := "res://assets/environments/postcards/%s.jpg"

var sections: ShardList
var list: ShardList
var hint := ""
var _accent := UiKit.PAPER
var _accent_to := UiKit.PAPER
var _back: ColorRect
var _mat: ShaderMaterial
var _open := 0.0
var _clock := 0.0
var _notice := ""
var _notice_t := 9.0
var _leaving := false
var _title := ""
var _title_t := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	_back = ColorRect.new()
	_back.mouse_filter = MOUSE_FILTER_IGNORE
	_back.show_behind_parent = true
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://game/ui/menu/seam.gdshader")
	_back.material = _mat
	add_child(_back)
	sections = _list(Vector2(84, 250), Vector2(290, 68), 40)
	list = _list(Vector2(500, 236), Vector2(640, 62), 34)
	sections.hovered.connect(_on_section_hovered)
	sections.chosen.connect(func(_i: int) -> void: _enter_section())
	sections.adjusted.connect(func(_i: int, step: int) -> void:
		if step > 0:
			_enter_section())
	sections.cancelled.connect(func() -> void: closed.emit())
	list.chosen.connect(_on_chosen)
	list.cancelled.connect(_on_cancelled)
	get_viewport().size_changed.connect(_layout)
	_layout()


func _list(pos: Vector2, row: Vector2, font_px: int) -> ShardList:
	var l := ShardList.new()
	l.position = pos
	l.row_size = row
	l.font_size = font_px
	add_child(l)
	return l


func _layout() -> void:
	UiKit.fit(self)
	_back.size = size
	_mat.set_shader_parameter("aspect", size.x / size.y)


func _unhandled_input(event: InputEvent) -> void:
	if DevMode.is_open():
		return
	if not (list.handle(event) or sections.handle(event)):
		if not event.is_action_pressed(&"menu"):
			return
		closed.emit()
	if is_inside_tree():
		get_viewport().set_input_as_handled()


func _on_section_hovered(_i: int) -> void:
	pass


func _on_chosen(_i: int) -> void:
	pass


func _on_cancelled() -> void:
	_leave_list()


func _enter_section() -> void:
	if list.rows.is_empty():
		Audio.play_sfx(&"ui_error")
		return
	Audio.play_sfx(&"ui_confirm")
	sections.focus(false)
	list.focus()


func _leave_list() -> void:
	list.focus(false)
	sections.focus()


func _say(text: String) -> void:
	_notice = text
	_notice_t = 0.0


## Folds the screen away and frees it. It takes no more input.
func leave() -> void:
	_leaving = true
	mouse_filter = MOUSE_FILTER_IGNORE
	set_process_unhandled_input(false)
	sections.leave()
	list.leave()


func _process(delta: float) -> void:
	delta = UiKit.real(delta)
	_clock += delta
	_notice_t += delta
	_title_t += delta
	_open = UiKit.damp(_open, 0.0 if _leaving else 1.0, 16.0 if _leaving else 9.0, delta)
	if _leaving and _open < 0.03:
		queue_free()
	_accent = _accent.lerp(_accent_to, 1.0 - exp(-9.0 * delta))
	_mat.set_shader_parameter("accent", _accent)
	_mat.set_shader_parameter("open", _open)
	_mat.set_shader_parameter("clock", _clock)
	sections.accent = _accent
	list.accent = _accent
	queue_redraw()


func draw_title(title: String) -> void:
	# Long names shrink to stay on the ink side of the seam.
	var px := int(minf(120.0, 120.0 * 680.0 / UiKit.text_width(title.to_upper(), 120)))
	if title != _title:
		_title = title
		_title_t = 0.0
	# A new title lands like a stamp: large and tilted, then square on its mark.
	var land := exp(-_title_t * 16.0)
	UiKit.rot(self, Vector2(620 - (1.0 - _open) * 900 - land * 40.0, 166), -0.045 - land * 0.09, Vector2.ONE * (1.0 + land * 0.28))
	var ink := 1.0 - land * 0.7
	var shift := 7.0 + land * 26.0
	UiKit.text(self, Vector2(shift, shift), title.to_upper(), px, Color(_accent, ink))
	UiKit.text(self, Vector2.ZERO, title.to_upper(), px, Color(UiKit.PAPER, ink), 0, 14, Color(UiKit.INK, ink))
	UiKit.rot_end(self)
	if list.rows.is_empty():
		UiKit.text(self, Vector2(660, 300), "Nothing here", 40, UiKit.ASH)


## Fills the far side of the seam with a picture of a place. swap runs from 0 to 1 as it slides in.
func pose_photo(place: StringName, swap: float) -> void:
	var path := PHOTOS % (place if ResourceLoader.exists(PHOTOS % place) else &"world_map")
	var w := size.y / size.x
	_mat.set_shader_parameter("art", load(path))
	_mat.set_shader_parameter("art_box", Vector4(0.55 + (1.0 - swap) * 0.14, 0.0, w, 1.0))
	_mat.set_shader_parameter("art_shadow", Vector2.ZERO)
	_mat.set_shader_parameter("art_alpha", clampf(swap * 1.5, 0.0, 1.0))


func draw_footer() -> void:
	var y := size.y - 74 + (1.0 - _open) * 130.0
	if hint != "":
		var w := UiKit.text_width(hint, 30) + 90
		UiKit.shard(self, Vector2(470, y), Vector2(w, 50), UiKit.INK)
		UiKit.text(self, Vector2(512, y + 36), hint, 30, UiKit.PAPER)
	var place := Db.location(GameState.location).name if Db.has_def(&"locations", GameState.location) else ""
	UiKit.text(self, Vector2(70, y - 4), place, 28, UiKit.PAPER)
	UiKit.text(self, Vector2(62, y + 32), "%d credits   %s" % [GameState.money, SaveRows.clock(GameState.play_seconds)], 26, UiKit.ASH)
	if _notice_t < 1.8:
		var enter := 1.0 - exp(-_notice_t * 14.0)
		var fade := clampf((1.8 - _notice_t) * 5.0, 0.0, 1.0)
		var w := UiKit.text_width(_notice, 40) + 100
		var p := Vector2(500 - (1.0 - enter) * 120, y - 84)
		UiKit.shard(self, p + Vector2(9, 8), Vector2(w, 60), Color(UiKit.PAPER, fade))
		UiKit.shard(self, p, Vector2(w, 60), Color(_accent, fade))
		UiKit.text(self, p + Vector2(52, 44), _notice, 40, Color(UiKit.INK, fade))
