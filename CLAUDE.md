# Bud — handoff notes

Toy-box 3D co-op platformer: a boy the player designs and his robot dog Bud, swapped between to solve puzzles. Godot 4.7, GDScript, Mobile renderer, with all art, sound and music generated in code. README.md covers controls, layout, autoloads, level pieces, adding a level and code conventions. This file holds what the README doesn't.

## State (2026-12-15)

- Started in Xogot on an iPad and continued in desktop Godot 4.7.2 on Windows the same day. 12 commits on main so far.
- Two playable levels: Toy Sky Island and Toy Workshop. Candy Clouds and Sunny Beach are in `Levels.LIST` with an empty `scene`, so they show as "Coming soon".
- The title, character creator and game scenes run without script errors on desktop.
- No automated tests, CI or export presets yet.
- Remote: public repo github.com/ces0491/bud (origin). Ces confirms before each commit and push.

## Redesign in progress

Ces found the game too young-looking and the characters generic, and approved a new direction on 2026-12-14:

- **The Stormfair:** a travelling carnival riding a storm between sky islands, hoovering up anything shiny. Dusk palette (indigo and teal skies, brass, signal orange, carnival neon) with proper darks.
- **Raff** replaces the player-designed Boy as an authored hero: a 12-year-old scavenger who works alone, with a flight jacket, long orange scarf and a salvaged brass gauntlet (punch now; ground slam and throwing Bud later). Smirks by default.
- **Bud** is the carnival's escaped "Amazing Mechanical Mutt": lunchbox body, TV-screen face, radar-dish ear, spring leg, cable tail. His scan replaces the sniff.
- **The Barker**, the ringmaster, wants his star attraction back. Gears become Bud's missing parts, each restoring an ability; Raff's arc runs from working alone to relying on Bud.
- Tone: carnival-and-scrap decor, chunkier font, drier copy with no exclamation marks, music with a swung beat and minor-key turns.

The order: (1) character showcase for Ces to review, (2) Raff into the game, creator removed (outfits could return as unlockables), world, UI, copy and music pass, (3) story and parts-as-upgrades. Step 1 is built: `scenes/dev/showcase.tscn`, Raff in `raff.gd`, Bud rebuilt in `bud.gd` with `BudScreen`, and the Bud colour option removed from the creator and profile. Nothing in steps 2 and 3 starts until Ces has reviewed the showcase renders. The Boy and the creator stay in the game until then.

Both characters were first built from primitives like the rest of the game. At Ces's request both were remade as modelled meshes on 2026-12-15: `tools/blender/raff.py` and `bud.py` build skinned models with the shared helpers in `modelkit.py`, `models/raff.glb` and `models/bud.glb` are the exports, and `ModelRig` lets `raff.gd` and `bud.gd` animate them through pivot nodes. Ces still has to sign off the look and check that the models load in Xogot, which hasn't been tried.

## Working across iPad and desktop

- Pull before starting on either device and push when stopping.
- Xogot writes its open-file state into the `[xogot]` section of `project.godot` whenever it runs, so that file conflicts if both sides change it without syncing.
- Commit the `.uid` files Godot creates next to new scripts; scenes reference scripts through them.
- `.gitattributes` forces LF line endings.

## Commands

`$env:GODOT` is the Godot 4.7 console executable (`Godot_v4.7.x-stable_win64_console.exe` on Windows).

```powershell
& $env:GODOT --headless --path . --import      # after adding or renaming scripts
& $env:GODOT --editor --path .                  # open the editor
```

To check a scene for runtime errors, run it in a window for a few hundred frames and read stderr. `--headless` skips the renderer, so shader and pipeline errors only show in a windowed run.

```powershell
$err = "$env:TEMP\bud-run.err"
Start-Process $env:GODOT -ArgumentList '--path','.','--resolution','1280x800','--quit-after','300','res://scenes/main.tscn' -RedirectStandardOutput "$env:TEMP\bud-run.log" -RedirectStandardError $err -NoNewWindow -Wait
Select-String -Path $err -Pattern 'SCRIPT ERROR|^ERROR|^WARNING'
```

