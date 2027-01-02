extends CombatHarness


func test_grapple_needs_aggro() -> void:
	await open_arena()
	var enemy := await foe(&"stray", 8.0)
	check(player.grapple_candidate() == null, "calm enemy cannot be hooked")
	enemy.aggro()
	check(player.grapple_candidate() == enemy, "aggroed enemy can")


func test_light_enemy_is_pulled_in() -> void:
	await open_arena()
	var enemy := await foe(&"stray", 9.0)
	enemy.aggro()
	player.press(&"grapple")
	await until(func() -> bool: return player.state == CombatActor.State.GRAPPLE)
	await until(func() -> bool: return player.state == CombatActor.State.FREE)
	check(player.global_position.length() < 1.0, "player stayed")
	check(player.flat_distance_to(enemy) < 2.6, "enemy arrived, %.1f away" % player.flat_distance_to(enemy))


func test_heavy_enemy_pulls_player() -> void:
	await open_arena()
	var enemy := await foe(&"warden", 9.0)
	enemy.aggro()
	player.press(&"grapple")
	await until(func() -> bool: return player.state == CombatActor.State.GRAPPLE)
	await until(func() -> bool: return player.state == CombatActor.State.FREE)
	check(enemy.global_position.z < -8.0, "warden stayed")
	check(player.flat_distance_to(enemy) < 3.0, "player arrived")


func test_air_grapple_lifts_light_enemy_to_player() -> void:
	await open_arena()
	var enemy := await foe(&"stray", 6.0)
	enemy.aggro()
	player.press(&"jump")
	await until(func() -> bool: return player.global_position.y > 1.2)
	player.press(&"grapple")
	await until(func() -> bool: return player.state == CombatActor.State.GRAPPLE)
	await until(func() -> bool: return player.state == CombatActor.State.FREE)
	check(enemy.global_position.y > 0.6, "enemy is up")
	check_eq(await attack("L"), &"sword_aL", "air attack follows")
	check(await until(func() -> bool: return enemy.hp < enemy.max_hp, 30), "and lands")


func test_enemy_notices_closes_in_and_attacks() -> void:
	await open_arena()
	var enemy := await foe(&"stray", 7.0, false)
	enemy.face_towards(player.global_position)
	check(await until(func() -> bool: return enemy.is_aggroed(), 240), "notices")
	check(await until(func() -> bool: return player.hp < player.max_hp, 900), "lands a hit on an idle player")


func test_group_notices_together() -> void:
	await open_arena()
	var a := await foe(&"stray", 5.0)
	var b := await foe(&"stray", 18.0)
	a.group_id = &"pack"
	b.group_id = &"pack"
	a.aggro()
	check(b.is_aggroed(), "pack mate joins")


func test_only_two_attack_at_once() -> void:
	await open_arena()
	for i in 5:
		var enemy := arena.spawn(&"hound", Vector3(i - 2, 0.05, -4))
		enemy.aggro()
	DevMode.god_mode = true
	var most := 0
	for i in 400:
		await get_tree().physics_frame
		most = maxi(most, player.director.enemies.filter(
			func(e: CombatEnemy) -> bool: return e.state == CombatActor.State.ATTACK).size())
	DevMode.god_mode = false
	check(most >= 1 and most <= 2, "attackers at once: %d" % most)


func test_enemy_placed_before_player_is_adopted() -> void:
	var early: CombatEnemy = (load("res://game/combat/field_enemy.tscn") as PackedScene).instantiate()
	add_child(early)
	check(early.director == null, "waits")
	await open_arena()
	check(early.director == player.director, "adopted")


func test_every_enemy_has_a_field_pattern() -> void:
	await open_arena()
	for id: StringName in Db.ids(&"enemies"):
		var pattern := CombatLibrary.pattern(Db.enemy(id))
		for option: Array in pattern.strings:
			for move_name: String in option:
				check(pattern.moves.has(move_name), "%s misses %s" % [id, move_name])


func test_town_mode_has_no_attacks() -> void:
	await open_arena()
	player.combat_enabled = false
	player.press(&"attack_light")
	await steps(5)
	check_eq(player.state, CombatActor.State.FREE, "no attack")


func test_combat_music_follows_the_fight() -> void:
	Audio.play_bgm(&"dungeon_kilowatt")
	await open_arena()
	Audio.play_bgm(&"dungeon_kilowatt")
	var enemy := await foe(&"stray", 8.0)
	enemy.aggro()
	await steps(2)
	check_eq(Audio.current_bgm, &"combat", "fight music")
	enemy.queue_free()
	await steps(200)
	check_eq(Audio.current_bgm, &"dungeon_kilowatt", "dungeon music returns")


func test_boss_bodies_fit_their_models() -> void:
	await open_arena()
	var guardian := await foe(&"tenant", 6.0)
	var person := await foe(&"ovi", 12.0)
	check(guardian.body_radius > 0.8, "guardian is large")
	check(person.body_radius < 0.5, "Ovi is the size of a person")
