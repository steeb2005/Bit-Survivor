#!/usr/bin/env python3
"""Import the Crystal Caves asset pack into the project.

Source pack: E:/godot/Assets/crystal_caves_free (free-to-use Cave tileset pack).

The pack ships every crystal twice:

  Sprites/<asset>/<asset>_Yaw###.png   -- flat colour render (the crystal body)
  Emission/<asset>/<asset>_Yaw###.png  -- emission mask (the glowing facets)

A crystal only reads as a *glowing* crystal when both are combined, so this
script bakes them into two matching layers:

  assets/sprites/crystals/<name>.png           colour + screen-blended emission
  assets/sprites/crystals/emission/<name>.png  emission only (additive glow)

Both layers share the same crop and the same final size, so the game can stack
them exactly.  The sprites are also scaled down to game size (the source pack
renders at 32 px per unit, the game uses 16 px tiles) and stay plain pixels so
they are safe to draw with TEXTURE_FILTER_NEAREST.

The script also bakes the small speckle decals and renders a 64x64 preview
thumbnail for every map (used by the map-select screen).

Run from anywhere:
    py -3.13 tools/gen_crystal_assets.py [--src <pack dir>] [--preview-only]
"""

from __future__ import annotations

import argparse
import os
import shutil

from PIL import Image

DEFAULT_SRC = r"E:\godot\Assets\crystal_caves_free"
PROJECT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

SPRITES = os.path.join(PROJECT, "assets", "sprites")
TILES_DIR = os.path.join(SPRITES, "Tiles")
CRYSTAL_DIR = os.path.join(SPRITES, "crystals")
GLOW_DIR = os.path.join(CRYSTAL_DIR, "emission")
DECAL_DIR = os.path.join(SPRITES, "decals")
ROCK_DIR = os.path.join(SPRITES, "rocks")
ROCK_GLOW_DIR = os.path.join(ROCK_DIR, "emission")
MAP_DIR = os.path.join(SPRITES, "Maps")

# The cave floor sheet (128x16 -> 8 x 16px slate variants).
TILESHEET_SRC = os.path.join("Tilesheets", "caverns_starter_16x16.png")
TILESHEET_DST = os.path.join(TILES_DIR, "caverns_starter_16x16.png")

# (source folder, source name, destination name, yaws, target height in px)
CRYSTAL_SETS = [
    ("crystals_large", "caverns_large_crystal_tiered_fan_established",
     "tiered_fan", ["000", "045", "090", "180", "270"], 28),
    ("crystals_large", "caverns_large_crystal_split_spire_established",
     "split_spire", ["000", "045", "090", "180", "270"], 44),
    ("crystals", "caverns_growth_tall_spire_established_v00",
     "tall_spire", ["000", "180"], 26),
    ("crystals", "caverns_growth_upright_cluster_established_v00",
     "upright_cluster", ["000", "180"], 15),
]

DECAL_SETS = [
    ("caverns_ex_speckles_established_00", "speckles_established_00"),
    ("caverns_ex_speckles_sparse_00", "speckles_sparse_00"),
]

# (source folder, source name, destination name, yaws, target height in px)
# Rocks ship 8 rotations each (Yaw000..Yaw315) with matching emission masks.
ROCK_SETS = [
    ("rocks", "caverns_rocks_cleft_boulder_neutral", "cleft_boulder",
     ["000", "045", "090", "135", "180", "225", "270", "315"], 26),
    ("rocks", "caverns_rocks_open_geode_established", "open_geode",
     ["000", "045", "090", "135", "180", "225", "270", "315"], 26),
    ("rocks", "caverns_rocks_quartz_scatter_established", "quartz_scatter",
     ["000", "045", "090", "135", "180", "225", "270", "315"], 22),
    ("rocks", "caverns_rocks_riverstone_pair_neutral", "riverstone_pair",
     ["000", "045", "090", "135", "180", "225", "270", "315"], 20),
]

