class_name SaveRows
extends RefCounted
## Save slots as list rows.


static func rows(saving: bool) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for slot in SaveManager.SLOTS:
		var s := SaveManager.summary(slot)
		var label := "Autosave" if slot == 0 else "Slot %d" % slot
		if s.is_empty():
			out.append({"label": label, "right": "Empty", "dim": not saving or slot == 0})
			continue
		var place: String = Db.location(StringName(s.location)).name if Db.has_def(&"locations", StringName(s.location)) else "On the road"
		out.append({"label": label, "note": "%s  ·  %s" % [place, String(s.saved_at).replace("T", "  ").left(17)],
			"right": "LV %d   %s" % [s.level, clock(s.play_seconds)], "dim": saving and slot == 0})
	return out


## Where a slot was saved, or nowhere for an empty one.
static func place_of(slot: int) -> StringName:
	return StringName(SaveManager.summary(slot).get("location", ""))


static func clock(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 3600, int(seconds) / 60 % 60]
