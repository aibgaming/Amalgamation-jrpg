extends TestCase
## The clips fighters choose: strings of blows, heavy hits and sidesteps.


func test_blows_build_up_to_the_skill() -> void:
	GameState.member(&"ivo").set_level(5)
	var a := BattleActor.new()
	add_child(a)
	a.setup(BattleUnit.from_member(GameState.member(&"ivo")), Vector3.ZERO, 0.0)
	check_eq(a.string_clip("skill", 0, 1), "skill", "one blow is the skill itself")
	check_eq(a.string_clip("skill", 0, 3), "light_1", "a string opens with a quick cut")
	check_eq(a.string_clip("skill", 1, 3), "light_2", "then another")
	check_eq(a.string_clip("skill", 2, 3), "skill", "and ends on the skill")
	for clip in ["run", "jump", "dodge_b", "evade", "guard_hit", "hit_heavy", "light_1", "light_2", "light_3"]:
		check(a.has_clip(clip), "has " + clip)
	a.move_to(Vector3(0, 0, 1), 0.1, Tween.EASE_OUT, 0.4)
	await get_tree().create_timer(0.05).timeout
	check(a._hop > 0.0, "hops on the way")
	await get_tree().create_timer(0.15).timeout
	check(a._hop < 0.01 and a.position.is_equal_approx(Vector3(0, 0, 1)), "and lands on the spot")
	a.queue_free()
