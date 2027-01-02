class_name DevPanel
extends PanelContainer
## The dev mode window. Built in code; every tab rebuilds when it is shown.

const ACCENT := Color("ffd400")
const TABS: Array[String] = ["Party", "Abilities", "Items", "Progress", "Battle", "Data", "Tuning"]

static var _tab := 0
static var _member: StringName = &"ivo"
static var _table: StringName = &"skills"
static var _entry: StringName

var _tabs := TabBar.new()
var _body := VBoxContainer.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 36)
	theme = _make_theme()
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	add_child(root)
	var head := HBoxContainer.new()
	root.add_child(head)
	var title := _label(head, "Dev mode")
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", ACCENT)
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	for cheat in [[&"god_mode", "No damage"], [&"free_skills", "Free skills"],
			[&"infinite_stamina", "Endless stamina"], [&"one_hit_stun", "One-hit stun"]]:
		_check(head, cheat[1], DevMode.get(cheat[0]), func(on): DevMode.set_cheat(cheat[0], on))
	_button(head, "Close (F1)", DevMode.toggle)
	for t in TABS:
		_tabs.add_tab(t)
	_tabs.current_tab = _tab
	_tabs.tab_changed.connect(func(i): _tab = i; refresh())
	root.add_child(_tabs)
	_body.size_flags_vertical = SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	root.add_child(_body)
	if not GameState.members.has(_member):
		_member = GameState.leader_id()
	refresh()
	_tabs.grab_focus()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.12)


func refresh() -> void:
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	call("_tab_" + TABS[_tab].to_lower())


func show_tab(title: String) -> void:
	_tabs.current_tab = TABS.find(title)


# --- Tabs ---

func _tab_party() -> void:
	var bar := _row(_body)
	_spin(bar, "Level for everyone", 1, Rules.LEVEL_CAP, GameState.party_level(),
		func(v): DevMode.set_party_level(int(v)); _later())
	_button(bar, "Heal everyone", func(): GameState.restore_party(); refresh())
	_member_picker()
	var m := GameState.member(_member)
	var cols := _columns()
	var left := _section(cols, "Level and equipment")
	_spin(left, "Level", 1, Rules.LEVEL_CAP, m.level, func(v): m.set_level(int(v)); _party_changed())
	_spin(left, "HP", 0, m.max_hp(), m.hp, func(v): m.hp = int(v); Events.party_changed.emit())
	_spin(left, "MP", 0, m.max_mp(), m.mp, func(v): m.mp = int(v); Events.party_changed.emit())
	_options(left, "Weapon", Db.ids(&"weapons").filter(m.can_equip), m.weapon, &"weapons",
		func(id): DevMode.force_equip(m, &"weapon", id); _later())
	for slot: StringName in [&"armor", &"accessory"]:
		var ids: Array = [&""] + Db.ids(&"gear").filter(func(id): return Db.gear(id).slot == slot)
		_options(left, slot.capitalize(), ids, m.get(slot), &"gear",
			func(id): DevMode.force_equip(m, slot, id); _later())
	_label(left, _place_of(m.id))
	var places := _row(left)
	_button(places, "Field leader", func(): DevMode.add_to_party(m.id, true); _later())
	if m.id in GameState.active:
		_button(places, "Take out", func(): DevMode.remove_from_party(m.id); _later()).disabled = GameState.active.size() == 1
	else:
		_button(places, "Put in party", func(): DevMode.add_to_party(m.id); _later())
		var visiting := GameState.guest == m.id
		_button(places, "End visit" if visiting else "Make guest",
			func(): DevMode.make_guest(&"" if visiting else m.id); _later())
	var right := _section(cols, "Stat bonus (final value)")
	var stats := m.stats()
	for s in Rules.STATS:
		_spin(right, "%s (%d)" % [_stat_name(s), stats[s]], -999, 9999, m.bonus.get(s, 0),
			func(v): m.bonus[s] = int(v); m.clamp_vitals(); _party_changed())


