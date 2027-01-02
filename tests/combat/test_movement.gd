extends CombatHarness
## Which clip plays for each way of moving. Uses the real models.


func _clip() -> String:
	return String(player.visual._current)


func test_walk_run_and_stop() -> void:
	await open_arena()
	player.move_input = Vector3(0, 0, -0.38)
	await steps(20)
	check_eq(_clip(), "walk", "gentle stick")
	player.move_input = Vector3(0, 0, -1)
	await steps(20)
	check_eq(_clip(), "sprint", "full stick")
	player.move_input = Vector3.ZERO
	await steps(80)
	check(_clip() in ["relax", "idle"], "standing plays %s" % _clip())


func test_slow_steps_face_the_locked_enemy() -> void:
	await open_arena()
	player.lock_target = await foe(&"stray", 6.0)
	player.move_input = Vector3(0.38, 0, 0)
	await steps(20)
	check(player.facing.dot(Vector3.FORWARD) > 0.9, "still faces the enemy")
	check(_clip() in ["strafe_r", "walk"], "sidestep plays %s" % _clip())


func test_jump_goes_through_rise_fall_and_landing() -> void:
	await open_arena()
	player.press(&"jump")
	var seen := {}
	for i in 90:
		await steps(1)
		seen[_clip()] = true
	check(seen.has("jump"), "take-off")
	check(seen.has("fall"), "fall")
	check(seen.has("land"), "landing, saw %s" % [seen.keys()])
	check(_clip() in ["relax", "idle"], "back to standing")


func test_running_cuts_the_landing_short() -> void:
	await open_arena()
	player.press(&"jump")
	await until(func() -> bool: return player.is_airborne())
	await until(func() -> bool: return not player.is_airborne())
	await steps(3)
	player.move_input = Vector3(0, 0, -1)
	await steps(12)
	check(_clip() in ["run_start", "sprint", "run"], "runs at once, plays %s" % _clip())


func test_guard_steps() -> void:
	await open_arena()
	player.guard_held = true
	player.move_input = Vector3(1, 0, 0)
	await steps(25)
	check(_clip().begins_with("guard"), "guard stays up, plays %s" % _clip())


func test_slow_enemy_walks() -> void:
	await open_arena()
	var enemy := await foe(&"stray", 9.0, false)
	enemy.face_direction(Vector3.FORWARD)
	enemy._wander = Vector3(0, 0, -14)
	enemy._wander_time = 9.0
	await steps(20)
	check_eq(String(enemy.visual._current), "walk", "wandering")


func test_walk_key_makes_the_hero_walk() -> void:
	await open_arena()
	player.use_device_input = true
	Input.action_press(&"walk")
	Input.action_press(&"move_forward")
	await steps(25)
	check_eq(_clip(), "walk", "walk key held")
	Input.action_release(&"walk")
	await steps(25)
	check_eq(_clip(), "sprint", "walk key released")
	Input.action_release(&"move_forward")
