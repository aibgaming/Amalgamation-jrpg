class_name CombatTuning
extends Resource
## Every global number in real-time combat, in one place so dev mode can edit it live.

@export_group("Movement")
@export var run_speed := 6.5
@export var guard_speed := 2.4
@export var acceleration := 60.0
@export var deceleration := 36.0
@export var gravity := 26.0
@export var jump_velocity := 9.5
## Fastest drop while Elin drifts under her parasol.
@export var glide_speed := 2.2
@export var air_control := 18.0

@export_group("Defence")
## Seconds after pressing guard in which a hit is parried.
@export var parry_window := 0.18
## Window left when guard is mashed; recovers after parry_spam_reset seconds.
@export var parry_window_min := 0.07
@export var parry_spam_reset := 0.55
## Share of an attack's stamina damage paid by the defender.
@export var guard_stamina_cost := 1.0
@export var parry_stamina_cost := 0.2
## Share of HP damage that leaks through a normal guard.
@export var guard_chip := 0.1
## Stamina removed from an attacker whose hit is parried, as a multiple of that hit's stamina damage.
@export var parry_reflect := 1.5
@export var guard_break_time := 1.3
@export var dodge_time := 0.42
@export var dodge_speed := 13.0
@export var dodge_iframes := 0.30
@export var dodge_stamina_cost := 8.0
## A hit due to land within this many seconds of starting a dodge makes it perfect.
@export var perfect_dodge_window := 0.20
@export var dodge_counter_window := 1.1
@export var witch_time := 0.9
@export var witch_time_scale := 0.25
@export var riposte_window := 0.8

@export_group("Stamina")
@export var stamina_regen_delay := 1.1
@export var player_stamina_regen := 28.0
## Longer fights need more than one combo, so there is time to launch, parry and grapple.
@export var enemy_stamina_mult := 1.8
## Light hits in a row before an enemy puts its guard up and strikes back.
@export var flinch_limit := 6
@export var enemy_stamina_regen := 9.0
## Regeneration multiplier while holding guard without being hit.
@export var guard_regen_mult := 0.5
@export var stun_time := 5.0
@export var air_stun_time := 2.6
@export var air_stun_gravity := 0.06

@export_group("Damage")
## Formula power of a player move with damage 1.0.
@export var player_hit_power := 18.0
## Field attacks are single hits, so enemies hit harder than their battle numbers.
@export var enemy_power_mult := 2.0
## Stamina damage multipliers from the weapon triangles. HP uses Rules.
@export var advantage_stamina := 1.35
@export var disadvantage_stamina := 0.75

@export_group("Juggle")
@export var juggle_pop := 3.4
## Extra gravity per air hit, so air combos end.
@export var juggle_decay := 0.14

@export_group("Grapple")
@export var grapple_range := 14.0
@export var grapple_speed := 30.0
@export var grapple_cooldown := 0.9
@export var grapple_stop_distance := 1.5

@export_group("Encounter")
@export var engage_range := 5.0
@export var air_engage_range := 9.0
## Aggroed enemies this close to the stunned one join the battle.
@export var join_radius := 14.0
@export var max_battle_enemies := 5
## Lowest HP share an enemy carries into the turn-based battle.
@export var carry_hp_floor := 0.4
@export var hitstop_scale := 1.0
