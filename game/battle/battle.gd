extends Node3D
## The turn-based battle. BattleEngine decides what happens and returns events;
## this scene asks the player for commands and acts the events out.

signal _decided(events: Array[Dictionary])

const COMMAND_READY := {
	"attack": "ready_attack", "skill": "ready_skill", "shoot": "ready_shoot", "defend": "ready_defend",
	"item": "ready_item", "pass": "battle_idle", "escape": "battle_idle",
}
const PARTY_Z := 3.2
const ENEMY_Z := -3.2

var engine: BattleEngine
var request: EncounterRequest
var actors := {}
var camera: BattleCamera
var stage: BattleStage
var vfx: BattleVfx
var hud: Control
var menu: CommandMenu
var list: SkillList
var icons: TurnIcons
var strip: PartyStrip
var overlay: BattleOverlay
var results: ResultScreen
var finisher_overlay: FinisherOverlay

var _hero: BattleUnit
var _skill: BattleSkill
var _targets: Array[BattleUnit] = []
var _target_index := 0
var _targeting := false
var _from_list := false
var _skipping := false
var _playing := false
var _last_command := {}
var _last_skill := {}
var _snapshot := {}
var _defeat: DefeatScreen
var _cut_in: CutIn
var _notes: FieldNotes
var _cut_in_art := {}
## One cut-in a phase, so it stays a treat.
var _cut_in_ready := true
## Bosses already past their halfway flourish.
var _roused := {}


func _ready() -> void:
	request = Encounters.current
	if request == null:
		# Opened on its own, for a quick look at the battle.
		request = sample_request()
		Encounters.current = request
	_take_snapshot()
	_build_world()
	_build_hud()
	_begin()


static func sample_request() -> EncounterRequest:
	var r := EncounterRequest.new()
	r.opening = &"air_stun"
	r.character_id = GameState.leader_id()
	r.arena = &"kilowatt"
	var lv := GameState.party_level()
	return r.add_enemy(&"stray", lv).add_enemy(&"warden", lv).add_enemy(&"flicker", lv)


func _build_world() -> void:
	stage = BattleStage.new()
	add_child(stage)
	var biome := request.arena
	if Db.has_def(&"locations", biome):
		biome = Db.location(biome).biome
	stage.build(biome)
	vfx = BattleVfx.new()
	add_child(vfx)
	camera = BattleCamera.new()
	add_child(camera)
	camera.make_current()


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Control.new()
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(hud)
	overlay = BattleOverlay.new()
	overlay.camera = camera
	menu = CommandMenu.new()
	list = SkillList.new()
	icons = TurnIcons.new()
	strip = PartyStrip.new()
	finisher_overlay = FinisherOverlay.new()
	results = ResultScreen.new()
	_defeat = DefeatScreen.new()
	_cut_in = CutIn.new()
	_notes = FieldNotes.new()
	for c: Control in [overlay, strip, icons, menu, list, _notes, _cut_in, finisher_overlay, results, _defeat]:
		hud.add_child(c)
	menu.hovered.connect(_on_command_hovered)
	menu.chosen.connect(_on_command_chosen)
	list.hovered.connect(_on_skill_hovered)
	list.chosen.connect(_on_skill_chosen)
	list.cancelled.connect(_back_to_menu)
	_notes.shown.connect(_on_notes_shown)
	_notes.closed.connect(_on_notes_closed)
	get_viewport().size_changed.connect(_layout)
	_layout()
	menu.hide()


func _layout() -> void:
	UiKit.fit(hud)
	for c: Control in [overlay, _notes, _cut_in, finisher_overlay, results, _defeat]:
		c.size = hud.size
	strip.position = Vector2(hud.size.x - 24, hud.size.y - 128)
	icons.position = Vector2(hud.size.x - 70, 66)


func _begin() -> void:
	engine = BattleEngine.from_request(request)
	for a: BattleActor in actors.values():
		a.queue_free()
	actors.clear()
	_roused.clear()
	overlay.boss_status = {}
	_place(engine.party, PARTY_Z, 0.0, 2.1)
	_place(engine.enemies, ENEMY_Z, PI, 2.6)
	if engine.guest:
		_place_guest()
	strip.setup(engine.party, engine.guest)
	for u: BattleUnit in engine.company() + engine.enemies:
		_cut_in_art[u.def_id] = Assets.splash(u.def_id, &"cutin")
	Audio.play_bgm(_music())
	_run()


## A request that names its own track keeps it.
func _music() -> StringName:
	if request.bgm != &"battle":
		return request.bgm
	if request.is_boss:
		return &"boss"
	return &"battle_advantage" if request.opening == &"air_stun" else &"battle"


func _place(units: Array[BattleUnit], z: float, facing: float, gap: float) -> void:
	for i in units.size():
		var a := BattleActor.new()
		add_child(a)
		var x := (i - (units.size() - 1) * 0.5) * gap
		# A shallow arc keeps everyone visible from a low camera.
		a.setup(units[i], Vector3(x, 0, z + absf(x) * 0.18 * signf(z)), facing)
		actors[units[i].id] = a


## The guest keeps to the near end of the line, half a step back.
func _place_guest() -> void:
	var a := BattleActor.new()
	add_child(a)
	a.setup(engine.guest, Vector3(-(engine.party.size() * 0.5 + 0.35) * 2.1, 0, PARTY_Z + 1.0), 0.0)
	actors[engine.guest.id] = a


func actor(u: BattleUnit) -> BattleActor:
	return actors[u.id]


# --- Flow ---

