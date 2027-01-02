extends TestCase
## Press turns, both triangles and the flow of a whole battle.


func unit(d := {}) -> BattleUnit:
	var u := BattleUnit.new()
	u.id = StringName("u%d" % randi())
	u.stats = {&"strength": 10, &"magic": 10, &"endurance": 10, &"agility": 10, &"luck": 5}
	u.max_hp = d.get("max_hp", 1000)
	u.hp = u.max_hp
	u.types = [&"sword"]
	for k: String in d:
		if k != "max_hp":
			u.set(k, d[k])
	return u


func sure(d := {}) -> BattleSkill:
	var s := BattleSkill.new()
	s.accuracy = 10.0
	s.critical = -10.0
	s.anim = &"attack"
	for k: String in d:
		s.set(k, d[k])
	return s


func engine(p: Array[BattleUnit], e: Array[BattleUnit], opening: StringName = &"neutral") -> BattleEngine:
	var b := BattleEngine.new()
	for u in p:
		u.is_party = true
	b.setup(p, e, opening, p[0].id, 7)
	return b


func types(ev: Array[Dictionary]) -> Array:
	return ev.map(func(x: Dictionary) -> String: return x.type)


func test_press_turns() -> void:
	var p := PressTurns.new()
	p.start(4)
	p.resolve("weak")
	check(p.full == 3 and p.half == 1, "weakness presses a full icon")
	p.resolve("normal")
	check(p.full == 3 and p.half == 0, "an ordinary action spends the half icon")
	p.resolve("miss")
	check_eq(p.total(), 1, "a miss costs two")
	p.start(4)
	p.pass_turn()
	p.pass_turn()
	check(p.full == 3 and p.half == 0, "passing twice costs one icon")
	p.start(4)
	for i in 8:
		check(not p.empty(), "weakness %d still has an icon" % i)
		p.resolve("weak")
	check(p.empty(), "four icons give exactly eight weakness hits")
	p.start(4)
	p.resolve("repel")
	check(p.empty(), "repel ends the phase")


func test_reactions() -> void:
	var foe := func(d: Dictionary) -> BattleUnit: return unit(d)
	var sword := unit({"weapon_type": &"sword"})
	var spell := sure({"element": &"fire", "anim": &"cast"})
	check_eq(BattleMath.reaction(sword, foe.call({"types": [&"axe"]}), sure()), &"weak", "sword beats axe")
	check_eq(BattleMath.reaction(sword, foe.call({"types": [&"lance"]}), sure()), &"resist", "sword loses to lance")
	check_eq(BattleMath.reaction(sword, foe.call({"types": [&"armored"]}), sure()), &"normal", "the triangles do not cross")
	check_eq(BattleMath.reaction(sword, foe.call({"types": [&"armored"]}), spell), &"weak", "spells beat armour")
	check_eq(BattleMath.reaction(sword, foe.call({"types": [&"armored"], "affinities": {&"fire": &"null"}}), spell), &"null", "immunity wins")
	check_eq(BattleMath.reaction(sword, foe.call({"affinities": {&"fire": &"weak"}}), spell), &"weak", "elemental weakness")
	check_eq(BattleMath.reaction(sword, foe.call({"affinities": {&"fire": &"null"}}), sure({"element": &"almighty"})), &"normal", "almighty ignores all")
	check_eq(BattleMath.reaction(sword, foe.call({"airborne": true}), BattleSkill.basic_shoot()), &"weak", "shots punish airborne foes")


func test_weakness_and_guard() -> void:
	var f := unit({"types": [&"axe"], "weapon_type": &"axe"})
	var b := engine([unit(), unit()], [f])
	b.start()
	b.use(b.current(), sure(), f)
	check(b.icons.half == 1 and b.icons.full == 1, "weapon advantage refunds half an icon")
	f.guarding = true
	b.use(b.current(), sure(), f)
	check(b.icons.half == 0 and b.icons.full == 1, "guarding denies the refund")


func test_drain_and_repel() -> void:
	var a := unit()
	var f := unit({"affinities": {&"fire": &"drain", &"ice": &"repel"}})
	f.hp = 500
	var b := engine([a], [f])
	b.start()
	b.use(a, sure({"element": &"fire", "anim": &"cast"}), f)
	check(f.hp > 500, "drain heals")
	b = engine([a], [f])
	b.start()
	a.hp = 1000
	b.use(a, sure({"element": &"ice", "anim": &"cast"}), f)
	check(a.hp < 1000, "repel hurts the attacker")


func test_openings() -> void:
	for open: StringName in [&"ground_stun", &"air_stun"]:
		var f := unit({"max_hp": 5000})
		var b := engine([unit()], [f], open)
		var ev := b.start()
		check("opening_strike" in types(ev), open + " has an opening strike")
		check_eq(5000 - f.hp, Formulas.opening_damage(5000, open), open + " damage")
		check(f.stunned and f.airborne == (open == &"air_stun"), open + " state")
		var after := b.use(b.current(), sure(), f)
		check("cannot_act" in types(after) and "recover" in types(after), open + " foe loses its first phase")
		check(b.party_phase and not f.stunned and not f.airborne, open + " returns to the party")
	var b2 := engine([unit()], [unit()], &"ambushed")
	b2.start()
	check(not b2.party_phase, "ambush gives foes the first phase")


