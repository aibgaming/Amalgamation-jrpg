extends TestCase


func test_xp_is_shared_with_everyone() -> void:
	GameState.active.pop_back()
	GameState.member(&"ivo").hp = 0
	var report := GameState.award_xp([{"xp": 100, "level": 1}])
	check_eq(report.size(), GameState.members.size(), "members rewarded")
	for entry in report:
		check_eq(entry.xp, 100, "full share for %s" % entry.id)
	check_eq(GameState.member(&"ivo").hp, 0, "levelling does not revive")


func test_xp_scales_with_level_gap() -> void:
	GameState.member(&"maren").set_level(10)
	GameState.award_xp([{"xp": 100, "level": 5}])
	check(Formulas.xp_scale(1, 5) > 1.0 and Formulas.xp_scale(10, 5) < 1.0, "catch-up")
	check(GameState.member(&"maren").xp < 50, "over-levelled gains less")


func test_level_up_learns_skills() -> void:
	var m := GameState.member(&"maren")
	check(&"mend" not in m.skills, "not yet")
	m.add_xp(100000)
	check(m.level > 4 and &"mend" in m.skills, "learned on the way up")
	m.add_xp(100000000)
	check_eq(m.level, Rules.LEVEL_CAP, "cap")
	check_eq(m.xp, 0, "no xp at the cap")


func test_equip_swaps_with_inventory() -> void:
	GameState.add_item(&"signal_saber")
	check(not GameState.equip(&"maren", &"weapon", &"signal_saber"), "lance user refuses a sword")
	check(GameState.equip(&"ivo", &"weapon", &"signal_saber"), "ivo takes it")
	check_eq(GameState.item_count(&"signal_saber"), 0, "left the bag")
	check_eq(GameState.item_count(&"courier_blade"), 1, "old one returned")


func test_items() -> void:
	var m := GameState.member(&"ivo")
	check(not GameState.use_item(&"potion", m), "full health wastes nothing")
	m.hp = 1
	check(GameState.use_item(&"potion", m), "heals")
	check_eq(m.hp, 61, "hp")
	m.mp = 0
	check(GameState.use_item(&"ether", m), "restores mp")
	check_eq(m.mp, 30, "mp")
	GameState.add_item(&"fire_flask")
	check(not GameState.use_item(&"fire_flask", m), "attack items are for battle")
	GameState.add_item(&"party_potion")
	GameState.member(&"bram").hp = 1
	check(GameState.use_item(&"party_potion", m), "party item")
	check_eq(GameState.member(&"bram").hp, 118, "reaches the others, capped at max")
	check(not GameState.use_item(&"revive", m), "revive needs a fallen ally")
	m.hp = 0
	check(not GameState.use_item(&"potion", m), "potion cannot revive")
	check(GameState.use_item(&"revive", m), "revives")
	check_eq(m.hp, ceili(m.max_hp() * 0.5), "half hp")


func test_save_round_trip() -> void:
	GameState.member(&"bram").set_level(12)
	GameState.set_item_count(&"hi_potion", 7)
	GameState.set_flag(&"met_maren")
	GameState.set_chapter(3)
	GameState.add_money(1234)
	var before := JSON.stringify(GameState.to_dict())
	check(SaveManager.save(3), "saved")
	GameState.new_game()
	check(SaveManager.load_slot(3), "loaded")
	var after := JSON.stringify(GameState.to_dict())
	var strip := func(t: String) -> Dictionary:
		var d: Dictionary = JSON.parse_string(t)
		d.erase("play_seconds")
		return d
	check_eq(strip.call(after), strip.call(before), "state survives")
	check_eq(SaveManager.summary(3).chapter, 3, "summary")
	SaveManager.delete(3)
	check(not SaveManager.load_slot(3), "empty slot")
