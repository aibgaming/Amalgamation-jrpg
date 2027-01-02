class_name BattleMath
extends RefCounted
## What a battle adds on top of Formulas: how elements and the weapon triangles
## merge into one reaction, and who gets hit.

const AIRBORNE_MULT := 1.25


## The element or weapon type that reactions and discoveries are filed under.
static func attack_type_of(user: BattleUnit, skill: BattleSkill) -> StringName:
	if skill.weapon == &"shot" or skill.element not in [&"physical"]:
		return skill.weapon if skill.weapon == &"shot" else skill.element
	return skill.weapon if skill.weapon else user.weapon_type


static func is_spell(skill: BattleSkill) -> bool:
	return skill.element != &"physical" and not skill.is_melee()


## Which side of the triangles the attack fights on.
static func matchup_type(user: BattleUnit, skill: BattleSkill) -> StringName:
	if skill.weapon:
		return skill.weapon
	return &"magic" if is_spell(skill) else user.weapon_type


## One reaction from element and matchup together. An elemental weakness or
## immunity always wins; otherwise weapon advantage counts as a weakness.
static func reaction(user: BattleUnit, target: BattleUnit, skill: BattleSkill) -> StringName:
	if skill.element == &"almighty":
		return &"normal"
	if skill.weapon == &"shot" and target.airborne:
		return &"weak"
	var aff := target.affinity(skill.element)
	var edge := Rules.matchup(matchup_type(user, skill), target.types)
	match aff:
		&"normal":
			return [&"resist", &"normal", &"weak"][edge + 1]
		&"resist":
			return &"normal" if edge > 0 else &"resist"
	return aff


static func hit_chance(user: BattleUnit, target: BattleUnit, skill: BattleSkill) -> float:
	if target.stunned or target.airborne or target.ailment in [&"sleep", &"shock", &"freeze"]:
		return 1.0
	return clampf(skill.accuracy * lerpf(1.0, user.agility() / maxf(1.0, target.agility()), 0.2), 0.2, 1.0)


static func crit_chance(user: BattleUnit, target: BattleUnit, skill: BattleSkill) -> float:
	if is_spell(skill) or target.guarding:
		return 0.0
	if target.ailment in [&"shock", &"freeze"]:
		return 1.0
	var luck: float = user.stats.get(&"luck", 5) - target.stats.get(&"luck", 5)
	return clampf(skill.critical + luck * 0.004, 0.0, 0.6)


## Damage of one hit before the random spread. Always positive.
static func damage(user: BattleUnit, target: BattleUnit, skill: BattleSkill, crit := false) -> int:
	var spell := is_spell(skill)
	var aff := target.affinity(skill.element)
	if aff in [&"drain", &"repel", &"null"]:
		aff = &"normal"
	if skill.weapon == &"shot" and target.airborne:
		aff = &"weak"
	var amount := float(Formulas.damage(skill.power, user.stats, target.stats, {
		# A flaming sword still swings with strength, so only spells pass their element.
		"element": skill.element if spell else &"physical",
		"attack_type": matchup_type(user, skill),
		"defender_types": target.types, "affinity": aff,
		"weapon_power": user.weapon_power, "armor": target.armor,
		"attack_stage": user.stages[&"attack"], "defense_stage": target.stages[&"defense"],
		"critical": crit, "guarding": target.guarding,
	}))
	if user.ailment == &"burn" and not spell:
		amount *= 0.75
	if target.airborne:
		amount *= AIRBORNE_MULT
	return maxi(1, roundi(amount))


static func heal_amount(user: BattleUnit, target: BattleUnit, skill: BattleSkill) -> int:
	if skill.item:
		return skill.item.hp + ceili(target.max_hp * skill.item.hp_percent / 100.0)
	return roundi(user.stats.get(&"magic", 1) * 3.0 * skill.power / 100.0)
