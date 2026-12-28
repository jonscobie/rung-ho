# Girder Panic

A barrel-dodging arcade platformer, built with [Godot](https://godotengine.org).
Climb the girders, dodge or smash what Old Clanker throws at you, and rescue Ada,
the inventor who built him and the only one who can switch him off.

![Gameplay](docs/game.png)

- Ten levels that loop with rising difficulty
- A level editor inside the game, with instant playtesting
- Your own level groups, in any order, each with its own top ten
- Rebindable keys, gamepad support and full screen
- Plays entirely offline

Linux is the supported platform. The code has nothing Linux-specific in it, but other
platforms have not been tested.

## Install

Packages are for 64-bit Intel and AMD systems from about 2018 onwards.

```sh
sudo apt install ./girder-panic_*_amd64.deb     # Debian, Ubuntu, Mint
sudo dnf install ./girder-panic-*.x86_64.rpm    # Fedora
```

Settings, levels and scores are kept in `~/.local/share/girder-panic` when you uninstall.

## Build and run

You need `make`, `curl`, `unzip` and Python 3.11 or later with `venv`. Everything else,
including Godot, is downloaded into `.tools/` and checked against its published checksum.

```sh
make setup          # once; downloads over 1 GB of export templates
make run            # play from source
make export-linux   # writes build/linux/girder-panic.x86_64
make package        # writes a .deb and .rpm to build/packages
```

Run `make` to list every target.

## Controls

| Action | Default keys | Gamepad |
|---|---|---|
| Move and climb | Arrow keys or WASD | D-pad or left stick |
| Jump | Space | South button (A) |
| Use hammer | Ctrl or X | West button (X) |
| Pause | Escape | Start |
| Full screen | F11 or Alt+Enter | |

Change the movement, jump and hammer keys under **Options**.

## How to play

- Walk into a hammer to sling it over your shoulder, then use it when you need it. While swinging, you
  smash barrels and fireballs, but cannot jump or climb.
- Jumping over a barrel scores 100, or more for several at once. Smashing scores 300, and
  lunchboxes 500. The bonus left on the clock is added when you reach Ada.
- Falling a whole floor, touching the boss or running out of time costs a life.
- Lifts carry you between floors. Barrels fall straight past them.
- Conveyor belts carry you along. Cracked girders fall away soon after you step on them,
  and return a few seconds later.
- Yellow ladders slide down and back up, and carry you with them.
- Hold up or down during a jump to catch a ladder.
- You gain an extra life every 10,000 points.

## Level editor

![Level editor](docs/editor.png)

Choose **Level editor** from the menu. **Open** offers copies of the built-in levels as a
starting point. The status line shows the first thing to fix, and problems are circled in red.

| Tool | Use |
|---|---|
| Arrow | Click to select. Drag to move, or drag an end to stretch |
| Girder, crumbling girder | Drag to draw |
| Conveyor belt | Drag in the direction it should run |
| Ladder, broken ladder, moving ladder | Drag to draw. Only barrels can use a broken ladder all the way |
| Lift | Drag from one end of its travel to the other. Leave a gap in the girders for it |
| Objects | Click to place the player, Ada, boss, hammers, lunchboxes and fireballs |
| Cross | Click to delete |

**Info** sets the title and difficulty. **Test**, or F5, plays the level, and leaving the
game returns you to the editor. Ctrl+Z, Ctrl+Y, Ctrl+S and Delete work as usual.

Levels are JSON files in `~/.local/share/girder-panic/levels`. To share one, send the file.
To play one, copy it there and choose **Custom levels**, or add it to a group. Levels played
from **Custom levels** or the editor are for practice and do not count towards top scores.

## Level groups

A group is a list of levels played in order, with its own top scores. **Main game** is the
built-in one and cannot be changed. Choose **Group** from the menu to pick a group to play or:

- **New** starts an empty group. **Copy** starts from the selected one, such as the main game.
- **Edit** changes the name, adds or removes levels, and moves them up or down. You can use
  built-in levels and your own, and the same level more than once.
- **Delete** removes the group and its top scores. The levels are kept.

Groups refer to levels rather than copying them, so changes you save in the editor show up in
every group that uses the level. Levels that are missing or unfinished are skipped.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md).

## Licence

[MIT](LICENSE), including the art and sounds. See [THIRD_PARTY.md](THIRD_PARTY.md) for the rest.
