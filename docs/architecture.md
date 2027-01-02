# Architecture

Godot 4.8, typed GDScript, `gl_compatibility` renderer (the only one that also renders in the cloud
container under `xvfb-run`). The source of truth for each interface is the script it names.

## Who owns what

| Folder | Owner |
|---|---|
| `project.godot`, `game/core`, `game/data`, `game/devmode`, `tests/core`, `.github`, `tools/*.sh` | Foundation |
| `game/combat`, `tests/combat` | Real-time combat |
| `game/battle`, `game/ui`, `tests/battle`, `tests/ui` | Turn-based battles and menus |
| `assets/characters`, `assets/enemies`, `assets/splash`, `tools/characters` | Characters |
| `assets/audio`, `tools/audio` | Music and sound |
| `game/world`, `assets/environments`, `tests/world` | Cities, world map, story |

Work in your own folders and ask the owner for changes elsewhere. To add data, drop a file in
`game/data/<table>/<yours>.json`; it is merged with the main table, so nobody edits the same file.

## Entry scenes

`game/core/boot.tscn` starts the game and opens the title. `SceneRouter.show_scene(path)` swaps the
visible scene. These paths are expected; until they exist, a plain launcher opens instead.

| Scene | Path |
|---|---|
| Title | `res://game/ui/title.tscn` |
| Battle | `res://game/battle/battle.tscn` |
| Combat test arena | `res://game/combat/arena.tscn` |
| World map | `res://game/world/world_map.tscn` |
| City or dungeon | the `scene` in `game/data/locations.json`, opened with `SceneRouter.go_to_location(id)` |

## Autoloads

| Name | Use |
|---|---|
| `Events` | Signals that cross folders |
| `Settings` | `value(key)`, `set_value(key, v)`, `skip_animations()`, `animation_speed()` |
| `Controls` | Registers input actions; `label(action)` for prompts; `move_vector()`, `camera_vector()` |
| `Db` | Read-only data: `Db.enemy(id)`, `Db.skill(id)`, `Db.ids(&"weapons")`, ... |
| `GameState` | Party, inventory, money, flags, chapter, locations |
| `SaveManager` | `save(slot)`, `load_slot(slot)`, `summary(slot)`; slot 0 is the autosave, `practice` (set by the Sandbox) protects it, `QUICK` is dev mode's own |
| `Audio` | `play_bgm(id)`, `play_sfx(id)`; missing files are silent |
| `Feedback` | `impact(preset)`: shake, rumble and hit-stop |
| `SceneRouter` | Scene changes. `travel(path, accent)` and `travel_to(location, accent)` wipe, load in the background, show a loading circle when slow, and reveal. `show_scene` and `go_to_location` cut at once |
| `Encounters` | Field to battle and back |
| `DevMode` | `god_mode`, `one_hit_stun`, `free_skills`, `infinite_stamina`; combat and battle must honour them |
| `Menus` | Opens the pause menu on `menu` and shows `Events.toast`; `open(section)`, `open_shop(title, stock)`, `is_open()`, and `locked` for scenes that must not be interrupted |

Static helpers: `Rules` (constants, triangles), `Formulas` (damage, XP), `Assets` (models, splash art).

## Ids

- Weapon types: `sword lance axe gauntlet magic`. Defending types add `armored`, and a unit can hold two.
- Blade triangle: sword > axe > lance > sword. Force triangle: magic > armored > gauntlet > magic.
- Elements: `physical fire ice volt wind light dark almighty`.
- Affinities: `weak normal resist null drain repel`. Missing means normal.
- Buff stats: `attack defense agility`, stages -3 to 3, lasting 3 turns.
- Heroes: `ivo maren bram samira`. Enemies, skills and items: the JSON in `game/data`.

`PartyMember` is the live state of a hero. HP and MP are the same object in the field and in battle,
so change them only with `change_hp()` / `change_mp()`.

## Field to battle and back

```gdscript
# Field (combat): a stunned enemy is engaged
if Rules.can_deathblow(Db.enemy(id), level, GameState.party_level()):
    Encounters.field_kill(id, level, spawn_id)      # dies on the spot, party still gets XP
else:
    var r := EncounterRequest.new()
    r.opening = &"air_stun"                         # ground_stun, air_stun, ambushed, neutral
    r.character_id = GameState.leader_id()
    r.weapon_type = &"sword"
    r.arena = &"kilowatt"                           # location id, for the backdrop
    r.add_enemy(id, level, hp_ratio, spawn_id)      # the stunned enemy, then its group
    Encounters.start(r)

# Battle: battle.tscn
var request := Encounters.current                   # read in _ready()
Formulas.opening_damage(max_hp, request.opening)    # air stun 30%, ground stun 15%
request.bonus_turns()                               # air stun adds one press-turn icon
var result := EncounterResult.make(&"victory", finisher_id, party_finish)
Encounters.grant(result)                            # fills xp, money, items, level_report
# ... result screen ...
Encounters.finish(result)                           # victory, defeat or escaped
```

