class_name WorldInteractable
extends Node3D
## Anything the player can walk up to and use.

signal used

var prompt := "Talk"
var radius := 2.4
var enabled := true
## Ordered [flag, scene] pairs. The last one whose flag is set is played.
var talk: Array = []
var figure: WorldFigure


func _ready() -> void:
	add_to_group("interactable")


func current_scene() -> String:
	var out := ""
	for t: Array in talk:
		if WorldBridge.flag(t[0]):
			out = t[1]
	return out
