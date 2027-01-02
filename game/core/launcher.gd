extends Control
## The sandbox: jumps straight to any fight or place. Also what opens when a scene is missing.

## Every boss, with the place it is fought in and the chapter that sets the party's level.
const BOSSES := [[&"night_shift", &"substation_zero", 1], [&"tenant", &"hollow_granary", 2],
	[&"mother_crucible", &"annealing_works", 3], [&"last_ferry", &"drowned_terminal", 4],
	[&"ovi", &"seam", 5], [&"partition", &"seam", 5]]
const PHOTOS := "res://assets/environments/postcards/%s.jpg"

var menu: ShardList
var list: ShardList
var _back := ColorRect.new()
var _mat := ShaderMaterial.new()
var _stage := SandboxStage.new()
## What the chosen row does: {run, accent, hint} and either photo, hero or boss.
var _main: Array[Dictionary] = []
var _sub: Array[Dictionary] = []
var _now := {}
var _shown := {}
var _swap := 0.0
var _accent := Color("ffd400")
var _t := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_back.show_behind_parent = true
	_back.mouse_filter = MOUSE_FILTER_IGNORE
	_mat.shader = preload("res://game/ui/menu/seam.gdshader")
	_mat.set_shader_parameter("ink_alpha", 1.0)
	_mat.set_shader_parameter("seam_at", 0.14)
	_back.material = _mat
	add_child(_back)
	add_child(_stage)
	menu = _list(Vector2(110, 330), Vector2(470, 68), 38)
	list = _list(Vector2(110, 300), Vector2(620, 62), 32)
	list.hide()
	get_viewport().size_changed.connect(_layout)
	_layout()
	_main = [
		{"label": "Combat arena", "hero": &"ivo", "accent": Color("ffd400"), "run": _go.bind(SceneRouter.COMBAT_ARENA),
			"hint": "Real-time combat against any enemy, with any hero."},
		{"label": "Battles", "boss": &"night_shift", "accent": Color("ff2e4d"), "run": _open.bind(_battles),
			"hint": "Turn-based fights, every boss included. You pick the party."},
		{"label": "Places", "photo": &"kilowatt", "accent": Color("19e0ff"), "run": _open.bind(_places),
			"hint": "Walk around any city or dungeon."},
		{"label": "World map", "photo": &"world_map", "accent": Color("5fbf3a"), "run": _go.bind(SceneRouter.WORLD_MAP),
			"hint": "Travel between the cities."},
		{"label": "Prologue", "boss": &"ovi", "accent": Color("8a5cff"), "run": _prologue,
			"hint": "How the story opens: the night the worlds met."},
		{"label": "Ending", "hero": &"elin", "accent": Color("c9a0ff"), "run": _go.bind(Ending.PATH),
			"hint": "How the story closes, credits included. Spoilers."},
		{"label": "Dev mode", "hero": &"samira", "accent": Color("ff4f5e"), "run": DevMode.toggle,
			"hint": "Levels, skills, gear and cheats. %s opens it anywhere." % Controls.label(&"dev_mode")},
		{"label": "Title screen", "hero": &"maren", "accent": Color("12c8c0"), "run": _leave, "hint": ""},
	]
	_wire(menu, func(i: int) -> void: _pick(_main[i]), _leave)
	_wire(list, func(i: int) -> void: _pick(_sub[i]), _close)
	menu.fill(_rows(_main))
	menu.focus()


func _list(at: Vector2, row: Vector2, px: int) -> ShardList:
	var l := ShardList.new()
	l.position = at
	l.row_size = row
	l.font_size = px
	add_child(l)
	return l


func _wire(l: ShardList, hover: Callable, back: Callable) -> void:
	l.hovered.connect(hover)
	l.cancelled.connect(back)
	l.chosen.connect(func(_i: int) -> void:
		Audio.play_sfx(&"ui_confirm")
		_now.run.call())


