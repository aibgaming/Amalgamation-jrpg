extends TestCase
## The puzzle in each boss fight, and what the field notes remember of it.

const BOSSES: Array[StringName] = [&"night_shift", &"tenant", &"mother_crucible", &"last_ferry", &"ovi", &"partition"]


func _fight(id: StringName) -> BattleEngine:
	GameState.new_game()
	var hero := BattleUnit.new()
	hero.id = &"hero"
	hero.is_party = true
	hero.stats = {&"strength": 10, &"magic": 10, &"endurance": 10, &"agility": 99, &"luck": 5}
	hero.max_hp = 9999
	hero.hp = 9999
	hero.types = [&"sword"]
	hero.icons = 4
	var foe := BattleUnit.from_enemy(id, 10)
	foe.max_hp = 99999
	foe.hp = 99999
	var b := BattleEngine.new()
	b.setup([hero] as Array[BattleUnit], [foe] as Array[BattleUnit], &"neutral", &"hero", 7)
	b.start()
	return b


func _sure(d := {}) -> BattleSkill:
	var s := BattleSkill.new()
	s.accuracy = 99.0
	s.critical = -9.0
	s.power = 50.0
	s.anim = &"cast" if d.has("element") else &"attack"
	for k: String in d:
		s.set(k, d[k])
	return s


func _hit(b: BattleEngine, s: BattleSkill) -> Array[Dictionary]:
	return b.use(b.current(), s, b.enemies[0])


func _pass_round(b: BattleEngine) -> void:
	var from := b.round_number
	while b.round_number == from and b.outcome == "":
		b.pass_turn(b.current())


func _affinity(ev: Array[Dictionary]) -> String:
	for e in ev:
		if e.type == "damage":
			return String(e.affinity)
		if e.type == "null":
			return "null"
	return ""


func test_every_boss_has_a_puzzle_to_note() -> void:
	for id in BOSSES:
		var g := BossGimmick.of(id)
		check(g != null and g.clue() != "", "%s gives a clue" % id)
		check(g.notes().size() >= 2, "%s has notes to find" % id)
	check(BossGimmick.of(&"stray") == null, "ordinary foes have none")


func test_coils_charge_and_vent() -> void:
	var b := _fight(&"night_shift")
	_pass_round(b)
	check_eq(b.gimmick.charge, 2, "charges on the second round")
	var shot := BattleSkill.basic_shoot()
	shot.accuracy = 99.0
	_hit(b, shot)
	check_eq(b.gimmick.charge, 0, "shots vent it")
	check(b.gimmick.knows(&"vent"), "and the party notes that")
	while b.party_phase:
		b.pass_turn(b.current())
	check_eq(b.icons.total(), b.enemies[0].icons - 1, "it loses a turn")
	check_eq(b.gimmick.fury, 1.0, "and does not rage")


func test_crows_soak_hits() -> void:
	var b := _fight(&"tenant")
	_hit(b, _sure())
	check_eq(b.gimmick.crows, 2, "one hit, one crow")
	_hit(b, _sure({"element": &"fire"}))
	check_eq(b.gimmick.crows, 0, "fire clears the rest")
	_pass_round(b)
	check_eq(b.gimmick.crows, 0, "gone for a round")
	_pass_round(b)
	check_eq(b.gimmick.crows, 3, "then back")


func test_chilled_glass_breaks() -> void:
	var b := _fight(&"mother_crucible")
	check_eq(_affinity(_hit(b, _sure())), "resist", "molten glass resists weapons")
	_hit(b, _sure({"element": &"ice"}))
	check_eq(_affinity(_hit(b, _sure())), "weak", "brittle glass does not")
	_pass_round(b)
	check(not b.gimmick.brittle, "it melts again")


func test_tide_rises_and_falls() -> void:
	var b := _fight(&"last_ferry")
	check_eq(b.gimmick.tide, 1, "the first mark")
	_hit(b, _sure({"element": &"volt"}))
	check_eq(b.gimmick.tide, 0, "volt drives it back")
	_pass_round(b)
	_pass_round(b)
	_pass_round(b)
	check_eq(b.gimmick.tide, 3, "left alone it reaches the top")
	while b.party_phase:
		b.pass_turn(b.current())
	check(b.gimmick.fury > 1.0, "and breaks")


func test_ovi_reads_repeats() -> void:
	var b := _fight(&"ovi")
	check_eq(_affinity(_hit(b, _sure({"element": &"ice"}))), "normal", "new")
	check_eq(_affinity(_hit(b, _sure({"element": &"ice"}))), "resist", "seen")
	check_eq(_affinity(_hit(b, _sure({"element": &"fire"}))), "normal", "new again")


func test_doors_take_turns() -> void:
	var b := _fight(&"partition")
	var spell := _sure({"element": &"fire"})
	check_eq(b.known_affinity(b.current(), b.enemies[0], spell), "unknown", "nothing known at first")
	check_eq(_affinity(_hit(b, spell)), "null", "the white door stops magic")
	check(not b.enemies[0].known.has(&"fire"), "which teaches nothing about fire itself")
	check_eq(b.known_affinity(b.current(), b.enemies[0], spell), "null", "the menu now warns about it")
	check(_affinity(_hit(b, _sure())) != "null", "weapons pass")
	_pass_round(b)
	check_eq(_affinity(_hit(b, _sure())), "null", "the black door stops weapons")
	check(_affinity(_hit(b, spell)) != "null", "magic passes")


func test_field_notes_only_show_what_is_known() -> void:
	var b := _fight(&"tenant")
	var foe := b.enemies[0]
	check_eq(FieldNotes.known(foe, &"fire"), &"unknown", "not tried yet")
	_hit(b, _sure({"element": &"fire"}))
	check_eq(FieldNotes.known(foe, &"fire"), &"weak", "tried once")
	check_eq(FieldNotes.known(b.party[0], &"axe"), &"resist", "heroes know themselves")
	var notes := FieldNotes.new()
	add_child(notes)
	notes.size = Vector2(1920, 1080)
	notes.open(b)
	var e := InputEventAction.new()
	e.action = &"battle_analyze"
	e.pressed = true
	check(notes.handle(e) and not notes.active, "the same button closes them")
	notes.queue_free()
