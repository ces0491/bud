# SCOPE — Bud

## Purpose

A short 3D platformer where you swap between Raff and Bud to get through puzzles that need both of them, played privately on the iPad. It is also entered in [Xogot Jam 5](https://itch.io/jam/xogot-jam-5) as a web build, as it stands at the jam deadline.

## Done

- [ ] Eight levels playable start to finish, with The Big Top last
- [ ] The Barker story runs from the intro to an ending in The Big Top
- [ ] Bud's missing parts are found through the levels, each one restores an ability, and each restored ability is needed in a later level
- [ ] Raff's gauntlet punches, ground-slams and throws Bud
- [ ] Jeopardy in the levels: hazards and the Barker's wind-up minions knock the character you control back and scatter up to three gears, which return to where they were found unless grabbed back in time. Falling into the clouds sends you back to the last checkpoint lantern. Raff scraps minions with his punch or slam, and Bud's scan jams them for a few seconds. No health, lives or game over
- [ ] A lobby as the main menu: an animated 3D fairground on a sunny afternoon with Raff and Bud, where Continue, Levels, How to play, Settings and Credits each move the camera to their own part of the fair
- [ ] The game plays start to finish in Xogot on the iPad with no script errors and no stutter
- [ ] On desktop, the title, game and showcase scenes run windowed with no script errors, the mechanics test passes with a check for each level piece, and the level tour has camera spots in each level
- [ ] README and CLAUDE.md describe the game as it is
- [ ] Xogot Jam 5: a web build is public on itch.io and submitted before the deadline (2027-01-04 07:59:59 on the jam page, which gives no timezone, so go by its countdown). It plays in Safari on the iPad, and its description says what was new during the jam, what Xogot and Godot were each used for, the extent of AI use, and credits for anything not made for the game

## Out of scope

- Exported builds other than the jam's web build: no iOS export, App Store or TestFlight, and no desktop release
- Online or split-screen multiplayer. Co-op means one player swapping between the two characters
- Bought or downloaded art, sound or music. Everything is made in code apart from the two character models and the UI font, Barlow Condensed (SIL Open Font License)
- Voice acting, localisation, accounts, cloud saves, monetisation
- Outfits and unlockables, until the rest is done

## Bar

Finished small game. No known bugs at sign-off, a steady frame rate on the iPad, statically typed GDScript, a mechanics test check for each new level piece, and docs kept current with each change. Not gated on coverage figures or on running well on devices other than the iPad and the Windows desktop.

## Decision

Ces, after playing it start to finish in Xogot on the iPad.

## Revision history

- 2026-12-15: initial scope
- 2026-12-16: the web build for Xogot Jam 5 added; it was out of scope with all other exported builds
- 2026-12-16: Barlow Condensed shipped as the UI font, because the web build has no system fonts
- 2026-12-16: jeopardy (hazards, minions, dropped gears, checkpoints) and a lobby main menu added after Ces's first playtest; health, lives and game over left out
- 2026-12-16: the lobby and levels moved from dusk to a sunny afternoon after Ces's second playtest