func _place_of(id: StringName) -> String:
	if id == GameState.guest:
		return "Fighting as a guest"
	var at := GameState.active.find(id)
	if at >= 0:
		return "Leading the party" if at == 0 else "In the party, place %d" % (at + 1)
	return "In reserve" if GameState.has_joined(id) else "Has not joined yet"


func _tab_abilities() -> void:
	_member_picker()
	var m := GameState.member(_member)
	var bar := _row(_body)
	_button(bar, "Learn all", func():
		for s in Db.ids(&"skills"): DevMode.set_skill(m, s, true)
		refresh())
	_button(bar, "Back to this level's set", func():
		m.skills.clear()
		m.learn_level_skills()
		_party_changed())
	_search_list(bar, Db.ids(&"skills"), &"skills", func(row: Control, id: StringName):
		var d := Db.skill(id)
		_check(row, "", id in m.skills, func(on): DevMode.set_skill(m, id, on))
		_cell(row, d.name, 210)
		_cell(row, d.element.capitalize(), 100)
		_cell(row, _skill_cost(d), 90)
		_cell(row, d.description, 0)
		_button(row, "Edit", _edit_data.bind(&"skills", id)))


func _tab_items() -> void:
	var bar := _row(_body)
	_spin(bar, "Money", 0, 9999999, GameState.money, func(v): GameState.add_money(int(v) - GameState.money))
	_button(bar, "99 of every item", func(): DevMode.give_all(&"items", 99); refresh())
	_button(bar, "All equipment", func():
		DevMode.give_all(&"weapons", 1)
		DevMode.give_all(&"gear", 1)
		refresh())
	_button(bar, "Empty bag", func():
		for id in GameState.inventory.keys(): GameState.set_item_count(id, 0)
		refresh())
	var tables := {}
	for t: StringName in [&"items", &"weapons", &"gear"]:
		for id in Db.ids(t):
			tables[id] = t
	_search_list(bar, tables.keys(), tables, func(row: Control, id: StringName):
		var def: GameDef = Db.tables[tables[id]][id]
		_cell(row, def.name, 220)
		_cell(row, _item_kind(def), 120)
		_cell(row, def.description, 0)
		_spin(row, "", 0, 99, GameState.item_count(id), func(v): GameState.set_item_count(id, int(v)))
		_button(row, "Edit", _edit_data.bind(tables[id], id)))


func _tab_progress() -> void:
	var cols := _columns()
	var left := _section(cols, "Story chapter")
	_label(left, "Jumping sets the chapter, its flags, open cities and the suggested level.")
	for id in Db.ids(&"chapters"):
		var n := int(String(id))
		var d := Db.chapter(n)
		var mark := "  (now)" if n == GameState.chapter else ""
		_button(left, "%d. %s, level %d%s" % [n, d.name, d.recommended_level, mark],
			func(): DevMode.jump_to_chapter(n); refresh())
	var saves := _row(left)
	_button(saves, "Quick save", func(): SaveManager.save(SaveManager.QUICK); refresh())
	var load_button := _button(saves, "Quick load", func(): SaveManager.load_slot(SaveManager.QUICK); refresh())
	load_button.disabled = not SaveManager.has_save(SaveManager.QUICK)
	_button(saves, "New game", func(): GameState.new_game(); refresh())
	_options(left, "Cinematics", Settings.ANIMATION_MODES, Settings.value(&"animations"), &"",
		func(id): Settings.set_value(&"animations", id))

	var middle := _section(cols, "Places")
	for id in Db.ids(&"locations"):
		var d := Db.location(id)
		var row := _row(middle)
		_check(row, d.name, id in GameState.unlocked_locations, func(on):
			if on: GameState.unlock_location(id)
			else: GameState.unlocked_locations.erase(id)).size_flags_horizontal = SIZE_EXPAND_FILL
		var go := _button(row, "Go", func():
			DevMode.toggle()
			SceneRouter.travel_to(id, WorldData.accent(id)))
		go.disabled = not ResourceLoader.exists(d.scene) or Encounters.is_active()

	var right := _section(cols, "Story flags")
	var add := _row(right)
	var entry := LineEdit.new()
	entry.placeholder_text = "New flag"
	entry.size_flags_horizontal = SIZE_EXPAND_FILL
	add.add_child(entry)
	_button(add, "Add", func():
		if entry.text:
			GameState.set_flag(StringName(entry.text))
			refresh())
	for f in GameState.flags.keys():
		if GameState.flags[f] is bool:
			_check(right, f, GameState.flags[f], func(on): GameState.set_flag(f, on))
		else:
			_label(right, "%s = %s" % [f, GameState.flags[f]])


