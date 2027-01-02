extends CombatHarness


func _play_all(hero: StringName, type: StringName) -> void:
	await open_arena()
	player.use_weapon(hero, type)
	for key: String in CombatLibrary.moveset(type):
		if key.begins_with("a") or key in ["dodge", "riposte"]:
			continue
		await until(func() -> bool: return player.is_on_floor() and player.state == CombatActor.State.FREE)
		await steps(25)
		var played := await combo(key)
		check_eq(played.back(), StringName("%s_%s" % [type, key]), "combo end")


func test_every_sword_combo() -> void: await _play_all(&"ivo", &"sword")
func test_every_lance_combo() -> void: await _play_all(&"maren", &"lance")
func test_every_axe_combo() -> void: await _play_all(&"bram", &"axe")
func test_every_gauntlet_combo() -> void: await _play_all(&"bram", &"gauntlet")
func test_every_magic_combo() -> void: await _play_all(&"samira", &"magic")


func test_all_five_weapons_are_reachable_and_tag_in_their_hero() -> void:
	await open_arena()
	var seen := {}
	for i in 5:
		seen[player.weapon] = player.actor_id
		player.press(&"weapon_next")
		await steps(2)
	check_eq(seen.size(), 5, "weapon types")
	check_eq(seen[&"gauntlet"], &"bram", "gauntlets belong to Bram")
	check_eq(player.weapon, &"sword", "wraps around")
	check_eq(GameState.leader_id(), &"ivo", "leader follows")


func test_light_string_damages_and_drains_stamina() -> void:
	await open_arena()
	var enemy := await foe(&"stray")
	await combo("LLL")
	await steps(20)
	check(enemy.hp < enemy.max_hp, "hp lost")
	check(enemy.stamina < enemy.max_stamina, "stamina lost")
	check(player.combo_hits >= 3, "combo counted %d" % player.combo_hits)


func test_heavy_launches_light_but_not_heavy_enemies() -> void:
	await open_arena()
	var enemy := await foe(&"stray")
	await attack("H")
	check(await until(func() -> bool: return enemy.state == CombatActor.State.LAUNCHED), "stray launched")
	check(await until(func() -> bool: return enemy.global_position.y > 1.5), "stray in the air")
	enemy.queue_free()
	await until(func() -> bool: return player.state == CombatActor.State.FREE)
	var big := await foe(&"warden")
	await attack("H")
	await steps(40)
	check(big.is_on_floor(), "warden stays down")
	check(big.stamina < big.max_stamina, "but is drained")


func test_air_combo_and_slam() -> void:
	await open_arena()
	var enemy := await foe(&"stray")
	enemy.max_stamina = 500.0
	enemy.stamina = 500.0
	enemy.max_hp = 5000.0
	enemy.hp = 5000.0
	var played := await combo("HH")
	check_eq(played, [&"sword_H", &"sword_HH"] as Array[StringName], "chase")
	await until(func() -> bool: return player.is_airborne() and player._can_cancel())
	var before := enemy.hp
	played = await combo("LLL")
	check_eq(played, [&"sword_aL", &"sword_aLL", &"sword_aLLL"] as Array[StringName], "air string")
	await steps(12)
	check(enemy.is_airborne(), "still juggled")
	check(enemy.hp < before, "air hits land")
	played = await combo("H")
	check_eq(played, [&"sword_aH"] as Array[StringName], "slam")
	check(await until(func() -> bool: return enemy.state == CombatActor.State.KNOCKDOWN), "slammed down")


func test_triangle_changes_damage() -> void:
	await open_arena()
	var light: CombatMove = CombatLibrary.moveset(&"sword")["L"]
	var results := {}
	for id: StringName in [&"stray", &"pike", &"warden", &"flicker", &"mauler"]:
		var enemy := await foe(id, 15.0)
		for pair: Array in player.loadout():
			player.use_weapon(pair[0], pair[1])
			results["%s>%s" % [pair[1], id]] = CombatHit.build(player, enemy, light, Vector3.FORWARD).matchup
		enemy.queue_free()
	check_eq(results["lance>stray"], 1, "lance beats sword")
	check_eq(results["axe>stray"], -1, "sword beats axe")
	check_eq(results["sword>pike"], -1, "lance beats sword")
	check_eq(results["axe>pike"], 1, "axe beats lance")
	check_eq(results["magic>warden"], 1, "magic beats armour")
	check_eq(results["gauntlet>warden"], -1, "armour beats gauntlets")
	check_eq(results["gauntlet>flicker"], 1, "gauntlets beat magic")
	check_eq(results["magic>mauler"], -1, "gauntlets beat magic users")


func test_magic_projectile_hits_at_range() -> void:
	await open_arena()
	player.use_weapon(&"samira", &"magic")
	var enemy := await foe(&"stray", 8.0)
	await attack("L")
	check(await until(func() -> bool: return enemy.hp < enemy.max_hp, 90), "shot landed")
