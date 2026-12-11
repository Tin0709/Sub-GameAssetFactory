import json
import tempfile
import unittest
from pathlib import Path

import numpy as np

from scripts.graphics.terrain_irradiance import Scene, bake


class TerrainTraceTests(unittest.TestCase):
    def test_plant_sky_bakes_solid_cover_without_measured_leaves(self):
        wall = [(1, y, z) for y in range(3) for z in range(-4, 5)]
        cells = [(0, 0, 0), *wall]
        near = [.6, .5, .5, "short_grass"]
        open_sky = [-40., .5, -40., "tall_grass"]
        metadata = {
            "count": 1,
            "occupied": cells,
            "offset": [0, 0, 0],
            "side_colors": [[0, 0, 0]] * len(cells),
            "top_colors": [[0, 0, 0]] * len(cells),
            "sun_direction": [0, 1, 0],
            "sky_mean": [.3, .4, .5],
            "receiver_encoding": "portable-sky-transfer/1",
            "grass_receivers": [near, near, open_sky],
        }
        with tempfile.TemporaryDirectory() as workspace:
            source = Path(workspace) / "input"
            source.mkdir()
            np.array([[.5, .5, .5, 0, 1, 0]], dtype="<f4").tofile(source / "vertices.bin")

            def run(name):
                (source / "metadata.json").write_text(json.dumps(metadata), encoding="utf-8")
                output = Path(workspace) / name
                bake(source, output, 1024)
                return json.loads((output / "metadata.json").read_text(encoding="utf-8"))

            solid = run("solid")
            sample, = solid["plant_sky_receivers"]
            self.assertEqual(sample[:4], near)
            self.assertTrue(0 < sample[4] < sample[5] < .95)
            self.assertNotIn("grass_receivers", solid)
            metadata["cutout_canopy"] = {"cells": [[0, 3, 0, .2]], "source_signature": "a" * 64}
            shaded, = run("shaded")["plant_sky_receivers"]
            self.assertLess(shaded[4], sample[4])
            self.assertLess(shaded[5], sample[5])

    def test_rays_from_a_grid_face_keep_the_entered_surface_normal(self):
        # The separated voxel keeps both launches inside the scene bounds.
        scene = Scene([(0, 0, 0), (2, 4, 0)], [.125, -.25, .375], np.zeros((2, 3)))
        origins = np.array([
            [.625, .25, .875],
            [1.125, -.125, .875],
            [.625, .20, .875],
            [.625, .25, .875],
            [.625, -.25, .875],
        ])
        directions = np.array([[0., -1., 0.], [-1., 0., 0.], [0., -1., 0.], [0., 1., 0.], [0., 1., 0.]])
        hits, normals = scene.trace(origins, directions)
        np.testing.assert_array_equal(hits, [0, 0, 0, -1, 0])
        np.testing.assert_array_equal(normals, [[0, 1, 0], [1, 0, 0], [0, 0, 0], [0, 0, 0], [0, -1, 0]])

    def test_entry_at_a_shared_corner_uses_its_exposed_face(self):
        scene = Scene([(0, 0, 0), (1, 0, 0), (2, 4, 0)], [0., 0., 0.], np.zeros((3, 3)))
        hits, normals = scene.trace([[1., .5, .5]], [[3., -1., 0.]])
        np.testing.assert_array_equal(hits, [1])
        np.testing.assert_array_equal(normals, [[0, 1, 0]])
