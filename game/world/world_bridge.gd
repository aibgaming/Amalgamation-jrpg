class_name WorldBridge
extends RefCounted
## Small helpers over the shared autoloads that world scenes use everywhere.

const JOIN_ORDER: Array[StringName] = [&"ivo", &"maren", &"bram", &"samira", &"elin"]
## Flags that start or end Elin's time as a guest, see guest().
const GUEST_FLAGS := ["elin_aboard", "undertow_clear", "elin_in_seam"]

## How the player got to the scene being opened: map, post, dungeon, entrance, defeat.
static var arrival := ""
## Where the heroes stand on the world map.
static var map_place: StringName = &"kilowatt"
## Set when fast travel starts inside a city: the map opens and the party sprints there.
static var travel_to: StringName = &""


static func flag(id: String) -> bool:
	return id == "" or bool(GameState.flag(StringName(id)))


static func set_flag(id: String) -> void:
	if id == "" or flag(id):
		return
	GameState.set_flag(StringName(id))
	if id.begins_with("join_") or id in GUEST_FLAGS:
		sync_party()


## The story starts with Ivo alone. Opening a scene directly without starting the
## story keeps the full party, so every part of the game stays testable.
static func start_story() -> void:
	if not flag("story_started"):
		set_flag("story_started")
		sync_party()


static func has_joined(id: StringName) -> bool:
	return id == &"ivo" or not flag("story_started") or flag("join_" + id) \
			or (id == &"elin" and flag("ovi_clear"))


static func sync_party() -> void:
	if not flag("story_started"):
		return
	var active: Array[StringName] = []
	for id in GameState.active:
		if has_joined(id):
			active.append(id)
	for id in JOIN_ORDER:
		if active.size() < Rules.PARTY_SIZE and has_joined(id) and id not in active and GameState.members.has(id):
			active.append(id)
	if active != GameState.active:
		GameState.active = active
		Events.party_changed.emit()
	if GameState.has_method("set_guest"):
		GameState.call("set_guest", guest())


## Elin walks with the party through the Drowned Terminal, and again through the Seam
## until Ovi is beaten, when she joins for good.
static func guest() -> StringName:
	if has_joined(&"elin"):
		return &""
	if flag("elin_in_seam") or (flag("elin_aboard") and not flag("undertow_clear")):
		return &"elin"
	return &""


## Everyone to show walking: the active party, then any guest.
static func walkers() -> Array[StringName]:
	var out := GameState.active.duplicate()
	if guest() != &"":
		out.append(guest())
	return out


static func party() -> Array[StringName]:
	return GameState.active


static func is_unlocked(place: StringName) -> bool:
	return place in GameState.unlocked_locations


static func visited(place: StringName) -> bool:
	return flag("visited_" + place)


static func objective() -> String:
	for o: Array in WorldData.OBJECTIVES:
		if not flag(o[0]):
			return o[1]
	return "The worlds are still here. Go and enjoy them."


static func go(location: StringName, p_arrival := "") -> void:
	arrival = p_arrival
	SceneRouter.go_to_location(location)


static func go_map(from: StringName) -> void:
	map_place = from
	arrival = "city"
	GameState.location = &""
	SceneRouter.show_scene(SceneRouter.WORLD_MAP)


## Go to a place behind the loading curtain.
static func travel(location: StringName, p_arrival := "") -> void:
	arrival = p_arrival
	SceneRouter.travel_to(location, WorldData.accent(location), assets_for(location))


## Open the map behind the loading curtain. With `to`, the party sprints there at once.
static func travel_map(from: StringName, to: StringName = &"") -> void:
	map_place = from
	travel_to = to
	arrival = "city"
	GameState.location = &""
	SceneRouter.travel(SceneRouter.WORLD_MAP, WorldData.accent(to if to != &"" else from))


## Models a place builds itself from, so they can load before it opens.
static func assets_for(place: StringName) -> Array[String]:
	var out: Array[String] = []
	for id: StringName in JOIN_ORDER:
		out.append("res://assets/characters/%s/%s.tscn" % [id, id])
	if WorldData.PLACES[place].get("dungeon", &"") == &"":
		out.append_array(["res://game/combat/player.tscn", "res://game/combat/field_enemy.tscn"])
	else:
		out.append(Townsfolk.SCENE)
		for k: String in Townsfolk.KINDS:
			out.append(Townsfolk.DIR + "%s/%s.glb" % [k, k])
	return out


static func move_vector() -> Vector2:
	var v := Controls.move_vector()
	return v if v != Vector2.ZERO else Input.get_vector(&"ui_left", &"ui_right", &"ui_up", &"ui_down")


static func is_up(event: InputEvent) -> bool:
	return event.is_action_pressed(&"ui_up") or event.is_action_pressed(&"move_forward")


static func is_down(event: InputEvent) -> bool:
	return event.is_action_pressed(&"ui_down") or event.is_action_pressed(&"move_back")


static func is_confirm(event: InputEvent) -> bool:
	return event.is_action_pressed(&"interact") or event.is_action_pressed(&"ui_accept")


static func is_cancel(event: InputEvent) -> bool:
	return event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"dodge")
