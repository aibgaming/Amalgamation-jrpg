extends CombatHarness


func test_guest_follows_but_enemies_ignore_them() -> void:
	await open_arena()
	var companion := player.companion
	check(companion.shown.is_empty(), "nobody follows without a guest")
	# Stand-in for the guest: any member who is not in the party.
	var id: StringName = GameState.active[-1]
	GameState.active.erase(id)
	GameState.set(&"guest", id)
	companion.refresh()
	if GameState.get(&"guest") == null:
		GameState.active.append(id)
		return
	check_eq(companion.shown, id, "guest is shown")
	player.move_input = Vector3(0, 0, -1)
	await steps(120)
	var screen := player.camera.to_local(companion.global_position)
	check(absf(screen.x) > 0.7 and screen.z < -2.5, "in view beside the leader while running, at %s" % screen)
	player.move_input = Vector3.ZERO
	await steps(60)
	var gap := companion.global_position.distance_to(player.global_position)
	check(gap > 1.0 and gap < 3.5, "walks close behind, %.1f away" % gap)
	var lens := player.camera.global_position
	check(lens.distance_to(companion.global_position) > lens.distance_to(player.global_position) - 0.3, "not between the lens and the leader")
	check(companion._velocity.length() < 0.1, "stands still when the leader does")
	check_eq(player.director.hostiles_of(await foe(&"stray", 20.0)).size(), 1, "enemies see the leader only")
	GameState.set(&"guest", &"")
	GameState.active.append(id)
	companion.refresh()
	check(companion.shown.is_empty(), "gone after the visit")


func test_heroes_can_have_their_own_moves() -> void:
	var shared := CombatLibrary.moveset(&"lance", &"maren")
	var own := CombatLibrary.moveset(&"lance", &"elin")
	check_eq(shared["L"].label, "Probe", "Maren uses the lance's moves")
	check_eq(own["L"].label, "Poke", "Elin has her own")
	check_eq(own.keys().size(), shared.keys().size(), "every string exists")
	check_eq(own["LLLH"].clip, shared["LLLH"].clip, "same animation slots")
	check_eq(CombatLibrary.moveset(&"magic", &"elin").size(), CombatLibrary.moveset(&"magic").size(), "parasol open")


func test_elin_drifts_under_her_parasol() -> void:
	var order := GameState.active.duplicate()
	await open_arena()
	CombatRoster.put_in_front(&"elin")
	player.use_weapon(&"elin", &"magic")
	player.global_position.y = 6.0
	player.jump_held = true
	await steps(40)
	check(player.gliding and player.velocity.y > -3.0, "drifts, falling at %.1f" % player.velocity.y)
	player.use_weapon(&"elin", &"lance")
	await steps(15)
	check(not player.gliding and player.velocity.y < -4.0, "drops with it closed")
	CombatRoster.restore_party()
	check_eq(GameState.active, order, "party is back")
