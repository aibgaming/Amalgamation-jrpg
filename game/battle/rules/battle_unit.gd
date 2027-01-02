class_name BattleUnit
extends RefCounted
## Rules-side state of one combatant. Heroes write HP and MP straight through to
## their PartyMember, so the field sees the same numbers.

const AILMENT_TURNS := {
	&"burn": 3, &"poison": 3, &"shock": 2, &"confuse": 2, &"sleep": 2, &"freeze": 1,
}
const MAX_AMMO := 4

## Unique in this battle. Enemies get a suffix so two Strays can fight.
var id: StringName
var def_id: StringName
var name := ""
var is_party := false
var member: PartyMember
var level := 1
var stats := {}
var max_hp := 100
var max_mp := 30
var hp := 100:
	set(v):
		hp = clampi(v, 0, max_hp)
		if member:
			member.hp = hp
var mp := 30:
	set(v):
		mp = clampi(v, 0, max_mp)
		if member:
			member.mp = mp
## Matchup types when defending.
var types: Array = []
var weapon_type: StringName = &"sword"
var weapon_power := 0
var weapon_element: StringName = &"physical"
var armor := 0
var affinities := {}
var skills: Array[BattleSkill] = []
var color := Color.WHITE
var weight: StringName = &"light"
var icons := 1

var stages := {&"attack": 0, &"defense": 0, &"agility": 0}
var stage_turns := {&"attack": 0, &"defense": 0, &"agility": 0}
var guarding := false
var ailment: StringName
var ailment_turns := 0
## Carried in from action combat. Both end with the enemies' first phase.
var stunned := false
var airborne := false
var ammo := MAX_AMMO
## Elements and attack types the player has already tried on this kind of foe.
var known := {}


static func from_member(m: PartyMember) -> BattleUnit:
	var def := m.def()
	var u := BattleUnit.new()
	u.id = m.id
	u.def_id = m.id
	u.name = def.name.get_slice(" ", 0)
	u.is_party = true
	u.level = m.level
	u.stats = m.stats()
	u.max_hp = u.stats[&"hp"]
	u.max_mp = u.stats[&"mp"]
	u.hp = m.hp
	u.mp = m.mp
	u.member = m
	u.types = def.types.map(func(t: Variant) -> StringName: return StringName(t))
	u.weapon_type = m.weapon_type()
	# A hero counts as the weapon they are holding.
	if u.weapon_type not in u.types:
		u.types = u.types.filter(func(t: StringName) -> bool: return t == &"armored") + [u.weapon_type]
	u.weapon_power = m.weapon_power()
	if m.weapon:
		u.weapon_element = Db.weapon(m.weapon).element
	u.armor = m.armor_value()
	for e in Rules.ELEMENTS:
		u.affinities[e] = m.affinity(e)
	u.color = def.color
	for s in m.skills:
		if Db.skill(s).kind != &"passive":
			u.skills.append(BattleSkill.from_def(Db.skill(s)))
	return u


static func from_enemy(enemy_id: StringName, p_level: int, hp_ratio := 1.0, suffix := "") -> BattleUnit:
	var def := Db.enemy(enemy_id)
	var u := BattleUnit.new()
	u.id = StringName("%s%s" % [enemy_id, suffix])
	u.def_id = enemy_id
	u.name = def.name + suffix
	u.level = p_level
	u.stats = def.stats_at(p_level)
	u.max_hp = u.stats[&"hp"]
	u.max_mp = u.stats[&"mp"]
	u.hp = maxi(1, roundi(u.max_hp * hp_ratio))
	u.mp = u.max_mp
	u.types = def.types.map(func(t: Variant) -> StringName: return StringName(t))
	u.weapon_type = u.types[0] if not u.types.is_empty() else &"gauntlet"
	u.affinities = def.affinities.duplicate()
	u.weight = def.weight
	u.icons = def.turns
	u.color = Color("c2455f")
	for s in def.skills:
		u.skills.append(BattleSkill.from_def(Db.skill(StringName(s))))
	for e in Rules.ELEMENTS + Rules.WEAPON_TYPES:
		if GameState.flag(u._known_flag(e)):
			u.known[e] = true
	return u


func _known_flag(type: StringName) -> StringName:
	return StringName("known_%s_%s" % [def_id, type])


## Remembered between battles, so a weakness only has to be found once.
func learn(type: StringName) -> void:
	if not known.has(type):
		known[type] = true
		if not is_party and type != &"shot":
			GameState.set_flag(_known_flag(type))


func alive() -> bool:
	return hp > 0


func affinity(element: StringName) -> StringName:
	return StringName(affinities.get(element, &"normal"))


## How this unit takes an element or a weapon type, with nothing else in play.
func reaction_to(type: StringName) -> StringName:
	if type in Rules.ELEMENTS:
		return affinity(type)
	return [&"resist", &"normal", &"weak"][Rules.matchup(type, types) + 1]


func agility() -> float:
	return stats.get(&"agility", 10) * Rules.buff_multiplier(stages[&"agility"])


func hp_cost_of(skill: BattleSkill) -> int:
	return ceili(max_hp * skill.hp_cost_percent / 100.0)


func can_use(skill: BattleSkill) -> bool:
	if skill.category == &"shoot":
		return ammo > 0
	if skill.item and is_party and GameState.item_count(skill.id) < 1:
		return false
	if is_party and DevMode.free_skills:
		return true
	return mp >= skill.mp_cost and (skill.hp_cost_percent <= 0.0 or hp > hp_cost_of(skill))


func pay(skill: BattleSkill) -> void:
	if skill.category == &"shoot":
		ammo -= 1
	elif skill.item and is_party:
		GameState.remove_item(skill.id)
	elif not (is_party and DevMode.free_skills):
		mp -= skill.mp_cost
		hp -= hp_cost_of(skill)


func add_stage(stat: StringName, amount: int) -> int:
	var before: int = stages[stat]
	stages[stat] = clampi(before + amount, -Rules.BUFF_STAGE_MAX, Rules.BUFF_STAGE_MAX)
	stage_turns[stat] = Rules.BUFF_TURNS if stages[stat] != 0 else 0
	return stages[stat] - before


func set_ailment(kind: StringName) -> void:
	ailment = kind
	ailment_turns = AILMENT_TURNS.get(kind, 0)


func cannot_act() -> bool:
	return stunned or ailment in [&"sleep", &"freeze"]


func clear_on_down() -> void:
	for stat: StringName in stages:
		stages[stat] = 0
		stage_turns[stat] = 0
	guarding = false
	set_ailment(&"")
	stunned = false
	airborne = false


## Called when this unit's side ends a phase. Returns the stats that wore off.
func end_phase() -> Array[StringName]:
	var expired: Array[StringName] = []
	for stat: StringName in stages:
		if stage_turns[stat] > 0:
			stage_turns[stat] -= 1
			if stage_turns[stat] == 0:
				stages[stat] = 0
				expired.append(stat)
	return expired
