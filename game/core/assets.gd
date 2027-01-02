class_name Assets
extends RefCounted
## Finds generated art by convention. Models share the CharacterVisual API and have
## a StandInVisual until the art lands, so code works before it does.


static func character_model(id: StringName) -> Node3D:
	return _model("res://assets/characters/%s/%s.tscn" % [id, id], Db.character(id).color, 1.7)


static func enemy_model(id: StringName) -> Node3D:
	var def := Db.enemy(id)
	var m := def.model if def.model else id
	var height: float = {&"light": 1.5, &"heavy": 2.3, &"boss": 3.5}[def.weight]
	var path := "res://assets/enemies/%s/%s.tscn" % [m, m]
	# Rivals such as Ovi are people, so their models live with the characters.
	if not ResourceLoader.exists(path):
		path = "res://assets/characters/%s/%s.tscn" % [m, m]
	var model := _model(path, Color("b0455a") * def.tint, height)
	if def.tint != Color.WHITE and model.has_method(&"set_tint"):
		model.call(&"set_tint", def.tint)
	return model


## kind: portrait, face, cutin or splash. Null when it does not exist yet.
static func splash(id: StringName, kind: StringName) -> Texture2D:
	var path := "res://assets/splash/%s/%s.png" % [id, kind]
	return load(path) if ResourceLoader.exists(path) else null


static func _model(path: String, color: Color, height: float) -> Node3D:
	if ResourceLoader.exists(path):
		return (load(path) as PackedScene).instantiate()
	return StandInVisual.new(color, height)
