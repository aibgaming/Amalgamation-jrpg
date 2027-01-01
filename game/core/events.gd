extends Node
## Global signal bus. Only signals that cross folder ownership belong here.

@warning_ignore_start("unused_signal")
# Real-time combat
signal enemy_aggroed(enemy: Node)
signal enemy_stunned(enemy: Node, in_air: bool)
signal enemy_killed_in_field(enemy_id: StringName, level: int, spawn_id: StringName)
signal parry_performed(character_id: StringName)
signal perfect_dodge_performed(character_id: StringName)
signal field_leader_changed(character_id: StringName)
signal field_weapon_changed(character_id: StringName, weapon_id: StringName)
# Encounter handoff
signal encounter_starting(request: EncounterRequest)
signal encounter_ended(request: EncounterRequest, result: EncounterResult)
# Progression
signal party_changed
signal member_leveled_up(character_id: StringName, old_level: int, new_level: int, new_skills: Array)
signal xp_awarded(report: Array)
signal inventory_changed(item_id: StringName, count: int)
signal money_changed(amount: int)
signal flag_changed(flag: StringName, value: Variant)
signal chapter_changed(chapter: int)
# World
signal location_entered(location_id: StringName)
signal location_unlocked(location_id: StringName)
signal toast(text: String)
