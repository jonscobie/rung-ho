# Contributing

Run `make setup` once, then `make -j3 check` before committing. It runs the formatter check,
linter, unit tests and gameplay tests, as CI does. `make format` fixes formatting.

## Layout

| Path | Contents |
|---|---|
| `src/core` | Game rules with no scene dependencies |
| `src/level` | Level data, file format, geometry and validation |
| `src/actors` | Player, hazards and items |
| `src/game` | A running level, the HUD and game flow |
| `src/editor` | Level editor |
| `src/ui` | Menus and dialogs |
| `src/services` | Autoloads: settings, input, sound, scores, screen changes |
| `levels` | Built-in levels, played in file name order |
| `tools` | Setup, test runner and asset generator |

## Conventions

- Untyped declarations and unsafe access are compile errors. See `project.godot`.
- Put rules in plain classes and keep scenes thin, so that rules can be unit tested.
- Pass random generators in. Hazards must follow the same path for the same seed.
- Treat level files as untrusted input. `LevelSerializer` is the only reader.
- Tests of rules go in `test/unit`. Tests that need physics or scenes go in `test/integration`.
  To run one file: `make test-unit GUT_ARGS=-gselect=test_scoring`.

## Handling and difficulty

Player movement values are in `src/actors/player/player_tuning.tres`. The increase in
difficulty per loop is in `src/core/difficulty_curve.gd`.

## Art and sound

`make assets` regenerates `assets/generated` from the scripts in `tools`. The game finds
assets by name through `AssetCatalog`. To use other artwork, make another catalog resource
with the same names and point `src/services/assets.gd` at it. Record the source and licence
in `THIRD_PARTY.md`.

## Changing Godot version

Edit `tools/versions.env`, run `make setup`, and update `addons/gut` to the
[GUT release for that version](https://github.com/bitwes/Gut#versions).
