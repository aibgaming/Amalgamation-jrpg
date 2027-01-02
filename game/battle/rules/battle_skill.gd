class_name BattleSkill
extends RefCounted
## One battle action: a skill, an item, or a basic command, in a single shape.

var id: StringName
var name := ""
var description := ""
## attack, skill, shoot or item. Decides the ready pose and the cost.
var category: StringName = &"skill"
## attack, heal or support.
var kind: StringName = &"attack"
## As SkillDef.target, plus fallen_ally.
var target: StringName = &"one_enemy"
var element: StringName = &"physical"
## Matchup type. Empty means the user's weapon; "shot" sits outside the triangles.
var weapon: StringName
var power := 100.0
var hits := 1
var accuracy := 0.95
var critical := 0.05
var mp_cost := 0
var hp_cost_percent := 0.0
var buffs := {}
var ailment: StringName
var ailment_chance := 0.0
var anim: StringName = &"cast"
## Set when this action came from the bag.
var item: ItemDef


static func from_def(def: SkillDef) -> BattleSkill:
	var s := BattleSkill.new()
	for key in [&"id", &"name", &"description", &"kind", &"target", &"element", &"power", &"hits", &"accuracy",
			&"critical", &"mp_cost", &"hp_cost_percent", &"buffs", &"ailment", &"ailment_chance", &"anim"]:
		s.set(key, def.get(key))
	return s


static func from_item(def: ItemDef) -> BattleSkill:
	var s: BattleSkill
	if def.skill:
		s = from_def(Db.skill(def.skill))
		s.mp_cost = 0
		s.hp_cost_percent = 0.0
	else:
		s = BattleSkill.new()
		s.kind = &"heal"
	s.id = def.id
	s.name = def.name
	s.description = def.description
	s.category = &"item"
	s.target = &"fallen_ally" if def.revive else def.target
	s.anim = &"item"
	s.item = def
	return s


static func basic_attack(user: BattleUnit) -> BattleSkill:
	var s := BattleSkill.new()
	s.id = &"attack"
	s.name = "Attack"
	s.category = &"attack"
	s.element = user.weapon_element
	s.critical = 0.08
	s.anim = &"attack"
	return s


static func basic_shoot() -> BattleSkill:
	var s := BattleSkill.new()
	s.id = &"shoot"
	s.name = "Shoot"
	s.description = "Three quick shots. Ignores weapon matchups and punishes airborne foes."
	s.category = &"shoot"
	s.weapon = &"shot"
	s.power = 32.0
	s.hits = 3
	s.critical = 0.12
	s.anim = &"shoot"
	return s


func targets_enemies() -> bool:
	return target in [&"one_enemy", &"all_enemies"]


func is_multi() -> bool:
	return target in [&"all_enemies", &"all_allies"]


## True for weapon swings, which run up to the target. Spells and shots do not.
func is_melee() -> bool:
	return kind == &"attack" and category != &"shoot" and anim in [&"attack", &"skill", &"finisher"]


func cost_text(user: BattleUnit) -> String:
	if hp_cost_percent > 0.0:
		return "%d HP" % user.hp_cost_of(self)
	return "%d MP" % mp_cost if mp_cost > 0 else ""