func test_bonus_icon_lasts_one_phase() -> void:
	var b := engine([unit(), unit()], [unit({"max_hp": 9000})])
	b.bonus_icons = 1
	b.start()
	check_eq(b.icons.total(), 3, "bonus icon")
	for i in 3:
		b.guard(b.current())
	while not b.party_phase:
		BattleAI.act(b)
	check_eq(b.icons.total(), 2, "gone next time")


func test_buffs() -> void:
	var a := unit()
	var b := engine([a, unit()], [unit()])
	b.start()
	b.use(b.current(), sure({"kind": &"support", "target": &"all_allies", "buffs": {&"attack": 2}}))
	check_eq(a.stages[&"attack"], 2, "buff applied")
	a.add_stage(&"attack", 9)
	check_eq(a.stages[&"attack"], 3, "capped")
	for i in 3:
		a.end_phase()
	check_eq(a.stages[&"attack"], 0, "expires after three phases")


func test_finisher_kind() -> void:
	var b := engine([unit(), unit()], [unit({"max_hp": 1})])
	b.start()
	var who := b.current()
	b.use(who, sure())
	check(b.outcome == "victory" and b.finisher == "solo" and b.last_actor == who, "a one-person win is a solo finish")
	b = engine([unit(), unit()], [unit({"max_hp": 1})])
	b.start()
	b.guard(b.current())
	b.use(b.current(), sure())
	check_eq(b.finisher, "party", "a win everyone worked for is a party finish")


func test_invalid_actions() -> void:
	var a := unit({"max_mp": 3, "mp": 3})
	var b := engine([a], [unit()])
	b.start()
	check(b.use(a, sure({"mp_cost": 4})).is_empty(), "cannot overspend MP")
	check(b.use(b.enemies[0], sure()).is_empty(), "cannot act out of turn")
	a.ammo = 0
	check(not a.can_use(BattleSkill.basic_shoot()), "cannot shoot without ammo")


func test_dev_switches() -> void:
	DevMode.god_mode = true
	DevMode.free_skills = true
	var a := unit({"max_mp": 3, "mp": 3})
	var b := engine([a], [unit()], &"ambushed")
	b.start()
	while not b.party_phase:
		BattleAI.act(b)
	check_eq(a.hp, 1000, "god mode")
	check(a.can_use(sure({"mp_cost": 99})), "free skills")
	DevMode.god_mode = false
	DevMode.free_skills = false


func test_items() -> void:
	var heroes := GameState.active_members()
	heroes[1].hp = 0
	heroes[2].hp = 1
	var r := EncounterRequest.new()
	r.add_enemy(&"stray", 1)
	var b := BattleEngine.from_request(r, 3)
	b.start()
	var before := GameState.item_count(&"potion")
	var hurt: BattleUnit = b.party[2]
	b.use(b.current(), BattleSkill.from_item(Db.item(&"potion")), hurt)
	check_eq(heroes[2].hp, 61, "potion heals the real party member")
	check_eq(GameState.item_count(&"potion"), before - 1, "and is used up")
	b.use(b.current(), BattleSkill.from_item(Db.item(&"revive")), b.party[1])
	check(heroes[1].is_alive(), "revive works on the fallen")


func test_known_weakness_is_remembered() -> void:
	var r := EncounterRequest.new()
	r.add_enemy(&"stray", 1).add_enemy(&"stray", 1)
	var b := BattleEngine.from_request(r, 3)
	check_eq(String(b.enemies[1].name), "Stray B", "twins are told apart")
	b.enemies[0].learn(&"wind")
	check(BattleEngine.from_request(r).enemies[0].known.has(&"wind"), "known next time")


## Every location's level, both sides on autopilot.
func test_full_battles_end() -> void:
	var groups := [[&"stray", &"pike"], [&"hound", &"flicker", &"stray"], [&"warden", &"flicker"], [&"mauler", &"pike"]]
	for lv: int in [1, 9, 20, 40]:
		var wins := 0
		var rounds := 0
		for n in 24:
			for m: PartyMember in GameState.members.values():
				m.set_level(lv)
			var r := EncounterRequest.new()
			r.opening = EncounterRequest.OPENINGS[n % 4]
			for e in groups[n / 4 % 4]:
				r.add_enemy(e, lv)
			var b := BattleEngine.from_request(r, n + 1)
			b.start()
			var steps := 0
			while b.outcome == "" and steps < 400:
				BattleAI.act(b)
				steps += 1
			check(b.outcome != "", "battle %d at level %d ends" % [n, lv])
			wins += int(b.outcome == "victory")
			rounds += b.round_number
		print("  level %d: %d/24 wins, %.1f rounds" % [lv, wins, rounds / 24.0])
		check(wins >= 15, "level %d is winnable" % lv)