# Map id -> (display name, tilesheet relative to assets/sprites, description)
MAPS = [
    ("Grass", "Grasslands", os.path.join("Tiles", "Tiles_Grass_16px.png"),
     "Rolling green meadows. Open ground and gentle tides of foes."),
    ("Dungeon", "Sunken Dungeon", os.path.join("Tiles", "Tiles_Dungeon_16px.png"),
     "Cold flagstones under torchlight. Tight, grim and echoing."),
    ("Snow", "Frozen Wastes", os.path.join("Tiles", "Tiles_Snow_16px.png"),
     "A white silence that hides everything but the cold."),
    ("Sand", "Scorched Sands", os.path.join("Tiles", "Tiles_Sand_16px.png"),
     "Dunes under a burning sun. No shade, no rest."),
    ("CrystalCaves", "Crystal Caves", os.path.join("Tiles", "caverns_starter_16x16.png"),
     "Glowing crystal clusters light a deep, violet cavern."),
]


def _open(path: str) -> Image.Image:
    return Image.open(path).convert("RGBA")


def _screen(a: int, b: int) -> int:
    return 255 - (255 - a) * (255 - b) // 255


def _bake_glow(colour: Image.Image, emission: Image.Image, glow: float = 0.9) -> Image.Image:
    """Combine the flat colour render with its emission mask.

    Screen blending keeps the bright facets readable instead of clipping them
    to white the way a plain additive blend does.
    """
    out = colour.copy()
    cp, ep, op = colour.load(), emission.load(), out.load()
    for y in range(colour.height):
        for x in range(colour.width):
            ar, ag, ab, aa = cp[x, y]
            er, eg, eb, ea = ep[x, y]
            if ea == 0:
                continue
            f = glow * (ea / 255.0)
            op[x, y] = (
                min(255, _screen(ar, int(er * f))),
                min(255, _screen(ag, int(eg * f))),
                min(255, _screen(ab, int(eb * f))),
                max(aa, ea),
            )
    return out


def _union_bbox(a: Image.Image, b: Image.Image) -> tuple[int, int, int, int]:
    ba = a.getchannel("A").getbbox()
    bb = b.getchannel("A").getbbox()
    if ba is None:
        return bb or (0, 0, a.width, a.height)
    if bb is None:
        return ba
    return (min(ba[0], bb[0]), min(ba[1], bb[1]),
            max(ba[2], bb[2]), max(ba[3], bb[3]))


def _fit_height(img: Image.Image, height: int) -> Image.Image:
    """Scale to the requested height, keeping the aspect ratio."""
    if img.height <= 0:
        return img
    w = max(1, round(img.width * height / img.height))
    return img.resize((w, height), Image.LANCZOS)


def build_crystals(src: str) -> None:
    os.makedirs(CRYSTAL_DIR, exist_ok=True)
    os.makedirs(GLOW_DIR, exist_ok=True)
    for folder, name, short, yaws, height in CRYSTAL_SETS:
        for yaw in yaws:
            file = f"{name}_Yaw{yaw}.png"
            colour = _open(os.path.join(src, "Sprites", folder, name, file))
            emission = _open(os.path.join(src, "Emission", folder, name, file))
            if colour.size != emission.size:
                raise SystemExit(f"size mismatch for {file}: {colour.size} vs {emission.size}")
            # Both layers share a crop so they stay aligned when stacked.
            box = _union_bbox(colour, emission)
            colour = colour.crop(box)
            emission = emission.crop(box)
            colour = _fit_height(colour, height)
            emission = emission.resize(colour.size, Image.LANCZOS)
            baked = _bake_glow(colour, emission)
            out = os.path.join(CRYSTAL_DIR, f"{short}_Yaw{yaw}.png")
            glow_out = os.path.join(GLOW_DIR, f"{short}_Yaw{yaw}.png")
            baked.save(out)
            emission.save(glow_out)
            print(f"crystal -> {os.path.relpath(out, PROJECT)} {baked.size}")


