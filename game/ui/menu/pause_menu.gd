class_name PauseMenu
extends MenuScreen
## Party, skills, equipment, items, settings and saves. Sections on the left,
## one working list in the middle, and the hero or item in question on the right.

const SECTIONS := ["party", "skills", "equip", "items", "settings", "save", "load", "title"]
const SECTION_LABELS := {"party": "Party", "skills": "Skills", "equip": "Equip", "items": "Items",
	"settings": "Settings", "save": "Save", "load": "Load", "title": "Title"}
const SLOTS: Array[StringName] = [&"weapon", &"armor", &"accessory"]
const STAT_LABELS := {&"hp": "HP", &"mp": "MP", &"strength": "Strength", &"magic": "Magic",
	&"endurance": "Endurance", &"agility": "Agility", &"luck": "Luck"}

## party, hero, skills, skill_target, slots, gear, items, item_target, settings, save, load, title
var mode := ""
var hero: PartyMember
var _heroes: Array[PartyMember] = []
var _slot: StringName
var _ids: Array = []
var _pending: StringName
## Who is changing places.
var _moving: PartyMember
var _caster: PartyMember
var _preview := {}
var _swap := 1.0
var _live: LivePortrait
## The place pictured instead of a hero on the save, load and title pages.
var _photo: StringName
## The numbers on the stat sheet as drawn; they roll toward the real ones.
var _rolled := {}


func _ready() -> void:
	super()
	_live = LivePortrait.new()
	add_child(_live)
	list.hovered.connect(_describe)
	list.adjusted.connect(_on_adjusted)


func open(section := "") -> void:
	_load_heroes()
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


## The party first, then the reserve.
func _load_heroes() -> void:
	_heroes.assign(GameState.roster().map(func(id: StringName) -> PartyMember: return GameState.member(id)))
	_heroes.erase(GameState.guest_member())


## Someone who travels along for now. They can be looked at, but not changed.
func _is_guest(m: PartyMember) -> bool:
	return m != null and m == GameState.guest_member()


func _in_party(m: PartyMember) -> bool:
	return m.id in GameState.active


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


func _show_mode(to: String, start := 0) -> void:
	mode = to
	if mode != "party" and _is_guest(hero):
		_set_hero(0)
	_preview = {}
	_fill(start)
	_describe(list.index)
	if not _shows_place():
		_accent_to = hero.def().color


func _shows_place() -> bool:
	return mode in ["save", "load", "title"]


func _show_place(id: StringName) -> void:
	if id != _photo:
		_photo = id
		_swap = 0.0
	_accent_to = WorldData.accent(id) if Db.has_def(&"locations", id) else hero.def().color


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
	var to := _heroes[i] if i < _heroes.size() else GameState.guest_member()
	if to != hero:
		_swap = 0.0
	hero = to
	_accent_to = hero.def().color


func _fill(start := 0, animate := true) -> void:
	var rows: Array[Dictionary] = []
	_ids = []
	match mode:
		"party", "skill_target", "item_target":
			for m in _heroes:
				rows.append(_hero_row(m))
			if mode == "party" and GameState.guest_member():
				rows.append(_hero_row(GameState.guest_member()))
		"swap":
			for m in _heroes:
				rows.append(_hero_row(m))
				rows[-1]["dim"] = not _can_swap(m)
		"hero":
			rows = [{"label": "Lead the party", "dim": GameState.leader_id() == hero.id or not _in_party(hero)},
				{"label": "Switch places" if _in_party(hero) else "Join the party"}, {"label": "Skills"}, {"label": "Equipment"}]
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
	list.row_size = Vector2(640, 92 if mode in ["party", "swap", "skill_target", "item_target", "save", "load", "slots", "title"] else 62)
	list.visible_rows = floori(700.0 / list.step())
	list.fill(rows, start, animate)


## Two heroes in reserve have no places to trade.
func _can_swap(m: PartyMember) -> bool:
	return m != _moving and (_in_party(m) or _in_party(_moving))


