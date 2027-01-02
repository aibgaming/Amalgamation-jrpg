class_name CombatLibrary
extends RefCounted
## Loads combo lists and enemy attack patterns once and hands out shared, live-editable objects.

const MOVESETS_PATH := "res://game/combat/data/movesets.json"
const PATTERNS_PATH := "res://game/combat/data/enemy_patterns.json"

static var _movesets: Dictionary = {}
static var _patterns: Dictionary = {}


## Combo strings are keys: "LLH" is light, light, heavy. "a" prefixes the air version.
## "dodge" is the perfect-dodge counter and "riposte" follows a parry.
static func moveset(weapon_type: StringName) -> Dictionary:
	if _movesets.is_empty():
		_movesets = _load(MOVESETS_PATH)
	return _movesets[weapon_type]


## How an enemy fights in the field. Regional variants share the pattern of their model, and
## anything without its own pattern uses the one for its weapon type.
static func pattern(def: EnemyDef) -> Dictionary:
	if _patterns.is_empty():
		var raw := _read(PATTERNS_PATH)
		for id: String in raw:
			var entry: Dictionary = raw[id]
			entry.moves = _moves(id, entry.moves)
			_patterns[StringName(id)] = entry
	for id: StringName in [def.id, def.model]:
		if _patterns.has(id):
			return _patterns[id]
	return _patterns[_fallback(def)]


static func _fallback(def: EnemyDef) -> StringName:
	match StringName(def.types[0]):
		&"lance": return &"pike"
		&"axe": return &"warden"
		&"gauntlet": return &"mauler"
		&"magic": return &"flicker"
	return &"stray"


static func _load(path: String) -> Dictionary:
	var raw := _read(path)
	var out := {}
	for id: String in raw:
		out[StringName(id)] = _moves(id, raw[id])
	return out


static func _moves(owner: String, raw: Dictionary) -> Dictionary:
	var moves := {}
	for key: String in raw:
		moves[key] = CombatMove.from_dict(StringName("%s_%s" % [owner, key]), raw[key])
	return moves


static func _read(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	assert(parsed is Dictionary, "Could not parse %s" % path)
	return parsed
