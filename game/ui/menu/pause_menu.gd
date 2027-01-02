class_name PauseMenu
extends Control
## Party, skills, equipment, items, settings and saves. Sections on the left,
## one working list in the middle, and the hero or item in question on the right.

signal closed

const SECTIONS := ["party", "skills", "equip", "items", "settings", "save", "load", "title"]
const SECTION_LABELS := {"party": "Party", "skills": "Skills", "equip": "Equip", "items": "Items",
	"settings": "Settings", "save": "Save", "load": "Load", "title": "Title"}
const SLOTS: Array[StringName] = [&"weapon", &"armor", &"accessory"]
const STAT_LABELS := {&"hp": "HP", &"mp": "MP", &"strength": "Strength", &"magic": "Magic",
	&"endurance": "Endurance", &"agility": "Agility", &"luck": "Luck"}

var sections: ShardList
var list: ShardList
var hint := ""
## party, hero, skills, skill_target, slots, gear, items, item_target, settings, save, load, title
var mode := ""
var hero: PartyMember
var _heroes: Array[PartyMember] = []
var _slot: StringName
var _ids: Array = []
var _pending: StringName
var _caster: PartyMember
var _preview := {}
var _accent := UiKit.PAPER
var _accent_to := UiKit.PAPER
var _back: ColorRect
var _mat: ShaderMaterial
var _open := 0.0
var _clock := 0.0
var _swap := 1.0
var _notice := ""
var _notice_t := 9.0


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
	list = _list(Vector2(500, 236), Vector2(640, 66), 34)
	sections.hovered.connect(_on_section_hovered)
	sections.chosen.connect(func(_i: int) -> void: _enter_section())
	sections.adjusted.connect(func(_i: int, step: int) -> void:
		if step > 0:
			_enter_section())
	sections.cancelled.connect(func() -> void: closed.emit())
	list.hovered.connect(_on_hovered)
	list.chosen.connect(_on_chosen)
	list.adjusted.connect(_on_adjusted)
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


func open(section := "") -> void:
	_heroes = GameState.active_members()
	hero = _heroes[0]
	_accent = hero.def().color
	_accent_to = _accent
	var rows: Array[Dictionary] = []
	for s: String in SECTIONS:
		rows.append({"label": SECTION_LABELS[s]})
	sections.fill(rows, maxi(0, SECTIONS.find(section)))
	sections.focus()
	if section != "":
		_enter_section()


func _unhandled_input(event: InputEvent) -> void:
	if DevMode.is_open():
		return
	var turn := int(UiInput.pressed(event, "next", false)) - int(UiInput.pressed(event, "prev", false))
	if turn != 0 and mode in ["skills", "slots", "gear", "hero"] and list.active:
		_turn_hero(turn)
	elif not (list.handle(event) or sections.handle(event)):
		if not event.is_action_pressed(&"menu"):
			return
		closed.emit()
	if is_inside_tree():
		get_viewport().set_input_as_handled()


# --- Moving around ---

func _on_section_hovered(i: int) -> void:
	_show_mode(_first_mode(SECTIONS[i]), 1 if SECTIONS[i] == "save" else 0)


func _first_mode(section: String) -> String:
	return "slots" if section == "equip" else section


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


func _show_mode(to: String, start := 0) -> void:
	mode = to
	_preview = {}
	_fill(start)
	_describe(list.index)


## Rebuilds the list in place after something changed.
func _refresh() -> void:
	_fill(list.index, false)
	_describe(list.index)


func _turn_hero(by: int) -> void:
	_set_hero(wrapi(_heroes.find(hero) + by, 0, _heroes.size()))
	Audio.play_sfx(&"ui_page")
	_fill(0 if mode in ["skills", "gear"] else list.index)
	_describe(list.index)


func _set_hero(i: int) -> void:
	if _heroes[i] != hero:
		_swap = 0.0
	hero = _heroes[i]
	_accent_to = hero.def().color