func _tab_battle() -> void:
	var cols := _columns()
	var left := _section(cols, "Start a battle")
	var picks: Array[OptionButton] = []
	for i in 4:
		var ids: Array = ([] if i == 0 else [&""]) + Db.ids(&"enemies")
		picks.append(_options(left, "Enemy %d" % (i + 1), ids, &"stray" if i == 0 else &"", &"enemies", func(_id): pass))
	var level := _spin(left, "Enemy level", 1, Rules.LEVEL_CAP, GameState.party_level(), func(_v): pass)
	var opening := _options(left, "Opening", EncounterRequest.OPENINGS, &"neutral", &"", func(_id): pass)
	var places: Array = Db.ids(&"locations")
	var arena := _options(left, "Place", places, GameState.location if GameState.location else places[0], &"locations", func(_id): pass)
	# Built while the panel is still open, because the choices go away with it.
	var build := func() -> EncounterRequest:
		var r := EncounterRequest.new()
		for p in picks:
			var id: StringName = p.get_selected_metadata()
			if id:
				r.add_enemy(id, int(level.value))
				r.is_boss = r.is_boss or Db.enemy(id).weight == &"boss"
		r.opening = opening.get_selected_metadata()
		r.arena = arena.get_selected_metadata()
		if r.is_boss:
			r.bgm = &"boss"
		return r
	var row := _row(left)
	_button(row, "Start battle", func():
		var r: EncounterRequest = build.call()
		DevMode.toggle()
		_fight(r)).disabled = Encounters.is_active()
	_button(row, "Choose party first", func():
		var r: EncounterRequest = build.call()
		DevMode.toggle()
		Menus.pick_party(_fight.bind(r))).disabled = Encounters.is_active()
	var right := _section(cols, "Right now")
	_button(right, "Win this battle", _end_battle.bind(&"victory")).disabled = not Encounters.is_active()
	_button(right, "Leave this battle", _end_battle.bind(&"escaped")).disabled = not Encounters.is_active()
	_button(right, "Bring back beaten enemies", GameState.respawn_enemies)
	_button(right, "Open combat arena", _open.bind(SceneRouter.COMBAT_ARENA)).disabled = \
		Encounters.is_active() or not ResourceLoader.exists(SceneRouter.COMBAT_ARENA)
	_button(right, "Open title", _open.bind(SceneRouter.TITLE)).disabled = Encounters.is_active()


func _tab_data() -> void:
	var bar := _row(_body)
	_options(bar, "Type", [&"skills", &"items", &"weapons", &"gear", &"enemies", &"characters"], _table, &"",
		func(id): _table = id; _entry = &""; _later())
	if not Db.has_def(_table, _entry):
		_entry = Db.ids(_table)[0]
	_options(bar, "Entry", Db.ids(_table), _entry, _table, func(id): _entry = id; _later())
	_button(bar, "Undo changes here", func(): DevMode.reset_data(_table, _entry); refresh()).disabled = \
		not DevMode.is_overridden(_table, _entry)
	_button(bar, "Undo all changes", func(): DevMode.reset_data(); refresh())
	var def: GameDef = Db.tables[_table][_entry]
	_label(_body, def.description if def.description else def.name)
	_label(_body, "Changes apply at once and stay on this computer until undone.")
	_properties(def, func(p, v): DevMode.override_data(_table, _entry, p, v))


