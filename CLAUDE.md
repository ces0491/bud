# Bud — handoff notes

3D co-op platformer: Raff, a young scavenger, and Bud, a robot dog who ran away from a travelling sky carnival called the Stormfair, swapped between to solve puzzles. Godot 4.7, GDScript, Mobile renderer, with all art, sound and music generated in code apart from the two character models and the UI font (Barlow Condensed Bold, SIL OFL, which Ces chose on 2026-12-16 so the web build matches the editor). README.md covers controls, layout, autoloads, level pieces, the dev scenes, adding a level and code conventions. This file holds what the README doesn't.

## State (2026-12-16)

- Started in Xogot on an iPad and continued in desktop Godot 4.7.2 on Windows. Steps 1 and 2 of the redesign and the first slice of step 3 are on main. Ces checked step 1 in Xogot; the work since hasn't been run there yet. The second slice of step 3, The Midway, is built and waiting on Ces's review (see below).
- Three playable levels: Lantern Rock (id `sky`), The Engine Yard (id `workshop`) and The Midway (id `midway`). `Levels.LIST` holds all eight; levels 4 to 8 have an empty `scene`, so they show as "Coming soon". Saved progress is keyed by id, so ids stay fixed when a level is renamed.
- The lobby (`title.tscn`), game and showcase scenes run without script errors on desktop under both renderers, and `dev/mechanics_test.tscn` passes its 95 checks. A scripted run through The Midway in the game scene, from the striker to the goal, passed on desktop with the hazards in.
- Jeopardy and the lobby main menu are on main at a687336, waiting on Ces's review (see Jeopardy and the lobby below). The web build hasn't been re-exported with them.
- Ces's first playtest notes (2026-12-16) are worked through and on main at 0c02004, waiting on Ces's review (see Playtest fixes below).
- Ces's second round of notes (2026-12-16): the camera, the stepping stones and following are fixed and on main at 2878cdb, waiting on Ces's review. The sunny fair, the brass band, Raff's punch and the new wind-ups are built and not yet committed, waiting on Ces's review (see Second playtest below).
- Known issue: closing a part card logs `ERROR: Condition "p_elem->_root" is true` (from `self_list.h`) twice as the game unpauses. The Engine Yard does it too at commit 5f710a9. A plain pause and unpause doesn't, and nor does a card shown without a pickup, so something the pickup leaves running is involved. Nothing visible goes wrong. Cause not found.
- No CI. The one export preset is `Web`, for the Xogot Jam 5 entry (below); `SCOPE.md` rules out other exported builds. The target is playing it in Xogot on the iPad, and done is eight levels with The Big Top last.
- Remote: public repo github.com/ces0491/bud (origin). Ces confirms before each commit and push.

## Redesign

Ces found the game too young-looking and the characters generic, and approved a new direction on 2026-12-14:

- **The Stormfair:** a travelling carnival riding a storm between sky islands, hoovering up anything shiny. Dusk palette (indigo and teal skies, brass, signal orange, carnival neon) with proper darks. Since the second playtest it's a sunny afternoon instead, with the storm on the horizon.
- **Raff** replaces the player-designed Boy as an authored hero: a 12-year-old scavenger who works alone, with a flight jacket, long orange scarf and a salvaged brass gauntlet (punch, a ground slam from The Midway, and throwing Bud later). Smirks by default.
- **Bud** is the carnival's escaped "Amazing Mechanical Mutt": lunchbox body, TV-screen face, radar-dish ear, spring leg, cable tail. His scan replaced the sniff.
- **The Barker**, the ringmaster, wants his star attraction back. Gears become Bud's missing parts, each restoring an ability; Raff's arc runs from working alone to relying on Bud.
- Tone: carnival-and-scrap decor, chunkier font, drier copy with no exclamation marks, music with a swung beat and minor-key turns. The dusk look and the music were replaced by a sunny fair and a brass band after the second playtest.

The order:

