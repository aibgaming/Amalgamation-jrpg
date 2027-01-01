extends TestCase


func test_blade_triangle() -> void:
	check_eq(Rules.matchup(&"sword", [&"axe"]), 1, "sword beats axe")
	check_eq(Rules.matchup(&"axe", [&"lance"]), 1, "axe beats lance")
	check_eq(Rules.matchup(&"lance", [&"sword"]), 1, "lance beats sword")
	check_eq(Rules.matchup(&"axe", [&"sword"]), -1, "axe loses to sword")
	check_eq(Rules.matchup(&"sword", [&"magic"]), 0, "triangles are separate")


func test_force_triangle() -> void:
	check_eq(Rules.matchup(&"magic", [&"armored"]), 1, "magic beats armored")
	check_eq(Rules.matchup(&"armored", [&"gauntlet"]), 1, "armored beats gauntlet")
	check_eq(Rules.matchup(&"gauntlet", [&"magic"]), 1, "gauntlet beats magic")


func test_double_types() -> void:
	check_eq(Rules.matchup(&"sword", ["axe", "armored"]), 1, "armoured axe is still weak to swords")
	check_eq(Rules.matchup(&"gauntlet", ["magic", "armored"]), 0, "advantage and disadvantage cancel")


func test_damage() -> void:
	var a := {&"strength": 20, &"magic": 20}
	var d := {&"endurance": 10}
	var normal := Formulas.damage(100, a, d)
	check(normal > 0, "normal damage is positive")
	check(Formulas.damage(100, a, d, {"affinity": &"weak"}) > normal, "weak hurts more")
	check(Formulas.damage(100, a, d, {"affinity": &"drain"}) < 0, "drain heals")
	check_eq(Formulas.damage(100, a, d, {"affinity": &"null"}), 0, "null")
	check(Formulas.damage(100, a, d, {"attack_type": &"sword", "defender_types": [&"axe"]}) > normal, "triangle bonus")


func test_air_stun_beats_ground_stun() -> void:
	check(Formulas.opening_damage(100, &"air_stun") > Formulas.opening_damage(100, &"ground_stun"), "air bonus")
	check_eq(Formulas.opening_damage(100, &"neutral"), 0, "neutral")


func test_deathblow_needs_level_gap() -> void:
	check(Rules.can_deathblow(Db.enemy(&"stray"), 1, 4), "low level dies")
	check(not Rules.can_deathblow(Db.enemy(&"stray"), 2, 4), "close level fights")
	check(not Rules.can_deathblow(Db.enemy(&"night_shift"), 1, 99), "never bosses")