func _run() -> void:
	_arrive()
	camera.cut(Vector3(5.5, 1.6, 7.5), Vector3(0, 1.2, -1), 48)
	_wide_shot()
	await get_tree().process_frame
	await _boss_intro()
	await _play(engine.start())
	while is_inside_tree() and engine.outcome == "":
		var u := engine.current()
		var events: Array[Dictionary]
		if u.is_party and u.ailment != &"confuse":
			_open_menu(u)
			events = await _decided
		else:
			strip.active_id = String(u.id) if u.is_party else ""
			await _wait(0.3)
			events = BattleAI.act(engine)
		if not is_inside_tree():
			return
		await _play(events)
	if is_inside_tree():
		await _conclude()


func _boss_intro() -> void:
	var boss := _boss()
	if boss == null or not boss.has_clip("intro"):
		return
	_playing = true
	_skipping = Settings.skip_animations()
	if not _skipping:
		var look := boss.home + Vector3.UP * boss.height * 0.6
		camera.cut(_back(look + Vector3(-2.2, -0.7, 3.4), look, boss.height), look, 44, 0.06)
		camera.shot(_back(look + Vector3(0.9, -0.9, 4.4), look, boss.height), look, 46, 1.6, -0.02)
		strip.hide()
		# The camera pulls back to where the heroes stand, so they wait out of sight.
		_show_company(false)
		overlay.action_title(boss.unit.name, boss.unit.color)
		boss.play("intro", _speed())
		await _wait(boss.clip_length("intro"))
		boss.rest()
		_show_company(true)
		strip.show()
		_wide_shot()
	_playing = false
	_skipping = Settings.skip_animations()


func _show_company(on: bool) -> void:
	for u in engine.company():
		actor(u).visible = on


func _boss() -> BattleActor:
	for u in engine.living(engine.enemies):
		if u.weight == &"boss":
			return actor(u)
	return null


## A boss rears up once when it drops under half health.
func _rouse_boss() -> void:
	var boss := _boss()
	if boss == null or _roused.has(boss.unit.id) or boss.unit.hp * 2 > boss.unit.max_hp:
		return
	_roused[boss.unit.id] = true
	if _skipping or boss.unit.airborne or not boss.has_clip("phase"):
		return
	var look := boss.home + Vector3.UP * boss.height * 0.6
	camera.shot(_back(look + Vector3(-1.4, -0.6, 4.2), look, boss.height), look, 46, 9.0, 0.05)
	Audio.play_sfx(&"peril")
	vfx.aura(boss, boss.unit.color)
	boss.play("phase", _speed())
	await _wait(boss.clip_length("phase"))
	vfx.aura_off()


## Moves a shot framed for a person far enough away to hold someone taller.
func _back(pos: Vector3, look: Vector3, tall: float) -> Vector3:
	var out := look + (pos - look) * clampf(tall / 2.4, 1.0, 1.6)
	out.y = maxf(out.y, 0.5)
	return out


func _tallest(list_of: Array[BattleActor]) -> float:
	return list_of.reduce(func(m: float, a: BattleActor) -> float: return maxf(m, a.height), 0.0)


## The field ends on a white flash, or red for an ambush; fade up from the same colour.
func _arrive() -> void:
	var flash := ColorRect.new()
	flash.color = UiKit.ALERT if request.opening == &"ambushed" else Color.WHITE
	flash.size = hud.size
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(flash)
	var t := flash.create_tween()
	t.tween_property(flash, "color:a", 0.0, 0.4)
	t.tween_callback(flash.queue_free)


## Waits in battle time. Skipping and the speed setting shorten it.
func _wait(seconds: float) -> void:
	var left := seconds
	while left > 0.0 and not _skipping and is_inside_tree():
		await get_tree().process_frame
		left -= get_process_delta_time() * Settings.animation_speed()


func _speed() -> float:
	return Settings.animation_speed()


func _unhandled_input(event: InputEvent) -> void:
	var used := true
	if results.handle(event) or _defeat.handle(event):
		pass
	elif _notes.handle(event):
		pass
	elif _choosing() and (event.is_action_pressed(&"battle_analyze") \
			or UiInput.clicked(event) and overlay.help_rect().has_point(UiInput.at(hud, event))):
		_open_notes()
	elif _targeting:
		used = _target_input(event)
	elif menu.active and menu.handle(event):
		pass
	elif list.active and list.handle(event):
		Audio.play_sfx(&"ui_move")
	elif _playing and event.is_action_pressed(&"skip_animation"):
		_skipping = true
	else:
		used = false
	if used:
		get_viewport().set_input_as_handled()


# --- Field notes ---

func _choosing() -> bool:
	return _targeting or menu.active or list.active


func _open_notes() -> void:
	Audio.play_sfx(&"ui_open")
	menu.hide()
	list.hide()
	overlay.set_targets([])
	strip.hide()
	overlay.hint = ""
	vfx.aura_off()
	_notes.open(engine, _targets[_target_index] if _targeting else null)


func _on_notes_shown(u: BattleUnit) -> void:
	_show_only(null)
	for other: BattleActor in actors.values():
		if other.unit.is_party != u.is_party and other.unit.is_party:
			other.hide()
	var a := actor(u)
	var out := -signf(a.home.z)
	var look := a.center()
	# Stand the subject in the left third, clear of the sheet.
	camera.shot(_back(look + Vector3(0.9 * out, 0.1, 3.9 * out), look, a.height) + Vector3(1.3 * out, 0, 0), look + Vector3(1.3 * out * clampf(a.height / 2.4, 1.0, 1.6), 0, 0), 46, 8.0)


func _on_notes_closed() -> void:
	Audio.play_sfx(&"ui_close")
	strip.show()
	_show_only(_hero)
	if _targeting:
		_show_target()
	elif list.active:
		list.resume()
	else:
		menu.resume()


