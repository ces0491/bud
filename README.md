# Bud

A joyful, toy-box style 3D co-op platformer for all ages, made with **Godot 4.7** (Mobile renderer).
You play as a boy you design yourself and his robot-dog sidekick **Bud**, and you swap between them to
solve puzzles that need both of them.

Everything in the game (characters, levels, effects, sound effects and music) is built in code from
simple shapes and synthesised audio. The exceptions are Raff's and Bud's models, which Blender scripts
in `tools/blender/` build and export to `models/`. The exported files are committed, so the game
doesn't need Blender to run.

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
  characters/boy.tscn, bud.tscn, raff.tscn
  dev/showcase.tscn        Character showcase for reviewing Raff and Bud (not part of the game flow)
  levels/playground.tscn   Level 1: Toy Sky Island
  levels/workshop.tscn     Level 2: Toy Workshop
scripts/
  autoload/                Global singletons (see below)
  characters/              PlayableCharacter base, Boy, Raff, Bud, BudScreen, BoyAppearance, ModelRig
  dev/                     Showcase script
  level/                   Gameplay pieces (platforms, switches, gates, gears, goal...)
  level/decor/             Scenery only, no gameplay (trees, clouds, balloons, blocks...)
  ui/                      HUD, touch controls, title, creator, shared UiStyle
  levels.gd                Level list (order, names, scenes, music, story text)
  toon.gd                  Materials + procedural meshes (rounded box/cylinder, star, helix, slab)
  fx.gd                    One-shot particles (dust, sparkle, confetti, ring pop)
  camera_rig.gd            Third-person orbit camera
  main.gd                  Game scene logic (spawning, swapping, gears, finishing)
models/
  raff.glb, bud.glb        Skinned character models, exported by the scripts in tools/blender
tools/                     Godot ignores this folder
  blender/modelkit.py      Shared shapes, skinning and export for the model scripts
  blender/raff.py, bud.py  Build each character's model in Blender
shaders/
  toon.gdshader            Glossy "toy plastic" shader used for almost everything
  crt_screen.gdshader      Bud's pixel TV face: scanlines, static, rolling bar, glitch tearing
  water.gdshader
```

### Autoloads (in this order)

| Name | Purpose |
| --- | --- |
| `GameInput` | Registers all input actions |
| `PlayerProfile` | Player name, hero look, current level, per-level progress. Saved to `user://profile.cfg` |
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
  gears automatically when following, or with a sniff wave when controlled. He's built from scrap: a
  lunchbox body, an old TV for a head whose face is drawn on a 32x24 pixel screen (`BudScreen`), a
  radar-dish ear, one spring leg and a cable tail with a plug.
- **Raff** is the authored hero that will replace the Boy: a scavenger with a flight jacket, a long
  scarf and a brass gauntlet on his right arm (punch on Ability). For now he only appears in the
  showcase.
- **Models:** Raff and Bud come from `models/raff.glb` and `models/bud.glb`. `ModelRig` gives each
  bone of the model's skeleton a `Node3D` pivot, `_animate()` moves the pivots like any other node,
  and the rig copies their poses onto the skeleton every frame. Each character swaps the model's
  materials for its own by material name, so colours are set in its script. Bud's `BudScreen` hangs
  on the model's `screen` joint, and his jet flames are mesh objects shown only while he hovers.
- **Actions and faces:** `PlayableCharacter.play_action()` runs a timed action (`signature()`,
  `victory()`, `knock_out()`) that `_animate()` reads from `action` and `action_time`.
  `expression_override` forces a face and `hold_still` stops idle fidgets. With `puppet` set, movement
  and jumps come from `puppet_move` and `puppet_jump()` instead of input or the follow AI.
- **Toy look:** use `Toon.make(color)` / `Toon.make_surface(color)` for materials and
  `Toon.rounded_box()` / `Toon.rounded_cylinder()` for shapes. `ToyPlatform` builds frosted rounded
  platforms with collision and rebuilds live in the editor (`@tool`).

## Character showcase

Run `scenes/dev/showcase.tscn` to see Raff and Bud on a stage. Buttons along the bottom, or keys:
1 idle, 2 run, 3 jump, 4 signature move, 5 victory, 6 knocked out, 7 fidget, F next face,
S silhouettes. Drag or use the arrow keys to orbit.

It can also render review stills and clips to a folder and quit (add `--stills` to skip the clips):

```
godot --path . --fixed-fps 30 --resolution 1280x720 res://scenes/dev/showcase.tscn -- --shots=<folder>
```

## Rebuilding the character models

Edit `tools/blender/raff.py` or `tools/blender/bud.py`, then run it with Blender (tested with
Blender 5.3) and reimport:

```
blender -b --factory-startup -P tools/blender/bud.py
godot --headless --path . --import
```

Each script holds its character's joint positions, meshes and skinning. The shapes they share are in
`modelkit.py`, whose docstring explains the conventions. Commit the new `.glb` with the script change.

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