func _fill(start := 0, animate := true) -> void:
	var rows: Array[Dictionary] = []
	_ids = []
	match mode:
		"party", "skill_target", "item_target":
			for m in _heroes:
				rows.append(_hero_row(m))
		"hero":
			rows = [{"label": "Lead the party", "dim": GameState.leader_id() == hero.id}, {"label": "Skills"}, {"label": "Equipment"}]
		"skills":
			for id in hero.skills:
				var s := Db.skill(id)
				_ids.append(id)
				var b := BattleSkill.from_def(s)
				rows.append({"label": s.name, "right": "Passive" if s.kind == &"passive" else b.cost_text(BattleUnit.from_member(hero)),
					"glyph": "buff" if s.kind == &"passive" else UiKit.skill_glyph(b, BattleUnit.from_member(hero)),
					"color": UiKit.element_color(b, hero.def().color)})
		"slots":
			for slot in SLOTS:
				var id: StringName = hero.get(slot)
				rows.append({"label": _gear_name(id), "note": String(slot).capitalize(), "glyph": _gear_glyph(slot, id)})
			rows.append({"label": "Equip the best", "glyph": "buff"})
		"gear":
			_ids = _candidates(_slot)
			for id: StringName in _ids:
				rows.append({"label": _gear_name(id), "glyph": _gear_glyph(_slot, id), "right": "" if id == &"" else "×%d" % GameState.item_count(id)})
		"items":
			for id: StringName in GameState.owned(&"items"):
				var d := Db.item(id)
				_ids.append(id)
				rows.append({"label": d.name, "right": "×%d" % GameState.item_count(id),
					"dim": d.kind != &"consumable" or d.skill != &"", "glyph": _item_glyph(d)})
		"settings":
			rows = SettingsRows.rows()
		"save":
			rows = SaveRows.rows(true)
		"load":
			rows = SaveRows.rows(false)
		"title":
			rows = [{"label": "Return to title", "note": "Progress since your last save is lost"}]
	list.accent = _accent_to
	list.row_size = Vector2(640, 92 if mode in ["party", "skill_target", "item_target", "save", "load", "slots", "title"] else 62)
	list.visible_rows = floori(700.0 / list.step())
	list.fill(rows, start, animate)


func _hero_row(m: PartyMember) -> Dictionary:
	return {"label": m.def().name.get_slice(" ", 0) + ("  *" if GameState.leader_id() == m.id else ""),
		"note": "LV %d   %d/%d HP   %d/%d MP" % [m.level, m.hp, m.max_hp(), m.mp, m.max_mp()],
		"value": float(m.hp) / m.max_hp(), "color": m.def().color, "face": Assets.splash(m.id, &"face")}


func _gear_name(id: StringName) -> String:
	if id == &"":
		return "Nothing"
	return Db.weapon(id).name if Db.has_def(&"weapons", id) else Db.gear(id).name


func _gear_glyph(slot: StringName, id: StringName) -> String:
	if slot == &"weapon":
		return String(Db.weapon(id).type) if id else "sword"
	return "armored" if slot == &"armor" else "light"


func _item_glyph(d: ItemDef) -> String:
	if d.skill:
		return String(Db.skill(d.skill).element)
	return "heal" if d.kind == &"consumable" else "magic"


func _candidates(slot: StringName) -> Array:
	var out := []
	if slot == &"weapon":
		out = GameState.owned(&"weapons").filter(func(id: StringName) -> bool: return hero.can_equip(id))
	else:
		out = GameState.owned(&"gear").filter(func(id: StringName) -> bool: return Db.gear(id).slot == slot)
		if slot == &"accessory" and hero.accessory:
			out.append(&"")
	return out


# --- Reacting to the working list ---

func _on_hovered(i: int) -> void:
	_describe(i)


func _describe(i: int) -> void:
	hint = ""
	_preview = {}
	if list.rows.is_empty():
		hint = {"gear": "Nothing else fits this slot.", "items": "The bag is empty."}.get(mode, "")
		return
	match mode:
		"party", "skill_target", "item_target":
			_set_hero(i)
			hint = {"party": "See one hero, or change who leads in the field.", "skill_target": "Choose who to heal.",
				"item_target": "Choose who gets the %s." % (Db.item(_pending).name if _pending and mode == "item_target" else "")}[mode]
		"hero":
			hint = ["The leader is who you control in the field.", "Look over what %s knows." % _first_name(), "Change weapon, armor and accessory."][i]
		"skills":
			hint = Db.skill(_ids[i]).description
		"slots":
			hint = _gear_hint(hero.get(SLOTS[i])) if i < SLOTS.size() else "Puts on the strongest weapon and armor you own."
		"gear":
			hint = _gear_hint(_ids[i])
			_preview = _stats_with(_slot, _ids[i])
		"items":
			hint = Db.item(_ids[i]).description
		"settings":
			hint = SettingsRows.hint(i)


