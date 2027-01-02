class_name CombatMove
extends Resource
## One attack: timing, hit shape and what it does on contact. Built from the JSON files in data/.

enum Kind { MELEE, PROJECTILE, BURST }

@export var id: StringName
@export var label := ""
@export var kind := Kind.MELEE
## Pose set the visual plays (see visual/combat_poses.gd).
@export var style: StringName = &"slash_r"
## Animation clip in the character contract. Empty means it is derived from the combo key.
@export var clip: StringName = &""
@export var startup := 0.12
@export var active := 0.08
@export var recovery := 0.25
@export var damage := 1.0
@export var stamina := 8.0
@export var reach := 2.2
@export var arc := 110.0
@export var lunge := 1.0
@export var push := 2.0
@export var launch := 0.0
@export var hits := 1
@export var hitstun := 0.35
@export var hitstop := 0.06
@export var shake := 0.15
## Vertical speed the attacker gains when the move starts (rising attacks).
@export var rise := 0.0
@export var heavy := false
## Slams an airborne target into the ground.
@export var spike := false
## Cannot be guarded or parried; must be dodged. Telegraphed in red.
@export var perilous := false
@export var projectile_speed := 18.0
@export var projectile_count := 1
@export var radius := 2.5
## Distance band in which the AI will pick this move.
@export var ai_range := 2.4


var total: float:
	get: return startup + active + recovery

## Earliest time the move can be cancelled into the next attack, a dodge or a guard.
var cancel_at: float:
	get: return startup + active + recovery * 0.3


static func from_dict(move_id: StringName, d: Dictionary) -> CombatMove:
	var m := CombatMove.new()
	m.id = move_id
	for key: String in d:
		match key:
			"t":
				m.startup = d.t[0]
				m.active = d.t[1]
				m.recovery = d.t[2]
			"kind":
				m.kind = Kind[String(d.kind).to_upper()]
			_:
				assert(key in m, "Unknown move field '%s' in %s" % [key, move_id])
				m.set(key, d[key])
	if m.clip.is_empty():
		m.clip = default_clip(String(move_id).get_slice("_", 1))
	if m.label.is_empty():
		m.label = String(move_id)
	return m


static func default_clip(key: String) -> StringName:
	match key:
		"H", "HH", "aLH": return &"launcher"
		"LH", "riposte": return &"heavy_1"
		"LLH": return &"heavy_2"
		"aH": return &"air_slam"
		"dodge": return &"dodge_counter"
	if key.ends_with("H"):
		return &"heavy_3"
	if key.begins_with("a"):
		return StringName("air_light_%d" % clampi(key.length() - 1, 1, 3))
	return StringName("light_%d" % clampi(key.length(), 1, 4))