# --- Choosing a command ---

func _open_menu(u: BattleUnit) -> void:
	_hero = u
	_skipping = false
	strip.active_id = String(u.id)
	overlay.hint = ""
	menu.open(u.color, {
		"skill": u.skills.is_empty(), "shoot": u.ammo <= 0,
		"item": _battle_items().is_empty(), "escape": not engine.can_escape(),
	}, {"shoot": "%d/%d" % [u.ammo, BattleUnit.MAX_AMMO]}, _last_command.get(u.id, 0))
	_command_shot()


func _process(delta: float) -> void:
	overlay.help = _choosing() and not _notes.active
	overlay.quiet = _notes.active or results.visible or finisher_overlay.visible
	if _hero and (menu.visible or list.visible):
		# The commands hang beside the hero and follow the camera.
		var a := actor(_hero)
		var chest := a.global_position + Vector3.UP * 1.45
		if not camera.is_position_behind(chest):
			var p := camera.unproject_position(chest) / hud.scale + Vector2(150, -170)
			p = p.clamp(Vector2(430, 150), Vector2(hud.size.x - 720, hud.size.y - 640))
			menu.position = UiKit.damp2(menu.position, p, 12.0, UiKit.real(delta))
			list.position = menu.position + Vector2(20, 10)


func _command_shot() -> void:
	_show_only(_hero)
	_frame_hero(Vector3.ZERO, 7.0)


## Hero on the left, commands beside them, foes clear of the commands on the right.
## The camera swings further round for the wider skill list.
func _frame_hero(nudge: Vector3, rate: float) -> void:
	var foes := engine.living(engine.enemies)
	var middle := Vector3(0, 0, ENEMY_Z)
	if not foes.is_empty():
		middle = Vector3.ZERO
		for f in foes:
			middle += actor(f).home / foes.size()
	var home := actor(_hero).home
	var ahead := (middle - home).normalized()
	var swing := deg_to_rad(50.0 + (6.0 if foes.size() > 1 else 0.0) + (10.0 if list.active else 0.0))
	var eye := home - ahead.rotated(Vector3.UP, swing) * 3.7 + Vector3.UP * 1.75
	# Turn from the hero until they stand near the left edge.
	var to_hero := Vector3(home.x - eye.x, 0, home.z - eye.z).normalized()
	var look := eye + to_hero.rotated(Vector3.UP, -deg_to_rad(25.0)) * 6.0
	look.y = _eye_line()
	camera.shot(eye + nudge, look, 46, rate, nudge.x * 0.05, 0.06)


## Look a little higher while the foes hang in the air.
func _eye_line() -> float:
	return 1.15 + (0.45 if engine.living(engine.enemies).any(func(e: BattleUnit) -> bool: return e.airborne) else 0.0)


## Clears allies out of the way of the over-the-shoulder shots.
func _show_only(hero: BattleUnit) -> void:
	for u in engine.party:
		actor(u).visible = hero == null or u == hero


func _on_command_hovered(command: String) -> void:
	var a := actor(_hero)
	a.ready_up(COMMAND_READY[command])
	Audio.play_sfx(&"ui_stance", 0.8)
	# Each option leans the camera a little, so moving the cursor moves the scene.
	var nudge: Vector3 = {
		"attack": Vector3(0.0, -0.25, -0.35), "skill": Vector3(0.3, 0.2, 0.1),
		"shoot": Vector3(0.45, -0.05, -0.5), "defend": Vector3(-0.1, -0.35, 0.25),
	}.get(command, Vector3.ZERO)
	_frame_hero(nudge, 8.0)
	overlay.hint = {
		"attack": "Strike with your %s." % _hero.weapon_type, "skill": "Use a learned skill.",
		"shoot": BattleSkill.basic_shoot().description, "defend": "Halve damage, hide your weakness and recover a little MP.",
		"item": "Use something from the bag.", "pass": "Hand the turn on for half an icon.",
		"escape": "Try to get away." if engine.can_escape() else "There is no way out of this one.",
	}[command]
	if command in ["attack", "skill", "shoot", "defend", "item"]:
		vfx.aura(a, _hero.color)
	else:
		vfx.aura_off()


func _on_command_chosen(command: String) -> void:
	_last_command[_hero.id] = menu.index if menu.index < CommandMenu.MAIN.size() else 0
	_from_list = false
	match command:
		"attack":
			menu.close()
			_pick_target(BattleSkill.basic_attack(_hero))
		"shoot":
			menu.close()
			_pick_target(BattleSkill.basic_shoot())
		"skill":
			menu.close()
			_open_list(_hero.skills, "SKILL")
		"item":
			menu.close()
			_open_list(_battle_items(), "ITEM")
		"defend":
			_commit(engine.guard(_hero))
		"pass":
			_commit(engine.pass_turn(_hero))
		"escape":
			_commit(engine.escape(_hero))


func _open_list(options: Array[BattleSkill], title: String) -> void:
	_from_list = true
	var react := {}
	var counts := {}
	for s in options:
		react[s.id] = _best_known_reaction(s)
		if s.item:
			counts[s.id] = GameState.item_count(s.id)
	list.open(_hero, options, react, title, counts, _last_skill.get([_hero.id, title], 0))


func _battle_items() -> Array[BattleSkill]:
	var out: Array[BattleSkill] = []
	for id: StringName in GameState.owned(&"items"):
		if Db.item(id).kind == &"consumable":
			out.append(BattleSkill.from_item(Db.item(id)))
	return out


