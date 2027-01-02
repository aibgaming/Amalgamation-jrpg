extends TestCase
## Drives the title screen and pause menu with input events.


func _press(action: StringName) -> void:
	for down in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = down
		Input.parse_input_event(e)
	await get_tree().process_frame


func _field() -> Node:
	var field := Node3D.new()
	SceneRouter._get_stage().add_child(field)
	SceneRouter.current = field
	return field


func _close(field: Node) -> void:
	Menus.close()
	SceneRouter.current = null
	field.queue_free()


func test_opens_pauses_and_closes() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	# When this area runs alone, the tree is still being set up here.
	await get_tree().process_frame
	var field := _field()
	await _press(&"menu")
	check(Menus.is_open() and get_tree().paused, "opens and pauses")
	await _press(&"ui_cancel")
	check(not Menus.is_open() and not get_tree().paused, "closes and resumes")
	Menus.locked = true
	await _press(&"menu")
	check(not Menus.is_open(), "respects the lock")
	Menus.locked = false
	_close(field)


func test_every_section_opens() -> void:
	var field := _field()
	for s: String in PauseMenu.SECTIONS:
		Menus.open(s)
		await get_tree().process_frame
		check_eq(Menus.pause.mode, "slots" if s == "equip" else s, "section " + s)
		Menus.close()
	_close(field)


func test_equip_and_best() -> void:
	var field := _field()
	GameState.add_item(&"signal_saber")
	Menus.open("equip")
	await _press(&"ui_accept")
	check_eq(Menus.pause.mode, "gear", "weapon slot lists gear")
	check(Menus.pause._preview[&"power"] > Menus.pause._sheet()[&"power"], "preview shows the gain")
	await _press(&"ui_accept")
	check_eq(GameState.member(&"ivo").weapon, &"signal_saber", "equipped")
	check_eq(GameState.item_count(&"courier_blade"), 1, "old weapon goes back to the bag")
	GameState.add_item(&"seamsplitter")
	Menus.pause._equip_best()
	check_eq(GameState.member(&"ivo").weapon, &"seamsplitter", "best gear")
	_close(field)


func test_heal_with_item_and_skill() -> void:
	var field := _field()
	var maren := GameState.member(&"maren")
	maren.set_level(5)
	maren.hp = 1
	Menus.open("items")
	check_eq(Menus.pause._ids[0], &"potion", "potion first")
	await _press(&"ui_accept")
	await _press(&"ui_down")
	await _press(&"ui_accept")
	check_eq(maren.hp, 61, "potion used on the second hero")
	Menus.close()
	Menus.open("skills")
	Menus.pause._turn_hero(1)
	var mp := maren.mp
	Menus.pause._choose_skill(&"mend")
	check_eq(Menus.pause.mode, "skill_target", "asks for a target")
	Menus.pause._cast(maren)
	check(maren.hp > 61 and maren.mp == mp - Db.skill(&"mend").mp_cost, "healed for its cost")
	_close(field)


func test_save_from_menu_and_continue_from_title() -> void:
	var field := _field()
	SaveManager.delete(1)
	Menus.open("save")
	await _press(&"ui_accept")
	check(SaveManager.has_save(1), "saved to slot 1")
	Menus.close()
	var title: Node = (load("res://game/ui/title.tscn") as PackedScene).instantiate()
	add_child(title)
	check_eq(title._keys[0], "continue", "continue comes first")
	title.queue_free()
	SaveManager.delete(1)
	_close(field)


func test_settings_row() -> void:
	SettingsRows.adjust(0, 1)
	check_eq(Settings.value(&"animations"), &"fast", "animation mode cycles")
	SettingsRows.adjust(0, -1)
	check_eq(Settings.value(&"animations"), &"full", "and back")


func test_shop_buys_and_sells() -> void:
	var field := _field()
	GameState.money = 500
	var closed := [false]
	Menus.shop_closed.connect(func() -> void: closed[0] = true, CONNECT_ONE_SHOT)
	Menus.open_shop("Test", [&"potion", &"signal_saber", &"seamsplitter", &"no_such_thing"] as Array[StringName])
	check_eq(Menus.shop._ids.size(), 3, "unknown stock is left out")
	await _press(&"ui_accept")
	await _press(&"ui_down")
	await _press(&"ui_accept")
	check_eq(GameState.item_count(&"signal_saber"), 1, "bought")
	check_eq(GameState.money, 80, "paid")
	await _press(&"ui_accept")
	await _press(&"ui_down")
	await _press(&"ui_accept")
	check_eq(GameState.money, 80, "cannot overspend")
	await _press(&"ui_cancel")
	await _press(&"ui_down")
	await _press(&"ui_accept")
	check_eq(Menus.shop._ids[0], &"potion", "sell list starts with the bag")
	await _press(&"ui_accept")
	check_eq(GameState.money, 95, "sold at half price")
	await _press(&"ui_cancel")
	await _press(&"ui_cancel")
	check(closed[0] and not get_tree().paused, "leaves and resumes")
	_close(field)


