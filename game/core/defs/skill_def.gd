class_name SkillDef
extends GameDef

var kind: StringName = &"attack"
var element: StringName = &"physical"
var target: StringName = &"one_enemy"
var power: float = 0.0               ## 100 = basic attack; for heals, percent of caster magic x3
var hits: int = 1
var accuracy: float = 0.95
var critical: float = 0.05
var mp_cost: int = 0
var hp_cost_percent: float = 0.0
var buffs: Dictionary = {}           ## attack/defense/agility -> stages, applied to the target
var ailment: StringName
var ailment_chance: float = 0.0
var passive: Dictionary = {}         ## stat -> percent bonus, for kind passive
var anim: StringName = &"cast"       ## character animation
var vfx: StringName                  ## effect id; empty = element