func _first_name() -> String:
	return hero.def().name.get_slice(" ", 0)


func _gear_hint(id: StringName) -> String:
	if id == &"":
		return "Leave the slot empty."
	if Db.has_def(&"weapons", id):
		var w := Db.weapon(id)
		var beats := {&"sword": "Beats axes.", &"axe": "Beats lances.", &"lance": "Beats swords.", &"gauntlet": "Beats magic.", &"magic": "Beats armored foes."}
		return "%s %s" % [w.description, beats.get(w.type, "")]
	return Db.gear(id).description


## Final stats if this piece were worn, without touching the hero.
func _stats_with(slot: StringName, id: StringName) -> Dictionary:
	var now: StringName = hero.get(slot)
	hero.set(slot, id)
	var out := _sheet()
	hero.set(slot, now)
	return out


func _sheet() -> Dictionary:
	var out := hero.stats()
	out[&"power"] = hero.weapon_power()
	out[&"armor"] = hero.armor_value()
	return out


func _on_chosen(i: int) -> void:
	match mode:
		"party":
			Audio.play_sfx(&"ui_confirm")
			_show_mode("hero")
		"hero":
			if i == 0:
				GameState.set_leader(hero.id)
				_heroes = GameState.active_members()
				_say("%s takes the lead" % _first_name())
				_refresh()
			else:
				sections.index = SECTIONS.find("skills" if i == 1 else "equip")
				Audio.play_sfx(&"ui_tab")
				_show_mode("skills" if i == 1 else "slots")
		"skills":
			_choose_skill(_ids[i])
		"skill_target":
			_cast(_heroes[i])
		"slots":
			if i == SLOTS.size():
				_equip_best()
				return
			_slot = SLOTS[i]
			if _candidates(_slot).is_empty():
				Audio.play_sfx(&"ui_error")
				_say("Nothing else fits this slot")
				return
			Audio.play_sfx(&"ui_confirm")
			_show_mode("gear")
		"gear":
			if GameState.equip(hero.id, _slot, _ids[i]):
				Audio.play_sfx(&"ui_equip")
				_show_mode("slots", SLOTS.find(_slot))
		"items":
			_pending = _ids[i]
			if Db.item(_pending).target == &"all_allies":
				_use_item(hero)
			else:
				Audio.play_sfx(&"ui_confirm")
				_show_mode("item_target")
		"item_target":
			_use_item(_heroes[i])
		"settings":
			SettingsRows.adjust(i, 1)
			_refresh()
		"save":
			_say("Saved" if SaveManager.save(i) else "Could not save")
			Audio.play_sfx(&"ui_save")
			_refresh()
		"load":
			if SaveManager.load_slot(i):
				closed.emit()
				MenuFlow.resume_game()
			else:
				_say("That save could not be read")
		"title":
			closed.emit()
			SceneRouter.show_scene(SceneRouter.TITLE)


func _on_adjusted(i: int, step: int) -> void:
	if mode == "settings":
		SettingsRows.adjust(i, step)
		_refresh()
	elif mode in ["skills", "slots", "gear", "hero"]:
		_turn_hero(step)


func _on_cancelled() -> void:
	match mode:
		"hero":
			_show_mode("party", _heroes.find(hero))
		"gear":
			_show_mode("slots", SLOTS.find(_slot))
		"skill_target":
			_show_mode("skills", hero.skills.find(_pending))
		"item_target":
			_show_mode("items", maxi(0, GameState.owned(&"items").find(_pending)))
		_:
			_leave_list()


func _choose_skill(id: StringName) -> void:
	var s := Db.skill(id)
	if s.kind != &"heal":
		Audio.play_sfx(&"ui_error")
		_say("That one is for battle")
		return
	if not BattleUnit.from_member(hero).can_use(BattleSkill.from_def(s)):
		Audio.play_sfx(&"ui_error")
		_say("Not enough MP")
		return
	_pending = id
	_caster = hero
	Audio.play_sfx(&"ui_confirm")
	if s.target == &"all_allies":
		_cast(hero)
	else:
		_show_mode("skill_target")


