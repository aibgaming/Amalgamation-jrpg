extends CombatHarness


## Turns the camera all the way round with a pillar next to the character.
func test_pillar_never_hides_the_character() -> void:
	await open_arena()
	arena._block(Vector3(0.6, 2, 2.2), Vector3(1, 4, 1), null)
	await steps(3)
	var hidden := 0
	var nearest := INF
	for i in 90:
		player.camera.yaw += TAU / 90.0
		await steps(2)
		if _blocked():
			hidden += 1
		nearest = minf(nearest, player.camera.global_position.distance_to(player.global_position + Vector3.UP * 1.3))
	check(hidden == 0, "hidden in %d of 90 views" % hidden)
	check(nearest < 3.0, "the pillar made the camera move in, nearest %.1f" % nearest)
	player.camera.yaw = PI
	await steps(60)
	check(player.camera._reach > 0.9, "camera moved back out")


func test_pillar_never_hides_the_character_when_locked_on() -> void:
	await open_arena()
	var enemy := await foe(&"stray", 6.0)
	player.lock_target = enemy
	arena._block(Vector3(0, 2, 2.6), Vector3(1.2, 4, 1.2), null)
	var hidden := 0
	for i in 60:
		await steps(1)
		if i > 2 and _blocked():
			hidden += 1
	check(hidden == 0, "hidden in %d views" % hidden)


func _blocked() -> bool:
	var query := PhysicsRayQueryParameters3D.create(
		player.camera.global_position, player.global_position + Vector3.UP * 1.3, CombatActor.LAYER_WORLD)
	return not player.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func test_enemy_in_front_of_the_lens_is_seen_through() -> void:
	await open_arena()
	var ahead := await foe(&"stray", 5.0)
	player.lock_target = ahead
	await steps(40)
	var blocker := await foe(&"warden", -2.6)
	var lens := player.camera.global_position
	blocker.global_position = Vector3(lens.x * 0.5, 0.05, lens.z * 0.5)
	await steps(30)
	check(blocker.visual._thin > 0.5, "blocker is thinned out")
	check(ahead.visual._thin == 0.0, "the target is not")
	blocker.global_position = Vector3(8, 0.05, -4)
	await steps(30)
	check(blocker.visual._thin == 0.0, "solid again once out of the way")


func test_locked_view_is_close_in_a_duel_and_opens_up_for_a_crowd() -> void:
	await open_arena()
	player.lock_target = await foe(&"stray", 2.5)
	await steps(150)
	var duel := player.camera.global_position.distance_to(player.global_position)
	check(duel < 4.5, "close in a duel, %.1f m" % duel)
	for side: float in [-3.0, 3.0]:
		(await foe(&"stray", 3.0)).global_position.x = side
	await steps(150)
	var crowd := player.camera.global_position.distance_to(player.global_position)
	check(crowd > duel + 1.5, "further back for three, %.1f m" % crowd)


func test_locked_view_turns_along_a_wall_behind_the_character() -> void:
	await open_arena()
	arena._block(Vector3(0, 2, 1.6), Vector3(14, 4, 1), null)
	player.lock_target = await foe(&"stray", 2.5)
	await steps(150)
	var gap := player.camera.global_position.distance_to(player.global_position + Vector3.UP * 1.3)
	check(gap > 2.0, "room to see both, %.1f m" % gap)
	check(not _blocked(), "character in view")
	var before := player.camera.yaw
	await steps(60)
	check(absf(angle_difference(before, player.camera.yaw)) < 0.05, "view rests")


func test_rim_light_follows_the_place() -> void:
	await open_arena()
	var enemy := await foe(&"stray")
	var before := GameState.location
	GameState.location = &"annealing_works"
	await steps(3)
	check_eq(player.visual._lit_place, &"annealing_works", "hero relit")
	check(enemy.visual.foe and not player.visual.foe, "enemies have their own tone")
	check(player.visual.model._backlight != enemy.visual.model._backlight, "tones differ")
	GameState.location = before