func _tab_tuning() -> void:
	if DevMode.tuning.is_empty():
		_label(_body, "Nothing to tune yet. Open the combat arena or a city first.")
		return
	for title: String in DevMode.tuning:
		_label(_body, title).add_theme_color_override("font_color", ACCENT)
		var r: Resource = DevMode.tuning[title]
		_properties(r, func(p, v): r.set(p, v))


# --- Actions ---

func _edit_data(table: StringName, id: StringName) -> void:
	_table = table
	_entry = id
	show_tab("Data")


static func _fight(r: EncounterRequest) -> void:
	# Heroes picked before they join stay in the party when the story checks it.
	for id in GameState.active:
		if not GameState.has_joined(id):
			GameState.set_flag(StringName("dev_" + id))
	r.character_id = GameState.leader_id()
	r.weapon_type = GameState.member(r.character_id).weapon_type()
	Encounters.start(r)


func _end_battle(outcome: StringName) -> void:
	DevMode.toggle()
	Encounters.finish(EncounterResult.make(outcome, GameState.leader_id()))


func _open(path: String) -> void:
	DevMode.toggle()
	SceneRouter.travel(path)


func _party_changed() -> void:
	Events.party_changed.emit()
	_later()


## Rebuild after the control that fired has finished.
func _later() -> void:
	refresh.call_deferred()


# --- Widgets ---

func _member_picker() -> void:
	var bar := _row(_body)
	for id: StringName in GameState.members:
		var b := _button(bar, Db.character(id).name, func(): _member = id; _later())
		b.toggle_mode = true
		b.button_pressed = id == _member


func _columns() -> HBoxContainer:
	var h := HBoxContainer.new()
	h.size_flags_vertical = SIZE_EXPAND_FILL
	h.add_theme_constant_override("separation", 28)
	_body.add_child(h)
	return h


func _section(parent: Control, title: String) -> VBoxContainer:
	var outer := VBoxContainer.new()
	outer.size_flags_horizontal = SIZE_EXPAND_FILL
	parent.add_child(outer)
	_label(outer, title).add_theme_color_override("font_color", ACCENT)
	return _scroll(outer)


func _scroll(parent: Control) -> VBoxContainer:
	var s := ScrollContainer.new()
	s.size_flags_vertical = SIZE_EXPAND_FILL
	s.size_flags_horizontal = SIZE_EXPAND_FILL
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.follow_focus = true
	parent.add_child(s)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	s.add_child(v)
	return v


func _row(parent: Control) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	parent.add_child(h)
	return h


