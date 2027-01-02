class_name CombatHit
extends RefCounted
## One resolved contact between an attacker and a victim.

var attacker: CombatActor
var victim: CombatActor
var move: CombatMove
var damage := 0.0
var stamina := 0.0
## Flat, normalised direction the victim is pushed.
var direction := Vector3.FORWARD
## 1 advantage, -1 disadvantage, 0 even.
var matchup := 0
var ranged := false


static func build(from: CombatActor, to: CombatActor, with: CombatMove, dir: Vector3, is_ranged := false) -> CombatHit:
	var hit := CombatHit.new()
	var tuning := from.tuning
	hit.attacker = from
	hit.victim = to
	hit.move = with
	hit.ranged = is_ranged
	dir.y = 0.0
	hit.direction = dir.normalized() if dir.length_squared() > 0.0001 else from.facing
	hit.matchup = Rules.matchup(from.weapon, to.types)
	hit.damage = maxf(Formulas.damage(with.damage * from.hit_power, from.stats, to.stats, {
		"attack_type": from.weapon, "defender_types": to.types, "weapon_power": from.weapon_power,
		"armor": to.armor, "affinity": to.affinity_to(from), "element": from.element,
	}), 0.0)
	var level_mult := clampf(1.0 + 0.06 * (from.level - to.level), 0.5, 2.0)
	hit.stamina = with.stamina * from.stamina_power * level_mult
	if hit.matchup > 0:
		hit.stamina *= tuning.advantage_stamina
	elif hit.matchup < 0:
		hit.stamina *= tuning.disadvantage_stamina
	return hit
