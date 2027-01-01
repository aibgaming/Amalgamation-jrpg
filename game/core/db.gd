extends Node
## Read-only game data. Each table merges game/data/<table>.json with every
## game/data/<table>/*.json, so a thread can add content in its own file.

const ROOT := "res://game/data/"
var TABLES := {
	&"characters": CharacterDef, &"enemies": EnemyDef, &"weapons": WeaponDef,
	&"gear": GearDef, &"items": ItemDef, &"skills": SkillDef,
	&"locations": LocationDef, &"chapters": ChapterDef,
}

var tables: Dictionary = {}
var problems: Array[String] = []


func _init() -> void:
	for table: StringName in TABLES:
		tables[table] = {}
		_load_file(table, ROOT + table + ".json")
		var dir := ROOT + table
		if DirAccess.dir_exists_absolute(dir):
			for file in DirAccess.get_files_at(dir):
				if file.ends_with(".json"):
					_load_file(table, dir + "/" + file)
	for p in problems:
		push_error("Db: " + p)


func _load_file(table: StringName, path: String) -> void:
	if not FileAccess.file_exists(path):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary:
		problems.append("%s is not a JSON object" % path)
		return
	for key: String in data:
		if tables[table].has(StringName(key)):
			problems.append("%s: duplicate id '%s'" % [path, key])
		var def: GameDef = TABLES[table].new()
		problems.append_array(def.from_dict(key, data[key]))
		tables[table][StringName(key)] = def


func has_def(table: StringName, id: StringName) -> bool:
	return tables[table].has(id)


## All ids in a table, in file order.
func ids(table: StringName) -> Array:
	return tables[table].keys()


func _get_def(table: StringName, id: StringName) -> GameDef:
	var def: GameDef = tables[table].get(id)
	if def == null:
		push_error("Db: no '%s' in %s" % [id, table])
	return def


func character(id: StringName) -> CharacterDef: return _get_def(&"characters", id)
func enemy(id: StringName) -> EnemyDef: return _get_def(&"enemies", id)
func weapon(id: StringName) -> WeaponDef: return _get_def(&"weapons", id)
func gear(id: StringName) -> GearDef: return _get_def(&"gear", id)
func item(id: StringName) -> ItemDef: return _get_def(&"items", id)
func skill(id: StringName) -> SkillDef: return _get_def(&"skills", id)
func location(id: StringName) -> LocationDef: return _get_def(&"locations", id)
func chapter(number: int) -> ChapterDef: return _get_def(&"chapters", StringName(str(number)))
