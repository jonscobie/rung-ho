# Contributing

Run `make setup` once, then `make -j4 check` before committing. It runs the formatter check,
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
| `levels` | Built-in levels. File name order is the order of the main game |
| `tools` | Setup, test runner and asset generator |

## Conventions

- Untyped declarations and unsafe access are compile errors. See `project.godot`.
- Put rules in plain classes and keep scenes thin, so that rules can be unit tested.
- Pass random generators in. Hazards must follow the same path for the same seed.
- Treat level files as untrusted input. `LevelSerializer` is the only reader.
- Tests of rules go in `test/unit`. Tests that need physics or scenes go in `test/integration`.
  Checks of the built-in levels go in `test/levels`; one of them plays each level to the end.
  To run one file: `make test-unit GUT_ARGS=-gselect=test_scoring`.

## Handling and difficulty

Player movement values are in `src/actors/player/player_tuning.tres`. The increase in
difficulty per loop is in `src/core/difficulty_curve.gd`.

## Adding a built-in level

Make it in the editor, then copy it from the user level folder into `levels` with a number in
front. `make test-levels` expects each level to have faster, more frequent barrels than the
one before, and a route to the goal that needs no jumps or lifts. Update the expected number
of levels in `test/levels/test_level_progression.gd` and `test/integration/test_groups.gd`.
Renaming a built-in level removes it from players' own groups, so avoid it after a release.

## Art and sound

`make assets` regenerates `assets/generated` from the scripts in `tools`. The game finds
assets by name through `AssetCatalog`. To use other artwork, make another catalog resource
with the same names and point `src/services/assets.gd` at it. Record the source and licence
in `THIRD_PARTY.md`.

## Android

To build and install a test version:

```sh
tools/setup.sh android templates   # accepts Google's Android SDK licence for you
make export-android                # writes build/android/rung-ho-debug.apk
```

To install it, turn on USB debugging on the phone, connect it, and run
`.tools/android-sdk/platform-tools/adb install -r build/android/rung-ho-debug.apk`.

`make run-phone` previews the phone version on a computer, using the mouse as a finger.
Phones get larger menus, on-screen controls and no level editor. `src/services/device.gd`
decides which version is running.

### Android releases

Android only accepts an update signed with the same key as the installed version, so a
release needs one permanent key. Create it once, outside this folder:

```sh
.tools/jdk/bin/keytool -genkeypair -storetype PKCS12 -keystore ~/rung-ho-release.keystore \
  -alias rung-ho -keyalg RSA -keysize 4096 -validity 10000 -dname "CN=Rung Ho"
```

Choose a long password without a `$`, which Godot cannot handle.

**Back up the file and its password.** If either is lost, players must uninstall the game,
and lose their scores, to get a new version. Never commit the key.

GitHub signs releases using two repository secrets:

| Secret | Value |
|---|---|
| `ANDROID_KEYSTORE` | The output of `base64 -w0 ~/rung-ho-release.keystore` |
| `ANDROID_KEYSTORE_PASSWORD` | The password |

To build a signed package yourself, set the variables listed in `tools/package_android.sh`
and run `make package-android`.

## Making a release

1. Set `config/version` in `project.godot` and the matching `version/code` in
   `export_presets.cfg` (1.2.3 is 10203).
2. Write the release notes in `docs/releases/1.2.3.md`, then commit and push. They are for
   players: say what is new to them rather than listing commits.
3. Tag that commit with the same version and push the tag:

   ```sh
   git tag -s v1.2.3 -m "Rung Ho! 1.2.3"
   git push origin v1.2.3
   ```

4. GitHub runs every check, builds the packages and drafts a release with your notes. If the
   tag and the version differ, or there are no notes, it stops at once.
5. Check the draft and publish it.

## Changing Godot version

Edit `tools/versions.env`, run `make setup`, and update `addons/gut` to the
[GUT release for that version](https://github.com/bitwes/Gut#versions).
