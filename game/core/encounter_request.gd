class_name EncounterRequest
extends RefCounted
## Everything a turn-based battle needs to know about how it started.

const OPENINGS: Array[StringName] = [&"ground_stun", &"air_stun", &"ambushed", &"neutral"]

## Each entry: {id: StringName, level: int, hp_ratio: float, spawn_id: StringName}
var enemies: Array[Dictionary] = []
## ground_stun/air_stun: party acts first with opening damage. ambushed: enemies
## act first. neutral: scripted and boss fights, party first, no bonus.
var opening: StringName = &"neutral"
## Who landed the stun; plays the opening animation.
var character_id: StringName
var weapon_type: StringName = &"sword"
## Backdrop: a biome or location id for the battle arena.
var arena: StringName
var bgm: StringName = &"battle"
var can_escape := true
var is_boss := false


func add_enemy(id: StringName, level: int, hp_ratio := 1.0, spawn_id: StringName = &"") -> EncounterRequest:
	enemies.append({"id": id, "level": level, "hp_ratio": hp_ratio, "spawn_id": spawn_id})
	return self


func party_first() -> bool:
	return opening != &"ambushed"


func bonus_turns() -> int:
	match opening:
		&"air_stun": return Rules.AIR_STUN_BONUS_TURNS
		&"ground_stun": return Rules.GROUND_STUN_BONUS_TURNS
	return 0