## The most useful thing already known about a skill against the living foes.
func _best_known_reaction(s: BattleSkill) -> String:
	if s.kind != &"attack":
		return ""
	var seen := engine.living(engine.enemies).map(func(e: BattleUnit) -> String: return engine.known_affinity(_hero, e, s))
	for want: String in ["weak", "normal", "unknown", "resist", "null", "drain", "repel"]:
		if want in seen:
			return want
	return ""


func _on_skill_hovered(s: BattleSkill) -> void:
	var a := actor(_hero)
	a.ready_up("ready_item" if s.item else ("ready_attack" if s.is_melee() else "ready_skill"))
	vfx.aura(a, UiKit.element_color(s, _hero.color))
	overlay.hint = s.description
	_frame_hero(Vector3.ZERO, 8.0)


func _on_skill_chosen(s: BattleSkill) -> void:
	_last_skill[[_hero.id, list.title]] = list.index
	list.close()
	_pick_target(s)


func _back_to_menu() -> void:
	overlay.set_targets([])
	strip.target_ids = []
	menu.resume()
	_command_shot()


func _pick_target(s: BattleSkill) -> void:
	_skill = s
	_targets = engine.valid_targets(_hero, s)
	if _targets.is_empty():
		_cancel_target()
		return
	if s.target == &"self":
		_use(_hero)
		return
	_targets.sort_custom(func(p: BattleUnit, q: BattleUnit) -> bool: return actor(p).home.x < actor(q).home.x)
	_target_index = 0
	# Start on the foe already known to be weak to this.
	var best := 99
	for i in _targets.size():
		var rank := ["weak", "normal", "unknown", "", "resist", "null", "drain", "repel"].find(engine.known_affinity(_hero, _targets[i], s))
		if rank < best:
			best = rank
			_target_index = i
	if not s.targets_enemies():
		_target_index = maxi(0, _targets.find(_hero))
	_targeting = true
	actor(_hero).ready_up("ready_shoot" if s.category == &"shoot" else ("ready_attack" if s.is_melee() else "ready_skill"))
	_show_target()


func _show_target() -> void:
	var chosen := _targets.duplicate()
	if not _skill.is_multi():
		chosen = [_targets[_target_index]]
	var entries: Array[Dictionary] = []
	for t in chosen:
		entries.append({"unit": t, "node": actor(t).visual, "height": actor(t).height, "accent": _hero.color,
			"affinity": engine.known_affinity(_hero, t, _skill)})
	overlay.set_targets(entries)
	strip.target_ids = chosen.map(func(t: BattleUnit) -> String: return String(t.id))
	var focus := Vector3.ZERO
	for t in chosen:
		focus += actor(t).center() / chosen.size()
	var me := actor(_hero).home
	if _skill.targets_enemies():
		if _skill.is_multi():
			camera.shot(me + Vector3(1.2, 1.9, 2.6), focus, 50, 8.0)
		else:
			# The hero would stand right in front of the lens when it backs off.
			actor(_hero).hide()
			var look := focus + Vector3(0.5, -0.1, 0)
			camera.shot(_back(Vector3(lerpf(me.x, focus.x, 0.55) + 1.5, 1.7, 1.9), look, actor(chosen[0]).height), look, 42, 8.0)
	else:
		_show_only(null)
		camera.shot(Vector3(focus.x * 0.5 + 1.0, 1.6, -2.2), Vector3(focus.x * 0.7, 1.0, PARTY_Z), 48, 8.0)


func _target_input(event: InputEvent) -> bool:
	if UiInput.pressed(event, "left") or UiInput.pressed(event, "right"):
		# Facing the party the camera is turned round, so left and right swap.
		var step := 1 if UiInput.pressed(event, "right") else -1
		if not _skill.targets_enemies():
			step = -step
		_target_index = wrapi(_target_index + step, 0, _targets.size())
		Audio.play_sfx(&"ui_move")
		_show_target()
	elif UiInput.pressed(event, "confirm", false):
		_use(_targets[_target_index])
	elif event is InputEventMouseMotion or UiInput.clicked(event):
		var i := _target_at(UiInput.at(hud, event))
		if i < 0:
			return false
		if i != _target_index and not _skill.is_multi():
			_target_index = i
			Audio.play_sfx(&"ui_move")
			_show_target()
		if UiInput.clicked(event):
			_use(_targets[i])
	elif UiInput.pressed(event, "cancel", false) or UiInput.clicked(event, MOUSE_BUTTON_RIGHT):
		Audio.play_sfx(&"ui_cancel")
		_cancel_target()
	else:
		return false
	return true


## The target under the mouse, or -1. Where figures overlap, the closest one wins.
func _target_at(p: Vector2) -> int:
	var best := -1
	var nearest := 1.0
	for i in _targets.size():
		var a := actor(_targets[i])
		var mid := a.center()
		if camera.is_position_behind(mid):
			continue
		var c := camera.unproject_position(mid) / hud.scale
		var tall := c.distance_to(camera.unproject_position(mid + Vector3.UP * a.height * 0.5) / hud.scale)
		var off := ((p - c) / Vector2(tall * 0.7, tall * 1.15)).length()
		if off < nearest:
			nearest = off
			best = i
	return best


func _cancel_target() -> void:
	_targeting = false
	_show_only(_hero)
	overlay.set_targets([])
	strip.target_ids = []
	if _from_list:
		list.resume()
		_command_shot()
	else:
		_back_to_menu()


func _use(target: BattleUnit) -> void:
	_targeting = false
	_commit(engine.use(_hero, _skill, target))


func _commit(events: Array[Dictionary]) -> void:
	if events.is_empty():
		return
	Audio.play_sfx(&"ui_confirm")
	menu.close()
	list.close()
	overlay.set_targets([])
	overlay.hint = ""
	strip.target_ids = []
	vfx.aura_off()
	_show_only(null)
	_decided.emit(events)


