"""Behavioral fixtures for exact schematic decoding and geometry audit."""
import hashlib
import importlib.util
import io
import json
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch


REPO = Path(__file__).resolve().parents[2]
SPEC = importlib.util.spec_from_file_location("import_world_map", REPO / "scripts/import_world_map.py")
if SPEC.origin and Path(SPEC.origin).exists():
    importer = importlib.util.module_from_spec(SPEC)
    SPEC.loader.exec_module(importer)
else:
    importer = None


def state(name, **properties):
    result = {"Name": "minecraft:" + name}
    if properties:
        result["Properties"] = properties
    return result


def packed_region(size, position, palette, indices):
    # Fixture writer deliberately uses a single integer, not the decoder's
    # word-boundary extraction algorithm.
    bits = max(2, (len(palette) - 1).bit_length())
    packed = sum(value << (bits * index) for index, value in enumerate(indices))
    count = (len(indices) * bits + 63) // 64
    words = [(packed >> (64 * index)) & ((1 << 64) - 1) for index in range(count)]
    words = [word - (1 << 64) if word >= (1 << 63) else word for word in words]
    return {
        "Size": dict(zip("xyz", size)), "Position": dict(zip("xyz", position)),
        "BlockStatePalette": palette, "BlockStates": words,
    }


def root_with(*regions):
    return {"Regions": {f"region_{i}": region for i, region in enumerate(regions)}}


