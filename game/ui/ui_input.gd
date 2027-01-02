class_name UiInput
extends RefCounted
## Menu input by meaning, so every screen answers to the same buttons.

const MAP := {
	"up": [&"ui_up"], "down": [&"ui_down"], "left": [&"ui_left"], "right": [&"ui_right"],
	"confirm": [&"ui_accept"], "cancel": [&"ui_cancel"],
	"prev": [&"page_left"], "next": [&"page_right"],
}


static func pressed(event: InputEvent, what: String, repeat := true) -> bool:
	return MAP[what].any(func(a: StringName) -> bool: return event.is_action_pressed(a, repeat))
