#!/usr/bin/env python3
"""Generates every sprite, the pixel font and all sounds, plus the asset catalog.

Output is deterministic and committed, so this only needs running after a change.
Usage: make assets
"""

from pathlib import Path

import pixel_art
import pixel_font
import sounds

OUTPUT = Path(__file__).resolve().parent.parent / "assets" / "generated"
RESOURCE_ROOT = "res://assets/generated"


def write_catalog(strips: dict[str, pixel_art.Strip], sound_names: list[str]) -> None:
    """Writes the resource that maps logical names to files."""
    lines = [
        '[gd_resource type="Resource" script_class="AssetCatalog" format=3]',
        "",
        '[ext_resource type="Script" path="res://src/services/asset_catalog.gd" id="catalog"]',
        '[ext_resource type="Script" path="res://src/services/strip_animation.gd" id="strip"]',
    ]
    for name in strips:
        lines.append(
            f'[ext_resource type="Texture2D" path="{RESOURCE_ROOT}/{name}.png" id="t_{name}"]'
        )
    for name in sound_names:
        lines.append(
            f'[ext_resource type="AudioStream" path="{RESOURCE_ROOT}/{name}.wav" id="s_{name}"]'
        )
    for name, strip in strips.items():
        lines += [
            "",
            f'[sub_resource type="Resource" id="a_{name}"]',
            'script = ExtResource("strip")',
            f'texture = ExtResource("t_{name}")',
            f"frame_count = {len(strip.frames)}",
            f"frames_per_second = {strip.fps:.1f}",
        ]
    strip_rows = ",\n".join(f'&"{n}": SubResource("a_{n}")' for n in strips)
    sound_rows = ",\n".join(f'&"{n}": ExtResource("s_{n}")' for n in sound_names)
    lines += [
        "",
        "[resource]",
        'script = ExtResource("catalog")',
        f'strips = Dictionary[StringName, ExtResource("strip")]({{\n{strip_rows}\n}})',
        f"sounds = Dictionary[StringName, AudioStream]({{\n{sound_rows}\n}})",
        "",
    ]
    (OUTPUT / "catalog.tres").write_text("\n".join(lines))


def main() -> None:
    OUTPUT.mkdir(parents=True, exist_ok=True)
    strips = pixel_art.build_strips()
    for name, strip in strips.items():
        strip.save(OUTPUT / f"{name}.png")
    pixel_art.build_icon(strips).save(OUTPUT / "icon.png")
    pixel_art.save_windows_icon(OUTPUT / "icon.png", OUTPUT / "icon.ico")
    pixel_font.save(OUTPUT)
    sound_names = sounds.save_all(OUTPUT)
    write_catalog(strips, sound_names)
    print(f"Wrote {len(strips)} strips, {len(sound_names)} sounds and the font to {OUTPUT}")


if __name__ == "__main__":
    main()
