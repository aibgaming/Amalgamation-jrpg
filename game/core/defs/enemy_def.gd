class_name EnemyDef
extends GameDef

var types: Array = []                ## matchup types when defending; first is its attack type
var weight: StringName = &"light"    ## light: launched and pulled in; heavy: player grapples to it; boss
var base: Dictionary = {}
var growth: Dictionary = {}
var affinities: Dictionary = {}
var skills: Array = []
var turns: int = 1                   ## press-turn icons it contributes
var stamina: float = 60.0            ## drained by parries and hits; empty = stunned
var move_speed: float = 3.5
var aggro_range: float = 9.0
var attack_power: float = 30.0       ## field hit power, same scale as Formulas.damage
var xp: int = 20
var money: int = 10
var drops: Dictionary = {}           ## item id -> chance 0..1
var model: StringName                ## assets/enemies/<model>; empty = id
var tint: Color = Color.WHITE         ## multiplies the model colour for regional variants
var behavior: StringName = &"melee"  ## melee, ranged, charger, flyer, boss


func stats_at(level: int) -> Dictionary:
	var out := {}
	for s in Rules.STATS:
		out[s] = floori(base.get(s, 1) + growth.get(s, 0) * (level - 1))
	return out


func xp_at(level: int) -> int:
	return roundi(xp * (1.0 + 0.18 * (level - 1)))


func money_at(level: int) -> int:
	return roundi(money * (1.0 + 0.12 * (level - 1)))
