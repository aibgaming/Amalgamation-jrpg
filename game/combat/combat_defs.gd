class_name CombatDefs
extends RefCounted
## Enums and colours shared inside real-time combat. Game-wide rules live in Rules and Formulas.

enum Outcome { HIT, BLOCKED, PARRIED, EVADED, GUARD_BROKEN, IGNORED }

const WEAPON_COLORS := {
	&"sword": Color("4fb4ff"), &"lance": Color("5fe08a"), &"axe": Color("ff6b4a"),
	&"gauntlet": Color("ffc53d"), &"magic": Color("c07bff"),
}


static func weapon_color(type: StringName) -> Color:
	return WEAPON_COLORS.get(type, Color.WHITE)