# --- Acting the events out ---

func _play(events: Array[Dictionary]) -> void:
	_playing = true
	_skipping = Settings.skip_animations()
	var i := 0
	while i < events.size() and is_inside_tree():
		var e := events[i]
		i += 1
		match e.type:
			"action", "opening_strike":
				var group: Array[Dictionary] = []
				while i < events.size() and events[i].type not in ["icons", "phase", "battle_end"]:
					group.append(events[i])
					i += 1
				if e.type == "action":
					await _play_action(e, group)
				else:
					await _play_opening(e, group)
				_skipping = Settings.skip_animations()
			"battle_start":
				if e.opening == &"ambushed":
					Audio.play_sfx(&"ambushed")
					overlay.callout("AMBUSHED", UiKit.ALERT)
					await _wait(0.9)
				elif e.opening == &"neutral":
					await _wait(0.7)
			"phase":
				icons.begin(not e.party, UiKit.PAPER)
				_cut_in_ready = true
				Audio.play_sfx(&"turn_start" if e.party else &"enemy_turn")
				_wide_shot(e.party)
				_rest_all()
				if not e.party:
					strip.active_id = ""
				await _wait(0.35)
			"icons":
				icons.set_icons(e.full, e.half, e.reason)
				if e.reason in ["null", "miss", "drain", "repel", "lost"]:
					Audio.play_sfx(&"press_turn_lost")
				elif e.reason in ["weak", "crit"]:
					Audio.play_sfx(&"press_turn_gain")
				await _wait(0.12)
			"turn":
				icons.color = e.user.color if e.user.is_party else UiKit.ALERT
			"guard":
				actor(e.user).play("guard_battle")
				strip.set_mp(e.user, e.user_mp)
				vfx.lift(actor(e.user), e.user.color)
				Audio.play_sfx(&"guard")
				await _wait(0.3)
			"pass":
				actor(e.user).rest()
			"cannot_act":
				overlay.number(actor(e.user).center() + Vector3.UP * 0.8, String(e.reason).to_upper(), UiKit.AILMENT_COLORS.get(String(e.reason), UiKit.PAPER))
				await _wait(0.45)
			"escape":
				await _play_escape(e.success)
			"battle_end":
				pass
			"gimmick":
				_show_result(e)
				await _wait(0.7 if e.text != "" else 0.0)
			_:
				_show_result(e)
				await _wait(0.3)
	_playing = false


func _play_action(e: Dictionary, group: Array[Dictionary]) -> void:
	var user: BattleUnit = e.user
	var skill: BattleSkill = e.skill
	var me := actor(user)
	var goals: Array[BattleActor] = []
	for t: BattleUnit in e.targets:
		goals.append(actor(t))
	if user.is_party:
		strip.active_id = String(user.id)
		strip.set_hp(user, e.user_hp)
		strip.set_mp(user, e.user_mp)
	var tint := UiKit.element_color(skill, user.color)
	if skill.category != &"attack":
		overlay.action_title(skill.name, tint)
	var waves := _waves(group)
	var clip := String(skill.anim)
	await _maybe_cut_in(user, group)
	if skill.is_melee():
		await _melee(me, goals, skill, clip, waves, tint)
	else:
		await _ranged(me, goals, skill, clip, waves, tint)
	_callout_for(group)
	await _wait(0.28)
	await _rouse_boss()
	_rest_all()


## Eyes across the screen when the blow is about to find a weakness or go critical.
func _maybe_cut_in(user: BattleUnit, group: Array[Dictionary]) -> void:
	var art: Texture2D = _cut_in_art.get(user.def_id)
	if art == null or _skipping or not _cut_in_ready or not group.any(func(e: Dictionary) -> bool:
			return e.type == "damage" and (e.crit or e.affinity == "weak") and e.target.is_party != user.is_party):
		return
	_cut_in_ready = false
	actor(user).ready_up("ready_attack")
	_cut_in.open(art, user.color)
	Audio.play_sfx(&"cutin")
	await _wait(CutIn.LENGTH - 0.08)
	if _skipping:
		_cut_in.hide()


## Results grouped by hit number, so a three-hit skill lands three times.
func _waves(group: Array[Dictionary]) -> Array:
	var waves := [[]]
	var order := {}
	var wave := 0
	for e in group:
		if e.has("hit"):
			if not order.has(e.hit):
				order[e.hit] = order.size()
			wave = order[e.hit]
		while waves.size() <= wave:
			waves.append([])
		waves[wave].append(e)
	return waves


