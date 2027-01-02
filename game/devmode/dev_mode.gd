extends CanvasLayer
## Developer mode. F1 (or the key left of 1) opens a panel that changes the
## party, abilities, items, story progress and game data while playing.

signal toggled(open: bool)
signal cheats_changed

const OVERRIDES := "user://dev_overrides.json"

var god_mode := false          ## party takes no damage
var one_hit_stun := false      ## any field hit empties enemy stamina
var free_skills := false       ## skills cost nothing
var infinite_stamina := false  ## guard and dodge are free

var overrides_path := OVERRIDES
## title -> Resource whose exported numbers and switches the Tuning tab edits live
var tuning: Dictionary = {}
var _panel: DevPanel
var _was_paused := false
var _mouse_mode := Input.MOUSE_MODE_VISIBLE
var _overrides: Dictionary = {}   ## "table/id/property" -> value
var _originals: Dictionary = {}


func _ready() -> void:
	layer = 100
	process_mode = PROCESS_MODE_ALWAYS


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"dev_mode") or (is_open() and event.is_action_pressed(&"ui_cancel")):
		toggle()
		get_viewport().set_input_as_handled()


func is_open() -> bool:
	return _panel != null


func toggle() -> void:
	if SceneRouter.travelling:
		return
	if is_open():
		_panel.queue_free()
		_panel = null
		get_tree().paused = _was_paused
		Input.mouse_mode = _mouse_mode
	else:
		_was_paused = get_tree().paused
		_mouse_mode = Input.mouse_mode
		get_tree().paused = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_panel = DevPanel.new()
		add_child(_panel)
	toggled.emit(is_open())


## Shows a Resource's exported values in the Tuning tab.
func register_tuning(title: String, resource: Resource) -> void:
	tuning[title] = resource


func set_cheat(cheat: StringName, on: bool) -> void:
	set(cheat, on)
	cheats_changed.emit()


# --- Progression ---

func set_party_level(level: int) -> void:
	for m: PartyMember in GameState.members.values():
		m.set_level(level)
	Events.party_changed.emit()


func jump_to_chapter(number: int, match_level := true) -> void:
	var def := Db.chapter(number)
	# Going back undoes later story progress, so scenes, bosses and cities are fresh again.
	GameState.unlocked_locations.clear()
	GameState.flags.clear()
	GameState.set_guest(&"")
	GameState.set_chapter(number)
	for i in range(1, number + 1):
		for f: StringName in Db.chapter(i).flags:
			GameState.set_flag(f, Db.chapter(i).flags[f])
	GameState.sync_party()
	if match_level:
		set_party_level(def.recommended_level)


## Puts any hero in the party, whatever the story says. A full party gives up its last place.
func add_to_party(id: StringName, lead := false) -> void:
	if id not in GameState.active:
		GameState.catch_up(GameState.member(id))
	GameState.set_flag(StringName("dev_" + id))
	if GameState.guest == id:
		GameState.set_guest(&"")
	var next := GameState.active.duplicate()
	if id not in next:
		if next.size() >= Rules.PARTY_SIZE:
			next.pop_back()
		next.append(id)
	if lead:
		next.erase(id)
		next.push_front(id)
	GameState.set_active(next)


## Invites any hero as a guest, or ends the visit with an empty id. Lasts until the
## next chapter jump, whatever the story says.
func make_guest(id: StringName) -> void:
	GameState.set_flag(&"dev_guest")
	GameState.set_guest(id)


func remove_from_party(id: StringName) -> void:
	GameState.set_active(GameState.active.filter(func(other: StringName) -> bool: return other != id))


func set_skill(member: PartyMember, skill: StringName, known: bool) -> void:
	if known and skill not in member.skills:
		member.skills.append(skill)
	elif not known:
		member.skills.erase(skill)
	member.clamp_vitals()
	Events.party_changed.emit()


## Puts equipment on for free. Ignores the inventory.
func force_equip(member: PartyMember, slot: StringName, id: StringName) -> void:
	member.set(slot, id)
	member.clamp_vitals()
	if slot == &"weapon":
		Events.field_weapon_changed.emit(member.id, id)
	Events.party_changed.emit()


func give_all(table: StringName, count: int) -> void:
	for id: StringName in Db.ids(table):
		GameState.set_item_count(id, count)


# --- Live data edits ---

## Changes one value in game data now and every time the game starts, until reset.
func override_data(table: StringName, id: StringName, property: StringName, value: Variant) -> void:
	var key := "%s/%s/%s" % [table, id, property]
	_apply(key, value)
	_overrides[key] = value
	_save_overrides()


func is_overridden(table: StringName, id: StringName) -> bool:
	return _overrides.keys().any(func(k): return k.begins_with("%s/%s/" % [table, id]))


## Restores one entry, or everything when called without arguments.
func reset_data(table: StringName = &"", id: StringName = &"") -> void:
	var prefix := "%s/%s/" % [table, id] if table else ""
	for key: String in _overrides.keys():
		if key.begins_with(prefix):
			_apply(key, _originals[key])
			_overrides.erase(key)
			_originals.erase(key)
	_save_overrides()


## Called by the boot scene, so tests always run on the shipped data.
func load_overrides() -> void:
	if not FileAccess.file_exists(overrides_path):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(overrides_path))
	if data is Dictionary:
		for key: String in data:
			if _apply(key, data[key]):
				_overrides[key] = data[key]


func _apply(key: String, value: Variant) -> bool:
	var parts := key.split("/")
	if parts.size() != 3 or not Db.TABLES.has(StringName(parts[0])) or not Db.has_def(parts[0], parts[1]):
		return false
	var def: GameDef = Db.tables[StringName(parts[0])][StringName(parts[1])]
	if not parts[2] in def:
		return false
	var current: Variant = def.get(parts[2])
	if not typeof(current) in [TYPE_INT, TYPE_FLOAT, TYPE_BOOL] or not typeof(value) in [TYPE_INT, TYPE_FLOAT, TYPE_BOOL]:
		return false
	if not _originals.has(key):
		_originals[key] = current
	def.set(parts[2], type_convert(value, typeof(current)))
	return true


func _save_overrides() -> void:
	var f := FileAccess.open(overrides_path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(_overrides, "\t"))
