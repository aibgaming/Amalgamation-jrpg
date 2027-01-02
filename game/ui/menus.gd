extends CanvasLayer
## Opens the pause menu on the menu action, and shows small notices: toasts and
## level-ups earned in the field. Also hosts shops. Autoload "Menus".

signal shop_closed

const QUIET_SCENES := ["res://game/ui/title.tscn", "res://game/core/launcher.tscn", "res://game/battle/battle.tscn"]

## Anything that must not be interrupted, such as a cutscene, can set this.
var locked := false
var pause: PauseMenu
var shop: ShopMenu
var picker: PartyPicker
var _toasts: ToastStack
var _was_paused := false
## The button that had focus behind the menu. Left focused, it would eat the first presses.
var _focus: Control


func _ready() -> void:
	layer = 50
	process_mode = PROCESS_MODE_ALWAYS
	_toasts = ToastStack.new()
	add_child(_toasts)
	Events.toast.connect(func(text: String) -> void: _toasts.push(text, UiKit.PAPER))
	Events.member_leveled_up.connect(_on_level_up)
	# Out of a battle, the old picture tears away. Shatter plays on the way in.
	Events.encounter_ended.connect(func(_r: EncounterRequest, _result: EncounterResult) -> void: SceneTear.play(self, UiKit.PAPER))


func can_open() -> bool:
	return not is_open() and not locked and not Encounters.is_active() and not DevMode.is_open() \
		and is_instance_valid(SceneRouter.current) and SceneRouter.current.is_inside_tree() \
		and SceneRouter.current.scene_file_path not in QUIET_SCENES


func is_open() -> bool:
	return pause != null or shop != null or picker != null


func open(section := "") -> void:
	if not can_open():
		return
	_pause_game()
	pause = PauseMenu.new()
	add_child(pause)
	pause.closed.connect(close)
	pause.open(section)
	Audio.play_sfx(&"ui_open")


## `stock` holds item, weapon and gear ids. Emits shop_closed when the player leaves.
func open_shop(title: String, stock: Array[StringName]) -> void:
	if not can_open():
		return
	_pause_game()
	shop = ShopMenu.new()
	add_child(shop)
	shop.closed.connect(close)
	shop.open(title, stock)
	Audio.play_sfx(&"ui_open")


## Lets the player choose up to four of everyone playable, for test fights.
## on_done runs after the choice; nothing runs if they back out.
func pick_party(on_done: Callable) -> void:
	if is_open() or Encounters.is_active():
		return
	_pause_game()
	picker = PartyPicker.new()
	add_child(picker)
	picker.closed.connect(close)
	picker.picked.connect(func() -> void:
		close()
		on_done.call())
	picker.open()
	Audio.play_sfx(&"ui_open")


func _pause_game() -> void:
	_was_paused = get_tree().paused
	get_tree().paused = true
	_focus = get_viewport().gui_get_focus_owner()
	if _focus:
		_focus.release_focus()


func close() -> void:
	if not is_open():
		return
	var was_shop := shop != null
	# The game carries on at once; the old screen folds away on its own.
	var screen: MenuScreen = shop if was_shop else (pause if pause else picker)
	screen.leave()
	shop = null
	picker = null
	pause = null
	get_tree().paused = _was_paused
	if is_instance_valid(_focus) and _focus.is_visible_in_tree():
		_focus.grab_focus()
	_focus = null
	Audio.play_sfx(&"ui_close")
	if was_shop:
		shop_closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"menu") and can_open():
		open()
		get_viewport().set_input_as_handled()


## Battles list their own level-ups on the result screen.
func _on_level_up(id: StringName, _old: int, new_level: int, skills: Array) -> void:
	if Encounters.is_active() or DevMode.is_open() or id not in GameState.active:
		return
	var def := Db.character(id)
	_toasts.push("%s reached level %d" % [def.name.get_slice(" ", 0), new_level], def.color)
	for s: StringName in skills:
		_toasts.push("%s learned %s" % [def.name.get_slice(" ", 0), Db.skill(s).name], def.color)