func _rows(entries: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in entries:
		out.append({"label": e.label, "right": e.get("right", ""), "color": e.accent})
	return out


func _pick(entry: Dictionary) -> void:
	_now = entry


func _layout() -> void:
	UiKit.fit(self)
	_back.size = size
	_mat.set_shader_parameter("aspect", size.x / size.y)


# --- The two longer lists ---

func _battles() -> Array[Dictionary]:
	var out: Array[Dictionary] = [{"label": "Remnant pack", "right": "LV 2", "boss": &"stray", "accent": Color("b06bff"),
		"hint": "Two strays and two pikes, already knocked down.", "run": Menus.pick_party.bind(_test_battle)}]
	for b: Array in BOSSES:
		var def := Db.enemy(b[0])
		out.append({"label": def.name, "right": "LV %d" % _boss_level(b[1]), "boss": b[0],
			"accent": WorldData.accent(b[1]), "hint": def.description, "run": _pick_boss.bind(b)})
	return out


func _places() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: StringName in Db.ids(&"locations"):
		var def := Db.location(id)
		out.append({"label": def.name, "right": "City" if def.kind == &"city" else "Dungeon", "photo": id,
			"accent": WorldData.accent(id), "hint": WorldData.PLACES[id].get("tag", ""), "run": _visit.bind(def)})
	return out


func _open(entries: Callable) -> void:
	_sub = entries.call()
	menu.focus(false)
	menu.hide()
	list.show()
	list.visible_rows = 9
	list.fill(_rows(_sub))
	list.focus()
	if _sub[0].has("boss"):
		SceneRouter.warm(BOSSES.map(func(b: Array) -> String: return "res://assets/enemies/%s/%s.tscn" % [b[0], b[0]]) \
			.filter(func(path: String) -> bool: return ResourceLoader.exists(path)))


func _close() -> void:
	list.focus(false)
	list.hide()
	menu.show()
	menu.fill(_rows(_main), menu.index)
	menu.focus()


# --- Starting things ---

func _go(path: String) -> void:
	SaveManager.practice = true
	SceneRouter.travel(path, _now.accent)


func _prologue() -> void:
	GameState.new_game()
	_go(Prologue.PATH)


func _leave() -> void:
	SceneRouter.travel(SceneRouter.TITLE)


func _visit(def: LocationDef) -> void:
	SaveManager.practice = true
	DevMode.jump_to_chapter(def.unlock_chapter)
	SceneRouter.travel_to(def.id, _now.accent)


func _boss_level(place: StringName) -> int:
	return Db.location(place).enemy_level + 2


func _pick_boss(b: Array) -> void:
	SaveManager.practice = true
	DevMode.jump_to_chapter(b[2])
	Menus.pick_party(_boss_battle.bind(b))


func _boss_battle(b: Array) -> void:
	var r := EncounterRequest.new()
	r.character_id = GameState.leader_id()
	r.weapon_type = Db.weapon(GameState.active_members()[0].weapon).type
	r.arena = b[1]
	r.bgm = &"boss"
	r.is_boss = true
	r.add_enemy(b[0], _boss_level(b[1]))
	GameState.restore_party()
	Encounters.start(r)


func _test_battle() -> void:
	SaveManager.practice = true
	var r := EncounterRequest.new()
	r.opening = &"ground_stun"
	r.character_id = GameState.leader_id()
	r.add_enemy(&"stray", 2).add_enemy(&"pike", 2)
	GameState.restore_party()
	Encounters.start(r)


func _unhandled_input(event: InputEvent) -> void:
	if DevMode.is_open():
		return
	if list.handle(event) or menu.handle(event):
		if is_inside_tree():
			get_viewport().set_input_as_handled()


# --- Picture ---

func _process(delta: float) -> void:
	_t += delta
	_accent = _accent.lerp(_now.accent, 1.0 - exp(-7.0 * delta))
	menu.accent = _accent
	list.accent = _accent
	# The old picture slides out before the new one comes in.
	var leaving := _shown != _now
	_swap = UiKit.damp(_swap, 0.0 if leaving else 1.0, 22.0 if leaving else 9.0, delta)
	if leaving and _swap < 0.06:
		_shown = _now
		if _shown.has("photo"):
			var path: String = PHOTOS % _shown.photo
			_mat.set_shader_parameter("art", load(path) if ResourceLoader.exists(path) else null)
		else:
			_stage.show_model(_shown.get("hero", _shown.get("boss")), _shown.has("hero"))
			_mat.set_shader_parameter("art", _stage.get_texture())
	var aspect := size.x / size.y
	var photo := _shown.has("photo")
	var w := maxf(1.0 / aspect, 0.57) if photo else float(SandboxStage.SIZE.x) / SandboxStage.SIZE.y / aspect
	var h := w * aspect if photo else 1.0
	_mat.set_shader_parameter("art_box", Vector4(1.0 - w + (1.0 - _swap) * 0.12 + (0.0 if photo else 0.02), (1.0 - h) * 0.5, w, h))
	_mat.set_shader_parameter("art_shadow", Vector2.ZERO if photo else Vector2(0.016, 0.012))
	_mat.set_shader_parameter("art_alpha", clampf(_swap * 1.4, 0.0, 1.0) if _shown else 0.0)
	_mat.set_shader_parameter("accent", _accent)
	_mat.set_shader_parameter("open", 1.0 - exp(-_t * 5.0))
	_mat.set_shader_parameter("clock", _t)
	queue_redraw()


func _draw() -> void:
	var enter := 1.0 - exp(-_t * 7.0)
	UiKit.rot(self, Vector2(90 - (1.0 - enter) * 300.0, 210), -0.045)
	UiKit.text(self, Vector2(12, 9), "Sandbox", 150, _accent, 0, 20)
	UiKit.text(self, Vector2.ZERO, "Sandbox", 150, UiKit.PAPER, 0, 20)
	UiKit.rot_end(self)
	var hint: String = _now.get("hint", "")
	if hint != "":
		UiKit.shard(self, Vector2(-40, size.y - 76), Vector2(UiKit.text_width(hint, 28) + 160, 46), UiKit.INK_SOFT)
		UiKit.text(self, Vector2(90, size.y - 43), hint, 28, UiKit.PAPER)