Do the same for `title.tscn`, `character_creator.tscn` and `dev/showcase.tscn`. Any of them can log the audio leak at exit described under Gotchas, depending on whether a sound is playing when it quits. Run directly, `main.tscn` plays the profile's current level (`sky` with no saved profile).

To render review stills and clips from the showcase (see the README), cap the run with `--quit-after`. The capture is a coroutine, and a script error inside it stops the coroutine without quitting, so the window otherwise stays open forever. Stills alone take a few seconds; the full set of clips is about 1,800 frames.

```powershell
Start-Process $env:GODOT -ArgumentList '--path','.','--fixed-fps','30','--resolution','1280x720','--quit-after','2600','res://scenes/dev/showcase.tscn','--',"--shots=$env:TEMP\bud-shots" -NoNewWindow -Wait
```

After changing a model script, rebuild that model and reimport. `$env:BLENDER` is the Blender executable (tested with 5.3). A change to `modelkit.py` means rebuilding both.

```powershell
& $env:BLENDER -b --factory-startup -P tools/blender/raff.py
& $env:BLENDER -b --factory-startup -P tools/blender/bud.py
& $env:GODOT --headless --path . --import
```

Exports are deterministic, so a refactor that shouldn't change a model can be checked by comparing the `.glb`'s hash before and after.

## Gotchas

- `rebuild_visual()` frees a character's visual and calls `_build_visual()` again; the creator does this to the Boy. Any array of parts that `_build_visual()` fills has to be cleared at its start, or it keeps the freed nodes and `_animate()` errors every frame. Bud's `_legs`, `_tail`, `_jets` and `_flames`, Raff's `_scarf`, `_eyes`, `_eye_meshes`, `_xeyes` and `_mouths`, and Boy's `_eyes` all do this.
- On the Windows machine (Intel graphics), Vulkan crashed in the first three runs of the project on 2026-12-14: an access violation in `vulkan-1.dll`, then out-of-memory errors and failed pipeline creation. It then ran clean 18 times in a row and the editor opened on it. Cause unknown. If the editor or game crashes on startup, add `--rendering-driver d3d12`, which runs the Mobile renderer and hasn't crashed.
- Primitive characters: a cone seen tip-on reads as a dot, so spikes should point up, out or back.
- Each model script's joints are the only copy of that character's joint positions. `raff.gd` and `bud.gd` get pivots from `ModelRig.joint()` and meshes from `ModelRig.mesh()`, so moving a joint means editing the script and rebuilding. `bud.py` also reads `SCREEN_SIZE` from `bud.gd` to size the bezel.
- `ModelRig` pivots have no rest rotation. A part that spins about a tilted axis, like Bud's dish, takes the axis from a marker joint (`dish_tip`) and sets the pivot's basis with `Basis(axis, angle)`.
- glTF puts bones and mesh objects in one namespace, and Godot renames clashes on import. `Model` names mesh objects with a `_mesh` suffix so the bone names stay intact; without that, `ModelRig` can't find `body`, `eye_l` and `eye_r`.
- Decals (`Frame` in `modelkit.py`) cast a ray through the guess point along the surface normal. Pass a guess on the surface, such as a joint position: a guess pushed out in front of a face lands the decal off centre.
- `mathutils` vectors hold single-precision floats, so arithmetic on them rounds. Weight functions that need exact values, like `chain()`, work in Python floats.
- Blender material names in a model script must match the keys of the material dict in that character's `_build_visual()`. A name with no match keeps Blender's preview colour.
- Don't pipe Godot's output into a command that stops reading early (`Select-Object -First`, `head`). That kills Godot mid-write and can leave `*.tmp` files next to imported resources.
- Quitting while a sound is playing (closing the window, or `--quit-after`) logs "2 ObjectDB instances were leaked at exit" for an `AudioStreamWAV` and its playback. It only happens at exit. The game has no quit path of its own that could release audio first.