func _melee(me: BattleActor, goals: Array[BattleActor], skill: BattleSkill, clip: String, waves: Array, tint: Color) -> void:
	var spot := Vector3.ZERO
	for g in goals:
		spot += g.home / goals.size()
	var toward := signf(me.home.z - spot.z)
	# Airborne foes are met in the air.
	var up := goals.reduce(func(m: float, g: BattleActor) -> float: return maxf(m, g.lift()), 0.0) as float
	var stand := Vector3(spot.x + 0.25 * toward, up, spot.z + toward * ((1.7 if goals.size() == 1 else 2.6) + maxf(0.0, _tallest(goals) - 2.4) * 0.3))
	var tall := maxf(_tallest(goals), me.height)
	var side := 1.0 if spot.x <= me.home.x else -1.0
	if not _skipping:
		var look := (stand + spot + Vector3.UP * up) * 0.5 + Vector3.UP * maxf(1.1, tall * 0.48)
		camera.shot(_back(stand + Vector3(side * 3.6, 1.5, toward * 2.3), look, tall), look, 46, 9.0, side * 0.05)
		# Run in, or leap when the target hangs in the air.
		me.play("jump" if up > 0.0 and me.has_clip("jump") else "run", _speed() * 1.3)
		me.move_to(stand, 0.3 / _speed(), Tween.EASE_IN_OUT, 0.25 if up > 0.0 else 0.0)
		await _wait(0.27)
	for w in waves.size():
		if not _skipping:
			var blow := me.string_clip(clip, w, waves.size())
			var pace := 1.0 if w == 0 else 1.35
			me.play(blow, _speed() * pace)
			await _wait(me.contact_time(blow) / pace)
			Audio.play_sfx(StringName("swing_%s_%s" % [me.unit.weapon_type if me.unit.weapon_type in Rules.WEAPON_TYPES else &"gauntlet", "light" if w < waves.size() - 1 else "heavy"]))
			for g in goals:
				vfx.slash(g.center(), tint, 0.7 + 0.25 * g.height / 1.8)
		await _show_wave(waves[w])
		await _wait(0.16)
	await _wait(0.2)
	if not _skipping and me.has_clip("dodge_b") and me.unit.alive():
		me.play("dodge_b", _speed())
	me.move_to(me.home, 0.0 if _skipping else 0.32 / _speed(), Tween.EASE_OUT, 0.35)


func _ranged(me: BattleActor, goals: Array[BattleActor], skill: BattleSkill, clip: String, waves: Array, tint: Color) -> void:
	var focus := Vector3.ZERO
	for g in goals:
		focus += g.center() / goals.size()
	var toward := signf(me.home.z - focus.z)
	if me in goals or signf(me.home.z) == signf(focus.z):
		toward = -signf(me.home.z)
	if not _skipping:
		if skill.category != &"shoot":
			# Close on the caster first, then follow the spell across.
			var look := me.home + Vector3.UP * maxf(1.25, me.height * 0.62)
			camera.shot(_back(look + Vector3(1.3, -0.05, -toward * 2.9), look, me.height), look, 42, 11.0, 0.06)
			vfx.aura(me, tint)
			Audio.play_sfx(&"cast")
			me.play("ready_skill", _speed())
			await _wait(0.34)
		me.play(clip, _speed())
		await _wait(me.contact_time(clip) * (0.9 if skill.category != &"shoot" else 1.0))
		vfx.aura_off()
		var span := 4.4 if goals.size() == 1 else 6.4
		camera.shot(_back(Vector3(focus.x * 0.6 + 1.4, 1.5, focus.z + toward * span), focus, _tallest(goals)), focus, 46, 14.0, -0.03)
	for w in waves.size():
		if not _skipping:
			if skill.category == &"shoot":
				if w > 0:
					me.play(clip, _speed())
					await _wait(0.06)
				Audio.play_sfx(&"shoot", 1.0, 0.06)
				vfx.shot(me.center(), focus, tint)
			elif skill.kind == &"attack":
				Audio.play_sfx(skill.element)
				for g in goals:
					vfx.element(String(skill.element) if skill.element != &"almighty" else "light", g, tint)
				await _wait(0.16)
		await _show_wave(waves[w])
		await _wait(0.13 if skill.category == &"shoot" else 0.3)
	await _wait(0.2)


## Blows on several targets land a beat apart, like a sweep across the line.
func _show_wave(wave: Array) -> void:
	var last: BattleUnit = null
	for r: Dictionary in wave:
		var t: BattleUnit = r.get("target")
		if last != null and t != null and t != last:
			await _wait(0.05)
		if t != null:
			last = t
		_show_result(r)


func _show_result(e: Dictionary) -> void:
	var t: BattleUnit = e.get("target")
	if t == null:
		return
	var a := actor(t)
	var at := a.center()
	if e.has("hp") and t.is_party:
		strip.set_hp(t, e.hp)
	match e.type:
		"damage":
			var weak: bool = e.affinity == "weak"
			var tag: String = "CRITICAL" if e.crit else UiKit.AFFINITY_TEXT.get(e.affinity, "")
			overlay.number(at, str(e.amount), UiKit.ALERT if t.is_party or weak or e.crit else UiKit.PAPER, weak or e.crit, tag)
			a.hurt(Vector3(0, 0, signf(a.home.z)), 1.5 if weak or e.crit else 1.0, Color.WHITE)
			if not _skipping or weak or e.crit:
				Feedback.impact(&"weakness" if weak else (&"heavy_hit" if e.crit else &"light_hit"))
			Audio.play_sfx(&"heavy_hit" if weak or e.crit else &"hit", 1.0, 0.08)
			if e.affinity in ["weak", "resist"]:
				Audio.play_sfx(StringName(e.affinity))
			elif e.crit:
				Audio.play_sfx(&"critical")
		"down":
			if t.is_party:
				a.play("down")
				Audio.play_sfx(&"hero_down")
			else:
				a.vanish()
				vfx.burst(at, t.color, 30, 9.0)
				if engine.outcome == "":
					Feedback.impact(&"heavy_hit")
				Audio.play_sfx(&"kill")
		"miss":
			overlay.number(at, "MISS", UiKit.ASH)
			a.evade()
			Audio.play_sfx(&"miss")
		"null", "repel":
			overlay.number(at, e.type.to_upper(), UiKit.PAPER, true)
			vfx.burst(at, UiKit.PAPER, 14, 5.0)
			Audio.play_sfx(&"nullify" if e.type == "null" else &"repel")
		"drain", "heal":
			overlay.number(at, "+%d" % e.amount, UiKit.HEAL, false, "DRAIN" if e.type == "drain" else "")
			vfx.lift(a, UiKit.HEAL)
			Audio.play_sfx(&"drain" if e.type == "drain" else &"heal")
		"mp":
			strip.set_mp(t, e.mp)
			overlay.number(at, "+%d MP" % e.amount, t.color)
			vfx.lift(a, t.color)
		"revive":
			overlay.number(at, "+%d" % e.amount, UiKit.HEAL, true)
			vfx.lift(a, UiKit.HEAL)
			a.play("revive")
			Audio.play_sfx(&"revive")
		"buff":
			var up: bool = e.amount > 0
			if e.amount == 0:
				overlay.number(at, "MAX" if e.stage > 0 else "MIN", UiKit.ASH)
			else:
				overlay.number(at, "%s %s" % [String(e.stat).to_upper(), "UP" if up else "DOWN"], UiKit.HEAL if up else UiKit.ALERT)
				vfx.lift(a, UiKit.HEAL if up else UiKit.ALERT, up)
				Audio.play_sfx(&"buff" if up else &"debuff")
		"ailment":
			Audio.play_sfx(&"ailment")
			overlay.number(at + Vector3.UP * 0.4, String(e.ailment).to_upper(), UiKit.AILMENT_COLORS.get(String(e.ailment), UiKit.PAPER))
		"ailment_tick":
			overlay.number(at, str(e.amount), UiKit.AILMENT_COLORS.get(String(e.ailment), UiKit.PAPER))
		"recover":
			a.rest()
		"gimmick":
			overlay.boss_status = e.status
			if e.text != "":
				overlay.callout(e.text, UiKit.HEAL if e.good else UiKit.ALERT)
				vfx.lift(a, UiKit.HEAL if e.good else UiKit.ALERT, not e.good)
				Audio.play_sfx(&"stun" if e.good else &"peril")
		"note":
			overlay.note(e.text)
			Audio.play_sfx(&"quest_update")