## Healing outside battle uses the same numbers as inside it.
func _cast(target: PartyMember) -> void:
	var skill := BattleSkill.from_def(Db.skill(_pending))
	var user := BattleUnit.from_member(_caster)
	var targets := _heroes.duplicate()
	if not skill.is_multi():
		targets = [target]
	var healed := 0
	if user.can_use(skill):
		for m in targets:
			if m.is_alive():
				healed += m.change_hp(BattleMath.heal_amount(user, user, skill))
	if healed == 0:
		Audio.play_sfx(&"ui_error")
		_say("It would do nothing")
		return
	if not DevMode.free_skills:
		_caster.change_mp(-skill.mp_cost)
	Audio.play_sfx(&"heal")
	_say("+%d HP" % healed)
	_refresh()


func _use_item(target: PartyMember) -> void:
	if not GameState.use_item(_pending, target):
		Audio.play_sfx(&"ui_error")
		_say("It would do nothing")
		return
	Audio.play_sfx(&"item_use")
	_say("Used %s" % Db.item(_pending).name)
	if GameState.item_count(_pending) == 0:
		_show_mode("items")
	else:
		_refresh()


func _equip_best() -> void:
	var changed := false
	for slot: StringName in [&"weapon", &"armor"]:
		var best: StringName = hero.get(slot)
		for id: StringName in _candidates(slot):
			if _worth(slot, id) > _worth(slot, best):
				best = id
		if best != hero.get(slot):
			changed = GameState.equip(hero.id, slot, best) or changed
	Audio.play_sfx(&"ui_equip" if changed else &"ui_error")
	_say("All set" if changed else "Already wearing the best")
	_refresh()


func _worth(slot: StringName, id: StringName) -> int:
	if id == &"":
		return -1
	return Db.weapon(id).power if slot == &"weapon" else Db.gear(id).armor


func _say(text: String) -> void:
	_notice = text
	_notice_t = 0.0


# --- Drawing ---

func _process(delta: float) -> void:
	delta = UiKit.real(delta)
	_clock += delta
	_notice_t += delta
	_open = UiKit.damp(_open, 1.0, 9.0, delta)
	_swap = UiKit.damp(_swap, 1.0, 10.0, delta)
	_accent = _accent.lerp(_accent_to, 1.0 - exp(-9.0 * delta))
	_mat.set_shader_parameter("accent", _accent)
	_mat.set_shader_parameter("open", _open)
	_mat.set_shader_parameter("clock", _clock)
	sections.accent = _accent
	list.accent = _accent
	queue_redraw()


func _draw() -> void:
	var title: String = {"hero": _first_name(), "skill_target": "Heal whom?", "item_target": "Use on whom?",
		"gear": String(_slot).capitalize(), "slots": "Equip"}.get(mode, SECTION_LABELS.get(mode, ""))
	UiKit.rot(self, Vector2(620 - (1.0 - _open) * 500, 166), -0.045)
	UiKit.text(self, Vector2(7, 7), title.to_upper(), 120, _accent)
	UiKit.text(self, Vector2.ZERO, title.to_upper(), 120, UiKit.PAPER, 0, 14)
	UiKit.rot_end(self)
	if list.rows.is_empty():
		UiKit.text(self, Vector2(660, 300), "Nothing here", 40, UiKit.ASH)
	match mode:
		"settings", "save", "load", "title":
			pass
		_:
			_draw_portrait()
			if mode in ["slots", "gear", "hero", "party", "skills"]:
				_draw_stats()
	_draw_footer()


func _draw_portrait() -> void:
	var art := Assets.splash(hero.id, &"portrait")
	if art == null:
		return
	var h := size.y * 0.94
	var w := h * art.get_width() / art.get_height()
	var x := size.x - w * 0.5 - 330 + (1.0 - _swap) * 160
	draw_texture_rect(art, Rect2(x - w * 0.5 + 26 + (1.0 - _swap) * 300, size.y - h + 14, w, h), false, Color(UiKit.INK, 0.55 * _open))
	draw_texture_rect(art, Rect2(x - w * 0.5, size.y - h, w, h), false, Color(1, 1, 1, _open * clampf(_swap * 1.5, 0.0, 1.0)))


