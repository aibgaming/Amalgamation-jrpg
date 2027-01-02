extends TestCase
## Plays the main story from the first parcel to the ending, with real boss battles.

## "<place>/<Ovi beaten>" for each battle where a guest fought, with who it was.
var _guest_in := {}


func _press(action: StringName) -> void:
	for down in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = down
		Input.parse_input_event(e)
	await get_tree().process_frame


## Advances dialogue and fights until `done` is true.
func _play_until(done: Callable, what: String) -> bool:
	for i in 20000:
		if done.call():
			return true
		if Encounters.is_active() and SceneRouter.current and SceneRouter.current.get("menu"):
			var battle: Node = SceneRouter.current
			if battle.engine.guest:
				_guest_in["%s/%s" % [GameState.location, WorldBridge.flag("ovi_clear")]] = battle.engine.guest.id
			if battle.menu.active:
				await _press(&"battle_attack")
				if battle.menu.active:
					await _press(&"ui_accept")
			elif battle.list.active or battle._targeting or battle.results.visible or battle._defeat.visible:
				await _press(&"ui_accept")
			else:
				await get_tree().process_frame
			continue
		var modal := get_tree().get_first_node_in_group("world_modal") as DialogueBox
		if modal:
			modal.advance()
		await get_tree().process_frame
	check(false, "stuck: " + what)
	return false


func _use(prompt: String) -> bool:
	var city := SceneRouter.current as CityBase
	for it in city._items:
		if is_instance_valid(it) and it.prompt.begins_with(prompt):
			city.player.global_position = it.global_position + Vector3(0, 0.1, 1.5)
			await get_tree().process_frame
			await get_tree().process_frame
			check(city._current == it, "'%s' is in reach" % prompt)
			await _press(&"interact")
			return true
	check(false, "no '%s' in %s" % [prompt, city.place])
	return false


func test_whole_story() -> void:
	# The runner starts inside _ready, when the root cannot take new children yet.
	await get_tree().process_frame
	Settings.values[&"animations"] = &"skip"
	var steps := [
		[&"kilowatt", "intro_done", "Talk to the diver", "join_maren", &"substation_zero", ["kilowatt_clear"], "kw_after_done"],
		[&"windrow", "wr_arrive", "Talk to the orchard", "join_bram", &"hollow_granary", ["windrow_clear"], "wr_after_done"],
		[&"ochre", "oc_arrive", "Talk to the glassmaker", "join_samira", &"annealing_works", ["ochre_clear"], "oc_after_done"],
		[&"undertow", "ut_arrive", "Talk to the harbourmaster", "ut_harbour", &"drowned_terminal", ["undertow_clear"], "ut_after_done"],
		[&"seam", "", "", "", &"seam", ["ovi_clear", "game_clear"], ""],
	]
	for s: Array in steps:
		check(WorldBridge.is_unlocked(s[0]), "%s is unlocked in time" % s[0])
		WorldBridge.go(s[0], "map")
		await get_tree().process_frame
		if s[1] != "":
			if not await _play_until(func() -> bool: return WorldBridge.flag(s[1]) and not SceneRouter.current.busy(), s[1]):
				return
			await _use(s[2])
			if not await _play_until(func() -> bool: return WorldBridge.flag(s[3]) and not SceneRouter.current.busy(), s[3]):
				return
			await _use("Enter")
			if not await _play_until(func() -> bool: return GameState.location == s[4], "entering"):
				return
		for m: PartyMember in GameState.members.values():
			m.set_level(99)
			m.restore()
		var elin: String = {&"drowned_terminal": "elin_aboard", &"seam": "elin_in_seam"}.get(s[4], "")
		if elin != "":
			if not await _play_until(func() -> bool: return WorldBridge.flag(elin) and not SceneRouter.current.busy(), elin):
				return
			check_eq(GameState.guest, &"elin", "guest in " + s[4])
		for f: String in s[5]:
			var d := SceneRouter.current as DungeonBase
			for k: String in d.bosses:
				if d.bosses[k]["flag"] == f:
					for y in d.plan.size():
						if d.plan[y].contains(k):
							d.player.global_position = d.cell_pos(d.plan[y].find(k), y) + Vector3.UP * 0.2
			if not await _play_until(func() -> bool: return WorldBridge.flag(f) and not Encounters.is_active() and (SceneRouter.current is not DungeonBase or not SceneRouter.current.busy()) and (SceneRouter.current is not DungeonBase or SceneRouter.current._fighting.is_empty()), f):
				return
		if s[6] != "":
			if not await _play_until(func() -> bool: return WorldBridge.flag(s[6]) and not SceneRouter.current.busy(), s[6]):
				return
	check_eq(GameState.chapter, 5, "last chapter")
	check_eq(GameState.active.size(), 4, "full party")
	check_eq(_guest_in.keys(), ["drowned_terminal/false", "seam/false"], "Elin fights as a guest on the ferry and against Ovi")
	check_eq(GameState.guest, &"", "no longer a guest")
	check(&"elin" in GameState.roster() and &"elin" not in GameState.active, "Elin waits in reserve for the last fight")
	check(GameState.member(&"elin").level > 50, "at the party's level")
	var seen := {}
	for i in 20000:
		await get_tree().process_frame
		if SceneRouter.current is WorldMap:
			break
		var ending := SceneRouter.current as Ending
		if ending:
			seen[ending.phase] = true
			var modal := get_tree().get_first_node_in_group("world_modal") as DialogueBox
			if modal:
				modal.advance()
			elif i % 20 == 0:
				ending.stepped.emit()
	check_eq(seen.keys(), ["kilowatt", "windrow", "ochre", "undertow", "supper", "credits", "end"], "the whole ending plays")
	check(SceneRouter.current is WorldMap, "ends on the world map")
	Settings.values[&"animations"] = &"full"
	SceneRouter.current.queue_free()
	SceneRouter.current = null
	await get_tree().process_frame