func _callout_for(group: Array[Dictionary]) -> void:
	if group.any(func(e: Dictionary) -> bool: return e.type == "damage" and e.affinity == "weak" and not e.target.is_party):
		overlay.callout("WEAK", UiKit.ALERT)
	elif group.any(func(e: Dictionary) -> bool: return e.type == "damage" and e.crit and not e.target.is_party):
		overlay.callout("CRITICAL", engine.last_actor.color if engine.last_actor else UiKit.PAPER)


## The stun from the field carries over: a charge on the ground, a dive from above in the air.
func _play_opening(e: Dictionary, group: Array[Dictionary]) -> void:
	var me := actor(e.user)
	var tint: Color = e.user.color
	strip.active_id = String(e.user.id)
	_rest_all()
	var middle := Vector3(0, 0, ENEMY_Z)
	if not _skipping:
		if e.air:
			camera.cut(Vector3(3.4, 0.5, 1.6), Vector3(0, 2.6, ENEMY_Z), 56, 0.12)
			me.position = Vector3(0, 1.5, 0.8)
			me.play("airborne")
			await _wait(0.32)
			me.play("ready_attack", _speed())
			me.move_to(Vector3(0, 6.2, ENEMY_Z + 1.2), 0.34 / _speed())
			camera.shot(Vector3(2.4, 5.4, 1.8), Vector3(0, 4.6, ENEMY_Z), 50, 9.0, -0.14)
			await _wait(0.5)
			overlay.action_title("Skyfall", tint)
			me.play("finisher", _speed())
			camera.shot(Vector3(3.2, 1.0, 1.9), Vector3(0, 1.5, ENEMY_Z), 54, 16.0, 0.08)
			me.move_to(Vector3(0, 0, ENEMY_Z + 1.3), 0.16 / _speed(), Tween.EASE_IN)
			await _wait(0.16)
		else:
			camera.cut(Vector3(-3.2, 0.9, 3.6), Vector3(0, 1.2, ENEMY_Z), 54, -0.08)
			me.play("ready_attack", _speed())
			await _wait(0.34)
			overlay.action_title("Breakthrough", tint)
			me.play("attack", _speed() * 0.9)
			me.move_to(middle + Vector3(0, 0, 1.4), 0.2 / _speed(), Tween.EASE_IN)
			await _wait(0.2)
		for u: BattleUnit in e.targets:
			vfx.slash(actor(u).center(), tint, 1.5)
		vfx.burst(middle + Vector3.UP * 0.4, tint, 46, 12.0)
	await _show_wave(group)
	Feedback.impact(&"deathblow" if e.air else &"stun")
	overlay.callout("AIR BREAK" if e.air else "BREAK", tint)
	await _wait(0.75)
	me.move_to(me.home, 0.0 if _skipping else 0.36 / _speed())
	_rest_all()
	await _wait(0.2)


func _play_escape(success: bool) -> void:
	if not success:
		overlay.callout("NO WAY OUT", UiKit.ALERT)
		await _wait(0.8)
		return
	overlay.callout("AWAY", UiKit.PAPER)
	for u in engine.company():
		var a := actor(u)
		a.rotation.y = PI
		a.play("walk", 2.0)
		a.move_to(a.home + Vector3(0, 0, 7), 0.9 / _speed(), Tween.EASE_IN)
	await _wait(0.8)


func _rest_all() -> void:
	for a: BattleActor in actors.values():
		if a.unit.alive() or a.unit.is_party:
			a.rest()


func _wide_shot(from_party := true) -> void:
	if from_party:
		camera.shot(Vector3(3.6, 2.5, 7.6), Vector3(0, 0.9, -0.8), 48, 5.0, 0.0, 0.2)
	else:
		var boss := _boss()
		if boss and boss.height > 2.5:
			camera.shot(Vector3(-5.6, 1.9, -8.6), Vector3(0.2, 1.7, 0.6), 50, 5.0, 0.0, 0.2)
		else:
			camera.shot(Vector3(-4.6, 2.2, -5.9), Vector3(0.4, 0.9, 1.2), 50, 5.0, 0.0, 0.2)