func test_closing_folds_the_screen_away() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var field := _field()
	Menus.open("party")
	var screen := Menus.pause
	Menus.close()
	check(not Menus.is_open() and not get_tree().paused, "the game carries on at once")
	check(is_instance_valid(screen) and not screen.is_processing_unhandled_input(), "the old screen takes no input")
	await get_tree().create_timer(0.6).timeout
	check(not is_instance_valid(screen), "and then it is gone")
	_close(field)


func test_every_hero_stands_in_the_menu() -> void:
	var field := _field()
	GameState.active.assign([&"ivo", &"maren", &"bram", &"samira"])
	GameState.member(&"bram").hp = 1
	Menus.open("skills")
	for i in 4:
		await get_tree().process_frame
		var live: LivePortrait = Menus.pause._live
		check_eq(live._now, live._cast[Menus.pause.hero.id], "live figure of %s" % Menus.pause.hero.id)
		check_eq(live._resting, "hurt" if Menus.pause.hero.id == &"bram" else "auto", "looks how they feel")
		Menus.pause._turn_hero(1)
	_close(field)


func test_reserve_hero_joins_the_party() -> void:
	var field := _field()
	GameState.active.assign([&"ivo", &"maren", &"bram"])
	Menus.open("party")
	var menu := Menus.pause
	check_eq(menu._heroes[3].id, &"samira", "the reserve comes last")
	menu._enter_section()
	menu._set_hero(1)
	menu._show_mode("hero")
	menu._on_chosen(1)
	check_eq(menu.mode, "swap", "asks who to switch with")
	check_eq(menu.list.index, 3, "starts on the reserve")
	menu._on_chosen(3)
	check_eq(GameState.active, [&"ivo", &"samira", &"bram"] as Array[StringName], "took the place")
	check_eq(menu._heroes[3].id, &"maren", "and the other waits")
	menu._set_hero(3)
	menu._show_mode("hero")
	menu._on_chosen(1)
	check_eq(GameState.active.size(), 4, "a free place needs no trade")
	_close(field)


func test_picks_a_test_party() -> void:
	var field := _field()
	GameState.active.assign([&"ivo", &"maren", &"bram", &"samira"])
	var done := [false]
	Menus.pick_party(func() -> void: done[0] = true)
	var p := Menus.picker
	for id: StringName in [&"ivo", &"bram"]:
		p._on_chosen(p._ids.find(id))
	p._on_chosen(p._ids.find(&"ivo"))
	check(not done[0], "waits for the start row")
	p._on_chosen(p._ids.size())
	check(done[0] and not Menus.is_open(), "starts")
	check_eq(GameState.active, [&"maren", &"samira", &"ivo"] as Array[StringName], "in the order they were picked")
	Menus.pick_party(func() -> void: done[0] = false)
	Menus.close()
	check(done[0], "backing out starts nothing")
	_close(field)


func test_buttons_behind_a_menu_do_not_take_its_input() -> void:
	var field := _field()
	var box := VBoxContainer.new()
	field.add_child(box)
	for i in 3:
		var b := Button.new()
		box.add_child(b)
	await get_tree().process_frame
	var top: Button = box.get_child(0)
	top.grab_focus()
	Menus.pick_party(func() -> void: pass)
	var p := Menus.picker
	p.list.index = 0
	await _press(&"ui_down")
	await get_tree().process_frame
	check_eq(p.list.index, 1, "the first press moves the menu")
	Menus.close()
	check(top.has_focus(), "the button gets its focus back")
	_close(field)


func test_a_guest_can_be_seen_but_not_changed() -> void:
	var field := _field()
	GameState.active.assign([&"ivo", &"maren", &"bram", &"samira"])
	GameState.set_guest(&"elin")
	Menus.open("party")
	var menu := Menus.pause
	var last := menu.list.rows.size() - 1
	menu.list.index = last
	menu._describe(last)
	check_eq(menu.hero.id, &"elin", "the guest stands last")
	check_eq(last, 4, "and only once")
	check(menu.list.rows[last].note.contains("GUEST"), "and is marked")
	menu._on_chosen(last)
	check_eq(menu.mode, "party", "nothing opens")
	menu._show_mode("skills")
	check_eq(menu.hero.id, &"ivo", "other pages go back to the party")
	GameState.set_guest(&"")
	_close(field)


func test_shop_shows_who_gains_most() -> void:
	GameState.active.assign([&"ivo", &"maren", &"bram", &"samira"])
	check_eq(ShopMenu.best_for(&"rebar_pike").id, &"maren", "only Maren can use a pike")
	GameState.member(&"bram").hp = 1
	check_eq(ShopMenu.best_for(&"potion").id, &"bram", "medicine goes to whoever is hurt worst")
	GameState.restore_party()


func test_save_page_shows_where_each_slot_was_made() -> void:
	var field := _field()
	GameState.location = &"ochre"
	SaveManager.save(2)
	GameState.location = &"windrow"
	Menus.open("save")
	var menu := Menus.pause
	menu._describe(2)
	check_eq(menu._photo, &"ochre", "the place in the save")
	menu._show_mode("title")
	check_eq(menu._photo, &"windrow", "otherwise where the party is")
	menu._show_mode("party")
	check_eq(menu._photo, &"", "heroes come back after")
	SaveManager.delete(2)
	_close(field)
