"""Bake terrain lighting and optional atmospheric fields for an imported Godot map."""

import argparse
import hashlib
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


def godot_path(path):
    if path.is_relative_to(PROJECT):
        return "res://" + path.relative_to(PROJECT).as_posix()
    return path.as_posix()


def install_local_resource(source, destination):
    """Publish the completed resource only if the destination is still unused."""
    destination.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(
        dir=destination.parent, suffix=".local.res", delete=False
    ) as temporary:
        staged = Path(temporary.name)
    try:
        shutil.copyfile(source, staged)
        if os.name == "nt":
            # Windows rename fails rather than overwriting an existing destination.
            staged.rename(destination)
        else:
            os.link(staged, destination)
    finally:
        staged.unlink(missing_ok=True)


def install_bundle(source, destination):
    """Stage the complete directory beside its destination before publishing."""
    destination.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=destination.parent, prefix=".map-lighting-") as temporary:
        staged = Path(temporary) / "bundle"
        shutil.copytree(source, staged)
        if os.name == "nt":
            staged.rename(destination)
            return
        # POSIX rename can replace an existing empty directory. Reserve our own first.
        destination.mkdir()
        try:
            staged.rename(destination)
        except OSError:
            destination.rmdir()
            raise


def bake_atmosphere(godot, engine, scene, exported, metadata, packed, sunlit_mist, driver):
    work = exported.parent
    # Both fog solvers read the exact layout used to export the lighting receivers.
    raw = project_path(metadata["source_runtime_path"]).read_bytes()
    if hashlib.sha256(raw).hexdigest() != metadata["source_runtime_sha256"]:
        raise ValueError("The map layout changed during export. Bake it again.")
    layout = work / "runtime.json"
    layout.write_bytes(raw)
    meta = exported / "metadata.json"
    sky = work / "sky"
    stage = [godot, "--path", str(PROJECT), "--rendering-method", "mobile", "--resolution", "320x180"]
    if driver:
        stage.extend(["--rendering-driver", driver])
    subprocess.run([
        sys.executable, str(TOOLS.parent / "bake_terrain_mist_visibility.py"),
        str(layout), str(sky), "--cutout-export", str(meta),
    ], check=True)
    subprocess.run([
        *stage, "--script", "res://tools/pack_terrain_mist_visibility.gd", "--",
        sky.with_suffix(".json").as_posix(), (packed / "mist_visibility.local.res").as_posix(),
    ], check=True)
    if not sunlit_mist:
        return
    sun = work / "sun-directions.json"
    sunlight = work / "sunlight"
    subprocess.run([
        *engine, "res://tools/export_portable_sun_directions.gd", "--", godot_path(scene), sun.as_posix(),
    ], check=True)
    subprocess.run([
        sys.executable, str(TOOLS.parent / "bake_terrain_mist_sunlight.py"),
        str(layout), str(meta), str(sun), str(sunlight),
    ], check=True)
    subprocess.run([
        *stage, "--script", "res://tools/pack_terrain_sunlit_mist.gd", "--",
        sunlight.with_suffix(".json").as_posix(), (packed / "sunlit_mist.local.res").as_posix(),
    ], check=True)


def bake(godot, scene, output, cutout_canopy, *, bundle=False, sunlit_mist=False, driver=None):
    engine = [godot, "--headless", "--path", str(PROJECT), "--script"]
    with tempfile.TemporaryDirectory(prefix="gaf-map-irradiance-") as work:
        exported = Path(work) / "layout"
        solved = Path(work) / "bake"
        packed = Path(work) / "packed"
        packed.mkdir()
        irradiance = packed / "terrain_irradiance.local.res"
        flags = ["--cutout-canopy"] if cutout_canopy or bundle else []
        subprocess.run([
            *engine, "res://tools/export_world_map_terrain_light.gd", "--",
            exported.as_posix(), godot_path(scene), *flags,
        ], check=True)
        metadata = json.loads((exported / "metadata.json").read_text(encoding="utf-8"))
        if metadata.get("receiver_encoding") != "portable-sky-transfer/1":
            raise ValueError("The scene must use a portable biome.")
        if sunlit_mist and not metadata.get("cutout_canopy", {}).get("cells"):
            raise ValueError("Sunlit mist requires imported cutout leaf blocks. Omit --sunlit-mist for this layout.")
        subprocess.run([
            sys.executable, str(TOOLS / "terrain_irradiance.py"),
            "--source", str(exported), "--output", str(solved),
        ], check=True)
        subprocess.run([
            *engine, "res://tools/pack_world_map_terrain_light.gd", "--",
            solved.as_posix(), irradiance.as_posix(),
        ], check=True)
        resources = {"Terrain Irradiance Path": irradiance}
        if bundle:
            bake_atmosphere(godot, engine, scene, exported, metadata, packed, sunlit_mist, driver)
            resources["Terrain Mist Visibility Path"] = packed / "mist_visibility.local.res"
            if sunlit_mist:
                resources["Terrain Sunlit Mist Path"] = packed / "sunlit_mist.local.res"
        for name, resource in resources.items():
            if not resource.is_file() or resource.stat().st_size == 0:
                raise ValueError(f"Godot did not produce a resource for {name}.")
        if bundle:
            install_bundle(packed, output)
        else:
            install_local_resource(irradiance, output)
    for name, resource in resources.items():
        path = output / resource.name if bundle else output
        print(f"{name} = {godot_path(path)}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot-bin", default=os.environ.get("GODOT_BIN", "godot"),
                        help="Godot executable (defaults to GODOT_BIN or godot on PATH)")
    parser.add_argument("--scene", required=True, help="Playable map scene, as a res:// or filesystem path")
    target = parser.add_mutually_exclusive_group(required=True)
    target.add_argument("--output", help="New irradiance .local.res file, as a res:// or filesystem path")
    target.add_argument("--bundle-dir", help="New folder for irradiance and atmospheric fields")
    parser.add_argument("--cutout-canopy", action="store_true", help="Include alpha-tested leaf blocks and grass receivers")
    parser.add_argument("--sunlit-mist", action="store_true", help="Also bake sunlight near canopy and terrain shadow edges")
    parser.add_argument("--rendering-driver", choices=("d3d12", "vulkan", "metal"),
                        help="Use this Godot Mobile driver when packing atmospheric textures")
    args = parser.parse_args()
    godot = shutil.which(args.godot_bin)
    if not godot:
        parser.error(f"Godot executable not found: {args.godot_bin}")
    scene = project_path(args.scene)
    bundle = args.bundle_dir is not None
    output = project_path(args.bundle_dir if bundle else args.output)
    if not scene.is_file() or scene.suffix != ".tscn":
        parser.error("Select an existing .tscn map scene.")
    if not bundle and (args.sunlit_mist or args.rendering_driver):
        parser.error("--sunlit-mist and --rendering-driver require --bundle-dir.")
    if output.exists() or (not bundle and not output.name.endswith(".local.res")):
        parser.error("Choose a new output folder." if bundle else "Choose a new .local.res output path.")
    try:
        bake(godot, scene, output, args.cutout_canopy,
             bundle=bundle, sunlit_mist=args.sunlit_mist, driver=args.rendering_driver)
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        parser.exit(1, f"Map lighting bake failed: {error}\n")


if __name__ == "__main__":
    main()