def build_decals(src: str) -> None:
    os.makedirs(DECAL_DIR, exist_ok=True)
    for name, short in DECAL_SETS:
        colour = _open(os.path.join(src, "Sprites", "decals", name, f"{name}.png"))
        emission = _open(os.path.join(src, "Emission", "decals", name, f"{name}.png"))
        box = _union_bbox(colour, emission)
        colour = colour.crop(box)
        emission = emission.crop(box).resize(colour.size, Image.LANCZOS)
        baked = _bake_glow(colour, emission, glow=1.0)
        out = os.path.join(DECAL_DIR, f"{short}.png")
        baked.save(out)
        print(f"decal   -> {os.path.relpath(out, PROJECT)} {baked.size}")


def build_rocks(src: str) -> None:
    os.makedirs(ROCK_DIR, exist_ok=True)
    os.makedirs(ROCK_GLOW_DIR, exist_ok=True)
    for folder, name, short, yaws, height in ROCK_SETS:
        for yaw in yaws:
            file = f"{name}_Yaw{yaw}.png"
            colour = _open(os.path.join(src, "Sprites", folder, name, file))
            emission = _open(os.path.join(src, "Emission", folder, name, file))
            if colour.size != emission.size:
                raise SystemExit(f"size mismatch for {file}: {colour.size} vs {emission.size}")
            # Both layers share a crop so they stay aligned when stacked.
            box = _union_bbox(colour, emission)
            colour = colour.crop(box)
            emission = emission.crop(box)
            colour = _fit_height(colour, height)
            emission = emission.resize(colour.size, Image.LANCZOS)
            baked = _bake_glow(colour, emission)
            out = os.path.join(ROCK_DIR, f"{short}_Yaw{yaw}.png")
            glow_out = os.path.join(ROCK_GLOW_DIR, f"{short}_Yaw{yaw}.png")
            baked.save(out)
            emission.save(glow_out)
            print(f"rock    -> {os.path.relpath(out, PROJECT)} {baked.size}")


def copy_tilesheet(src: str) -> None:
    os.makedirs(TILES_DIR, exist_ok=True)
    shutil.copyfile(os.path.join(src, TILESHEET_SRC), TILESHEET_DST)
    print(f"tiles   -> {os.path.relpath(TILESHEET_DST, PROJECT)}")


def _tile_preview(tilesheet: str, size: int = 64) -> Image.Image:
    """Tile the ground variants of a 16px tilesheet into a square thumbnail."""
    sheet = _open(os.path.join(SPRITES, tilesheet))
    cell = 16
    cols = sheet.width // cell
    out = Image.new("RGBA", (size, size), (0, 0, 0, 255))
    for y in range(size // cell):
        for x in range(size // cell):
            variant = (x + y * cols) % cols
            out.paste(sheet.crop((variant * cell, 0, variant * cell + cell, cell)),
                      (x * cell, y * cell))
    return out


def build_previews(src: str) -> None:
    os.makedirs(MAP_DIR, exist_ok=True)
    for map_id, _name, tilesheet, _desc in MAPS:
        thumb = _tile_preview(tilesheet)
        if map_id == "CrystalCaves":
            crystal = _open(os.path.join(CRYSTAL_DIR, "tiered_fan_Yaw000.png"))
            crystal = crystal.resize((48, 48), Image.NEAREST)
            thumb.alpha_composite(crystal, (8, 16))
        out = os.path.join(MAP_DIR, f"preview_{map_id}.png")
        thumb.save(out)
        print(f"preview -> {os.path.relpath(out, PROJECT)} {thumb.size}")


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--src", default=DEFAULT_SRC)
    ap.add_argument("--preview-only", action="store_true")
    args = ap.parse_args()
    src = args.src
    if not os.path.isdir(src):
        raise SystemExit(f"asset pack not found: {src}")
    if not args.preview_only:
        copy_tilesheet(src)
        build_crystals(src)
        build_decals(src)
        build_rocks(src)
    build_previews(src)


if __name__ == "__main__":
    main()
