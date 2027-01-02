class_name PressTurns
extends RefCounted
## Turn icons for one phase. A full icon can be pressed into a half icon, which
## is still worth a whole action, so hitting weaknesses stretches the phase.

var full := 0
var half := 0


func start(icons: int) -> void:
	full = icons
	half = 0


func total() -> int:
	return full + half


func empty() -> bool:
	return total() <= 0


## Spend for an ordinary action: half icons go first.
func spend(count := 1) -> void:
	for i in count:
		if half > 0:
			half -= 1
		elif full > 0:
			full -= 1


## Spend for a weakness, critical or pass: press a full icon if one is left.
func press() -> void:
	if full > 0:
		full -= 1
		half += 1
	elif half > 0:
		half -= 1


## Passing spends a half icon if there is one, otherwise presses a full icon.
func pass_turn() -> void:
	if half > 0:
		half -= 1
	else:
		press()


func lose_all() -> void:
	full = 0
	half = 0


## Apply the single worst outcome of an action.
func resolve(outcome: String) -> void:
	match outcome:
		"repel", "drain":
			lose_all()
		"null", "miss":
			spend(2)
		"weak", "crit":
			press()
		_:
			spend()
