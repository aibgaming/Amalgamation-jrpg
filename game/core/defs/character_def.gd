class_name CharacterDef
extends GameDef

var title: String
var gender: String                   ## he, she or they, for text
var color: Color = Color.WHITE
var types: Array = []                ## matchup types when defending
var weapon_types: Array = []         ## weapon types this character can equip
var start_weapon: StringName
var start_armor: StringName
var join_weapon: StringName          ## better gear worn from the first visit, for late joiners
var join_armor: StringName
var base: Dictionary = {}            ## stats at level 1
var growth: Dictionary = {}          ## stat gain per level
var affinities: Dictionary = {}      ## element -> affinity, missing = normal
var skills: Dictionary = {}          ## skill id -> level learned
var stamina: float = 100.0           ## field guard/dodge stamina
var join_chapter: int = 1


func stats_at(level: int) -> Dictionary:
	var out := {}
	for s in Rules.STATS:
		out[s] = floori(base.get(s, 1) + growth.get(s, 0) * (level - 1))
	return out