func _draw_stats() -> void:
	var m := hero
	var pos := Vector2(size.x - 560, 236)
	var now := _sheet()
	var w := 440.0
	UiKit.shard(self, pos + Vector2(60, -66), Vector2(w, 60), UiKit.PAPER, UiKit.LEAN, 14)
	UiKit.text(self, pos + Vector2(96, -23), m.def().name, 38, UiKit.INK)
	UiKit.text(self, pos + Vector2(w + 50, -23), "LV %d" % m.level, 34, UiKit.INK, 2)
	var keys := [&"hp", &"mp", &"power", &"armor", &"strength", &"magic", &"endurance", &"agility", &"luck"]
	var labels := STAT_LABELS.merged({&"power": "Weapon", &"armor": "Armor"})
	for i in keys.size():
		var k: StringName = keys[i]
		var p := pos + Vector2(46 - i * 11.0, 4 + i * 46)
		UiKit.shard(self, p, Vector2(w, 40), Color(UiKit.INK, 0.92))
		UiKit.text(self, p + Vector2(28, 30), labels[k], 26, UiKit.ASH)
		var v: int = now[k]
		var text := "%d / %d" % [m.hp if k == &"hp" else m.mp, v] if i < 2 else str(v)
		var changed: bool = not _preview.is_empty() and _preview[k] != v
		UiKit.text(self, p + Vector2(w - (120 if changed else 20), 30), text, 28, UiKit.PAPER, 2)
		if changed:
			var up: bool = _preview[k] > v
			UiKit.text(self, p + Vector2(w - 20, 30), "> %d" % _preview[k], 28, UiKit.HEAL if up else UiKit.ALERT, 2)
	var y := pos.y + 4 + keys.size() * 46 + 10
	UiKit.bar(self, Vector2(pos.x - 50, y), Vector2(w, 8), float(m.xp) / Formulas.xp_to_next(m.level), 0.0, UiKit.PAPER, Color(UiKit.INK, 0.9))
	UiKit.shard(self, Vector2(pos.x - 64, y + 12), Vector2(w, 32), Color(UiKit.INK, 0.92))
	UiKit.text(self, Vector2(pos.x - 76 + w, y + 36), "%d XP to next level" % (Formulas.xp_to_next(m.level) - m.xp), 22, UiKit.PAPER, 2)
	# Affinities: what hurts more and what hurts less.
	var x := pos.x - 66
	y += 58
	for e: StringName in Rules.ELEMENTS:
		var a := m.affinity(e)
		if a == &"normal":
			continue
		var tag := "%s" % UiKit.AFFINITY_TEXT[String(a)]
		var tw := UiKit.text_width(tag, 24) + 82
		UiKit.shard(self, Vector2(x, y), Vector2(tw, 42), UiKit.ALERT if a == &"weak" else UiKit.INK)
		UiKit.glyph(self, Vector2(x + 34, y + 21), 12, String(e), UiKit.PAPER)
		UiKit.text(self, Vector2(x + 58, y + 30), tag, 24, UiKit.PAPER)
		x += tw + 10


func _draw_footer() -> void:
	var y := size.y - 74
	if hint != "":
		var w := UiKit.text_width(hint, 30) + 90
		UiKit.shard(self, Vector2(470, y), Vector2(w, 50), UiKit.INK)
		UiKit.text(self, Vector2(512, y + 36), hint, 30, UiKit.PAPER)
	var place := Db.location(GameState.location).name if Db.has_def(&"locations", GameState.location) else ""
	UiKit.text(self, Vector2(70, y - 4), place, 28, UiKit.PAPER)
	UiKit.text(self, Vector2(62, y + 32), "%d credits   %s" % [GameState.money, SaveRows.clock(GameState.play_seconds)], 26, UiKit.ASH)
	if mode in ["skills", "slots", "gear", "hero"] and list.active:
		UiKit.text(self, Vector2(1230, 196), "%s / %s  change hero" % [Controls.label(&"page_left"), Controls.label(&"page_right")], 24, UiKit.ASH, 2)
	if _notice_t < 1.8:
		var enter := 1.0 - exp(-_notice_t * 14.0)
		var fade := clampf((1.8 - _notice_t) * 5.0, 0.0, 1.0)
		var w := UiKit.text_width(_notice, 40) + 100
		var p := Vector2(500 - (1.0 - enter) * 120, y - 84)
		UiKit.shard(self, p + Vector2(9, 8), Vector2(w, 60), Color(UiKit.PAPER, fade))
		UiKit.shard(self, p, Vector2(w, 60), Color(_accent, fade))
		UiKit.text(self, p + Vector2(52, 44), _notice, 40, Color(UiKit.INK, fade))
