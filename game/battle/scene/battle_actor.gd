class_name BattleActor
extends Node3D
## One combatant on stage: the visual, its home spot and its simple motions.
## Uses the finished character scene when there is one, a stand-in otherwise.

var unit: BattleUnit
var visual: Node3D
var home := Vector3.ZERO
var height := 1.8
var ready_clip := ""
var _hover := 0.0
var _hover_to := 0.0
var _time := randf() * 5.0
var _jolt := Vector3.ZERO
var _hop := 0.0
var _tween: Tween
## At or under this share of health a hero can barely stand.
const LOW_HP := 0.25


func setup(p_unit: BattleUnit, spot: Vector3, facing: float) -> void:
	unit = p_unit
	home = spot
	position = spot
	rotation.y = facing
	visual = Assets.character_model(unit.def_id) if unit.is_party else Assets.enemy_model(unit.def_id)
	if unit.is_party:
		visual.set_weapon(unit.weapon_type)
	add_child(visual)
	height = 1.8 if unit.is_party else _measure()
	rest()


## How tall the figure stands. Raised weapons count only up to a limit per weight.
func _measure() -> float:
	var top := 0.0
	for m: MeshInstance3D in visual.find_children("*", "MeshInstance3D", true, false):
		if m.visible:
			top = maxf(top, (visual.global_transform.affine_inverse() * m.global_transform * m.get_aabb()).end.y)
	return clampf(top, 1.2, {&"light": 1.9, &"heavy": 2.5, &"boss": 3.9}[unit.weight])


func has_clip(clip: String) -> bool:
	return not visual.clip_info(clip).is_empty()


## Falls back through similar clips so a missing one never freezes the fight.
func play(clip: String, speed := 1.0) -> void:
	const FALLBACK := {"guard_battle": "ready_defend", "walk_slow": "walk", "death": "hit", "airborne": "hit",
		"stunned": "hit", "skill": "attack", "cast_big": "cast", "item": "cast", "ready_item": "ready_skill",
		"ready_skill": "battle_idle", "ready_shoot": "ready_attack", "ready_defend": "battle_idle", "revive": "battle_idle", "low_hp": "battle_idle",
		"hit_heavy": "stagger", "stagger": "hit", "guard_hit": "guard_battle", "air_hit": "airborne"}
	while not visual.play(clip, 0.1, speed):
		if not FALLBACK.has(clip):
			return
		clip = FALLBACK[clip]


func clip_length(clip: String) -> float:
	return float(visual.clip_info(clip).get("length", 0.7))


func contact_time(clip: String) -> float:
	var hits: Array = visual.clip_info(clip).get("hits", [])
	return float(hits[0][0]) if not hits.is_empty() else clip_length(clip) * 0.4


## Return to whichever idle fits the current state.
func rest() -> void:
	ready_clip = ""
	_hover_to = 1.9 if unit.airborne else 0.0
	if not unit.alive():
		play("down" if unit.is_party else "death")
	elif unit.airborne:
		play("airborne")
	elif unit.cannot_act():
		play("stunned" if not unit.is_party else "low_hp")
	elif unit.guarding:
		play("guard_battle")
	elif unit.is_party and unit.hp <= unit.max_hp * LOW_HP:
		play("low_hp")
	else:
		play("battle_idle")


func ready_up(clip: String) -> void:
	if clip != ready_clip:
		ready_clip = clip
		play(clip)


## How far off the ground an airborne unit hangs.
func lift() -> float:
	return _hover_to


func center() -> Vector3:
	return global_position + Vector3.UP * (height * 0.55 + _hover_to)


func move_to(spot: Vector3, time: float, ease_type := Tween.EASE_OUT, hop := 0.0) -> void:
	if _tween:
		_tween.kill()
	_hop = 0.0
	if time <= 0.01:
		position = spot
		return
	_tween = create_tween()
	_tween.tween_property(self, "position", spot, time).set_trans(Tween.TRANS_QUART).set_ease(ease_type)
	if hop > 0.0:
		_tween.parallel().tween_method(func(k: float) -> void: _hop = sin(k * PI) * hop, 0.0, 1.0, time)


## The clip for one blow of a string: quick cuts first, then the skill's own.
func string_clip(clip: String, blow: int, blows: int) -> String:
	if blow == blows - 1:
		return clip
	var light := "light_%d" % (blow % 3 + 1)
	return light if unit.is_party and has_clip(light) else clip


## Steps out of the way of a blow that missed.
func evade() -> void:
	if unit.airborne or unit.cannot_act() or not unit.alive():
		return
	_jolt = global_basis.x * 0.7
	if has_clip("evade"):
		play("evade")


func hurt(direction: Vector3, strength: float, color: Color) -> void:
	_jolt = direction * 0.35 * strength
	visual.flash(color, 0.07)
	if unit.airborne:
		_hover += 0.35 * strength
		play("air_hit")
	elif unit.guarding:
		play("guard_hit")
	else:
		play("hit_heavy" if strength > 1.2 else "hit")


func vanish() -> void:
	play("death")
	var t := create_tween()
	t.tween_interval(0.25)
	t.tween_method(visual.set_dissolve, 0.0, 1.0, 0.65)
	t.tween_callback(hide)


func _process(delta: float) -> void:
	_time += delta
	_hover = UiKit.damp(_hover, _hover_to, 7.0, delta)
	_jolt = _jolt.lerp(Vector3.ZERO, 1.0 - exp(-9.0 * delta))
	var bob := sin(_time * 2.2) * 0.12 * clampf(_hover, 0.0, 1.0)
	visual.position = global_basis.inverse() * _jolt + Vector3.UP * (_hover + bob + _hop)
