extends Node
## Handoff between the field and turn-based battles.
##
## Field:  Encounters.start(request); then listen to Events.encounter_ended.
## Battle: read Encounters.current in _ready(); on a win call
##         Encounters.grant(result) to show the rewards, then Encounters.finish(result).

const BATTLE_SCENE := "res://game/battle/battle.tscn"

var current: EncounterRequest
var _field: Node


func is_active() -> bool:
	return current != null


## Detaches the field scene with its state intact and opens the battle.
func start(request: EncounterRequest) -> void:
	if current != null:
		push_warning("Encounter already running; ignored")
		return
	if request.enemies.is_empty():
		push_error("Encounter needs at least one enemy")
		return
	current = request
	Events.encounter_starting.emit(request)
	_open_battle.call_deferred()


func _open_battle() -> void:
	var ambushed := current.opening == &"ambushed"
	Shatter.capture(SceneRouter, Color("ff3355") if ambushed else GameState.active_members()[0].def().color)
	_field = SceneRouter.detach_current()
	SceneRouter.show_scene(BATTLE_SCENE)


## Adds XP, money and drops to the party once. Safe to call more than once.
func grant(result: EncounterResult) -> EncounterResult:
	if result.rewarded or result.outcome != &"victory" or current == null:
		return result
	result.rewarded = true
	var kills: Array[Dictionary] = []
	for e in current.enemies:
		var def := Db.enemy(e.id)
		kills.append({"xp": def.xp_at(e.level), "level": e.level})
		result.xp += def.xp_at(e.level)
		result.money += def.money_at(e.level)
		for item_id: StringName in def.drops:
			if randf() < def.drops[item_id]:
				result.items[item_id] = result.items.get(item_id, 0) + 1
	result.level_report = GameState.award_xp(kills)
	GameState.add_money(result.money)
	for item_id: StringName in result.items:
		GameState.add_item(item_id, result.items[item_id])
	return result


## Closes the battle, restores the field and announces the result.
func finish(result: EncounterResult) -> void:
	if current == null:
		push_error("No encounter to finish")
		return
	grant(result)
	var request := current
	current = null
	if result.outcome == &"victory":
		for e in request.enemies:
			GameState.mark_defeated(e.spawn_id)
	elif result.outcome == &"defeat":
		GameState.recover_from_defeat()
	SceneRouter.restore(_field)
	_field = null
	Events.encounter_ended.emit(request, result)


## Closes the battle behind a wipe in the finisher's colour.
func leave(result: EncounterResult) -> void:
	var accent := Db.character(result.finisher_id).color if result.finisher_id and Db.has_def(&"characters", result.finisher_id) else Color("ff3355")
	await SceneRouter.curtain.close(accent)
	finish(result)
	await get_tree().process_frame
	SceneRouter.curtain.open()


## Rewards for a deathblow in the field, where no battle happens.
func field_kill(enemy_id: StringName, level: int, spawn_id: StringName = &"") -> Array:
	var def := Db.enemy(enemy_id)
	GameState.add_money(def.money_at(level))
	GameState.mark_defeated(spawn_id)
	var report := GameState.award_xp([{"xp": def.xp_at(level), "level": level}])
	Events.enemy_killed_in_field.emit(enemy_id, level, spawn_id)
	return report


func _exit_tree() -> void:
	if is_instance_valid(_field):
		_field.free()