During a battle the field scene is taken out of the tree, not freed. It returns with its state intact,
then `Events.encounter_ended(request, result)` fires: remove the beaten enemies there, matching on
`spawn_id`. `_enter_tree` runs again on return but `_ready` does not. After a defeat the party is at
half health or better and the world decides where they wake up.

## Conventions

- **Models** follow the `CharacterVisual` API. `Assets.character_model(id)` and `Assets.enemy_model(id)`
  return a grey-box `StandInVisual` with the same calls until the art exists. Models face -Z, origin at the feet,
  1 unit = 1 metre.
- **Splash art**: `assets/splash/<id>/portrait.png`, `face.png`, `cutin.png`, `splash.png`, through `Assets.splash(id, kind)`.
- **Audio**: `assets/audio/bgm/<id>.ogg`, `assets/audio/sfx/<id>.ogg` or `.wav`. Music ids: `title`, `battle`,
  `boss`, `victory`, `world_map`, `city_<location>`, `dungeon_<city>`, `dungeon_seam`.
- **Animation option**: `Settings.skip_animations()` jumps to the result, `Settings.animation_speed()` scales
  cinematics. Field combat ignores both. `skip_animation` skips one cinematic.
- **Camera shake** uses `Camera3D.h_offset` and `v_offset`, so camera rigs leave those alone.
- **Collision layers** are named in `project.godot`: world, player, enemy, player_hitbox, enemy_hitbox,
  interactable, trigger, grapple_point.

## Dev mode

F1 (or the key left of 1) pauses the game and opens the panel: party levels, stats and equipment, abilities,
items and money, chapters, places and flags, test battles, and cheats. The Data tab edits any number in
`game/data` live; edits are kept in `user://dev_overrides.json` and never change the repository.
Call `DevMode.register_tuning("Combat", resource)` to add a Resource's exported numbers to the Tuning tab.

## Tests

`tools/check.sh` imports the project, runs `tests/<area>/test_*.gd` and fails on any script error. CI runs the
same script. A test extends `TestCase`, has `test_*` methods that may `await`, and starts with a fresh
`GameState`. Run one area with `tools/check.sh --only=combat`.

## Scene changes and walking

- Use `SceneRouter.travel(path, accent)` or `travel_to(location_id, accent)` for anything the player sees. They pause the world, hold back menu input, load in the background and show the loading circle after 0.4 seconds. Calls made during a change are ignored. An optional third argument lists extra resource paths to load before the swap.
- `SceneRouter.warm(paths)` loads resources ahead of time and keeps them.
- `Shatter.capture(parent, accent)` breaks the current picture into shards over the next scene. It opens every battle, from `Encounters`. `SceneTear` (menus) closes every battle. Each moment has one effect.
- Hold `walk` (Ctrl or Alt) to cap `Controls.move_vector()` at `Controls.WALK_LENGTH`. A stick does the same when tilted lightly.
- The project's default font is `game/ui/fonts/merge_display.ttf`, so plain labels match the menus. It has no `[ ] { } # *` or backslash; the engine fills those in.
- 2D art is drawn smaller than it is made: keep `mipmaps/generate=true` in the `.import` file of any picture shown in the interface.

## Party, reserve and guests

`GameState.members` always holds every hero. Which of them the player can use depends on the story.

| Call | What it does |
|---|---|
| `active` | Up to four heroes, leader first. `set_active(ids)` replaces them |
| `roster()` | Everyone usable now: the active party, then the reserve |
| `has_joined(id)` | True before the story starts, then once the flag `join_<id>` (story) or `dev_<id>` (dev mode) is set |
| `swap(a, b)` | Trades two places, within the party or with the reserve |
| `sync_party()` | Matches the party to those flags and fills free places |
| `guest`, `set_guest(id)`, `guest_member()` | One hero who fights beside the party without a place. Raised to the party's level. Setting their `join_<id>` flag ends the visit. Saved |

A hero who joins starts at the party's level. From `Rules.LATE_JOIN_LEVEL` they also wear `join_weapon` and `join_armor` from their data.
