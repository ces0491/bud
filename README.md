# Bud

A 3D co-op platformer for all ages, made with **Godot 4.7** (Mobile renderer). Raff, a young
scavenger with a brass gauntlet, and Bud, a robot dog who ran away from a travelling sky carnival
called the Stormfair, work through levels that need both of them. You swap between them to solve
puzzles. The Stormfair's ringmaster, the Barker, kept some of Bud's parts, and each one Bud gets back
restores an ability. Raff's gauntlet picks up a ground slam and a clamp for throwing Bud on the way.
There are eight levels, and the story ends with the two of them walking out of the Big Top.

Everything in the game (characters, levels, effects, sound effects and music) is built in code from
simple shapes and synthesised audio. There are two exceptions:

- Raff's and Bud's models, which Blender scripts in `tools/blender/` build and export to `models/`.
  The exported files are committed, so the game doesn't need Blender to run.
- The UI font, [Barlow Condensed](https://github.com/jpt/barlow) Bold by The Barlow Project
  Authors, in `fonts/` under the SIL Open Font License 1.1 (`fonts/OFL.txt`).

## Running it

1. Install **Godot 4.7**.
2. Clone the repo and open `project.godot`.
3. Press Play. The game starts on `scenes/title.tscn`.

Godot regenerates the `.godot/` cache folder on first open. It is ignored by git.

The `[xogot]` section in `project.godot` belongs to the Xogot iPad editor. Desktop Godot ignores it.

## Web build

The `Web` preset in `export_presets.cfg` exports a single-threaded web build to `export/web/`. This is
the build entered in [Xogot Jam 5](https://itch.io/jam/xogot-jam-5). It needs Godot's 4.7 web export
templates. Git ignores the output, and `export/.gdignore` stops Godot importing it back into the
project.

```
godot --headless --path . --export-release Web export/web/index.html
python -m http.server 8060 --directory export/web
```

Then open http://localhost:8060. Being single-threaded, the build needs no special server headers.
For itch.io, zip the contents of `export/web` with `index.html` at the top level.

The web build differs from the editor in two ways. It renders with the Compatibility renderer
(WebGL 2), because the web can't run the Mobile renderer, and sounds play through the browser's Web
Audio. Browsers give Godot no system fonts, which is why the game ships its UI font and draws rating
stars as shapes: a character the font lacks can't be drawn there. The preset's include filter
puts `fonts/OFL.txt` in the build alongside the font.

## Controls

| Action | Keyboard | Gamepad | Touch |
| --- | --- | --- | --- |
| Move | WASD / arrows | Left stick | Floating joystick (left side) |
| Jump (hold to hover as Bud) | Space | A / Cross | JUMP |
| Swap Raff / Bud | Tab, C | Y / Triangle, RB | SWAP |
| Ability: punch, slam in mid-air, or lift and throw Bud (Raff); scan or bark, plug in, hold to wind the spring, or hold to pull iron (Bud) | X, Shift | X / Square | PUNCH / SLAM / LIFT / THROW / SCAN / BARK / PLUG / SPRING / PULL |
| Camera | Q / E / R / F, right-mouse drag | Right stick | Drag on right side |
| Pause | Escape | Start | II button |

Hold a direction as you press Jump to take off that way at full speed; you can steer in the air
too. Some keyboards can't read two arrow keys and Space at once, which loses diagonal jumps; WASD
with Space avoids that.

In the lobby, up and down (or the left stick) move between tickets, Space, Enter or A picks one,
and Escape or B goes back. On the Big Wheel, left and right turn it to the next level.

Input actions are registered in code in `scripts/autoload/game_input.gd` (not in the Project Settings
Input Map). Touch buttons press the same actions.

## Game flow

`title.tscn` (the lobby) → `main.tscn` (loads the chosen level) → Level Complete → next level, or
back to the lobby on the Big Wheel. Finishing the last level, The Big Top, plays the ending cards
(`ENDING` in `main.gd`) before Level Complete.

- The lobby is a fairground on its own rock. It opens with the camera coming in over the clouds as
  the BUD sign flickers on; any key, click or tap skips that. Its menu is a stack of tickets: Continue
  (Play with no save, which starts Level 1), Levels, How to play, Settings and Credits. Each page
  moves the camera to its own corner of the fair: the Big Wheel, with a gondola per level, for
  choosing a level; a noticeboard for how to play; the ticket booth for the volume sliders; and the
  balloons for the credits.
- Continue goes to the first level that's open and not finished, or the last one that's open.
- `main.tscn` contains Raff, Bud, the camera and the HUD. It loads the level scene from `Levels.LIST` at
  runtime.

## Project layout

```
scenes/
  title.tscn               The lobby: main menu, level select, how to play, settings, credits
  main.tscn                Game scene (characters, camera, HUD); loads a level
  characters/raff.tscn, bud.tscn
  dev/showcase.tscn        Character showcase for reviewing Raff and Bud
  dev/mechanics_test.tscn  Automated checks for the level mechanics
  dev/level_tour.tscn      Saves review stills of each level
  levels/playground.tscn   Level 1: Lantern Rock
  levels/workshop.tscn     Level 2: The Engine Yard
  levels/midway.tscn       Level 3: The Midway
  levels/mirrors.tscn      Level 4: The Hall of Mirrors
  levels/ghost_train.tscn  Level 5: The Ghost Train
  levels/big_wheel.tscn    Level 6: The Big Wheel
  levels/rigging.tscn      Level 7: The Rigging
  levels/bigtop.tscn       Level 8: The Big Top
  sunny_day.tres           The Environment every level and the lobby share: day sky, light fog, glow
scripts/
  autoload/                Global singletons (see below)
  characters/              PlayableCharacter base, Raff, Bud, BudScreen, ModelRig, LampBeam
  dev/                     Showcase, mechanics test and level tour scripts
  level/                   Gameplay pieces (platforms, switches, crates, gates, gears, goal...)
  level/decor/             Scenery only, no gameplay (trees, tents, lamps, clouds, the distant Stormfair...)
  lobby/                   The lobby's script and its set pieces (the Big Wheel, the noticeboard, the ticket booth)
  ui/                      HUD, touch controls, shared UiStyle, StarIcon, TicketButton
  levels.gd                Level list (order, names, scenes, music, story text)
  parts.gd                 Bud's missing parts: which level each is in, and its card and Barker lines
  palette.gd               Shared colours (brass, signal orange, carnival neon, and darks for menus and ironwork)
  toon.gd                  Materials + procedural meshes (rounded box/cylinder, star)
  fx.gd                    One-shot effects (dust, sparkle, confetti, ring pop, punch impact and smear, hit-stop)
  camera_rig.gd            Third-person orbit camera that finds a way under, over or past scenery, and shakes on a heavy hit
  main.gd                  Game scene logic (spawning, swapping, gears, finishing)
models/
  raff.glb, bud.glb        Skinned character models, exported by the scripts in tools/blender
export/                    Web build output, ignored by git and by Godot
fonts/                     Barlow Condensed Bold and its licence
tools/                     Godot ignores this folder
  blender/modelkit.py      Shared shapes, skinning and export for the model scripts
  blender/raff.py, bud.py  Build each character's model in Blender
  levels/levelgen.py       Writes level scenes from Python descriptions
  levels/<id>.py           Write the scenes for levels 4 to 8, one script per level
shaders/
  toon.gdshader            Banded toon lighting with rim and specular, used for almost everything; corrected
                           under Compatibility (the web build) to match Mobile
  crt_screen.gdshader      Bud's pixel TV face: scanlines, static, rolling bar, glitch tearing
  cloud_sea.gdshader       The sea of white cloud below the islands
  day_sky.gdshader         The sky: blue gradient, sun, fair-weather clouds overhead, and towers of
                           cloud on the horizon that turn to storm behind the Stormfair
```

### Autoloads (in this order)

| Name | Purpose |
| --- | --- |
| `GameInput` | Registers all input actions |
| `PlayerProfile` | Current level, per-level progress and the parts found. Saved to `user://profile.cfg`, except in a run started with `-- --level=<id>` |
| `Settings` | Music / SFX volume and audio buses. Saved to `user://settings.cfg`. Must load before `Sfx` and `Music` |
| `Sfx` | Synthesised sound effects: `Sfx.play("jump")` |
| `Music` | Synthesised background music (a brass band playing one march-time tune in major, in nine arrangements listed at the top of `music.gd`), generated on a worker thread, or on the web build, which has no threads, a few milliseconds a frame on the main thread: `Music.play("level")` |

Save data lives in `user://`, so it is per device and not part of the repo.

## Key systems

- **`PlayableCharacter`** (`scripts/characters/playable_character.gd`): shared movement (coyote time,
  jump buffer, short hops, hover, takeoff in the held direction and air steering), follow AI for the
  partner you aren't controlling, a blob shadow with a ring under the controlled character while it's
  in the air, dust and sounds. The character you control leaves a trail of where it walked and
  jumped, and the follower walks that trail and jumps where you jumped once its own jump can reach the
  landing. If the landing is too far from where you took off, it walks on to the edge and jumps from
  there, and it waits at the edge for a lift or shuttle to come back. If the partner can't follow, it
  **waits** (it never teleports past puzzles) and the HUD hints you to swap and fetch it. `air_hold` and `dive_speed` drive a straight drop (Raff's slam) and
  call `_on_dive_landed()` when it lands. `Raff` and `Bud` build their looks in `_build_visual()` and
  animate in `_animate()`.
- **Raff** can double-jump. His Ability is a gauntlet punch, which breaks scrap crates and rings high
  strikers. He steps into it unless that would take him off an edge, and a punch that connects
  freezes the game for a moment (`Fx.hit_stop()`) and shakes the camera. Anything punchable joins the `punchable` group and has `punch_radius`, `punch_target()` and
  `punched(by)`. With the striker weight bolted on, the Ability in mid-air slams him straight down;
  where he lands, anything in the `slammable` group (`slam_radius`, `slam_target()`, `slammed(by)`) is
  set off and anything punchable beside him is punched. With the clamp, the Ability beside Bud lifts
  him overhead and the next one throws him, high enough to reach a ledge neither can jump to (about
  5 m up).
- **Bud** is small (fits 0.9 m tunnels) and **scans**. His Ability is a radar sweep that reveals
  hidden gears in range, or shows a trail of sparks toward a part or a hidden gear further off.
  Following along, he picks up hidden gears close by on his own. With his jets back he hovers while
  Jump is held, and with his tail plug back the Ability plugs him into a socket in reach
  (`socket_in_reach()`); he stays put, powering it, until he's walked away. With his spring back,
  holding the Ability winds it while he crouches, and letting go jumps him: the longer the wind, the
  higher the jump, and a full wind clears more than Raff's double jump. A tap still scans. Until then
  a rusty pipe stands in for that leg. With his lamp back, his screen shines inside a `DarkArea` and
  throws a beam (`LampBeam`) that bounces off mirrors onto lamp sensors. With his speaker back, the
  tap barks instead of scanning: it breaks glass, rings bells and flattens ghosts in range (11 m) and
  in sight. With his magnet back, holding the Ability pulls an iron cart along its rail toward him. He's built from scrap: a lunchbox body, an old TV for a head
  whose face is drawn on a 32x24 pixel screen (`BudScreen`), a radar-dish ear, one spring leg and a
  cable tail with a plug.
- **Parts:** `Parts.LIST` names each part, whose it is (`who`: Bud, or Raff's gauntlet), the level
  it's in, and the text for its card, the Barker's reply and the locked-goal hint. `PlayerProfile`
  saves the ones found. Characters start with every part; `main.gd` calls `apply_parts()` with the
  profile's at level start and on each pickup, and the characters turn their abilities and the
  matching meshes on or off: Bud's cans, tail, and spring or peg, and the weight on Raff's gauntlet.
  A level's goal stays locked until its parts are found, and a part already in the profile is removed
  from the level, shutting down any ride it ran, unless the part has `rides_stay_stopped` off (the
  Big Wheel, which the level can't be finished without). Run the game with `-- --all-parts` to have
  every part without saving any, and add `--level=<id>` to play that level straight from
  `main.tscn` without saving anything that run:

  ```
  godot --path . res://scenes/main.tscn -- --all-parts --level=bigtop
  ```
- **Hazards and hits:** steam vents, spark coils, storm gusts and the Barker's wind-ups can hit the
  character you control (the partner following along is never hit). `take_hit(from)` knocks it back,
  staggers it and shows stars over its head, and it can't be hit again for a moment. Each hit knocks
  up to three of the level's collected gears loose (`main.gd`'s `_on_hit()`): they scatter as
  `LooseGear`s, and any not grabbed within five seconds go back to where they were found
  (`Gear.restore()`). There's no health and no game over.
- **Lanterns:** touching a `Checkpoint` lantern lights it and makes it that character's checkpoint,
  so Raff and Bud each come back at the last lantern they touched. Falling below `kill_height` or into
  a `respawn_zone` sends the character you control there; the partner goes back to its last safe
  spot. Both are shielded from hits for a moment after coming back.
- **Wind-ups** (`Windup`) march a beat and hit whoever they walk into. Raff's punch or slam scraps
  them; Bud's scan jams any within its range for a few seconds. Gusts set `wind` on the character,
  which `PlayableCharacter` adds to its movement.
- **The Barker** talks over Bud's screen: a hint zone with `from_barker` set shows its text in the
  broadcast banner (`GameHUD.show_broadcast()`), and Bud's screen shows the Barker's top hat while it's
  up.
- **Models:** Raff and Bud come from `models/raff.glb` and `models/bud.glb`. `ModelRig` gives each
  bone of the model's skeleton a `Node3D` pivot, `_animate()` moves the pivots like any other node,
  and the rig copies their poses onto the skeleton every frame. Each character swaps the model's
  materials for its own by material name, so colours are set in its script. Bud's `BudScreen` hangs
  on the model's `screen` joint, his jet flames are mesh objects shown only while he hovers, and his
  cans, tail, spring and the peg that stands in for it are mesh objects of their own, so each can be
  shown or hidden to match his parts.
- **Actions and faces:** `PlayableCharacter.play_action()` runs a timed action (`signature()`,
  `victory()`, `knock_out()`) that `_animate()` reads from `action` and `action_time`.
  `expression_override` forces a face and `hold_still` stops idle fidgets. With `puppet` set, movement
  and jumps come from `puppet_move` and `puppet_jump()` instead of input or the follow AI.
- **Look:** colours come from `Palette`. Use `Toon.make(color)`, `Toon.make_surface(color)` (matte,
  for ground, rock, wood and leaves) or `Toon.world_metal(color)` for materials and `Toon.rounded_box()` / `Toon.rounded_cylinder()` for
  shapes. `Platform` builds level platforms in five finishes (turf, boards, stage, iron, painted) with
  collision, and rebuilds live in the editor (`@tool`).

## Character showcase

Run `scenes/dev/showcase.tscn` to see Raff and Bud on a stage. Buttons along the bottom, or keys:
1 idle, 2 run, 3 jump, 4 signature move, 5 victory, 6 knocked out, 7 fidget, F next face,
S silhouettes. Drag or use the arrow keys to orbit.

It can also render review stills and clips to a folder and quit (add `--stills` to skip the clips):

```
godot --path . --fixed-fps 30 --resolution 1280x720 res://scenes/dev/showcase.tscn -- --shots=<folder>
```

## Mechanics test and level tour

`scenes/dev/mechanics_test.tscn` builds each level piece on a test floor, drives Raff and Bud as
puppets and checks the outcome, runs each of them after the other over gaps, corners, steps,
stepping stones and a shuttle to check the follower keeps up without falling, then loads each level, counts its gears, checks on a fresh copy
that its switches, sockets and parts reach what they work (`targets`, and `stops` on parts), and
checks that each part is in its level. It also checks the hazards, hits, loose gears, lanterns and
wind-ups on the test floor, and a hit in the game scene. It prints one
line per check and exits with code 1 if any fail, including when a script error cuts a check
short. Each level from the Hall of Mirrors on also has a walkthrough that plays its puzzles in
order in the level itself, and a reach check measures Raff's longest double jump and Bud's longest
jump and hover and spring and hover, against the gaps that are meant to stop them. `--only=` with
comma-separated words runs only the groups whose names contain one of them (case ignored), which
saves time on a slow machine:

```
godot --headless --path . res://scenes/dev/mechanics_test.tscn
godot --headless --path . res://scenes/dev/mechanics_test.tscn -- --only=reach,"Big Top"
```

`scenes/dev/level_tour.tscn` saves stills of each level from fixed camera spots, with Raff and Bud at
their spawns. Run it windowed (headless has no renderer) and cap it with `--quit-after`. Add
`--level=<id>` for one level; the spots are in `VIEWS` in `level_tour.gd`.

```
godot --path . --resolution 1280x720 --quit-after 1200 res://scenes/dev/level_tour.tscn -- --shots=<folder>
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

## Regenerating levels 4 to 8

The scenes for The Hall of Mirrors, The Ghost Train, The Big Wheel, The Rigging and The Big Top are
written by Python scripts in `tools/levels/`, named by level id, which share the scene writer in
`levelgen.py`. They need only Python 3's standard library (tested with Python 3.11). Edit a script,
then run it to rewrite its scene:

```
python tools/levels/big_wheel.py
```

A change saved to one of these scenes from the Godot editor is lost the next time its script runs, so
make layout changes in the script. Given a path, a script writes there instead, for comparing with
the committed scene:

```
python tools/levels/big_wheel.py <folder>/big_wheel.tscn
```

## Level building blocks (`scripts/level/`)

| Script | Node type | What it does |
| --- | --- | --- |
| `platform.gd` | StaticBody3D | Platform (box or cylinder) in one of five finishes. Origin = centre |
| `moving_platform.gd` | AnimatableBody3D | Platform that moves by `offset`. `active = false` waits for `activate()`; `deactivate()` stops it where it is |
| `rotating_platform.gd` | AnimatableBody3D | Spinning platform with gear teeth |
| `appear_group.gd` | Node3D | Children stay hidden until `activate()`, then pop up one by one |
| `paw_switch.gd` | Area3D | Paw plate that only Bud can press, while the player controls him. Calls `activate()` on `targets` |
| `power_socket.gd` | StaticBody3D | Socket for Bud's tail plug, facing local +Z. Calls `activate()` on `targets` when he plugs in and `deactivate()` when he pulls out |
| `bud_part.gd` | Area3D | A part (`part_id`) under a beam of light. Either character picks it up. `hidden_until_activated` keeps it out of sight until `activate()` drops it in; taking it calls `deactivate()` on the rides in `stops`. With `rides_stay_stopped` off, a later visit finds those rides running |
| `scrap_crate.gd` | StaticBody3D | Solid until Raff punches it. Put a gear inside for a reward |
| `high_striker.gd` | StaticBody3D | Raff's punch rings the bell and calls `activate()` on `targets` |
| `cracked_boards.gd` | StaticBody3D | Rotten boards (`slammable`). Raff's slam breaks them, then calls `activate()` on `targets` |
| `slam_plate.gd` | StaticBody3D | Strength-test plate (`slammable`). Raff's slam presses it for good and calls `activate()` on `targets` |
| `carousel.gd` | AnimatableBody3D | Carousel that carries whoever stands on its deck, open above the deck so the camera can follow. `deactivate()` winds it down |
| `gate.gd` | StaticBody3D | Iron portcullis. Opens after `switches_needed` `activate()` calls. The posts and beam stay solid, so the camera finds its way under or over the beam |
| `fold_panel.gd` | AnimatableBody3D | Hinged panel (bridge, step, trapdoor, screen) turning between `rest_angle` and `fold_angle` about its +Z edge on `activate()`. With `cycle` it folds on a timer, rattling first; with `mirror` its face reflects Bud's beam while it stands up |
| `magnet_cart.gd` | AnimatableBody3D | Iron cart on a `rail` that Bud's magnet pulls toward him, stopping short of him. Carries riders |
| `big_wheel.gd` | Node3D | Turning wheel whose gondolas stay level and carry riders. `deactivate()` stops it |
| `dark_area.gd` | Area3D | Box (origin at its bottom) where the lights are down and Bud's lamp shines |
| `lamp_mirror.gd` | StaticBody3D | Mirror on a stand that bounces Bud's beam. Raff's punch turns it by `turn_step` unless `fixed` |
| `lamp_sensor.gd` | StaticBody3D | Lens that lights after Bud's beam rests on it from the front, then calls `activate()` on `targets` |
| `glass_pane.gd` | StaticBody3D | Glass too thick to punch. Bud's bark breaks it and calls `activate()` on `targets` |
| `show_bell.gd` | StaticBody3D | Bell out of reach. Bud's bark rings it and calls `activate()` on `targets` |
| `popup_ghost.gd` | Node3D | Plywood ghost that springs up from the floor every `period` and knocks away whoever is over it. A punch or bark flattens it for a while; `deactivate()` lays it flat for good |
| `gear.gd` | Area3D | Collectible. `hidden = true` keeps it invisible until Bud's scan finds it |
| `bounce_pad.gd` | Area3D | Carnival drum that throws characters upward |
| `goal_flag.gd` | Area3D | Level goal (group `goal`); triggers the finish celebration. While `locked_hint` is set it shows that instead |
| `hint_zone.gd` | Area3D | Shows a HUD hint when the player enters. `from_barker` makes it a Barker broadcast; `needs_part` keeps it quiet until that part is found |
| `respawn_zone.gd` | Area3D | Counts as a fall: the character you control goes back to its lantern, the partner to its last safe spot |
| `checkpoint.gd` | StaticBody3D | Lantern post. The first touch lights it (`lit`); each touch makes it that character's checkpoint (`reached`), standing beside the post facing its +Z |
| `steam_vent.gd` | Node3D | Grate that hisses and glows (`warn`), then blasts a column of steam (`blast`) every `period`, offset by `phase` |
| `spark_coil.gd` | StaticBody3D | Tesla coil that crackles while it charges, then hits anyone inside the ring on the floor (`radius`) |
| `storm_gust.gd` | Area3D | Box of open air, origin at its bottom. Streaks warn of each gust, which then pushes characters along `direction` |
| `windup.gd` | Node3D | The Barker's iron wind-up bruiser. Stomps to `patrol` and back; punchable and jammable |
| `loose_gear.gd` | Area3D | A gear knocked loose by a hit. `main.gd` spawns these; they aren't placed in levels |

Characters use physics **layer 2**; the world uses **layer 1**. Gameplay areas use mask 2.

## Adding a new level

1. Create `scenes/levels/<name>.tscn`, in the editor or with a script in `tools/levels/` like those
   for levels 4 to 8, with a `Node3D` root containing:
   - `Marker3D` nodes named **`RaffSpawn`** and **`BudSpawn`** (characters face the marker's -Z).
   - A `WorldEnvironment` and lights (copy from an existing level).
   - Platforms, gears (`gear.gd`), at least one goal (`goal_flag.gd`), lanterns (`checkpoint.gd`)
     before anything hard, and optionally a `respawn_zone.gd` (characters also respawn when they fall
     below `kill_height = -15`). Until a character touches a lantern, a fall takes it back to its spawn.
2. Fill in its entry in `Levels.LIST` in `scripts/levels.gd` (`id`, `name`, `scene`, `music`, `color`,
   `story` and `tip`), or add one. Levels unlock in list order.
3. If the level gives a part back, add the part to `Parts.LIST` with this level's id and whose it is,
   put a `bud_part.gd` node in the scene with its `part_id`, and give `_build_<id>()` in
   `bud_part.gd` a look for it. The goal stays locked until the level's parts are found.
4. Optional: add an arrangement to `ARRANGEMENTS` in `scripts/autoload/music.gd`, then reference its
   name in `music`.
5. Optional: add camera spots for it to `VIEWS` in `scripts/dev/level_tour.gd`.

One character reaching the goal finishes the level and brings the other along, so the way to the
goal has to need both of them right to the end. In The Big Wheel and The Big Top the flag is behind
a gate that only Raff's slam opens, up where only Bud can get him. A level with an empty `scene`
shows as "Coming soon" in the level select.

## Conventions

- GDScript with static typing, tabs for indentation.
- Procedural visuals live in scripts; scenes mostly hold positions and exported settings.
- Use `@tool` for level pieces so they preview in the editor, and guard runtime-only motion with
  `Engine.is_editor_hint()`.
- Animate gameplay objects in `_physics_process` (physics interpolation is on).
- Add new autoloads and project settings through the editor so the editor doesn't overwrite
  hand-edited `project.godot` changes.
