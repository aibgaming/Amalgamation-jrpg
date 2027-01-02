extends TestCase
## A guest fights beside the party without taking a place in it.


func _engine(foe_level := 8) -> BattleEngine:
	GameState.active.assign([&"ivo", &"maren"])
	GameState.set_guest(&"samira")
	for m: PartyMember in GameState.members.values():
		m.set_level(8)
	var r := EncounterRequest.new()
	r.add_enemy(&"warden", foe_level)
	var e := BattleEngine.from_request(r, 7)
	e.start()
	return e


func _pass_party(e: BattleEngine) -> Array[Dictionary]:
	var ev: Array[Dictionary] = []
	while e.outcome == "" and e.party_phase:
		ev.append_array(e.pass_turn(e.current()))
	return ev


func _moves(ev: Array[Dictionary], who: BattleUnit) -> Array:
	return ev.filter(func(d: Dictionary) -> bool: return d.type == "action" and d.user == who)


func test_acts_once_after_the_party() -> void:
	var e := _engine()
	check_eq(e.party.size(), 2, "takes no place in the party")
	check_eq(e.icons.full, 2, "brings no turn icon")
	var ev := _pass_party(e)
	check_eq(_moves(ev, e.guest).size(), 1, "one move per party phase")
	check(not e.party_phase, "then the enemies go")
	GameState.set_guest(&"")


func test_cannot_be_targeted() -> void:
	var e := _engine()
	_pass_party(e)
	var foe := e.current()
	check(e.guest not in e.valid_targets(foe, BattleSkill.basic_attack(foe)), "enemies cannot pick a guest")
	GameState.set_guest(&"")


func test_heals_when_someone_is_hurt() -> void:
	var e := _engine()
	e.guest.skills.assign([BattleSkill.from_def(Db.skill(&"mend"))])
	e.party[0].hp = 1
	var move: Dictionary = _moves(_pass_party(e), e.guest)[0]
	check_eq(move.skill.kind, &"heal", "heals")
	check_eq(move.targets[0], e.party[0], "the one who needs it")
	check(e.party[0].hp > 1, "for real")
	GameState.set_guest(&"")


func test_can_land_the_last_blow() -> void:
	var e := _engine()
	e.enemies[0].hp = 1
	for i in 6:
		_pass_party(e)
		if e.outcome != "":
			break
		while e.outcome == "" and not e.party_phase:
			BattleAI.act(e)
	check_eq(e.outcome, "victory", "wins")
	check_eq(e.last_actor, e.guest, "the guest finished it")
	GameState.set_guest(&"")


func test_no_guest_by_default() -> void:
	GameState.active.assign([&"ivo", &"maren"])
	var e := BattleEngine.from_request(EncounterRequest.new().add_enemy(&"stray", 1), 1)
	check(e.guest == null, "nobody")
	check_eq(e.company().size(), 2, "just the party")
