extends Control
## Plain start menu used until the real title screen exists, and for jumping
## straight to one part of the game while building.


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color("14121f")
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(bg)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(PRESET_CENTER)
	box.grow_horizontal = GROW_DIRECTION_BOTH
	box.grow_vertical = GROW_DIRECTION_BOTH
	add_child(box)
	_button(box, "Combat arena", SceneRouter.travel.bind(SceneRouter.COMBAT_ARENA),
		ResourceLoader.exists(SceneRouter.COMBAT_ARENA))
	_button(box, "Test battle", Menus.pick_party.bind(_test_battle), ResourceLoader.exists(Encounters.BATTLE_SCENE))
	_button(box, "World map", SceneRouter.travel.bind(SceneRouter.WORLD_MAP),
		ResourceLoader.exists(SceneRouter.WORLD_MAP))
	_button(box, "Quit", get_tree().quit, true)


func _button(box: Control, text: String, action: Callable, enabled: bool) -> void:
	var b := Button.new()
	b.text = text if enabled else text + " (not built yet)"
	b.disabled = not enabled
	b.custom_minimum_size = Vector2(320, 48)
	b.pressed.connect(action)
	box.add_child(b)
	if enabled and get_viewport().gui_get_focus_owner() == null:
		b.grab_focus()


func _test_battle() -> void:
	var r := EncounterRequest.new()
	r.opening = &"ground_stun"
	r.character_id = GameState.leader_id()
	r.add_enemy(&"stray", 2).add_enemy(&"pike", 2)
	Encounters.start(r)
