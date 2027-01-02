class_name Rules
extends RefCounted
## Shared game constants and the two weapon triangles. No state.

const PARTY_SIZE := 4
const LATE_JOIN_LEVEL := 20                ## from here, newcomers wear their join_weapon and join_armor
const LEVEL_CAP := 99

const STATS: Array[StringName] = [&"hp", &"mp", &"strength", &"magic", &"endurance", &"agility", &"luck"]
const ELEMENTS: Array[StringName] = [&"physical", &"fire", &"ice", &"volt", &"wind", &"light", &"dark", &"almighty"]
const AFFINITIES: Array[StringName] = [&"weak", &"normal", &"resist", &"null", &"drain", &"repel"]
const BUFF_STATS: Array[StringName] = [&"attack", &"defense", &"agility"]
const BUFF_STAGE_MAX := 3
const BUFF_TURNS := 3
const AILMENTS: Array[StringName] = [&"burn", &"freeze", &"shock", &"poison", &"sleep", &"confuse"]
const SKILL_KINDS: Array[StringName] = [&"attack", &"heal", &"support", &"passive"]
const TARGETS: Array[StringName] = [&"one_enemy", &"all_enemies", &"one_ally", &"all_allies", &"self"]
const WEAPON_TYPES: Array[StringName] = [&"sword", &"lance", &"axe", &"gauntlet", &"magic"]
## Matchup types are the weapon types plus the armoured class.
const MATCHUP_TYPES: Array[StringName] = [&"sword", &"lance", &"axe", &"gauntlet", &"magic", &"armored"]
const WEIGHT_CLASSES: Array[StringName] = [&"light", &"heavy", &"boss"]

## key beats value. Blade triangle: sword > axe > lance > sword.
## Force triangle: magic > armored > gauntlet > magic.
const BEATS := {
	&"sword": &"axe", &"axe": &"lance", &"lance": &"sword",
	&"magic": &"armored", &"armored": &"gauntlet", &"gauntlet": &"magic",
}
const ADVANTAGE_MULT := 1.3
const DISADVANTAGE_MULT := 0.75
const AFFINITY_MULT := {
	&"weak": 1.5, &"normal": 1.0, &"resist": 0.5, &"null": 0.0, &"drain": -1.0, &"repel": 0.0,
}

## An enemy this many levels under the party average dies to a field deathblow
## instead of starting a battle.
const DEATHBLOW_LEVEL_GAP := 3
## Fraction of max HP removed from every enemy when the battle opens.
const GROUND_STUN_OPENING := 0.15
const AIR_STUN_OPENING := 0.30
## Extra press-turn icons on the first player phase.
const GROUND_STUN_BONUS_TURNS := 0
const AIR_STUN_BONUS_TURNS := 1


## 1 = attacker has the advantage, -1 = disadvantage, 0 = neutral.
## A defender can hold several types (an armoured lancer is ["lance", "armored"]).
static func matchup(attack_type: StringName, defender_types: Array) -> int:
	var score := 0
	for t in defender_types:
		if BEATS.get(attack_type, &"") == StringName(t):
			score += 1
		elif BEATS.get(StringName(t), &"") == attack_type:
			score -= 1
	return clampi(score, -1, 1)


static func matchup_multiplier(attack_type: StringName, defender_types: Array) -> float:
	match matchup(attack_type, defender_types):
		1: return ADVANTAGE_MULT
		-1: return DISADVANTAGE_MULT
	return 1.0


static func buff_multiplier(stage: int) -> float:
	return 1.0 + 0.2 * clampi(stage, -BUFF_STAGE_MAX, BUFF_STAGE_MAX)


static func can_deathblow(enemy: EnemyDef, enemy_level: int, party_level: int) -> bool:
	return enemy.weight != &"boss" and party_level - enemy_level >= DEATHBLOW_LEVEL_GAP
