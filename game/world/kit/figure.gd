class_name WorldFigure
extends Node3D
## Stylised stand-in person, built from code. If the character folder has a model
## for the id, that is used instead. Faces -Z, like CharacterVisual.

const LOOKS := {
	"ivo": {"coat": "17151f", "trim": "ffd400", "legs": "20202c", "skin": "e0b08c", "hair": "0d0c12", "h": 1.0},
	"maren": {"coat": "0e5a66", "trim": "12c8c0", "legs": "13242e", "skin": "8a5638", "hair": "d8dde6", "h": 1.05},
	"bram": {"coat": "6b5a3c", "trim": "5fbf3a", "legs": "3a3128", "skin": "d9a07c", "hair": "7a3018", "h": 1.12, "w": 1.35},
	"samira": {"coat": "a82a4a", "trim": "ff8a3c", "legs": "2a1830", "skin": "b57a52", "hair": "1e1018", "h": 0.92},
	"ovi": {"coat": "eceaf4", "trim": "8a5cff", "legs": "cfcbe0", "skin": "e0b08c", "hair": "f4f2ff", "h": 1.0},
	"thole": {"coat": "5c5f6b", "trim": "f5f5f5", "legs": "4a4d58", "skin": "d8b49a", "hair": "c9ccd4", "h": 1.04},
	"elin": {"coat": "b9a8ff", "trim": "ffffff", "legs": "9a8be0", "skin": "d6d0ff", "hair": "f4f0ff", "h": 0.68},
}

var id := ""
var speed := 0.0
var _phase := 0.0
var _legs: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _torso: Node3D
var _visual: Node3D
var _clip := ""


static func make(p_id: String, look: Dictionary = {}) -> WorldFigure:
	var f := WorldFigure.new()
	f.id = p_id
	f._setup(look if not look.is_empty() else LOOKS.get(p_id, {}))
	return f


func _setup(look: Dictionary) -> void:
	_phase = randf() * TAU
	for path: String in ["res://assets/characters/%s/%s.tscn" % [id, id], "res://assets/enemies/%s/%s.tscn" % [id, id]]:
		if id != "" and ResourceLoader.exists(path):
			_visual = (load(path) as PackedScene).instantiate()
			add_child(_visual)
			return
	var coat := Color(look.get("coat", "44405a"))
	var trim := Color(look.get("trim", "c0b8e0"))
	var legs := Color(look.get("legs", "2a2838"))
	var skin := Color(look.get("skin", "d0a080"))
	var hair := Color(look.get("hair", "2a2020"))
	var w: float = look.get("w", 1.0)
	_torso = Node3D.new()
	add_child(_torso)
	var k := WorldKit.new(_torso)
	k.lathe("toon", Vector3(0, 0.72, 0), [Vector2(0.24 * w, 0.0), Vector2(0.17 * w, 0.28), Vector2(0.23 * w, 0.62), Vector2(0.1, 0.74)], coat, 8)
	k.lathe("toon", Vector3(0, 0.97, 0), [Vector2(0.2 * w, 0), Vector2(0.2 * w, 0.06)], trim, 8)
	k.cyl("toon", Vector3(0, 1.42, 0), 0.13, 0.11, 0.09, trim, 8)
	k.cyl("toon", Vector3(0, 1.46, 0), 0.055, 0.055, 0.1, skin, 6)
	k.ball("toon", Vector3(0, 1.65, 0), 0.135, skin, 1.15, 6, 10)
	k.ball("toon", Vector3(0, 1.71, 0.03), 0.155, hair, 0.95, 6, 9)
	for i in 5:
		var a := -0.9 + i * 0.45
		k.cyl("toon", Vector3(sin(a) * 0.1, 1.72, 0.06 - cos(a) * 0.1), 0.06, 0.0, 0.16, hair, 4)
	k.commit()
	_drop_collision(_torso)
	for s: float in [-1.0, 1.0]:
		_legs.append(_limb(Vector3(0.1 * w * s, 0.78, 0), 0.085, 0.06, 0.78, legs, trim))
		_arms.append(_limb(Vector3(0.27 * w * s, 1.36, 0), 0.06 * w, 0.045 * w, 0.6, coat, skin))
	scale = Vector3.ONE * float(look.get("h", 1.0))


func _limb(at: Vector3, r0: float, r1: float, length: float, col: Color, tip: Color) -> Node3D:
	var n := Node3D.new()
	n.position = at
	add_child(n)
	var k := WorldKit.new(n)
	k.cyl("toon", Vector3(0, -length, 0), r1, r0, length, col, 6)
	k.box("toon", Vector3(0, -length, -0.03), Vector3(r1 * 2.1, 0.1, r1 * 2.8), tip)
	k.commit()
	_drop_collision(n)
	return n


func _drop_collision(n: Node3D) -> void:
	n.get_node("Collision").queue_free()


func _process(delta: float) -> void:
	if _visual:
		var want := "run" if speed > 3.2 else ("walk" if speed > 0.3 else "relax")
		if want != _clip and _visual.has_method("play"):
			_clip = want
			if not _visual.call("play", want, 0.15) and want == "relax":
				_visual.call("play", "idle", 0.15)
		return
	if _torso == null:
		return
	_phase += delta * (2.0 + speed * 1.9)
	var amp := clampf(speed / 6.0, 0.0, 1.0)
	var s := sin(_phase)
	_legs[0].rotation.x = s * amp * 0.9
	_legs[1].rotation.x = -s * amp * 0.9
	_arms[0].rotation = Vector3(-s * amp * 0.8, 0, -0.1)
	_arms[1].rotation = Vector3(s * amp * 0.8, 0, 0.1)
	_torso.position.y = absf(cos(_phase)) * 0.06 * amp + sin(_phase) * 0.012 * (1.0 - amp)
	_torso.rotation.x = -amp * 0.14
