# Real-time combat

Instance `player.tscn` once per field scene and as many `field_enemy.tscn` as you like, in any order.
The player brings its own camera, HUD and `CombatDirector`.

| Script | Job |
|---|---|
| `combat_actor.gd` | Shared body: HP, stamina, attack playback, hit reactions, juggling |
| `combat_player.gd` | Input buffer, combos, guard, parry, dodge, grapple, deathblow |
| `combat_enemy.gd` | Senses, aggro, attack strings, stun |
| `combat_director.gd` | Targeting, attack turns, projectiles, start and end of battles |
| `combat_tuning.gd` | Every global number, editable live |
| `data/movesets.json` | Player combos: `LLH` is light, light, heavy; `a` prefixes air moves |
| `data/enemy_patterns.json` | Enemy attacks, by enemy id or model |

Stats, weapon power, triangles and deathblow rules come from `Db`, `Formulas` and `Rules`.

## Rules in short

- Hits, parries and dodge counters drain enemy stamina. Empty stamina, or zero HP, stuns.
- `engage` on a stunned enemy is a deathblow when it is weak enough, otherwise it starts a battle with
  the first turn. Stunned in the air means a stronger opening.
- Guarding costs stamina. An empty bar breaks the guard, and being hit then starts an ambushed battle.
- Red `!` attacks ignore guard and must be dodged.
- The grapple needs an aggroed target. Light enemies come to you, heavy ones pull you in.
- Changing weapon tags in the hero who carries it.

`arena.tscn` is the test space. Run the tests with `tools/check.sh --only=combat`.

## Training hall

`combat_hall.gd` dresses the test arena (shaders in `shaders/`). Floor lines are 1 m apart, bold ones 5 m, rings at 3, 6 and 9 m. `combat_help.gd` lists the controls as key caps; H folds it, and it folds by itself after 14 seconds. Enemies between the camera and the character are thinned out by `combat_camera.gd`.

## Reading a fight

With lock-on, `combat_camera.gd` stays close and low for a duel, opens up for more enemies or a distant target, and turns along a wall when there is no room behind the character. `combat_visual.gd` gives fighters a rim light in the second colour of the place; enemies lean towards red.