class ImportWorldMapTests(unittest.TestCase):
    def setUp(self):
        self.assertIsNotNone(importer, "The exact World Map importer has not been implemented")

    def test_signed_extents_translate_without_mirroring_and_keep_axis_order(self):
        # At X=8..10, Y=19..20, Z=30..31, X varies first, then Z, then Y.
        region = packed_region((-3, -2, 2), (10, 20, 30),
                               [state("air"), state("stone"), state("dirt")],
                               [1, 0, 2, 0, 0, 0, 0, 2, 0, 1, 0, 0])
        result = importer.decode_regions(root_with(region))
        kinds = {tuple(cell[:3]): result["palette"][cell[3]]["kind"] for cell in result["cells"]}
        self.assertEqual(kinds, {(8, 19, 30): "stone_block", (10, 19, 30): "dirt_block",
                                 (9, 20, 30): "dirt_block", (8, 20, 31): "stone_block"})
        self.assertEqual(result["source_bounds"], {"min": [8, 19, 30], "max": [10, 20, 31]})

    def test_cross_word_entry_keeps_the_high_bit_of_a_signed_long(self):
        # Entry 12 begins at bit 60: its fifth bit belongs to the next word.
        words = [-1152921504606846976, 1]
        expected = [0] * 12 + [31]
        self.assertEqual(importer.unpack_indices(words, 5, 13), expected)
        self.assertEqual(importer.unpack_reference(words, 5, 13), expected)

    def test_invalid_packing_and_out_of_palette_values_fail(self):
        with self.assertRaisesRegex(ValueError, "length"):
            importer.unpack_indices([0], 5, 13)
        region = packed_region((1, 1, 1), (0, 0, 0), [state("air"), state("stone")], [3])
        with self.assertRaisesRegex(ValueError, "palette"):
            importer.decode_regions(root_with(region))

    def test_top_bottom_and_double_slabs_preserve_vertical_occupancy(self):
        cases = [("bottom", .5, 0, "grass_slab"), ("top", .5, .5, "grass_slab"), ("double", 1, 0, "grass_block")]
        for slab_type, height, base, kind in cases:
            with self.subTest(slab_type=slab_type):
                result = importer.map_state(state("warped_slab", type=slab_type, waterlogged="false"))
                self.assertEqual((result["kind"], result["category"], result["height"], result["base_y_offset"]),
                                 (kind, "terrain", height, base))
        leaf = importer.map_state(state("oak_slab", type="top", waterlogged="false"))
        self.assertEqual((leaf["category"], leaf["height"], leaf["base_y_offset"]), ("leaf", .5, .5))
        for block, expected in (("granite_slab", "dirt_block"), ("stone_slab", "stone_block"), ("oak_slab", "leaf")):
            self.assertEqual(importer.map_state(state(block, type="double", waterlogged="false"))["kind"], expected)

    def test_unknown_or_unrepresented_state_does_not_silently_disappear(self):
        for block in (state("diamond_block"), state("grass_block", snowy="true"),
                      state("oak_slab", type="bottom", waterlogged="true"),
                      state("stone", unexpected="true")):
            with self.subTest(block=block), self.assertRaisesRegex(ValueError, "Unsupported"):
                importer.map_state(block)

    def test_overlapping_nonair_regions_fail_for_duplicates_and_conflicts(self):
        stone = packed_region((1, 1, 1), (5, 6, 7), [state("air"), state("stone")], [1])
        dirt = packed_region((1, 1, 1), (5, 6, 7), [state("air"), state("dirt")], [1])
        for other in (stone, dirt):
            with self.subTest(other=other), self.assertRaisesRegex(ValueError, "overlap|duplicate|conflict"):
                importer.decode_regions(root_with(stone, other))

    def test_tall_grass_requires_matching_upper_and_lower_cells(self):
        palette = [state("air"), state("tall_grass", half="lower"), state("tall_grass", half="upper")]
        paired = importer.decode_regions(root_with(packed_region((1, 2, 1), (0, 4, 0), palette, [1, 2])))
        self.assertEqual(importer.validate_tall_pairs(paired["cells"], paired["palette"]), 1)
        for indices in ([1, 0], [0, 2], [2, 1]):
            broken = importer.decode_regions(root_with(packed_region((1, 2, 1), (0, 4, 0), palette, indices)))
            with self.subTest(indices=indices), self.assertRaisesRegex(ValueError, "tall.grass"):
                importer.validate_tall_pairs(broken["cells"], broken["palette"])

    def test_border_requires_complete_single_height_ring_and_uses_outer_faces(self):
        palette = [importer.map_state(state("red_wool")), importer.map_state(state("stone"))]
        ring = [[x, 37, z, 0] for x in range(27, 127) for z in range(6, 106)
                if x in (27, 126) or z in (6, 105)]
        cells = ring + [[0, 0, 0, 1], [136, 53, 109, 1]]
        border, offset = importer.derive_border(cells, palette, {"min": [0, 0, 0], "max": [136, 53, 109]})
        self.assertEqual(offset, [-77, 0, -56])
        self.assertEqual(border["source_min"], [27, 37, 6])
        self.assertEqual(border["source_max"], [126, 37, 105])
        self.assertEqual(border["marker_count"], 396)
        self.assertEqual((border["min"][0], border["min"][2], border["max"][0], border["max"][2]),
                         (-50, -50, 50, 50))
        self.assertLessEqual(border["min"][1], -2)
        self.assertGreaterEqual(border["max"][1], 62)
        for bad in (ring[1:], ring + [[50, 37, 50, 0]], [[27, 38, 6, 0]] + ring[1:]):
            with self.assertRaisesRegex(ValueError, "marker|perimeter|height"):
                importer.derive_border(bad, palette, {"min": [0, 0, 0], "max": [136, 53, 109]})

    def test_half_height_face_audit_retains_uncovered_neighbour_face(self):
        palette = [importer.map_state(state("stone")),
                   importer.map_state(state("stone_slab", type="bottom", waterlogged="false"))]
        # Across a 10m chunk boundary: full cube next to a bottom half slab.
        audit = importer.terrain_face_audit([[9, 0, 0, 0], [10, 0, 0, 1]], palette)
        self.assertEqual(audit["area_m2"], {"neg_x": 1, "pos_x": 1, "neg_y": 2,
                                              "pos_y": 2, "neg_z": 1.5, "pos_z": 1.5})
        self.assertEqual(audit["total_area_m2"], 9)
        self.assertEqual(audit["half_voxel_count"], 3)

    def test_half_height_audit_does_not_emit_internal_horizontal_faces(self):
        palette = [importer.map_state(state("stone")),
                   importer.map_state(state("stone_slab", type="bottom", waterlogged="false")),
                   importer.map_state(state("stone_slab", type="top", waterlogged="false"))]
        fixtures = [([[0, 0, 0, 0]], 6), ([[0, 0, 0, 1]], 4),
                    ([[0, 0, 0, 0], [0, 1, 0, 0]], 10),
                    ([[9, 0, 0, 0], [10, 0, 0, 2]], 9),
                    ([[0, 0, 0, 2], [0, 1, 0, 1]], 6)]
        for cells, expected_area in fixtures:
            with self.subTest(cells=cells):
                self.assertEqual(importer.terrain_face_audit(cells, palette)["total_area_m2"], expected_area)

    def test_terrain_atmosphere_base_samples_one_surface_per_playable_column(self):
        runtime = {
            "offset": [0, -11, 0],
            "border": {"source_min": [0, -12, 0], "source_max": [2, 9, 0]},
            "palette": [importer.map_state(state("stone")),
                        importer.map_state(state("stone_slab", type="bottom", waterlogged="false")),
                        importer.map_state(state("stone_slab", type="top", waterlogged="false")),
                        importer.map_state(state("oak_leaves", persistent="true"))],
            "cells": [[0, -12, 0, 0], [0, 0, 0, 0], [0, 9, 0, 3],
                      [1, 1, 0, 0], [1, 2, 0, 1], [2, 4, 0, 2],
                      [3, -12, 0, 0], [4, -12, 0, 0]],
        }
        self.assertEqual(importer.terrain_atmosphere_base(runtime), -8.5)
        runtime["cells"] = [[0, 9, 0, 3], [3, -12, 0, 0]]
        self.assertIsNone(importer.terrain_atmosphere_base(runtime))

    def test_metadata_count_mismatch_fails(self):
        root = root_with(packed_region((1, 1, 1), (0, 0, 0), [state("air"), state("stone")], [1]))
        root["Metadata"] = {"TotalBlocks": 2}
        with self.assertRaisesRegex(ValueError, "TotalBlocks"):
            importer.decode_regions(root)

    def test_portable_map_scene_selects_biome_and_preserves_package(self):
        source = REPO / "game_mobile_3d/assets/maps/meadow_biome_review/World Map.litematic"
        with tempfile.TemporaryDirectory() as temporary:
            project = Path(temporary) / "game_mobile_3d"
            presets = project / "assets/graphics/biomes"
            presets.mkdir(parents=True)
            source_presets = REPO / "game_mobile_3d/assets/graphics/biomes"
            for name in ("humid_woodland", "humid_woodland_day_night", "grass_blade_daylight",
                         "woodland_overcast", "meadow", "meadow_overcast"):
                (presets / f"{name}.tres").write_bytes((source_presets / f"{name}.tres").read_bytes())
            (project / "scripts").mkdir()
            for name in ("biome_graphics_profile.gd", "biome_day_night.gd", "biome_weather_profile.gd",
                         "ground_haze_profile.gd"):
                (project / "scripts" / name).touch()
            output = project / "assets/maps/new_meadow"
            scene = project / "scenes/maps/NewMeadow.tscn"
            args = ["import_world_map.py", str(source), "--border", "bounds",
                    "--output", str(output), "--scene", str(scene), "--biome", "humid_woodland",
                    "--quality", "balanced", "--start-hour", "19.5", "--start-overcast", "0",
                    "--atmosphere-base-y", "-2.25"]
            with patch.object(importer, "GODOT_PROJECT", project), patch("sys.stdout", new_callable=io.StringIO), patch("sys.stderr", new_callable=io.StringIO):
                with patch.object(sys, "argv", args):
                    importer.main()
                original = scene.read_bytes()
                self.assertIn(b'res://scenes/GameplayMap.tscn', original)
                self.assertIn(b'res://scripts/world_map.gd', original)
                self.assertIn(b'res://assets/graphics/biomes/humid_woodland.tres', original)
                self.assertIn(b'res://assets/graphics/biomes/meadow.tres', original)
                self.assertIn(b'map_layout_path = "res://assets/maps/new_meadow/runtime.json"', original)
                self.assertIn(b'biome_graphics = ExtResource("biome")', original)
                self.assertIn(b"biome_quality = 1", original)
                self.assertIn(b"biome_start_hour = 19.5", original)
                self.assertIn(b"biome_start_overcast = 0.0", original)
                self.assertIn(b"biome_atmosphere_base_y = -2.25", original)
                self.assertIn(b'comparison_biomes = Array[ExtResource("profile")]([ExtResource("comparison")])', original)
                self.assertIn(b'[node name="NewMeadow" instance=ExtResource("base")]', original)
                existing_runtime = output.joinpath("runtime.json").read_bytes()
                with patch.object(sys, "argv", args):
                    with self.assertRaises(SystemExit):
                        importer.main()
                self.assertEqual(scene.read_bytes(), original)
                self.assertEqual(output.joinpath("runtime.json").read_bytes(), existing_runtime)
                new_scene = scene.with_name("AnotherMeadow.tscn")
                args[args.index(str(scene))] = str(new_scene)
                with patch.object(sys, "argv", args):
                    with self.assertRaises(SystemExit):
                        importer.main()
                self.assertFalse(new_scene.exists())

    def test_house_regions_translate_storeys_preserve_stairs_and_use_ground_for_fog(self):
        with patch.object(sys, "path", [str(REPO / "scripts"), *sys.path]):
            from graphics.house_reveal import house_regions, scene_fields
        cells = []
        for x in range(10, 19):
            for z in range(20, 27):
                for y in range(2, 11):
                    wall = x in (10, 18) or z in (20, 26)
                    opening = x == 14 and z == 20 and y in (3, 4)
                    step = z == 23 and 12 <= x <= 15
                    if y in (2, 10) or (wall and not opening) or (y == 6 and not step) or (
                            step and y < x - 8):
                        cells.append([x, y, z, 0])
        low, high = [10, 2, 20], [18, 10, 26]
        data = {"source_bounds": {"min": low, "max": high},
                "border": {"source_min": low, "source_max": high}, "offset": [-14, -8, -23],
                "palette": [importer.map_state(state("stone"))], "cells": cells}
        box = [10, 3, 20, 9, 8, 7]
        warnings = []
        levels = house_regions(data, [box], warnings)
        self.assertEqual(warnings[0]["world_xz"], [(0, -3)])
        self.assertEqual([r["interior"] for r in levels], [(-4, -5, -3, 9, 3, 7), (-4, -1, -3, 9, 3, 7)])
        self.assertEqual(levels[0]["stair_opening_xz"], (-2, 0, 4, 1))
        self.assertEqual(levels[1]["cover"], (-4, 2, -3, 9, 1, 7))
        self.assertEqual(importer.terrain_atmosphere_base(data), 3.)
        self.assertEqual(importer.terrain_atmosphere_base(data, [box]), -5.)
        resources, prop = scene_fields(levels)
        self.assertEqual(resources.count("reveal_whole_section = true"), 2)
        self.assertIn("stair_opening_xz = Rect2(-2, 0, 4, 1)", resources)
        self.assertEqual(prop.count("SubResource("), 2)
        with self.assertRaisesRegex(ValueError, "overlapping"):
            house_regions(data, [box, box])
        with self.assertRaisesRegex(ValueError, "missing continuous roof"):
            house_regions(data, [[10, 3, 20, 9, 5, 7]])
        with self.assertRaisesRegex(ValueError, "box cuts through"):
            house_regions(dict(data, source_bounds={"min": low, "max": [18, 11, 26]},
                               cells=cells + [[10, 11, 20, 0]]), [box])

    def test_canopy_regions_use_source_grid_and_exclude_neighbour_leaves(self):
        runtime = {"source_bounds": {"min": [-8, 0, 9], "max": [20, 8, 16]}, "offset": [2, -1, -10],
                   "cells": [[-6, 3, 10, 0], [-5, 4, 11, 1], [-6, 1, 10, 1], [-4, 3, 10, 2]],
                   "palette": [{"category": "leaf", "height": .5, "base_y_offset": .5},
                               {"category": "leaf"}, {"category": "terrain"}]}
        a, b = [-6, 3, 10, 1, 1, 1], [-5, 4, 11, 2, 2, 2]
        self.assertEqual(importer.canopy_regions(runtime, [a, b, a]),
                         [(-4, 2, 0, 1, 1, 1), (-3, 3, 1, 2, 2, 2)])
        for invalid in [[-7, 3, 10, 1, 1, 1], [-6, 2, 10, 1, 1, 1], [-6, 3, 9, 1, 1, 1],
                        [-4, 3, 10, 1, 1, 1], [-6, 3, 10, 0, 1, 1], [-9, 3, 10, 5, 1, 1],
                        [-6, 3, 10, True, 1, 1], [], "invalid"]:
            with self.subTest(box=invalid), self.assertRaisesRegex(ValueError, "--canopy #2"):
                importer.canopy_regions(runtime, [a, invalid])

    def test_mixed_roof_stops_touching_canopy_at_translated_house_boundary(self):
        with patch.object(sys, "path", [str(REPO / "scripts"), *sys.path]):
            from graphics.house_reveal import house_regions
        cells = []
        for x in range(6):
            for z in range(6):
                cells.append([x, 0, z, 0])
                if (x in (0, 5) or z in (0, 5)) and (x, z) != (2, 0):
                    cells.extend([x, y, z, 0] for y in range(1, 4))
                cells.append([x, 4, z, int(x < 4)])
        cells.extend([-1, 4, z, 1] for z in range(1, 4))
        leaf = {"category": "leaf", "height": 1, "base_y_offset": 0}
        data = {"offset": [7, -1, -2], "source_bounds": {"min": [-1, 0, 0], "max": [5, 4, 5]},
                "cells": cells, "palette": [importer.map_state(state("stone")), leaf, dict(leaf, height=.5)]}
        boxes = [[0, 1, 0, 6, 4, 6]]
        levels = house_regions(data, boxes)
        self.assertEqual(levels[0]["cover"], (7, 3, -2, 6, 1, 6))
        seed = [[-1, 4, 1]]
        self.assertEqual(sum(w*h*d for _, _, _, w, h, d in importer.seeded_canopies(data, seed)), 27)
        self.assertEqual(importer.seeded_canopies(data, seed, levels), [(6, 3, -1, 1, 1, 3)])
        with self.assertRaisesRegex(ValueError, "outside declared roof"):
            importer.seeded_canopies(data, [[0, 4, 1]], levels)
        cells[cells.index([1, 4, 1, 1])][3] = 2
        with self.assertRaisesRegex(ValueError, "missing continuous roof"):
            house_regions(data, boxes)

    def test_canopy_seed_follows_leaf_faces_above_base_and_preserves_holes(self):
        # Two solid layers around an isolated leaf and a lower leaf roof.
        ring = {(x, y, z) for x in range(-2, 3) for y in (4, 5) for z in range(5)
                if x in (-2, 2) or z in (0, 4)}
        excluded = {(0, 4, 2), (0, 3, 2), (-2, 3, 0), (3, 4, 5)}
        runtime = {"offset": [7, -2, -1], "cells": [[*p, 0] for p in sorted(ring | excluded)],
                   "palette": [{"category": "leaf", "height": 1, "base_y_offset": 0}]}
        boxes = importer.seeded_canopies(runtime, [[-2, 4, 0], [2, 5, 4]])
        self.assertEqual(boxes, importer.seeded_canopies(runtime, [[2, 5, 4], [-2, 4, 0]]))
        self.assertLessEqual(len(boxes), 4)
        covered = {(x-7, y+2, z+1) for a, b, c, w, h, d in boxes
                   for x in range(a, a+w) for y in range(b, b+h) for z in range(c, c+d)}
        self.assertEqual(covered, ring)
        with self.assertRaisesRegex(ValueError, "--canopy-seed #1"):
            importer.seeded_canopies(runtime, [[9, 9, 9]])

    def test_canopy_seed_respects_gaps_between_slabs(self):
        runtime = {"offset": [0, 0, 0],
                   "palette": [{"category": "leaf", "height": .5, "base_y_offset": off} for off in (0, .5)],
                   "cells": [[0, 3, 0, 0], [1, 3, 0, 1], [0, 4, 0, 0], [1, 4, 0, 0]]}
        self.assertEqual(importer.seeded_canopies(runtime, [[0, 3, 0]]), [(0, 3, 0, 1, 1, 1)])
        self.assertEqual(importer.seeded_canopies(runtime, [[1, 3, 0]]),
                         [(1, 3, 0, 1, 1, 1), (0, 4, 0, 2, 1, 1)])

    def test_canopy_scene_combines_inline_and_file_boxes(self):
        with tempfile.TemporaryDirectory() as temp:
            project = Path(temp)
            output = project / "assets/maps/trees"
            scene = project / "scenes/maps/Trees.tscn"
            config = project / "trees.json"
            config.write_text("[[-5,4,11,1,1,1],[-6,3,10,1,1,1]]", encoding="utf-8-sig")
            args = ["import_world_map.py", "--output", str(output), "--scene", str(scene),
                    "--canopy", "-6", "3", "10", "1", "1", "1", "--canopy-file", str(config),
                    "--canopy-seed", "-6", "3", "10"]

            def stage(source, directory, **kwargs):
                directory.mkdir()
                data = {"source_bounds": {"min": [-8, 0, 9], "max": [20, 8, 16]}, "offset": [2, -1, -10],
                        "cells": [[-6, 3, 10, 0], [-5, 4, 11, 0]],
                        "palette": [{"category": "leaf", "height": 1, "base_y_offset": 0}],
                        "border": {"source_min": [-8, 0, 9], "source_max": [20, 8, 16]}, "source_sha256": "fixture"}
                return data, {"counts_by_kind": {}, "expected_terrain_faces": {"area_m2": 0}, "centre_ground_candidates": []}

            with patch.object(importer, "GODOT_PROJECT", project), patch.object(importer, "require_portable_biome"), \
                    patch.object(importer, "import_source", stage), patch.object(sys, "argv", args), \
                    patch("sys.stdout", new_callable=io.StringIO) as stdout:
                importer.main()
            self.assertEqual(json.loads(stdout.getvalue())["canopy_seeds"], [[-6, 3, 10]])
            self.assertEqual(json.loads(stdout.getvalue())["tree_canopy_regions"],
                             [[-4, 2, 0, 1, 1, 1], [-3, 3, 1, 1, 1, 1]])
            self.assertIn("tree_canopy_regions = Array[AABB]([AABB(-4, 2, 0, 1, 1, 1), AABB(-3, 3, 1, 1, 1, 1)])",
                          scene.read_text(encoding="utf-8"))

    def test_canopy_file_rejects_invalid_input_before_publishing(self):
        source = REPO / "game_mobile_3d/assets/maps/meadow_biome_review/World Map.litematic"
        with tempfile.TemporaryDirectory() as temp:
            project = Path(temp)
            output = project / "assets/maps/trees"
            scene = project / "scenes/maps/Trees.tscn"
            config = project / "trees.json"
            args = ["import_world_map.py", str(source), "--border", "bounds", "--output", str(output),
                    "--scene", str(scene), "--canopy-file", str(config)]
            for data in ("[", "[]", "[[0,0,0,1,-1,1]]"):
                config.write_text(data)
                with patch.object(importer, "GODOT_PROJECT", project), patch.object(importer, "require_portable_biome"), \
                        patch.object(sys, "argv", args), patch("sys.stderr", new_callable=io.StringIO) as stderr, \
                        self.assertRaises(SystemExit):
                    importer.main()
                self.assertIn("--canopy", stderr.getvalue())
                self.assertFalse(output.exists())
                self.assertFalse(scene.exists())

    def test_house_import_rejects_ambiguous_box_before_publishing(self):
        source = REPO / "game_mobile_3d/assets/maps/meadow_biome_review/World Map.litematic"
        with tempfile.TemporaryDirectory() as temp:
            project = Path(temp)
            output = project / "assets/maps/test_house"
            scene = project / "scenes/maps/TestHouse.tscn"
            args = ["import_world_map.py", str(source), "--border", "bounds", "--output", str(output),
                    "--scene", str(scene), "--house", "0", "0", "0", "1", "1", "1"]
            with patch.object(importer, "GODOT_PROJECT", project), patch.object(importer, "require_portable_biome"), \
                    patch.object(sys, "path", [str(REPO / "scripts"), *sys.path]), patch.object(sys, "argv", args), \
                    patch("sys.stderr", new_callable=io.StringIO) as stderr, self.assertRaises(SystemExit):
                importer.main()
            self.assertIn("--house #1", stderr.getvalue())
            self.assertFalse(output.exists())
            self.assertFalse(scene.exists())

    def test_import_accepts_custom_portable_profile_without_changing_importer(self):
        source = REPO / "game_mobile_3d/assets/maps/meadow_biome_review/World Map.litematic"
        with tempfile.TemporaryDirectory() as temporary:
            project = Path(temporary) / "game_mobile_3d"
            presets = project / "assets/graphics/biomes"
            presets.mkdir(parents=True)
            template = '[gd_resource type="Resource" load_steps=2 format=3]\n\n' \
                '[ext_resource type="Script" path="res://scripts/biome_graphics_profile.gd" id="profile"]\n\n' \
                '[resource]\nscript = ExtResource("profile")\n'
            (presets / "custom_valley.tres").write_text(template, encoding="utf-8")
            (presets / "custom_twilight.tres").write_text(template, encoding="utf-8")
            (presets / "meadow.tres").write_text(template, encoding="utf-8")
            (presets / "private_valley.tres").write_text(
                template + "use_forest_reference = true\n", encoding="utf-8")
            (presets / "fake_profile.tres").write_text(
                template.replace("biome_graphics_profile", "biome_weather_profile"), encoding="utf-8")
            (presets / "private_lookup.tres").write_text(
                template + 'finish_reference_path = "old/private.json"\n', encoding="utf-8")
            (project / "scripts").mkdir()
            (project / "scripts/biome_graphics_profile.gd").touch()
            (presets / "broken_valley.tres").write_text(template.replace(
                "[resource]", '[ext_resource type="Resource" path="res://missing.tres" id="extra"]\n\n[resource]'),
                encoding="utf-8")
            nested_template = template.replace(
                "[resource]", '[ext_resource type="Resource" path="res://assets/graphics/biomes/layers.tres" id="layers"]\n\n[resource]')
            (presets / "nested_valley.tres").write_text(nested_template, encoding="utf-8")
            (presets / "layers.tres").write_text(
                '[gd_resource type="Resource" load_steps=2 format=3]\n'
                '[ext_resource type="Texture2D" uid="uid://placeholder" path="res://missing_lut.png" id="lut"]\n'
                '[resource]\n', encoding="utf-8")
            external_lut = (Path(temporary) / "local_lut.png").as_posix()
            Path(external_lut).touch()
            (presets / "external_valley.tres").write_text(template.replace(
                "[resource]", f'[ext_resource type="Texture2D" path="{external_lut}" id="lut"]\n\n[resource]')
                + 'color_correction = ExtResource("lut")\n', encoding="utf-8")
            cases = {
                "custom_valley": None,
                "CUSTOM_VALLEY": "Cannot read biome preset",
                "broken_valley": "has an unavailable dependency",
                "nested_valley": "res://missing_lut.png",
                "external_valley": "has a dependency outside the Godot project",
                "private_valley": "requires private reference data",
                "private_lookup": "requires private reference data",
                "fake_profile": "must use BiomeGraphicsProfile",
                "missing_profile": "Cannot read biome preset",
                "../custom_valley": "requires a preset file name",
                "": "requires a preset file name",
            }
            for index, (biome, expected_error) in enumerate(cases.items()):
                with self.subTest(biome=biome), patch.object(importer, "GODOT_PROJECT", project), \
                        patch("sys.stdout", new_callable=io.StringIO), patch("sys.stderr", new_callable=io.StringIO) as errors:
                    output = project / "assets/maps" / f"valley_{index}"
                    scene = project / "scenes/maps" / f"Valley{index}.tscn"
                    args = ["import_world_map.py", str(source), "--border", "bounds", "--output", str(output),
                            "--scene", str(scene), "--biome", biome]
                    with patch.object(sys, "argv", args):
                        if expected_error is None:
                            importer.main()
                            self.assertIn('res://assets/graphics/biomes/custom_valley.tres', scene.read_text())
                            self.assertIn('res://assets/graphics/biomes/meadow.tres', scene.read_text())
                            self.assertIn("biome_atmosphere_base_y = 2.0", scene.read_text())
                            for property_name in ("biome_quality", "biome_start_hour",
                                                  "biome_start_overcast"):
                                self.assertNotIn(f"{property_name} =", scene.read_text())
                            self.assertTrue(output.joinpath("runtime.json").exists())
                        else:
                            with self.assertRaises(SystemExit):
                                importer.main()
                            self.assertIn(expected_error, errors.getvalue())
                            self.assertFalse(output.exists())
                            self.assertFalse(scene.exists())

            comparisons = {
                "custom_twilight": None,
                "custom_valley": "must differ from --biome",
                "private_valley": "requires private reference data",
                "broken_valley": "has an unavailable dependency",
                "missing_profile": "Cannot read biome preset",
            }
            for index, (comparison, expected_error) in enumerate(comparisons.items()):
                with self.subTest(comparison=comparison), patch.object(importer, "GODOT_PROJECT", project), \
                        patch("sys.stdout", new_callable=io.StringIO) as report, \
                        patch("sys.stderr", new_callable=io.StringIO) as errors:
                    output = project / "assets/maps" / f"comparison_{index}"
                    scene = project / "scenes/maps" / f"Comparison{index}.tscn"
                    args = ["import_world_map.py", str(source), "--border", "bounds", "--output", str(output),
                            "--scene", str(scene), "--biome", "custom_valley", "--compare-biome", comparison]
                    with patch.object(sys, "argv", args):
                        if expected_error is None:
                            importer.main()
                            self.assertEqual(json.loads(report.getvalue())["comparison_biome"], comparison)
                            self.assertIn('path="res://assets/graphics/biomes/custom_twilight.tres" id="comparison"',
                                          scene.read_text(encoding="utf-8"))
                            self.assertTrue(output.joinpath("runtime.json").is_file())
                        else:
                            with self.assertRaises(SystemExit):
                                importer.main()
                            self.assertIn(expected_error, errors.getvalue())
                            self.assertFalse(output.exists())
                            self.assertFalse(scene.exists())

    def test_scene_rejects_nonportable_biome_and_paths_before_import(self):
        with tempfile.TemporaryDirectory() as temporary:
            project = Path(temporary) / "game_mobile_3d"
            scene = project / "scenes/maps/TestMap.tscn"
            output = project / "assets/maps/test"
            with patch.object(importer, "GODOT_PROJECT", project), patch("sys.stderr", new_callable=io.StringIO):
                for overrides in (["--scene", str(scene), "--biome", "forest_reference"],
                                  ["--scene", str(project / "WrongFolder.tscn")],
                                  ["--scene", str(scene.with_name("Invalid Scene.tscn"))],
                                  ["--biome", "meadow"],
                                  ["--compare-biome", "humid_woodland"],
                                  ["--quality", "balanced"],
                                  ["--start-hour", "7"],
                                  ["--start-overcast", "0"],
                                  ["--atmosphere-base-y", "0"],
                                  ["--scene", str(scene), "--quality", "ultra"],
                                  ["--scene", str(scene), "--start-hour", "25"],
                                  ["--scene", str(scene), "--start-overcast", "-0.01"],
                                  ["--scene", str(scene), "--atmosphere-base-y", "inf"],
                                  ["--scene", str(scene), "--start-hour", "nan"]):
                    with self.subTest(overrides=overrides):
                        with patch.object(sys, "argv", ["import_world_map.py", "unused.litematic",
                                                        "--output", str(output), *overrides]):
                            with self.assertRaises(SystemExit):
                                importer.main()
                self.assertFalse(output.exists())
                self.assertFalse(scene.exists())

    def test_real_source_package_preserves_cells_states_hashes_and_scenery(self):
        source = REPO / "game_mobile_3d/assets/maps/world_map/World Map.litematic"
        if not source.exists():
            source = Path("C:/Users/ADMIN/AppData/Roaming/PrismLauncher/instances/Tin PLay 1.21.11 Tesst/minecraft/schematics/World Map.litematic")
        with tempfile.TemporaryDirectory() as temporary:
            runtime, manifest = importer.import_source(source, Path(temporary))
            self.assertEqual(len(runtime["cells"]), 42996)
            self.assertEqual(runtime["source_sha256"], "055e5e363c65fd6380fb452347279d23dc7780b977773fba700afdf256dad5ae")
            self.assertEqual(runtime["offset"], [-77, 0, -56])
            self.assertEqual(runtime["cells"], sorted(runtime["cells"]))
            self.assertEqual(len({tuple(cell[:3]) for cell in runtime["cells"]}), 42996)
            self.assertTrue(any(cell[0] < 27 or cell[0] > 126 or cell[2] < 6 or cell[2] > 105
                                for cell in runtime["cells"]))
            self.assertEqual(manifest["unsupported"], [])
            self.assertEqual(sum(manifest["counts_by_kind"].values()), 42996)
            self.assertEqual(manifest["counts_by_kind"]["tall_grass"], 363)
            self.assertEqual(manifest["tall_grass_pairs"], 363)
            self.assertTrue(manifest["independent_unpack_verified"])
            self.assertEqual((Path(temporary) / "World Map.litematic").read_bytes(), source.read_bytes())
            saved = json.loads((Path(temporary) / "runtime.json").read_text(encoding="utf-8"))
            self.assertEqual(saved, runtime)
            saved_hash = hashlib.sha256((Path(temporary) / "runtime.json").read_bytes()).hexdigest()
            self.assertEqual(manifest["runtime_sha256"], saved_hash)
            # Compare every original coordinate and full NBT state against the
            # independently established pre-existing reader, not our helpers.
            reader_path = REPO / "blender/environment/studies/dungeons_ground_style_v2/read_user_litematic_layouts_v1.py"
            reader_spec = importlib.util.spec_from_file_location("old_reader_audit", reader_path)
            reader = importlib.util.module_from_spec(reader_spec)
            reader_spec.loader.exec_module(reader)
            original = reader.decode(source)
            original_cells = {tuple(cell["minecraft_xyz"]): cell["block_state"] for cell in original["cells"]}
            runtime_cells = {tuple(cell[:3]): runtime["palette"][cell[3]]["state"] for cell in runtime["cells"]}
            self.assertEqual(runtime_cells, original_cells)


if __name__ == "__main__":
    unittest.main()
