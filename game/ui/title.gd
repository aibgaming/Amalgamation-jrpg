extends Control
## Title screen: one word torn across the seam between two worlds.

const WORD := "AMALGAMATION"
const CAST: Array[StringName] = [&"ivo", &"maren", &"bram", &"samira", &"elin"]
## Seconds each hero stays on screen.
const TURN := 7.0

var menu: ShardList
var list: ShardList
var _mode := ""
var _keys: Array[String] = []
var _back: ColorRect
var _mat: ShaderMaterial
var _t := 0.0
var _accent := Color("ffd400")
var _hint := ""
var _live: LivePortrait
var _shown := &""
var _swap := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_back = ColorRect.new()
	_back.show_behind_parent = true
	_back.mouse_filter = MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://game/ui/menu/seam.gdshader")
	_mat.set_shader_parameter("ink_alpha", 1.0)
	_mat.set_shader_parameter("seam_at", 0.16)
	_back.material = _mat
	add_child(_back)
	_live = LivePortrait.new()
	add_child(_live)
	menu = ShardList.new()
	menu.row_size = Vector2(380, 62)
	menu.font_size = 36
	menu.position = Vector2(130, 590)
	add_child(menu)
	list = ShardList.new()
	list.row_size = Vector2(720, 70)
	list.visible_rows = 6
	list.position = Vector2(620, 540)
	list.hide()
	add_child(list)
	menu.hovered.connect(func(i: int) -> void: _hint = "" if _keys[i] != "sandbox" else "Jump straight to a battle, the combat arena or the world map.")
	menu.chosen.connect(_on_chosen)
	list.hovered.connect(func(i: int) -> void: _hint = SettingsRows.hint(i) if _mode == "settings" else "")
	list.chosen.connect(_on_list_chosen)
	list.adjusted.connect(func(i: int, step: int) -> void:
		if _mode == "settings":
			SettingsRows.adjust(i, step)
			list.fill(SettingsRows.rows(), i, false))
	list.cancelled.connect(_close_list)
	get_viewport().size_changed.connect(_layout)
	_layout()
	_fill_menu()
	Audio.play_bgm(&"title")


func _layout() -> void:
	UiKit.fit(self)
	_back.size = size
	_mat.set_shader_parameter("aspect", size.x / size.y)


func _fill_menu() -> void:
	_keys = ["new", "load", "settings", "sandbox", "quit"]
	var rows: Array[Dictionary] = [{"label": "New game"}, {"label": "Load"}, {"label": "Settings"}, {"label": "Sandbox"}, {"label": "Quit"}]
	if SaveManager.latest_slot() >= 0:
		_keys.push_front("continue")
		rows.push_front({"label": "Continue"})
	else:
		rows[1].dim = true
	menu.fill(rows)
	menu.focus()


func _unhandled_input(event: InputEvent) -> void:
	if DevMode.is_open():
		return
	if list.handle(event) or menu.handle(event):
		if is_inside_tree():
			get_viewport().set_input_as_handled()


func _on_chosen(i: int) -> void:
	Audio.play_sfx(&"ui_confirm")
	match _keys[i]:
		"continue":
			if SaveManager.load_slot(SaveManager.latest_slot()):
				MenuFlow.resume_game()
		"new":
			MenuFlow.new_game()
		"load":
			_open_list("load", SaveRows.rows(false))
		"settings":
			_open_list("settings", SettingsRows.rows())
		"sandbox":
			SceneRouter.travel(SceneRouter.FALLBACK)
		"quit":
			get_tree().quit()


func _open_list(mode: String, rows: Array[Dictionary]) -> void:
	_mode = mode
	menu.focus(false)
	list.show()
	list.row_size.y = 62 if mode == "settings" else 84
	list.visible_rows = floori(460.0 / list.step())
	list.fill(rows)
	list.focus()


func _close_list() -> void:
	list.focus(false)
	list.hide()
	menu.focus()


func _on_list_chosen(i: int) -> void:
	if _mode == "settings":
		SettingsRows.adjust(i, 1)
		list.fill(SettingsRows.rows(), i, false)
	elif SaveManager.load_slot(i):
		Audio.play_sfx(&"ui_confirm")
		MenuFlow.resume_game()


func _process(delta: float) -> void:
	_t += delta
	# The other world drifts through the heroes and their colours.
	var id := CAST[int(_t / TURN) % CAST.size()]
	var want := Db.character(id).color
	_pose_hero(id, delta)
	_accent = _accent.lerp(want, 1.0 - exp(-1.5 * delta))
	menu.accent = _accent
	list.accent = _accent
	_mat.set_shader_parameter("accent", _accent)
	_mat.set_shader_parameter("open", 1.0 - exp(-_t * 3.0))
	_mat.set_shader_parameter("clock", _t)
	queue_redraw()


## Each hero steps in below the word, and steps out before the next one.
func _pose_hero(id: StringName, delta: float) -> void:
	var left := TURN - fmod(_t, TURN)
	if id != _shown:
		_shown = id
		_swap = 0.0
		_live.show_hero(id)
	_swap = UiKit.damp(_swap, 0.0 if left < 0.45 or list.visible else 1.0, 7.0, delta)
	var h := 0.92
	var w := h * size.y * LivePortrait.SIZE.x / LivePortrait.SIZE.y / size.x
	_mat.set_shader_parameter("art", _live.get_texture())
	_mat.set_shader_parameter("art_box", Vector4(0.775 - w * 0.5 + (1.0 - _swap) * 0.1, 0.2, w, h))
	_mat.set_shader_parameter("art_alpha", clampf(_swap * 1.4, 0.0, 1.0))


func _draw() -> void:
	var enter := 1.0 - exp(-_t * 4.0)
	var px := 250
	var full := UiKit.text_width(WORD, px)
	px = int(px * minf(1.0, (size.x - 200) / full))
	var x := (size.x - UiKit.text_width(WORD, px)) * 0.5
	UiKit.rot(self, Vector2(0, 400), -0.045)
	# Two printings of the same word that never quite line up.
	var drift := Vector2(20 + sin(_t * 0.7) * 5.0, 15 + cos(_t * 0.9) * 4.0)
	for i in WORD.length():
		var late := clampf(_t * 2.6 - i * 0.07, 0.0, 1.0)
		var rise := pow(1.0 - late, 3.0) * (160.0 if i % 2 == 0 else -160.0)
		var step := Vector2(x, rise)
		UiKit.text(self, step + drift, WORD[i], px, Color(_accent, late), 0, 26, Color(UiKit.INK, late))
		UiKit.text(self, step, WORD[i], px, Color(UiKit.PAPER, late), 0, 26, Color(UiKit.INK, late))
		x += UiKit.text_width(WORD[i], px)
	UiKit.rot_end(self)
	UiKit.shard(self, Vector2(-40, 452), Vector2(760 * enter, 50), _accent)
	UiKit.text(self, Vector2(130, 488), "Two worlds, one night", 34, Color(UiKit.INK, enter))
	if _hint != "":
		UiKit.shard(self, Vector2(-40, size.y - 76), Vector2(UiKit.text_width(_hint, 28) + 160, 46), UiKit.INK_SOFT)
		UiKit.text(self, Vector2(90, size.y - 43), _hint, 28, UiKit.PAPER)
