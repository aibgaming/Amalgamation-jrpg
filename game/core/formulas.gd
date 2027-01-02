class_name Formulas
extends RefCounted
## Damage and XP maths used by both the field and turn-based battles. No state.


## Damage before random variance. `power` is 100 for a basic battle attack; field
## light hits use roughly 20-35. Stats are final stats (see PartyMember.stats()).
## Returns a negative number when the target drains the element.
static func damage(power: float, attacker: Dictionary, defender: Dictionary, opts: Dictionary = {}) -> int:
	var element: StringName = opts.get("element", &"physical")
	var physical: bool = element == &"physical" and opts.get("attack_type", &"") != &"magic"
	var atk: float = attacker.get(&"strength" if physical else &"magic", 1)
	atk += float(opts.get("weapon_power", 0))
	var def: float = defender.get(&"endurance", 1) + float(opts.get("armor", 0))
	var affinity: float = Rules.AFFINITY_MULT[opts.get("affinity", &"normal")]
	if element == &"almighty":
		affinity = 1.0
	if is_zero_approx(affinity):
		return 0
	var base := power / 100.0 * atk * atk / maxf(1.0, atk + def) * 2.2
	base *= Rules.matchup_multiplier(opts.get("attack_type", &""), opts.get("defender_types", []))
	base *= Rules.buff_multiplier(opts.get("attack_stage", 0))
	base /= Rules.buff_multiplier(opts.get("defense_stage", 0))
	if opts.get("critical", false):
		base *= 1.5
	if opts.get("guarding", false):
		base *= 0.5
	return int(signf(affinity) * maxf(1.0, roundf(base * absf(affinity))))


static func opening_damage(max_hp: int, opening: StringName) -> int:
	match opening:
		&"air_stun": return ceili(max_hp * Rules.AIR_STUN_OPENING)
		&"ground_stun": return ceili(max_hp * Rules.GROUND_STUN_OPENING)
	return 0


## XP needed to go from `level` to `level + 1`.
static func xp_to_next(level: int) -> int:
	return floori(30.0 * pow(level, 1.5) + 20.0 * level)


## Catch-up scaling: under-levelled members gain more, over-levelled ones less.
static func xp_scale(member_level: int, enemy_level: int) -> float:
	return clampf(1.0 + 0.15 * (enemy_level - member_level), 0.1, 2.5)
