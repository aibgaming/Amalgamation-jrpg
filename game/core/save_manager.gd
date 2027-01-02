extends Node
## JSON saves in user://saves. Slot 0 is the autosave.

const VERSION := 1
const SLOTS := 10
## The dev panel's quick save. Outside the slots above, so the game's own menus never offer it.
const QUICK := 99

var directory := "user://saves"
## Set while playing from the sandbox, so the autosave of the real game is left alone.
var practice := false


func _path(slot: int) -> String:
	return "%s/slot_%d.json" % [directory, slot]


func has_save(slot: int) -> bool:
	return FileAccess.file_exists(_path(slot))


func save(slot := 0) -> bool:
	if practice and slot == 0:
		return false
	DirAccess.make_dir_recursive_absolute(directory)
	var text := JSON.stringify({"version": VERSION,
		"saved_at": Time.get_datetime_string_from_system(), "state": GameState.to_dict()}, "\t")
	# Write beside the old save first so a crash cannot destroy it.
	var tmp := _path(slot) + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	f.close()
	return DirAccess.rename_absolute(tmp, _path(slot)) == OK


func _read(slot: int) -> Dictionary:
	if not has_save(slot):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(_path(slot))) != OK or not json.data is Dictionary:
		return {}
	var d: Dictionary = json.data
	return d if int(d.get("version", 0)) == VERSION and d.has("state") else {}


func load_slot(slot := 0) -> bool:
	var d := _read(slot)
	if d.is_empty():
		return false
	GameState.from_dict(d.state)
	if slot != QUICK:
		practice = false
	return true


## {} for an empty or unreadable slot, otherwise a summary for the save menu.
func summary(slot: int) -> Dictionary:
	var d := _read(slot)
	if d.is_empty():
		return {}
	return {"saved_at": d.saved_at, "chapter": int(d.state.chapter), "location": d.state.location,
		"play_seconds": d.state.play_seconds, "level": int(d.state.members[0].level)}


func latest_slot() -> int:
	var best := -1
	var best_time := ""
	for slot in SLOTS:
		var s := summary(slot)
		if not s.is_empty() and s.saved_at > best_time:
			best = slot
			best_time = s.saved_at
	return best


func delete(slot: int) -> void:
	if has_save(slot):
		DirAccess.remove_absolute(_path(slot))