1. Character showcase (`scenes/dev/showcase.tscn`). Done and pushed.
2. Raff into the game, the Boy and the creator removed (outfits could return as unlockables), then the world, UI, copy and music pass. Built 2026-12-15, waiting on Ces's review and a check in Xogot:
   - Both levels redressed with `Platform` finishes and new decor in `scripts/level/decor/`, on a storm-cloud sea (`cloud_sea.gdshader`) with the Stormfair on the horizon (`big_top.gd`).
   - Scrap crates (Raff's punch), a high striker, paw plates for Bud only, an iron portcullis and a carnival drum as the bounce pad.
   - Title screen rebuilt as a carnival stage; UI restyled through `UiStyle` (dark cards with brass borders, condensed bold font).
   - Levels renamed and stories, tips and hints rewritten in the drier voice.
   - Music rewritten as one swung A-minor tune in three arrangements; new sounds for scan, smash and bell. Ces found it eerie, so after the playtest it became a C-major ragtime tune, and after the second a brass band.
3. Story and parts-as-upgrades. Ces approved the plan on 2026-12-15:
   - **Story:** the Barker stripped Bud for parts to run the rides. Bud jumps ship over Lantern Rock and loses his jets in the fall. Raff finds him and means to cash him in for the Barker's reward, which takes them both through the fair to the Big Top. Each part they take back shuts a ride down and gives Bud an ability back, and the Barker complains over Bud's screen. Raff throws Bud for the first time in The Big Wheel. In The Big Top the Barker offers the reward and Raff turns it down. Told in text only: level intro cards, Barker broadcasts, part cards, and an ending after The Big Top.
   - **Gears** stay as collectibles and star ratings (Bud's loose bits). Each level's part is a separate pickup.
   - **Schedule:** 1 Lantern Rock, jets (hover). 2 The Engine Yard, tail plug (sockets). 3 The Midway, spring (charged high jump), plus Raff's ground slam. 4 The Hall of Mirrors, screen lamp (lights dark areas; its beam bounces off mirrors). 5 The Ghost Train, speaker (his bark breaks glass and rings bells from range). 6 The Big Wheel, magnet (pulls metal blocks and platforms), plus Raff throwing Bud. 7 The Rigging, nothing new. 8 The Big Top, an escape level through the collapsing tent that uses everything, then the ending in cards. No boss fight.
   - **Slice 1, on main:** the parts framework (`Parts`, saved parts, `BudPart` pickups and their cards, goals locked until the level's part is found), Barker broadcasts over Bud's screen, `PowerSocket` and Bud's plug, Bud's cans and tail as separate meshes, the eight-level list with a 4 by 2 level select, and the first two levels worked in: the jets in Lantern Rock's Bud-only tunnel, the tail plug and a socket that runs the lift (replacing a paw plate) in The Engine Yard, new intro stories and broadcasts.
   - **Slice 2, built 2026-12-16, waiting on review:** The Midway. Raff rings the high striker and its weight drops in as his part (`slam`, with `who: raff`); punch in mid-air then slams him down onto `SlamPlate`s and through `CrackedBoards`. Bud's spring winds the `Carousel`, and taking it from the top of the drum stops the ride (the part's `stops`). Holding scan winds it for a jump that measured 3.9 m at full wind, against 2.9 m for Raff's double jump; a peg stands in for the spring until then. The level runs from the avenue through a portcullis to the carousel, then up a 3.4 m bandstand that Bud springs onto, where he raises steps for Raff and holds a paw plate in a roofed booth while Raff slams a second plate to open the last gate. New intro story, Barker lines and a fourth music arrangement (`midway`, calliope lead).
   - **Next:** The Hall of Mirrors, the first level built during the jam (see below).

Both characters are modelled meshes: `tools/blender/raff.py` and `bud.py` build skinned models with the shared helpers in `modelkit.py`, `models/raff.glb` and `models/bud.glb` are the exports, and `ModelRig` lets `raff.gd` and `bud.gd` animate them through pivot nodes.

## Playtest fixes

Ces played the first three levels on desktop on 2026-12-16. What changed:

- **Jumping:** a jump takes off at full run speed in the held direction (it used to start from rest and build up after takeoff), the air jump can turn, and air drag is low so a jump keeps its run. Ces couldn't jump diagonally with the arrow keys. Diagonals measured fine with scripted input. Confirmed on 2026-12-16: Ces's keyboard drops Space while Up and Left are held, though Up + Right + Space and W + A + Space get through. WASD is the workaround. Ces turned down Z as a second jump key because it sits too close to WASD to press comfortably.
- **Following:** the character you control records a trail (`TrailPoint`: walk, jump and air jump points, stored relative to the body they were on so they ride lifts). The follower walks it, jumps where the leader jumped once `_can_reach()` says its own jump makes the landing, and waits at an edge while standing on, or waiting for, a moving body (`_moves()`). Before, 2 of the 10 follow runs in the new test courses fell. Now none of the 12 do, including a shuttle course.
- **Depth:** a darker blob shadow, and a warm ring under the controlled character while it's in the air.
- **Flicker:** the cloud sea's lightning flashed square 50 m cells for 2 or 3 frames, and the sunny fair dropped the lightning. String lights and sign bulbs pulse smoothly instead of switching, and the camera eases back out after a wall instead of jumping.
- **Shine:** `Toon.make_surface` has no highlight now; grass and leaves showed hard white discs.
- **Background:** a sky shader replaces each scene's procedural sky (now `day_sky.gdshader`, see Second playtest). The cloud sea planes are 2000 m, fog fades to the sea's colour, and the Engine Yard's dark floor slab is gone, so the yard sits over the clouds like the other levels, its smokestacks rising out of them.
- **Music:** a ragtime tune in C major. The second playtest replaced it with a brass band.
- **Jeopardy and a main menu:** Ces asked where the jeopardy was and whether there was a main menu. Both were built next (below), and `SCOPE.md` gained a Done item for each.

## Second playtest

Ces played again on 2026-12-16, after the jeopardy and lobby commit. What changed:

- **Camera:** the Engine Yard's open gate hid Raff on the bridge behind its beam. An open gate had no collision at all, so the camera couldn't see the beam. Gate posts and beams now stay solid, and the camera looks for a clear angle when the player's chosen one is blocked (see Gotchas). With Raff placed at six spots along the bridge at three camera tilts, the beam hid him at 4 of the 18 before and at none after. The string of lights at that gate hung across the same view, so it's 0.3 m higher, sags less and has no pennants.
- **Stepping stones:** Lantern Rock's three stones are 3 m across instead of 2.4 m, and the middle one (and the gear over it) moved 1 m right, so both hops run along the 45° diagonals that W + A and W + D give. Replays with real key events land from the middle of each stone with Space pressed up to 0.33 s after the direction keys. Before, the second hop missed from 0.2 s.
- **Following:** Bud stopped on Raff's takeoff spot whenever the landing was beyond his jump from there, as it is when Raff hops from the middle of a stone. He now walks on to the edge and jumps from there, unless the landing is too high for him. In a puppet run across the stones, Bud followed onto each stone and the drum plaza without falling.

Ces also found the Stormfair creepy, from the lighting to the music, Raff's punch weak, and the wind-ups friendly, like someone to stop and talk to. Built after that, not yet committed:

- **Sunny fair:** Ces chose it from the options offered (turned down: a warm golden hour, and dropping the carnival). The story and the eight levels stay, on a bright afternoon. `scenes/sunny_day.tres` is the one Environment the levels and the lobby share, with `day_sky.gdshader` (blue gradient, sun disc, fair-weather clouds, and cloud towers on the horizon that turn grey toward the Stormfair, `storm_azimuth`). The cloud sea is white, the sun is high and warm with a cool fill, the toon shade and rim are lighter and warmer, rock is warm grey and grass a brighter green. The decor clouds lost their lightning and the Stormfair its searchlights. The Midway's iron fences are teal and cream. The lobby's menu wash is stronger and its text has a shadow, so it reads over the bright sky.
- **Brass band:** Ces chose it from the options offered. One march-time tune in C major (I, IV, V7 with an A7 and D7 turnaround), played by wavetable brass that brightens as each note opens up: tuba on the beat, horns on the off-beats, bass drum, snare with pickups and a roll back to the top, and a cymbal at the top of each half. The menu has a flugelhorn lead over held chords and no drums; the levels have a cornet lead; the Engine Yard a trombone, a tone lower and faster; the Midway is in F, with the cornet an octave down and a glockenspiel doubling it. The cheer and fanfare sounds lost their minor third. The four arrangements took 0.45 to 1.15 s each to compose on the desktop, off the main thread as before. WAVs are rendered for Ces to judge.
- **Punch:** a deeper wind-up, then Raff steps into the strike (`LUNGE_SPEED` for `LUNGE_TIME`, skipped in the air or when the step would take him off an edge) with his body uncoiling behind the fist and a glowing smear along it. A hit throws a comic-book star, a ring and sparks (`Fx.impact()`), stops the lunge dead, freezes the game for 0.07 s (`Fx.hit_stop()`) and shakes the camera (`CameraRig.shake_view()`), with a new thump-crack-clang sound. A swing at nothing gets the ring, sparks, a light shake and a quieter sound, without the star. The slam's landing shakes the camera too and freezes when it hits something.
- **Web look:** under Compatibility, the renderer the web build uses, lit surfaces came out washed out and the plank decks too dark (see Gotchas). `toon.gdshader` now corrects both, and the level tour under Compatibility matches Mobile closely; the Engine Yard's back wall is still a little warmer there. The web build hasn't been re-exported with any of this.
- **Wind-ups:** rebuilt as iron clockwork bruisers: dark iron body hunched forward, glowing orange eye slits under a heavy brow, a jaw of fangs that chatters as it marches and snaps slowly at each end of its beat, claws raised forward, the Barker's top hat cocked over the eyes and his moustache over the teeth. The collision shape and behaviour are unchanged.

## Jeopardy and the lobby

Ces chose on 2026-12-16, from the options offered:

- **Jeopardy:** hazards with checkpoint lanterns, gears knocked loose on a hit, and the Barker's wind-up minions. Health, lives and game over were left out. A hit knocks the character back and scatters up to three gears, which go back where they were found unless grabbed within five seconds. Raff's punch or slam scraps a wind-up and Bud's scan jams it.
- **Main menu:** a cinematic lobby, the fairground with Raff and Bud on a stage, where each page has its own spot in the fair.

What the code doesn't make obvious:

- Each character keeps its own checkpoint. With one shared lantern, Raff could skip The Midway's steps puzzle: Bud lights the bandstand lantern after springing up, and Raff falling would then come back on the bandstand.
- After a respawn a character can't be hit for 1.5 s, because it could land beside the vent or coil that just hit it.
- Only the character you control, or a test puppet, can be hit. The follow AI can't dodge.
- Placements: Lantern Rock has a gust across the bridge, a wind-up on the plaza and two lanterns. The Engine Yard has three steam vents and three lanterns. The Midway has two wind-ups, two spark coils and three lanterns. A hint introduces each kind of hazard where it first appears.
- The credits name Ces by the public handle ces0491 and say most of the code, the model scripts and the writing are by Claude, directed, reviewed and tested by Ces. Settings has only the music and sound volumes.
- The lobby's camera spots are `SPOTS` in `lobby.gd`. `_frame()` turns the camera so the page's subject sits `frac` of the way across the screen at any aspect ratio, which keeps the left side clear for the menu at the iPad's 4:3 as well as 16:9. The wheel, noticeboard and booth in `title.tscn` are turned to face their page's camera spot, so moving a spot means turning its piece too.

## Xogot Jam 5

Ces decided on 2026-12-16 to enter the game in [Xogot Jam 5](https://itch.io/jam/xogot-jam-5), and `SCOPE.md` was revised to allow its web build.

- Submissions open 2026-12-18 14:00 and close 2027-01-04 07:59:59. The jam page gives no timezone, so go by its countdown. The theme is revealed when it opens.
- Existing projects are allowed if the entry does something new with them and says what was new during the jam. Ces chose on 2026-12-16 to keep building before it opens, so The Midway is part of the existing project, and the jam's new work starts with The Hall of Mirrors, built around the theme.
- The game has to be playable on itch.io as a web build. Ces uploads and submits it from Ces's own itch.io account.
- The description has to say what was new during the jam, what Xogot and Godot were each used for, and the extent of AI use (most of the code, the model scripts and the copy, directed, reviewed and tested by Ces), and credit anything not made for the game, which so far is the Barlow Condensed font.
- Judging covers the theme, how much and how well Xogot was used, and how well the game was designed and tested for iPhone and iPad.
- The web build was exported and run in desktop Chrome on 2026-12-16: the title, a level, swapping and scanning worked, at about 50 frames a second at 1920x988 with no console errors. After Barlow went in, the title, level select (with drawn stars) and a level were checked again in Chrome. Re-exported with The Midway on 2026-12-16 and run in desktop Chrome: the title, level select and The Midway worked with no console errors, at 32 frames a second in The Midway and 35 in The Engine Yard, measured in the same session at 1920x988. It hasn't been tried in Safari on the iPad, whose WebGL 2 support Godot's docs warn about, and its sound hasn't been heard. Re-exported with the playtest fixes on 2026-12-16: the title and Lantern Rock loaded in Chrome, but the frame rate couldn't be measured, because Chrome held even a blank page to about one frame a second (the window wasn't in front). Measure with the Chrome window in front.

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

Do the same for `title.tscn` and `dev/showcase.tscn`. Any of them can log the audio leak at exit described under Gotchas, depending on whether a sound is playing when it quits. Run directly, `main.tscn` plays the profile's current level (`sky` with no saved profile).

The mechanics test runs headless and exits with code 1 on any failure. The level tour has to run windowed:

```powershell
& $env:GODOT --headless --path . res://scenes/dev/mechanics_test.tscn
Start-Process $env:GODOT -ArgumentList '--path','.','--resolution','1280x720','--quit-after','1200','res://scenes/dev/level_tour.tscn','--',"--shots=$env:TEMP\bud-tour" -NoNewWindow -Wait
```

To play a later level without finding the parts first, add `--all-parts` after `--`. Every part counts as found and none of it is saved.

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

- `rebuild_visual()` frees a character's visual and calls `_build_visual()` again. Nothing calls it since the creator went, but outfits would. Any array of parts that `_build_visual()` fills has to be cleared at its start, or it keeps the freed nodes and `_animate()` errors every frame. Bud's `_legs`, `_tail`, `_jets` and `_flames`, and Raff's `_scarf`, `_eyes`, `_eye_meshes`, `_xeyes` and `_mouths` all do this.
- On the Windows machine (Intel graphics), Vulkan crashed in the first three runs of the project on 2026-12-14: an access violation in `vulkan-1.dll`, then out-of-memory errors and failed pipeline creation. It then ran clean 18 times in a row and the editor opened on it. Cause unknown. If the editor or game crashes on startup, add `--rendering-driver d3d12`, which runs the Mobile renderer and hasn't crashed.
- Primitive characters: a cone seen tip-on reads as a dot, so spikes should point up, out or back.
- Each model script's joints are the only copy of that character's joint positions. `raff.gd` and `bud.gd` get pivots from `ModelRig.joint()` and meshes from `ModelRig.mesh()`, so moving a joint means editing the script and rebuilding. `bud.py` also reads `SCREEN_SIZE` from `bud.gd` to size the bezel.
- `ModelRig` pivots have no rest rotation. A part that spins about a tilted axis, like Bud's dish, takes the axis from a marker joint (`dish_tip`) and sets the pivot's basis with `Basis(axis, angle)`.
- glTF puts bones and mesh objects in one namespace, and Godot renames clashes on import. `Model` names mesh objects with a `_mesh` suffix so the bone names stay intact; without that, `ModelRig` can't find `body`, `eye_l` and `eye_r`.
- Decals (`Frame` in `modelkit.py`) cast a ray through the guess point along the surface normal. Pass a guess on the surface, such as a joint position: a guess pushed out in front of a face lands the decal off centre.
- `mathutils` vectors hold single-precision floats, so arithmetic on them rounds. Weight functions that need exact values, like `chain()`, work in Python floats.
- Blender material names in a model script must match the keys of the material dict in that character's `_build_visual()`. A name with no match keeps Blender's preview colour.
- Don't pipe Godot's output into a command that stops reading early (`Select-Object -First`, `head`). That kills Godot mid-write and can leave `*.tmp` files next to imported resources.
- A script can't declare a member with the same name as a property of the native class it extends. `var color` in a script extending `CPUParticles3D` fails to parse with "Member "color" redefined", which is why `floating_motes.gd` uses `ember_color`.
- `toon.gdshader` applies its `shade_tint` band only to directional lights (`LIGHT_IS_DIRECTIONAL`). Omni and spot lights use their attenuation instead; with the band, a lamp lit a hard-edged sphere.
- The toon shader's rim light swamps thin meshes like grass blades, which come out nearly white. Set rim to 0 for them, as `scrub_patch.gd` does.
- A large flat `Toon.world_metal` surface catches one big sun highlight. Floors use `Toon.make_surface`, which is matte.
- The camera's SpringArm collides with layer 1, so solid decor beside a path pulls the camera in. Give decor collision only where characters should bump into it. The camera hangs off the rig, not the arm: the arm only measures (`get_hit_length()`), and `camera_rig.gd` pulls in at once and eases out.
- The camera only sees scenery on layer 1, so anything overhead without collision, like a string of lights, can hide the player. When the player's chosen angle is blocked, `camera_rig.gd` sphere-casts other pitches and eases to the nearest clear one, lower before higher, keeping to that side while the obstacle moves, so it follows the player under a beam. It turns back only when the chosen angle and the arc back to it are clear. Ces asked for cameras that go under, over and through things.
- `_floor_body()` reads the floor from the last move's slide collisions first. A ray straight down misses at a rounded platform edge, where the follower stops, and it then gave up while riding a shuttle.
- The follow test courses (`_course()`, `_run_course()`) have the puppet leader brake into each waypoint and jump only from the floor. A leader that overshoots corners or jumps mid-air leaves a trail no follower could walk, and the check fails for the wrong reason.
- Value noise lines up into squares unless each octave is rotated, as `TURN` does in `cloud_sea.gdshader`.
- A function in the mechanics test that awaits and hits a script error stops there, and its caller carries on. The `_test_*` functions therefore end with `return true`, and `_run()` passes each result to `_ran()`, which counts anything else as a failure. A new check function needs the same.
- A script run with `-s` is compiled before the autoloads exist. If it names a project class whose code uses an autoload (`PlayableCharacter` uses `Sfx`), that class fails to compile for the whole run. Throwaway capture scripts should hold nodes as `Node3D` and use `call()`.
- Plugged in, Bud is `anchored`: input and the follow AI are ignored, so he doesn't follow Raff and the "can't follow" hint doesn't show. Teleporting him to his partner or respawning him unplugs him first.
- `PowerSocket.PLUG_HEIGHT` matches the height of Bud's plug with his tail held straight, which comes from `TAIL_ROOT` in `bud.py`. The mechanics test measures the gap, so moving the tail shows up there.
- The desktop's `user://profile.cfg` is a pre-redesign save. On load, `PlayerProfile` grants the part of each finished level, so old saves don't leave Bud without abilities that later levels need.
- The web build has no system fonts, so a character missing from Barlow Condensed can't be drawn there, though desktop and iPad fill it in from the system. Check new non-ASCII text against the font, or draw it as a shape the way `StarIcon` draws ★ and ☆.
- The web export writes PNGs into `export/web/`, which Godot imports as project files unless `export/.gdignore` is there.
- Release web templates refuse a scene path on the command line, so the web build can't open a dev scene. To try a later level there, put a `profile.cfg` with the earlier levels done into the page's IndexedDB (database `/userfs`, store `FILE_DATA`, key `/userfs/godot/app_userdata/Bud/profile.cfg`, value `{timestamp, mode: 33206, contents}` with the file's bytes) from a page on the same origin, then reload the game.
- Throwaway `-s` scripts that pick up a part, finish a level or start one from the lobby save the desktop profile (`add_part()`, `record_result()` and the lobby's `_start_level()` save). Back up `user://profile.cfg` before such a run and put it back after.
- A typed array can't take a ternary of array literals: `var a: Array[String] = ["x"] if c else ["y"]` fails at runtime with "Trying to assign an array of type "Array"". Declare it empty and `assign()` the literal.
- Particles cast shadows by default. The steam vent's and the gust's particles turn them off, because the steam column drew a dark patch under itself.
- A capture helper that awaits frames before saving has to be awaited itself. Called without `await`, the script carries on, the still shows a later state, and the last one never saves because `quit()` runs first.
- Solid decor next to a wall (tents, lamp posts, signs) is a step up for Raff's double jump, which tops out at about 2.9 m. Keep it clear of walls he isn't meant to get over. Bud's full spring with hover goes higher and much further, so a ledge meant for Bud alone needs fences that run well past it, or a roof like the Midway's booth.
- `Palette.SIGNAL` is the colour of primary buttons (`UiStyle.PRIMARY`), so a level card in that colour hides its Play button.
- `Fx.hit_stop()` sets `Engine.time_scale` to 0.05 and puts it back after a timer that ignores the time scale. Anything that runs on scaled time (physics, tweens, ordinary timers, the camera's easing) all but stops meanwhile, which is the point; sound doesn't. Overlapping stops are counted, so the last to end restores the clock.
- Under Compatibility, a custom `light()` gets a sun or fill `LIGHT_COLOR` π times what Mobile gives it (lamps match), and vertex and instance `COLOR` arrives converted to linear as if it were sRGB, where Mobile passes it through. Measured with 4.7.2 by sampling the same frames under both renderers. `toon.gdshader` corrects both under `#if CURRENT_RENDERER == RENDERER_COMPATIBILITY`; a new shader with its own `light()` or a use of `COLOR` needs the same. Compare a lighting change under both renderers, since the web build is what the jam judges play.
- Godot treats clockwise triangles as front faces. A hand-built `ArrayMesh` wound the other way is culled and draws nothing, which is why `Fx`'s impact star turns culling off.
- Quitting while a sound is playing (closing the window, or `--quit-after`) logs "2 ObjectDB instances were leaked at exit" for an `AudioStreamWAV` and its playback. It only happens at exit. The game has no quit path of its own that could release audio first.
