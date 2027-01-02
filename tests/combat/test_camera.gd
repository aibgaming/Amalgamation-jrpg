extends CombatHarness


## Turns the camera all the way round with a pillar next to the character.
func test_pillar_never_hides_the_character() -> void:
	await open_arena()
	arena._block(Vector3(0.6, 2, 2.2), Vector3(1, 4, 1), Color.GRAY)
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
	arena._block(Vector3(0, 2, 2.6), Vector3(1.2, 4, 1.2), Color.GRAY)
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