func _label(parent: Control, text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if parent is VBoxContainer else TextServer.AUTOWRAP_OFF
	parent.add_child(l)
	return l


## Fixed-width table cell; width 0 fills the rest.
func _cell(parent: Control, text: String, width: int) -> void:
	var l := _label(parent, text)
	l.custom_minimum_size.x = width
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if width == 0:
		l.size_flags_horizontal = SIZE_EXPAND_FILL


func _button(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _check(parent: Control, text: String, on: bool, action: Callable) -> CheckBox:
	var c := CheckBox.new()
	c.text = text
	c.button_pressed = on
	c.toggled.connect(action)
	parent.add_child(c)
	return c


func _spin(parent: Control, text: String, low: float, high: float, value: float, action: Callable, step := 1.0) -> SpinBox:
	var row := _row(parent)
	if text:
		var l := _label(row, text)
		if parent is VBoxContainer or parent is GridContainer:
			l.size_flags_horizontal = SIZE_EXPAND_FILL
	var s := SpinBox.new()
	s.min_value = low
	s.max_value = high
	s.step = step
	s.value = value
	s.custom_minimum_size.x = 120
	s.select_all_on_focus = true
	s.value_changed.connect(action)
	row.add_child(s)
	return s


## Dropdown of ids. Names come from `table` when given.
func _options(parent: Control, text: String, ids: Array, selected: StringName, table: StringName, action: Callable) -> OptionButton:
	var row := _row(parent)
	var l := _label(row, text)
	if parent is VBoxContainer:
		l.size_flags_horizontal = SIZE_EXPAND_FILL
	var o := OptionButton.new()
	o.custom_minimum_size.x = 200
	for id: StringName in ids:
		var shown: String = "None"
		if id:
			shown = Db.tables[table][id].name if table else String(id).capitalize()
		o.add_item(shown)
		o.set_item_metadata(-1, id)
		if id == selected:
			o.select(o.item_count - 1)
	o.item_selected.connect(func(i): action.call(o.get_item_metadata(i)))
	row.add_child(o)
	return o


## A search box in `bar` over a scrolling list. `tables` is one table name, or id -> table.
func _search_list(bar: Control, ids: Array, tables: Variant, fill: Callable) -> void:
	var search := LineEdit.new()
	search.placeholder_text = "Search"
	search.size_flags_horizontal = SIZE_EXPAND_FILL
	bar.add_child(search)
	var list := _scroll(_body)
	var rows := {}
	for id: StringName in ids:
		var def: GameDef = Db.tables[tables[id] if tables is Dictionary else tables][id]
		var row := _row(list)
		fill.call(row, id)
		rows[row] = (def.name + " " + def.description + " " + id).to_lower()
	search.text_changed.connect(func(t: String):
		for row: Control in rows:
			row.visible = t.to_lower() in rows[row])


## Number and switch editors for every script property of an object.
func _properties(object: Object, action: Callable) -> void:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 32)
	_scroll(_body).add_child(grid)
	for p in object.get_property_list():
		if not p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE or p.name.begins_with("_"):
			continue
		var v: Variant = object.get(p.name)
		var title: String = p.name.capitalize()
		if v is bool:
			_check(grid, title, v, func(on): action.call(p.name, on)).size_flags_horizontal = SIZE_EXPAND_FILL
		elif v is int or v is float:
			var s := _spin(grid, title, -99999, 99999, v, func(n): action.call(p.name, n), 1.0 if v is int else 0.01)
			s.get_parent().size_flags_horizontal = SIZE_EXPAND_FILL


func _stat_name(s: StringName) -> String:
	return s.to_upper() if s.length() == 2 else s.capitalize()


func _skill_cost(d: SkillDef) -> String:
	if d.hp_cost_percent > 0.0:
		return "%d%% HP" % roundi(d.hp_cost_percent)
	return "%d MP" % d.mp_cost if d.mp_cost else "Free"


func _item_kind(def: GameDef) -> String:
	if def is WeaponDef:
		return def.type.capitalize()
	if def is GearDef:
		return def.slot.capitalize()
	return (def as ItemDef).kind.capitalize()


func _make_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 15
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("14121ff2")
	panel.set_content_margin_all(20)
	panel.set_border_width_all(2)
	panel.border_color = ACCENT
	t.set_stylebox("panel", "PanelContainer", panel)
	for state in [["normal", "34304d"], ["hover", "4a4570"], ["pressed", "6a5f1f"], ["disabled", "211e31"]]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(state[1])
		box.set_content_margin_all(5)
		box.content_margin_left = 10
		box.content_margin_right = 10
		for type: String in ["Button", "OptionButton", "LineEdit"]:
			t.set_stylebox(state[0], type, box)
	t.set_color("checkbox_unchecked_color", "CheckBox", Color("8d87b5"))
	t.set_color("checkbox_checked_color", "CheckBox", ACCENT)
	return t
