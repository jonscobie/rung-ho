# Rung Ho!

A barrel-dodging arcade platformer, built with [Godot](https://godotengine.org).
Climb the girders, dodge or smash what Old Clanker throws at you, and rescue Ada,
the inventor who built him and the only one who can switch him off.

![Gameplay](docs/game.png)

- Ten levels that loop with rising difficulty, ending in a showdown with Old Clanker himself
- Start from any level you have reached, and earn three stars on each
- A daily challenge, the same for everyone
- An easy mode with its own top ten
- A level editor inside the game, with instant playtesting
- Your own level groups, in any order, each with its own top ten
- Rebindable keys, gamepad support and full screen
- Plays entirely offline

Linux is the main platform. There are also versions for Windows, macOS and Android, which
are newer and have had less testing.

## Install

Downloads are on the [releases page](https://github.com/jonscobie/rung-ho/releases).
The Linux and Windows versions are for 64-bit Intel and AMD systems. The macOS version is for
both Apple and Intel processors.

### Linux

For distributions from about 2018 onwards.

```sh
sudo apt install ./rung-ho_*_amd64.deb     # Debian, Ubuntu, Mint
sudo dnf install ./rung-ho-*.x86_64.rpm    # Fedora
```

Settings, levels and scores are kept in `~/.local/share/rung-ho` when you uninstall.

### Windows

For Windows 10 or later. Unpack the `windows-x86_64.zip` file and run `rung-ho.exe`.
The game is not signed, so Windows may warn about an unknown publisher the first time. To
continue, choose **More info**, then **Run anyway**.

Settings, levels and scores are kept in `%APPDATA%\rung-ho`.

### macOS

For macOS 13 or later on Apple processors, or macOS 11 or later on Intel. Unpack the
`macos-universal.zip` file and move **Rung Ho!** to your Applications folder. The
game is not registered with Apple, so macOS blocks it the first time. To allow it:

1. Try to open it, then close the warning.
2. Open **System Settings → Privacy & Security** and scroll down to the message about Rung Ho!.
3. Choose **Open Anyway** and confirm.

Settings, levels and scores are kept in `~/Library/Application Support/rung-ho`.

### Android

For 64-bit phones with Android 7 or later. Download the `android-arm64.apk` file on the phone
and open it. Android asks you to allow installing from your browser or file manager first. On
a Samsung phone, you may also need to turn off **Auto Blocker** while you install it.

Uninstalling the game deletes its settings and scores. The level editor is not included.

## Build and run

You need `make`, `curl`, `unzip` and Python 3.11 or later with `venv`. Everything else,
including Godot, is downloaded into `.tools/` and checked against its published checksum.

```sh
make setup          # once; downloads over 1 GB of export templates
make run            # play from source
make export-linux   # writes build/linux/rung-ho.x86_64
make package        # writes the Linux, Windows and macOS packages to build/packages
```

Run `make` to list every target.

## Controls

| Action | Default keys | Gamepad |
|---|---|---|
| Move and climb | Arrow keys or WASD | D-pad or left stick |
| Jump | Space | South button (A) |
| Use hammer | Ctrl or X (on a Mac, X comes first) | West button (X) |
| Pause | Escape | Start |
| Full screen | F11 or Alt+Enter (Option+Return on a Mac) | |

Change the movement, jump and hammer keys under **Options**.

On a touch screen, controls appear when you touch it: a pad for the left thumb, and jump,
hammer and pause for the right. They go away when you use a key or gamepad. On a phone, the
view zooms in and follows you. Change how closely under **Options**, or set it to 1x to see the
whole level.

## How to play

The same advice is in the game, under **Help** in the main and pause menus.

- Walk into a hammer to sling it over your shoulder, then use it when you need it. While swinging, you
  smash barrels and fireballs, but cannot jump or climb.
- Jumping over a barrel scores 100, or more for several at once. Smashing scores 300, and
  lunchboxes 500. The bonus left on the clock is added when you reach Ada.
- Green barrels bounce, so run under them. Red ones are alight and soon turn into fireballs.
  Grey ones are steel: they take two hits, and score 600.
- On the last level, reaching Ada opens the cover on Old Clanker's switch. Get to him and
  switch him off. If you lose a life there, you start again beside Ada.
- Falling a whole floor, touching the boss or running out of time costs a life.
- Lifts carry you between floors. Barrels fall straight past them.
- Conveyor belts carry you along. Cracked girders fall away soon after you step on them,
  and return a few seconds later.
- Yellow ladders slide down and back up, and carry you with them.
- Hold up or down during a jump to catch a ladder.
- The top ten shows when each score was set.
- You gain an extra life every 10,000 points.

### Ways to play

- **Play** lets you start from any level you have reached. Each level has three stars: one for
  finishing, one for losing no lives on it, and one for collecting every lunchbox in one go.
- **Daily challenge** is one level with three lives. Everyone gets the same level and the same
  barrels on the same date, so you can compare scores with friends. Your best is kept until
  the next day.
- **Easy mode** gives you five lives and slower barrels. It has its own top ten.

### Options

Easy mode, screen shake, vibration (phones and gamepads) and the hints on level 1 can each be
turned on or off. Hints turn themselves off once you finish level 1.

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

**Info** sets the title, the difficulty and how often each special barrel appears. **Test**, or F5, plays the level, and leaving the
game returns you to the editor. Ctrl+Z, Ctrl+Y, Ctrl+S and Delete work as usual.

Levels are JSON files in `~/.local/share/rung-ho/levels`, or `%APPDATA%\rung-ho\levels`
on Windows, or `~/Library/Application Support/rung-ho/levels` on a Mac. **Open level folder** in the level list takes you there. To share one, send the file.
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
