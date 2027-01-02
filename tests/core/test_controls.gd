extends TestCase


func test_holding_walk_slows_movement() -> void:
	Input.action_press(&"move_forward")
	check(is_equal_approx(Controls.move_vector().length(), 1.0), "runs by default")
	Input.action_press(&"walk")
	check(is_equal_approx(Controls.move_vector().length(), Controls.WALK_LENGTH), "walks while held")
	Input.action_release(&"walk")
	Input.action_release(&"move_forward")
