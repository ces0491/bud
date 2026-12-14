# Bud — handoff notes

Toy-box 3D co-op platformer: a boy the player designs and his robot dog Bud, swapped between to solve puzzles. Godot 4.7, GDScript, Mobile renderer, with all art, sound and music generated in code. README.md covers controls, layout, autoloads, level pieces, adding a level and code conventions. This file holds what the README doesn't.

## State (2026-12-14)

- Started in Xogot on an iPad and continued in desktop Godot 4.7.2 on Windows the same day. 12 commits on main so far.
- Two playable levels: Toy Sky Island and Toy Workshop. Candy Clouds and Sunny Beach are in `Levels.LIST` with an empty `scene`, so they show as "Coming soon".
- The title, character creator and game scenes run without script errors on desktop.
- No automated tests, CI or export presets yet.
- Remote: public repo github.com/ces0491/bud (origin). Ces confirms before each commit and push.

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

Do the same for `title.tscn` and `character_creator.tscn`. Run directly, `main.tscn` plays the profile's current level (`sky` with no saved profile).

## Gotchas

- `rebuild_visual()` frees a character's visual and calls `_build_visual()` again, and the title, creator and game scenes all rebuild Bud. Any array of parts that `_build_visual()` fills has to be cleared at its start, or it keeps the freed nodes and `_animate()` errors every frame. Bud's `_jets`, `_legs` and `_eyes` and Boy's `_eyes` all do this.
- On the Windows machine (Intel graphics), Vulkan crashed in the first three runs of the project on 2026-12-14: an access violation in `vulkan-1.dll`, then out-of-memory errors and failed pipeline creation. It then ran clean 18 times in a row and the editor opened on it. Cause unknown. If the editor or game crashes on startup, add `--rendering-driver d3d12`, which runs the Mobile renderer and hasn't crashed.
- Don't pipe Godot's output into a command that stops reading early (`Select-Object -First`, `head`). That kills Godot mid-write and can leave `*.tmp` files next to imported resources.
- Quitting while a sound is playing (closing the window, or `--quit-after`) logs "2 ObjectDB instances were leaked at exit" for an `AudioStreamWAV` and its playback. It only happens at exit. The game has no quit path of its own that could release audio first.
