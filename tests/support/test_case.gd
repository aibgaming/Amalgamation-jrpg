class_name TestCase
extends Node
## Base for tests. Put files at tests/<area>/test_*.gd; every test_* method runs,
## may await, and gets a fresh GameState.

var failures: Array[String] = []


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func check_eq(actual: Variant, expected: Variant, message := "") -> void:
	if actual != expected:
		failures.append("%s: expected %s, got %s" % [message, expected, actual])
