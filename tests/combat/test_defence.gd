extends CombatHarness


func test_parry_drains_attacker_and_costs_little() -> void:
	await open_arena()
	var enemy := await foe(&"stray")
	await incoming(enemy, "cut", 0.08)
	player.guard_held = true
	player.press(&"guard")
	check(await until(func() -> bool: return enemy.stamina < enemy.max_stamina, 30), "attacker drained")
	check_eq(player.hp, player.max_hp, "no damage")
	check(player.stamina > player.max_stamina * 0.9, "cheap")
	check(player.riposte_time > 0.0, "riposte ready")
	check_eq(await attack("H"), &"sword_riposte", "riposte")


func test_late_guard_blocks_and_drains_player() -> void:
	await open_arena()
	var enemy := await foe(&"stray")
	player.guard_held = true
	player.press(&"guard")
	await steps(30)
	await incoming(enemy, "cut", 0.0)
	check(await until(func() -> bool: return player.stamina < player.max_stamina, 30), "stamina paid")
	check(player.hp > player.max_hp * 0.95, "only chip damage")
	check_eq(enemy.stamina, enemy.max_stamina, "attacker not drained")


func test_guard_break_then_hit_starts_an_ambush() -> void:
	await open_arena()
	var enemy := await foe(&"stray")
	var requests: Array[EncounterRequest] = []
	var listen := func(r: EncounterRequest) -> void: requests.append(r)
	Events.encounter_starting.connect(listen)
	player.guard_held = true
	player.press(&"guard")
	await steps(30)
	player.set_stamina(4.0)
	await incoming(enemy, "cut", 0.0)
	check(await until(func() -> bool: return player.state == CombatActor.State.GUARD_BREAK, 30), "guard broken")
	await until(func() -> bool: return enemy.state == CombatActor.State.FREE)
	await incoming(enemy, "cut", 0.0)
	check(await until(func() -> bool: return not requests.is_empty(), 90), "battle started")
	if not requests.is_empty():
		check_eq(requests[0].opening, &"ambushed", "enemy has the initiative")
	Events.encounter_starting.disconnect(listen)
	await steps(3)
	Encounters.finish(EncounterResult.make(&"escaped"))


func test_perfect_dodge_slows_enemies_and_opens_counter() -> void:
	await open_arena()
	var enemy := await foe(&"stray")
	await incoming(enemy, "cut", 0.1)
	player.press(&"dodge")
	await steps(3)
	check(player.counter_time > 0.0, "counter open")
	check(enemy.time_scale < 1.0, "enemies slowed")
	await steps(8)
	check_eq(await attack("L"), &"sword_dodge", "dodge counter")
	check(await until(func() -> bool: return enemy.hp < enemy.max_hp, 60), "counter lands")
	check_eq(player.hp, player.max_hp, "unhurt")
	check(await until(func() -> bool: return enemy.time_scale == 1.0, 120), "time recovers")


func test_early_dodge_is_not_perfect() -> void:
	await open_arena()
	var enemy := await foe(&"stray")
	await incoming(enemy, "cut", 0.4)
	player.press(&"dodge")
	await steps(6)
	check_eq(player.counter_time, 0.0, "no counter")


func test_perilous_attack_beats_guard() -> void:
	await open_arena()
	var enemy := await foe(&"pike")
	player.guard_held = true
	await incoming(enemy, "sweep", 0.05)
	player.press(&"guard")
	check(await until(func() -> bool: return player.hp < player.max_hp, 30), "goes through")


func test_god_mode_and_infinite_stamina() -> void:
	await open_arena()
	DevMode.god_mode = true
	DevMode.infinite_stamina = true
	var enemy := await foe(&"stray")
	await incoming(enemy, "cut", 0.0)
	await steps(20)
	check_eq(player.hp, player.max_hp, "god mode")
	player.press(&"dodge")
	await steps(3)
	check_eq(player.stamina, player.max_stamina, "free dodge")
	DevMode.god_mode = false
	DevMode.infinite_stamina = false


func test_mashing_guard_shrinks_the_parry_window() -> void:
	await open_arena()
	player.press(&"guard")
	var calm := player._parry_window
	await steps(4)
	player.press(&"guard")
	check(player._parry_window < calm * 0.7, "window shrinks")


func test_fallen_leader_is_replaced() -> void:
	await open_arena()
	var enemy := await foe(&"stray")
	player.set_hp(1.0)
	await incoming(enemy, "lunge", 0.0)
	check(await until(func() -> bool: return player.actor_id != &"ivo", 30), "next hero steps in")
	check(player.hp > 1.0, "with their own health")
	check(not GameState.member(&"ivo").is_alive(), "Ivo is down")
