class_name Townsfolk
extends CharacterVisual
## One adjustable city person. Ten bodies, any colours, any height.
## Townsfolk.make({"kind": "robe", "coat": "f4ead8", "trim": "4b3bd6", "legs": "c8a878",
##     "skin": "8a5638", "hair": "1a1018", "h": 1.05}) Every key is optional.
## Clips: relax idle walk walk_slow run talk listen wave look phone sit work cheer

const KINDS := ["jacket", "coat", "worker", "dress", "elder", "hoodie", "raincoat", "robe", "boy", "girl"]
const SCENE := "res://assets/characters/townsfolk/townsfolk.tscn"
const DIR := "res://assets/characters/townsfolk/"
const SKINS := ["f3cdb2", "e0b08c", "c99a78", "a0683e", "8a5638", "6a4028"]
const HAIRS := ["1a1a20", "2a1a14", "5a3a26", "8a4a24", "d9b36a", "b8bcc6", "c23a6a"]
const CLOTH := ["44405a", "2a6a80", "c85a4a", "d8a04a", "5a7a4a", "8a5ab8", "e6e2d8", "33343f"]

@export_enum("jacket", "coat", "worker", "dress", "elder", "hoodie", "raincoat", "robe", "boy", "girl") var kind := "jacket"
@export var skin := Color("e0b08c")
@export var hair := Color("2a1a14")
@export var coat := Color("44405a")
@export var trim := Color("c0b8e0")
@export var legs := Color("2a2838")
@export_range(0.7, 1.3) var height := 1.0


## Missing keys are picked at random from `seed_value`, so the same number gives the same person.
static func make(look: Dictionary = {}, seed_value := -1) -> Townsfolk:
	var t: Townsfolk = (load(SCENE) as PackedScene).instantiate()
	var r := RandomNumberGenerator.new()
	if seed_value < 0:
		r.randomize()
	else:
		r.seed = seed_value
	t.kind = look.get("kind", KINDS[r.randi() % KINDS.size()])
	t.skin = Color(look.get("skin", SKINS[r.randi() % SKINS.size()]))
	t.hair = Color(look.get("hair", HAIRS[r.randi() % HAIRS.size()]))
	t.coat = Color(look.get("coat", CLOTH[r.randi() % CLOTH.size()]))
	t.trim = Color(look.get("trim", CLOTH[r.randi() % CLOTH.size()]))
	t.legs = Color(look.get("legs", "2a2838"))
	t.height = look.get("h", r.randf_range(0.94, 1.06))
	return t


func _ready() -> void:
	if get_node_or_null("Model") == null:
		var m: Node3D = (load("%s%s/%s.glb" % [DIR, kind, kind]) as PackedScene).instantiate()
		m.name = "Model"
		m.rotation.y = PI
		add_child(m)
		model_id = kind
	super()
	scale = Vector3.ONE * height
	recolor()
	if anim:
		anim.seek(randf() * anim.current_animation_length)


## Applies the colour properties. Call it after changing them.
func recolor() -> void:
	var p := PackedColorArray([skin, hair, coat, trim, legs, legs.darkened(0.45), coat.darkened(0.3), Color("efeae0")])
	for m in _mats:
		m.set_shader_parameter("use_palette", true)
		m.set_shader_parameter("palette", p)
	for m in _inks:
		m.set_shader_parameter("use_palette", true)


func _apply_expression(e: String) -> void:
	super("smile" if e == "neutral" and String(current_clip) in ["talk", "wave", "cheer"] else e)
