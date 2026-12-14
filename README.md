# Bud

A joyful, toy-box style 3D co-op platformer for all ages, made with **Godot 4.7** (Mobile renderer).
You play as a boy you design yourself and his robot-dog sidekick **Bud**, and you swap between them to
solve puzzles that need both of them.

Everything in the game (characters, levels, effects, sound effects and music) is built in code from
simple shapes and synthesised audio, so the repo has **no external art or audio assets**.

## Running it

1. Install **Godot 4.7**.
2. Clone the repo and open `project.godot`.
3. Press Play. The game starts on `scenes/title.tscn`.

Godot regenerates the `.godot/` cache folder on first open. It is ignored by git.

The `[xogot]` section in `project.godot` belongs to the Xogot iPad editor. Desktop Godot ignores it.

## Controls

| Action | Keyboard | Gamepad | Touch |
| --- | --- | --- | --- |
| Move | WASD / arrows | Left stick | Floating joystick (left side) |
| Jump (hold to hover as Bud) | Space | A / Cross | JUMP |
| Swap Boy / Bud | Tab, C | Y / Triangle, RB | SWAP |
| Sniff (Bud) | X, Shift | X / Square | SNIFF |
| Camera | Q / E / R / F, right-mouse drag | Right stick | Drag on right side |
| Pause | Escape | Start | II button |

Input actions are registered in code in `scripts/autoload/game_input.gd` (not in the Project Settings
Input Map). Touch buttons press the same actions.

## Game flow

`title.tscn` → level select → `main.tscn` (loads the chosen level) → Level Complete → next level

- First-time players go from the title to `character_creator.tscn`, then into Level 1.
- `main.tscn` contains the Boy, Bud, camera and HUD. It loads the level scene from `Levels.LIST` at runtime.

## Project layout

```
scenes/
  title.tscn               Title screen + level select
  character_creator.tscn   "Make Your Hero!" screen
  main.tscn                Game scene (characters, camera, HUD); loads a level
  characters/boy.tscn, bud.tscn
  levels/playground.tscn   Level 1: Toy Sky Island
  levels/workshop.tscn     Level 2: Toy Workshop
scripts/
  autoload/                Global singletons (see below)
  characters/              PlayableCharacter base, Boy, Bud, BoyAppearance
  level/                   Gameplay pieces (platforms, switches, gates, gears, goal...)
  level/decor/             Scenery only, no gameplay (trees, clouds, balloons, blocks...)
  ui/                      HUD, touch controls, title, creator, shared UiStyle
  levels.gd                Level list (order, names, scenes, music, story text)
  toon.gd                  Materials + procedural meshes (rounded box/cylinder, star)
  fx.gd                    One-shot particles (dust, sparkle, confetti, ring pop)
  camera_rig.gd            Third-person orbit camera
  main.gd                  Game scene logic (spawning, swapping, gears, finishing)
shaders/
  toon.gdshader            Glossy "toy plastic" shader used for almost everything
  water.gdshader
```

### Autoloads (in this order)

| Name | Purpose |
| --- | --- |
| `GameInput` | Registers all input actions |
| `PlayerProfile` | Player name, hero look, Bud colour, current level, per-level progress. Saved to `user://profile.cfg` |
| `Settings` | Music / SFX volume and audio buses. Saved to `user://settings.cfg`. Must load before `Sfx` and `Music` |
| `Sfx` | Synthesised sound effects: `Sfx.play("jump")` |
| `Music` | Synthesised background music, generated on a worker thread: `Music.play("level")` |

Save data lives in `user://`, so it is per device and not part of the repo.

## Key systems

- **`PlayableCharacter`** (`scripts/characters/playable_character.gd`): shared movement (coyote time,
  jump buffer, short hops, hover), follow AI for the partner you aren't controlling, blob shadow, dust
  and sounds. If the partner can't follow, it **waits** (it never teleports past puzzles) and the HUD
  hints you to swap and fetch it. `Boy` and `Bud` build their looks in `_build_visual()` and animate in
  `_animate()`.
- **Boy** can double-jump. His look comes from a `BoyAppearance` resource, edited by the creator.
- **Bud** is small (fits 0.9 m tunnels), hovers while Jump is held, and **sniffs**. He reveals hidden
  gears automatically when following, or with a sniff wave when controlled.
- **Toy look:** use `Toon.make(color)` / `Toon.make_surface(color)` for materials and
  `Toon.rounded_box()` / `Toon.rounded_cylinder()` for shapes. `ToyPlatform` builds frosted rounded
  platforms with collision and rebuilds live in the editor (`@tool`).

## Level building blocks (`scripts/level/`)

| Script | Node type | What it does |
| --- | --- | --- |
| `toy_platform.gd` | StaticBody3D | Rounded frosted platform (box or cylinder). Origin = centre |
| `moving_platform.gd` | AnimatableBody3D | ToyPlatform that moves by `offset`. `active = false` waits for `activate()` |
| `rotating_platform.gd` | AnimatableBody3D | Spinning gear platform |
| `appear_group.gd` | Node3D | Children stay hidden until `activate()`, then pop up one by one |
| `paw_switch.gd` | Area3D | Switch for Bud, the Boy or anyone. Calls `activate()` on `targets` |
| `gate.gd` | StaticBody3D | Opens after `switches_needed` `activate()` calls |
| `gear.gd` | Area3D | Collectible. `hidden = true` makes Bud sniff it out first |
| `bounce_pad.gd` | Area3D | Launches characters upward |
| `goal_flag.gd` | Area3D | Level goal (group `goal`); triggers the finish celebration |
| `hint_zone.gd` | Area3D | Shows a HUD hint when the player enters |
| `respawn_zone.gd` | Area3D | Sends characters back to their last safe spot |

Characters use physics **layer 2**; the world uses **layer 1**. Gameplay areas use mask 2.

## Adding a new level

1. Create `scenes/levels/<name>.tscn` with a `Node3D` root containing:
   - `Marker3D` nodes named **`BoySpawn`** and **`BudSpawn`** (characters face the marker's -Z).
   - A `WorldEnvironment` and lights (copy from an existing level).
   - Platforms, gears (`gear.gd`), at least one goal (`goal_flag.gd`), and a `respawn_zone.gd` or
     water below (characters also respawn below `kill_height = -15`).
2. Add an entry to `Levels.LIST` in `scripts/levels.gd` with `id`, `name`, `scene`, `music`, `color`,
   `story` and `tip`. Levels unlock in list order.
3. Optional: add a music arrangement in `Music._generate_all()` and reference its name in `music`.

Candy Clouds and Sunny Beach are already in the list with an empty `scene` ("Coming soon").

## Conventions

- GDScript with static typing, tabs for indentation.
- Procedural visuals live in scripts; scenes mostly hold positions and exported settings.
- Use `@tool` for level pieces so they preview in the editor, and guard runtime-only motion with
  `Engine.is_editor_hint()`.
- Animate gameplay objects in `_physics_process` (physics interpolation is on).
- Add new autoloads and project settings through the editor so the editor doesn't overwrite
  hand-edited `project.godot` changes.
