class_name CombatHarness
extends TestCase
## Shared setup for combat tests: an arena driven by code instead of devices.

var arena: CombatArena
var player: CombatPlayer


func open_arena() -> void:
	seed(7)
	# A scene left over from an earlier battle would take the input.
	if is_instance_valid(SceneRouter.current):
		SceneRouter.current.queue_free()
		SceneRouter.current = null
	arena = CombatArena.new()
	arena.layout = []
	add_child(arena)
	player = arena.player
	player.use_device_input = false
	player.global_position = Vector3(0, 0.05, 0)
	player.face_direction(Vector3.FORWARD)
	await steps(5)


## An enemy straight ahead. Passive ones stand still so a test can hit them in peace.
func foe(id: StringName, distance := 2.0, passive := true, level := 1) -> CombatEnemy:
	var enemy := arena.spawn(id, Vector3(0, 0.05, -distance), level)
	enemy.ai_enabled = not passive
	await steps(8)
	return enemy


func steps(count: int) -> void:
	for i in count:
		await _tick()


## One physics step. Hit-stop is measured in real time while tests run on a fixed clock, so it is
## cancelled to keep results the same on fast and slow machines.
func _tick() -> void:
	Feedback._stop_until = 0
	Engine.time_scale = 1.0
	await get_tree().physics_frame


func until(condition: Callable, limit := 240) -> bool:
	for i in limit:
		if condition.call():
			return true
		await _tick()
	return condition.call()


## Presses a button and waits for the attack it starts.
func attack(button: String) -> StringName:
	var started := [&""]
	var listen := func(move: CombatMove) -> void: started[0] = move.id
	player.move_started.connect(listen)
	player.press(&"attack_light" if button == "L" else &"attack_heavy")
	await until(func() -> bool: return started[0] != &"", 40)
	player.move_started.disconnect(listen)
	return started[0]


## Runs a string of L and H, pressing each button as soon as the previous attack can be cancelled.
func combo(buttons: String) -> Array[StringName]:
	var out: Array[StringName] = []
	for button in buttons:
		await until(func() -> bool: return player.state == CombatActor.State.FREE or player._can_cancel(), 120)
		out.append(await attack(button))
	return out


## Makes an enemy throw one of its moves and waits until `before` seconds ahead of contact.
func incoming(enemy: CombatEnemy, move_name: String, before: float) -> void:
	enemy.start_move(enemy.pattern.moves[move_name], player)
	await until(func() -> bool: return enemy.move == null or enemy.state_time >= enemy.move.startup - before)
