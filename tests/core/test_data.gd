extends TestCase
## Every cross reference and enum in game/data must resolve.


func test_files_parse() -> void:
	check(Db.problems.is_empty(), "\n".join(Db.problems))
	for table in Db.TABLES:
		check(not Db.ids(table).is_empty(), "%s is empty" % table)


func _all_in(values: Array, allowed: Array, where: String) -> void:
	for v in values:
		check(StringName(v) in allowed, "%s: unknown '%s'" % [where, v])


func test_characters() -> void:
	for id in Db.ids(&"characters"):
		var d := Db.character(id)
		_all_in(d.types, Rules.MATCHUP_TYPES, id)
		_all_in(d.weapon_types, Rules.WEAPON_TYPES, id)
		_all_in(d.skills.keys(), Db.ids(&"skills"), id)
		_all_in(d.affinities.keys(), Rules.ELEMENTS, id)
		_all_in(d.affinities.values(), Rules.AFFINITIES, id)
		_all_in(Rules.STATS, d.base.keys(), id)
		_all_in([d.start_weapon], Db.ids(&"weapons"), id)
		_all_in([d.start_armor], Db.ids(&"gear"), id)
		if d.join_weapon:
			_all_in([d.join_weapon], Db.ids(&"weapons"), id)
			_all_in([d.join_armor], Db.ids(&"gear"), id)


func test_enemies() -> void:
	for id in Db.ids(&"enemies"):
		var d := Db.enemy(id)
		check(not d.types.is_empty(), "%s has no type" % id)
		_all_in(d.types, Rules.MATCHUP_TYPES, id)
		_all_in([d.weight], Rules.WEIGHT_CLASSES, id)
		_all_in(d.skills, Db.ids(&"skills"), id)
		_all_in(d.affinities.keys(), Rules.ELEMENTS, id)
		_all_in(d.affinities.values(), Rules.AFFINITIES, id)
		_all_in(d.drops.keys(), Db.ids(&"items") + Db.ids(&"weapons") + Db.ids(&"gear"), id)


func test_rival_uses_their_character_model() -> void:
	var model := Assets.enemy_model(&"ovi")
	check(model is not StandInVisual, "ovi has a model")
	model.free()


func test_skills() -> void:
	for id in Db.ids(&"skills"):
		var d := Db.skill(id)
		_all_in([d.kind], Rules.SKILL_KINDS, id)
		_all_in([d.element], Rules.ELEMENTS, id)
		_all_in([d.target], Rules.TARGETS, id)
		_all_in(d.buffs.keys(), Rules.BUFF_STATS, id)
		if d.ailment:
			_all_in([d.ailment], Rules.AILMENTS, id)


func test_equipment_and_items() -> void:
	for id in Db.ids(&"weapons"):
		_all_in([Db.weapon(id).type], Rules.WEAPON_TYPES, id)
		_all_in([Db.weapon(id).element], Rules.ELEMENTS, id)
	for id in Db.ids(&"gear"):
		_all_in([Db.gear(id).slot], [&"armor", &"accessory"], id)
	for id in Db.ids(&"items"):
		if Db.item(id).skill:
			_all_in([Db.item(id).skill], Db.ids(&"skills"), id)
	var seen := {}
	for table in [&"items", &"weapons", &"gear"]:
		for id in Db.ids(table):
			check(not seen.has(id), "%s is in two inventory tables" % id)
			seen[id] = true


func test_chapters() -> void:
	for id in Db.ids(&"chapters"):
		_all_in([Db.chapter(int(String(id))).location], Db.ids(&"locations"), id)
