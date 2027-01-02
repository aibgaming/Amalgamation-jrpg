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


static func clicked(event: InputEvent, button := MOUSE_BUTTON_LEFT) -> bool:
	return event is InputEventMouseButton and event.pressed and event.button_index == button


## Where a mouse event falls inside a control, whatever the interface scale.
static func at(control: Control, event: InputEventMouse) -> Vector2:
	return control.get_global_transform_with_canvas().affine_inverse() * event.position