# --- Endings ---

func _conclude() -> void:
	var result := EncounterResult.make(StringName(engine.outcome),
		engine.last_actor.id if engine.last_actor else &"", engine.finisher == "party")
	match engine.outcome:
		"victory":
			await _wait(0.25)
			await _finish_pose(result)
		"defeat":
			Audio.play_bgm(&"game_over")
			_defeat.open()
			if await _defeat.chosen == "retry":
				_restore_snapshot()
				_begin()
				return
	if is_inside_tree():
		Encounters.finish(result)


func _finish_pose(result: EncounterResult) -> void:
	var last: BattleUnit = engine.last_actor if engine.last_actor and engine.last_actor.is_party else engine.living(engine.party)[0]
	result.finisher_id = last.id
	Encounters.grant(result)
	Feedback.impact(&"finisher")
	Audio.play_sfx(&"finisher_party" if result.party_finish else &"finisher")
	Audio.play_bgm(&"victory", 0.1)
	strip.hide()
	icons.hide()
	menu.hide()
	list.hide()
	vfx.aura_off()
	stage.hide()
	var backdrop := _backdrop(last.color)
	var names: Array[Dictionary] = []
	var art: Texture2D
	if result.party_finish:
		_party_walk(last)
	else:
		art = Assets.splash(last.id, &"splash")
		_solo_pose(last, art != null)
	await get_tree().process_frame
	await get_tree().process_frame
	if result.party_finish:
		for u in engine.company():
			names.append({"name": u.name, "color": u.color, "node": actor(u)})
	finisher_overlay.camera = camera
	finisher_overlay.open(last.color, "TOGETHER" if result.party_finish else last.name.to_upper(), names, art)
	create_tween().tween_method(func(v: float) -> void: backdrop.set_shader_parameter("reveal", v), 0.0, 1.0, 0.5) \
		.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	_playing = true
	_skipping = Settings.skip_animations()
	await _wait(2.6 if result.party_finish else 1.9)
	_playing = false
	create_tween().tween_property(finisher_overlay, "compact", 1.0, 0.3)
	# Make room for the results: everyone shifts to the right of the frame.
	camera.shot(Vector3(-1.3 if result.party_finish else -1.9, 0.95, 5.2 if result.party_finish else 3.2), Vector3(-1.3 if result.party_finish else -0.9, 1.15, 0), 42, 5.0)
	results.open(result, last.color)
	await results.done


## Everyone walks out of the fight together in slow motion, finisher in front.
func _party_walk(last: BattleUnit) -> void:
	var line := engine.company().filter(func(u: BattleUnit) -> bool: return u != last)
	var slots := [Vector3(-1.1, 0, -0.7), Vector3(1.15, 0, -0.7), Vector3(2.25, 0, -1.3), Vector3(-2.1, 0, -1.3)]
	for a: BattleActor in actors.values():
		a.visible = a.unit.is_party and a.unit.alive()
	_walk_on(actor(last), Vector3.ZERO)
	for i in line.size():
		_walk_on(actor(line[i]), slots[i])
	# Framed from the knees up, centred on however many are still standing.
	var mid := 0.5 if line.size() >= 2 else 0.0
	camera.cut(Vector3(mid + 0.35, 0.8, 3.3), Vector3(mid, 1.0, 0), 40, 0.02, 0.05)
	camera.shot(Vector3(mid - 0.1, 0.95, 2.9), Vector3(mid - 0.1, 1.1, 0), 40, 1.2)
	_finisher_light()


func _walk_on(a: BattleActor, spot: Vector3) -> void:
	a.rotation.y = PI
	a.position = spot + Vector3(0, 0, -1.6)
	a.play("walk_slow", 0.6)
	a.create_tween().tween_property(a, "position", spot, 3.4)


func _solo_pose(last: BattleUnit, has_art: bool) -> void:
	for a: BattleActor in actors.values():
		a.visible = a.unit == last and not has_art
	var a := actor(last)
	a.position = Vector3(0.75, 0, 0)
	a.rotation.y = PI - 0.35
	a.play("victory", 0.7)
	camera.cut(Vector3(-0.1, 0.7, 3.3), Vector3(0.1, 1.2, 0), 46, 0.1)
	camera.shot(Vector3(-0.3, 1.0, 2.9), Vector3(0.05, 1.2, 0), 44, 1.2, 0.05)
	_finisher_light()


func _finisher_light() -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-30, 205 - 180, 0)
	light.light_energy = 1.2
	add_child(light)


func _backdrop(color: Color) -> ShaderMaterial:
	var quad := MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2(72, 40)
	quad.mesh = mesh
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://game/battle/shaders/backdrop.gdshader")
	mat.set_shader_parameter("accent", color)
	mat.set_shader_parameter("aspect", mesh.size.x / mesh.size.y)
	quad.material_override = mat
	quad.position = Vector3(0, 0, -40)
	camera.add_child(quad)
	return mat


# --- Retry ---

func _take_snapshot() -> void:
	_snapshot = {"bag": GameState.inventory.duplicate(), "vitals": {}}
	for m in GameState.active_members():
		_snapshot.vitals[m.id] = [m.hp, m.mp]


func _restore_snapshot() -> void:
	for id: StringName in _snapshot.bag:
		GameState.set_item_count(id, _snapshot.bag[id])
	for id: StringName in _snapshot.vitals:
		GameState.member(id).hp = _snapshot.vitals[id][0]
		GameState.member(id).mp = _snapshot.vitals[id][1]