func _hero_row(m: PartyMember) -> Dictionary:
	return {"label": m.def().name.get_slice(" ", 0) + ("  *" if GameState.leader_id() == m.id else ""),
		"note": "LV %d   %d/%d HP   %s" % [m.level, m.hp, m.max_hp(), "%d/%d MP" % [m.mp, m.max_mp()] if _in_party(m) else ("GUEST" if _is_guest(m) else "RESERVE")],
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

func _describe(i: int) -> void:
	_live.glance(1.0 - 2.0 * i / maxf(1.0, list.rows.size() - 1))
	hint = ""
	_preview = {}
	if _shows_place():
		var saved := SaveRows.place_of(i) if mode != "title" else &""
		# Saving over an empty slot would record where the party stands now.
		_show_place(saved if saved or mode == "load" else GameState.location)
	elif _photo:
		_photo = &""
		_swap = 0.0
	if list.rows.is_empty():
		hint = {"gear": "Nothing else fits this slot.", "items": "The bag is empty."}.get(mode, "")
		return
	match mode:
		"party", "skill_target", "item_target", "swap":
			_set_hero(i)
			hint = {"swap": "%s takes this place." % (_moving.def().name.get_slice(" ", 0) if _moving else ""),
				"party": "See one hero, or change who fights and who leads.", "skill_target": "Choose who to heal.",
				"item_target": "Choose who gets the %s." % (Db.item(_pending).name if _pending and mode == "item_target" else "")}[mode]
			if _is_guest(hero):
				hint = "Travels with you, and acts alone in battle."
		"hero":
			hint = ["The leader is who you control in the field." if _in_party(hero) else "Only someone in the party can lead.",
				"Trade places with someone else." if _in_party(hero) or GameState.active.size() >= Rules.PARTY_SIZE else "There is a free place.", "Look over what %s knows." % _first_name(), "Change weapon, armor and accessory."][i]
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
			if _is_guest(hero):
				_live.react("smile")
				Audio.play_sfx(&"ui_error")
				_say("Guests look after themselves")
				return
			Audio.play_sfx(&"ui_confirm")
			_show_mode("hero", 0 if _in_party(hero) else 1)
		"hero":
			if i == 0:
				GameState.set_leader(hero.id)
				_load_heroes()
				_say("%s takes the lead" % _first_name())
				_refresh()
			elif i == 1 and not _in_party(hero) and GameState.active.size() < Rules.PARTY_SIZE:
				# There is a free place, so nobody has to make room.
				GameState.set_active(GameState.active + ([hero.id] as Array[StringName]))
				Audio.play_sfx(&"ui_equip")
				_say("%s joins the party" % _first_name())
				_load_heroes()
				_show_mode("party", _heroes.find(hero))
				_live.react("smile")
			elif i == 1:
				_moving = hero
				Audio.play_sfx(&"ui_confirm")
				_show_mode("swap", _first_swap())
			else:
				sections.index = SECTIONS.find("skills" if i == 2 else "equip")
				Audio.play_sfx(&"ui_tab")
				_show_mode("skills" if i == 2 else "slots")
		"swap":
			var other := _heroes[i]
			GameState.swap(_moving.id, other.id)
			Audio.play_sfx(&"ui_equip")
			_say("%s and %s switch places" % [_moving.def().name.get_slice(" ", 0), other.def().name.get_slice(" ", 0)])
			_load_heroes()
			_show_mode("party", _heroes.find(_moving))
			_live.react("smile")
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
				_live.react("smile")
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
			SceneRouter.travel(SceneRouter.TITLE)


## Starts on the first hero that can trade: the other side if there is one.
func _first_swap() -> int:
	for i in _heroes.size():
		if _can_swap(_heroes[i]) and _in_party(_heroes[i]) != _in_party(_moving):
			return i
	return 1 if _heroes[0] == _moving else 0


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
		"swap":
			_set_hero(_heroes.find(_moving))
			_show_mode("hero", 1)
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
	var targets := GameState.active_members()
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
	if changed:
		_live.react("smile")
	_say("All set" if changed else "Already wearing the best")
	_refresh()


func _worth(slot: StringName, id: StringName) -> int:
	if id == &"":
		return -1
	return Db.weapon(id).power if slot == &"weapon" else Db.gear(id).armor


# --- Drawing ---

func _process(delta: float) -> void:
	super(delta)
	_swap = UiKit.damp(_swap, 1.0, 10.0, UiKit.real(delta))
	_roll(UiKit.real(delta))
	_pose_portrait()


func _draw() -> void:
	var title: String = {"hero": _first_name(), "swap": "Switch", "skill_target": "Heal whom?", "item_target": "Use on whom?",
		"gear": String(_slot).capitalize(), "slots": "Equip"}.get(mode, SECTION_LABELS.get(mode, ""))
	draw_title(title)
	if mode in ["slots", "gear", "hero", "party", "swap", "skills"]:
		_draw_stats()
	if _shows_place() and Db.has_def(&"locations", _photo):
		_draw_place()
	if mode in ["skills", "slots", "gear", "hero"] and list.active:
		UiKit.text(self, Vector2(1230, 196), "%s / %s  change hero" % [Controls.label(&"page_left"), Controls.label(&"page_right")], 24, UiKit.ASH, 2)
	draw_footer()


func _roll(delta: float) -> void:
	var to := _sheet()
	to[&"now_hp"] = hero.hp
	to[&"now_mp"] = hero.mp
	to[&"xp_share"] = float(hero.xp) / Formulas.xp_to_next(hero.level)
	for k: StringName in to:
		_rolled[k] = UiKit.damp(_rolled.get(k, 0.0), to[k], 14.0, delta)


## The hero, or the place, stands behind the torn seam, so the backdrop draws the figure.
func _pose_portrait() -> void:
	if _shows_place():
		_live.render_target_update_mode = SubViewport.UPDATE_DISABLED
		pose_photo(_photo, _swap)
		return
	_live.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_live.cast(hero)
	_live.pose(_mat, size, _swap)


func _draw_place() -> void:
	var text := Db.location(_photo).name
	var w := UiKit.text_width(text, 46) + 90
	var p := Vector2(size.x - w - 50 + (1.0 - _swap * _open) * 400.0, size.y - 190)
	UiKit.shard(self, p + Vector2(9, 8), Vector2(w, 68), _accent)
	UiKit.shard(self, p, Vector2(w, 68), UiKit.INK, UiKit.LEAN, 14)
	UiKit.text(self, p + Vector2(50, 50), text, 46, UiKit.PAPER)


func _draw_stats() -> void:
	var m := hero
	# The sheet rides in from the edge, and slips aside while heroes trade places.
	var pos := Vector2(size.x - 560 + (1.0 - _open) * 700.0 + (1.0 - _swap) * 90.0, 596)
	var now := _sheet()
	var w := 440.0
	UiKit.shard(self, pos + Vector2(60, -66), Vector2(w, 60), UiKit.PAPER, UiKit.LEAN, 14)
	UiKit.text(self, pos + Vector2(96, -23), m.def().name, 38, UiKit.INK)
	UiKit.text(self, pos + Vector2(w + 50, -23), "LV %d" % m.level, 34, UiKit.INK, 2)
	var keys := [&"hp", &"mp", &"power", &"armor", &"strength", &"magic", &"endurance", &"agility", &"luck"]
	var labels := STAT_LABELS.merged({&"power": "Weapon", &"armor": "Armor"})
	# One solid sheet under every row, so the figure never shows between the numbers.
	var tall := keys.size() * 38 + 58.0
	UiKit.shard(self, pos + Vector2(54 - tall * UiKit.LEAN, 0), Vector2(w, tall), UiKit.INK)
	for i in keys.size():
		var k: StringName = keys[i]
		var p := pos + Vector2(46 - i * 9.1, 4 + i * 38)
		if i % 2 == 0:
			UiKit.shard(self, p, Vector2(w, 33), UiKit.INK_SOFT)
		UiKit.text(self, p + Vector2(28, 25), labels[k], 24, UiKit.ASH)
		var v: int = now[k]
		var shown := roundi(_rolled.get(k, v))
		var text := "%d / %d" % [roundi(_rolled.get(&"now_" + k, 0.0)), shown] if i < 2 else str(shown)
		var changed: bool = not _preview.is_empty() and _preview[k] != v
		UiKit.text(self, p + Vector2(w - (120 if changed else 20), 26), text, 26, UiKit.PAPER, 2)
		if changed:
			var up: bool = _preview[k] > v
			UiKit.text(self, p + Vector2(w - 20, 26), "> %d" % _preview[k], 26, UiKit.HEAL if up else UiKit.ALERT, 2)
	var y := pos.y + 4 + keys.size() * 38 + 8
	UiKit.bar(self, Vector2(pos.x - 50, y), Vector2(w, 8), _rolled.get(&"xp_share", 0.0), 0.0, UiKit.PAPER, Color(UiKit.INK, 0.9))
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
