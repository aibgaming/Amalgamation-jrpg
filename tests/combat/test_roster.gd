extends CombatHarness


func test_every_playable_character_can_be_chosen() -> void:
	await open_arena()
	var roster := arena.open_roster()
	check(get_tree().paused, "the fight waits")
	check_eq(roster.ids.size(), Db.ids(&"characters").size(), "characters offered")
	roster.choose(roster.ids.size() - 1)
	check(not get_tree().paused and not Menus.locked, "the fight goes on")
	check_eq(player.actor_id, roster.ids[-1], "player became the last character")
	CombatRoster.restore_party()


func test_benched_and_missing_characters_join_for_the_test_only() -> void:
	var order := GameState.active.duplicate()
	var last: StringName = order[-1]
	var kept := GameState.member(last)
	GameState.active.erase(last)
	GameState.members.erase(last)
	await open_arena()
	CombatRoster.put_in_front(last)
	check_eq(player.actor_id, last, "missing character is played")
	check(GameState.active.size() <= Rules.PARTY_SIZE, "party fits")
	CombatRoster.restore_party()
	check(GameState.member(last) == null, "and gone again afterwards")
	check_eq(GameState.active.size(), order.size() - 1, "party is back")
	GameState.members[last] = kept
	GameState.active.assign(order)
	Events.party_changed.emit()


func test_cancel_keeps_the_character() -> void:
	await open_arena()
	var before := player.actor_id
	arena.open_roster().cancel()
	check_eq(player.actor_id, before, "same character")
	check(not get_tree().paused, "the fight goes on")
