class_name BattleAI
extends RefCounted
## Picks actions for enemies, and for anyone confused. It only knows the
## reactions it has already seen, exactly like the player.


static func act(engine: BattleEngine) -> Array[Dictionary]:
	var user := engine.current()
	if user.ailment == &"confuse":
		return _act_confused(engine, user)
	var pick := choose(engine, user)
	return engine.use(user, pick[0], pick[1]) if not pick.is_empty() else engine.pass_turn(user)


## The best [skill, target] for this unit right now, or an empty list.
static func choose(engine: BattleEngine, user: BattleUnit) -> Array:
	var best: BattleSkill
	var best_target: BattleUnit
	var best_score := 0.0
	var options: Array[BattleSkill] = [BattleSkill.basic_attack(user)]
	options.append_array(user.skills)
	for skill in options:
		if not user.can_use(skill):
			continue
		for target in engine.valid_targets(user, skill):
			var score := _score(engine, user, skill, target) * engine.rng.randf_range(0.7, 1.3)
			if score > best_score:
				best_score = score
				best = skill
				best_target = target
	return [best, best_target] if best else []


## A confused unit swings at random foes and sometimes wastes the turn.
static func _act_confused(engine: BattleEngine, user: BattleUnit) -> Array[Dictionary]:
	if engine.rng.randf() < 0.4:
		return engine.waste_turn(user, &"confuse")
	var foes := engine.living(engine.foes_of(user))
	return engine.use(user, BattleSkill.basic_attack(user), foes[engine.rng.randi() % foes.size()])


static func _score(engine: BattleEngine, user: BattleUnit, skill: BattleSkill, t: BattleUnit) -> float:
	match skill.kind:
		&"attack":
			var react := engine.known_affinity(user, t, skill)
			var mult: float = {"weak": 1.6, "normal": 1.0, "resist": 0.6, "null": 0.0, "drain": 0.0, "repel": 0.0, "unknown": 1.1}[react]
			var dmg := BattleMath.damage(user, t, skill) * skill.hits
			var score := (minf(float(dmg) / maxf(1.0, t.hp), 1.0) + 0.1) * mult
			if skill.is_multi():
				score *= 0.5 + 0.3 * engine.valid_targets(user, skill).size()
			return score
		&"heal":
			var missing := 1.0 - float(t.hp) / t.max_hp
			# A guest looks after the party first.
			if user == engine.guest:
				return missing * 2.0 if missing > 0.35 else 0.0
			return missing * 0.8 if missing > 0.5 else 0.0
		&"support":
			for stat: StringName in skill.buffs:
				if t.stages[stat] * signi(int(skill.buffs[stat])) <= 0:
					return 0.3
	return 0.0
