extends CombatHarness

var _requests: Array[EncounterRequest] = []


func _listen(request: EncounterRequest) -> void:
	_requests.append(request)


func open_arena() -> void:
	await super()
	# Encounters sets the running field aside, so the arena has to be the routed scene.
	arena.reparent(SceneRouter._get_stage())
	SceneRouter.current = arena
	Events.encounter_starting.connect(_listen)
	await steps(2)


func close() -> void:
	Events.encounter_starting.disconnect(_listen)
	SceneRouter.current = null
	arena.queue_free()


func stun(enemy: CombatEnemy) -> void:
	enemy.set_stamina(0.0)
	enemy._on_stamina_empty(null)


func test_ground_stun_leads_to_battle_and_back() -> void:
	await open_arena()
	var lead := await foe(&"stray")
	var friend := await foe(&"pike", 5.0)
	lead.spawn_id = &"room_1"
	friend.aggro()
	stun(lead)
	check(player.finisher_candidate() == lead, "prompt offered")
	player.press(&"engage")
	check(await until(func() -> bool: return not _requests.is_empty(), 240), "battle starts")
	if not _requests.is_empty():
		var request := _requests[0]
		check_eq(request.opening, &"ground_stun", "opening")
		check_eq(request.enemies.map(func(e: Dictionary) -> StringName: return e.id), [&"stray", &"pike"], "group joins")
		check_eq(request.weapon_type, &"sword", "weapon")
		await steps(3)
		check(not arena.is_inside_tree(), "field set aside")
		Encounters.finish(EncounterResult.make(&"victory", &"ivo"))
		await steps(3)
		check(arena.is_inside_tree(), "field back")
		check_eq(player.director.enemies.size(), 0, "beaten enemies are gone")
		check(GameState.is_defeated(&"room_1"), "spawn marked")
		player.move_input = Vector3.RIGHT
		var from := player.global_position
		await steps(20)
		check(player.global_position.distance_to(from) > 0.5, "player can move again")
	close()


func test_air_stun_gives_air_opening() -> void:
	await open_arena()
	var enemy := await foe(&"stray")
	await attack("H")
	await until(func() -> bool: return enemy.global_position.y > 1.2)
	stun(enemy)
	check(enemy.is_air_stunned(), "hangs in the air")
	await steps(40)
	check(enemy.is_airborne(), "long enough to reach")
	player.press(&"engage")
	check(await until(func() -> bool: return not _requests.is_empty(), 240), "battle starts")
	if not _requests.is_empty():
		check_eq(_requests[0].opening, &"air_stun", "opening")
		await steps(3)
		Encounters.finish(EncounterResult.make(&"escaped"))
		await steps(3)
		check(is_instance_valid(enemy) and enemy.state != CombatActor.State.HELD, "enemy recovers after an escape")
	close()


func test_weak_enemies_die_to_a_deathblow() -> void:
	await open_arena()
	for member in GameState.active_members():
		member.set_level(6)
	player.refresh_stats()
	var enemy := await foe(&"stray")
	var xp := GameState.member(&"samira").xp
	stun(enemy)
	player.press(&"engage")
	check(await until(func() -> bool: return not enemy.is_alive(), 120), "killed in the field")
	check(GameState.member(&"samira").xp > xp, "whole party gets xp")
	await steps(60)
	check(_requests.is_empty(), "no battle")
	close()


func test_deathblow_goes_in_before_it_is_torn_out() -> void:
	await open_arena()
	for member in GameState.active_members():
		member.set_level(6)
	player.refresh_stats()
	var enemy := await foe(&"stray")
	stun(enemy)
	player.press(&"engage")
	await until(func() -> bool: return player._finisher_hit, 60)
	check(enemy.is_alive(), "held on the weapon first")
	check(player.director.is_finishing(), "gauges stay hidden in the close-up")
	var apart := player.global_position.distance_to(enemy.global_position)
	check(apart < enemy.body_radius + player.body_radius + 0.8, "within reach, %.1f m" % apart)
	await until(func() -> bool: return not enemy.is_alive(), 60)
	check(player._finisher_struck, "dies when it is torn out")
	await steps(60)
	check(not player.director.is_finishing(), "gauges come back")
	close()


func test_equal_level_enemy_is_stunned_instead_of_killed() -> void:
	await open_arena()
	var enemy := await foe(&"stray")
	enemy.hp = 1.0
	await attack("L")
	check(await until(func() -> bool: return enemy.is_stunned(), 40), "stunned at zero hp")
	check(enemy.is_alive(), "alive")
	close()


func test_drained_by_combat_alone() -> void:
	await open_arena()
	var enemy := await foe(&"stray")
	for i in 4:
		await combo("LLLL")
		if enemy.is_stunned():
			break
	check(enemy.is_stunned(), "a few strings stun a light enemy")
	close()
