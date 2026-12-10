"""Bake skylight and diffuse terrain bounce for an imported Godot map."""

import argparse
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

PROJECT = Path(__file__).resolve().parents[2] / "game_mobile_3d"
TOOLS = Path(__file__).resolve().parent


def project_path(value):
    if value.startswith("res://"):
        return (PROJECT / value.removeprefix("res://")).resolve()
    return Path(value).resolve()


def install_local_resource(source, destination):
    """Publish the completed resource only if the destination is still unused."""
    destination.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(
        dir=destination.parent, suffix=".local.res", delete=False
    ) as temporary:
        staged = Path(temporary.name)
        try:
            with source.open("rb") as resource:
                shutil.copyfileobj(resource, temporary)
            temporary.close()
            if os.name == "nt":
                # Windows rename fails rather than overwriting an existing destination.
                staged.rename(destination)
            else:
                os.link(staged, destination)
        finally:
            temporary.close()
            staged.unlink(missing_ok=True)


def bake(godot, scene, output, cutout_canopy):
    engine = [godot, "--headless", "--path", str(PROJECT), "--script"]
    scene_argument = "res://" + scene.relative_to(PROJECT).as_posix() if scene.is_relative_to(PROJECT) else scene.as_posix()
    with tempfile.TemporaryDirectory(prefix="gaf-map-irradiance-") as work:
        exported = Path(work) / "layout"
        solved = Path(work) / "bake"
        packed = Path(work) / "terrain_irradiance.local.res"
        flags = ["--cutout-canopy"] if cutout_canopy else []
        subprocess.run([
            *engine, "res://tools/export_world_map_terrain_light.gd", "--",
            exported.as_posix(), scene_argument, *flags,
        ], check=True)
        metadata = json.loads((exported / "metadata.json").read_text(encoding="utf-8"))
        if metadata.get("receiver_encoding") != "portable-sky-transfer/1":
            raise ValueError("The scene must use a portable biome.")
        subprocess.run([
            sys.executable, str(TOOLS / "terrain_irradiance.py"),
            "--source", str(exported), "--output", str(solved),
        ], check=True)
        subprocess.run([
            *engine, "res://tools/pack_world_map_terrain_light.gd", "--",
            solved.as_posix(), packed.as_posix(),
        ], check=True)
        if not packed.is_file() or packed.stat().st_size == 0:
            raise ValueError("Godot did not produce a terrain irradiance resource.")
        install_local_resource(packed, output)
    print(f"Terrain Irradiance Path = {output.as_posix()}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot-bin", default=os.environ.get("GODOT_BIN", "godot"),
                        help="Godot executable (defaults to GODOT_BIN or godot on PATH)")
    parser.add_argument("--scene", required=True, help="Playable map scene, as a res:// or filesystem path")
    parser.add_argument("--output", required=True, help="New .local.res output, as a res:// or filesystem path")
    parser.add_argument("--cutout-canopy", action="store_true", help="Include alpha-tested leaf blocks and grass receivers")
    args = parser.parse_args()
    godot = shutil.which(args.godot_bin)
    if not godot:
        parser.error(f"Godot executable not found: {args.godot_bin}")
    scene = project_path(args.scene)
    output = project_path(args.output)
    if not scene.is_file() or scene.suffix != ".tscn":
        parser.error("Select an existing .tscn map scene.")
    if not output.name.endswith(".local.res") or output.exists():
        parser.error("Choose a new .local.res output path.")
    try:
        bake(godot, scene, output, args.cutout_canopy)
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        parser.exit(1, f"Terrain irradiance bake failed: {error}\n")


if __name__ == "__main__":
    main()

