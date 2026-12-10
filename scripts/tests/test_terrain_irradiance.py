import unittest

import numpy as np

from scripts.graphics.terrain_irradiance import Scene


class TerrainTraceTests(unittest.TestCase):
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
