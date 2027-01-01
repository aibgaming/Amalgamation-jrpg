class_name GameDef
extends RefCounted
## Base for data definitions. from_dict copies JSON keys onto typed properties
## and records a problem for every key or type it does not understand.

var id: StringName
var name: String
var description: String


func from_dict(key: StringName, data: Dictionary) -> Array[String]:
	var problems: Array[String] = []
	var types := {}
	for p in get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			types[p.name] = p.type
	for k: String in data:
		if not types.has(k):
			problems.append("%s: unknown key '%s'" % [key, k])
			continue
		var v: Variant = data[k]
		match types[k]:
			TYPE_INT: v = int(v)
			TYPE_FLOAT: v = float(v)
			TYPE_STRING_NAME: v = StringName(v)
			TYPE_COLOR: v = Color(str(v))
			TYPE_DICTIONARY, TYPE_ARRAY: v = _clean(v)
		if typeof(v) != types[k]:
			problems.append("%s: '%s' has the wrong type" % [key, k])
			continue
		set(k, v)
	id = key
	return problems


## JSON numbers arrive as floats; whole ones become ints, and dictionary keys
## become StringNames.
static func _clean(v: Variant) -> Variant:
	match typeof(v):
		TYPE_FLOAT:
			return int(v) if v == floorf(v) else v
		TYPE_ARRAY:
			return v.map(_clean)
		TYPE_DICTIONARY:
			var out := {}
			for k in v:
				out[StringName(k)] = _clean(v[k])
			return out
	return v
