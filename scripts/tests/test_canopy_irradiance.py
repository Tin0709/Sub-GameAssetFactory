"""Check packed leaf planes against an independent per-face ray calculation."""
import unittest

import numpy as np

from scripts.bake_terrain_mist_visibility import stack_sky
from scripts.graphics.canopy_irradiance import index_shell, shell_transmission


def scan_faces(records, offset, origins, directions):
    grid = {tuple(row[:3]): row[3] for row in records}
    scale = np.array([1., 2., 1.])
    result = np.ones(len(origins))
    for cell, clear in grid.items():
        lower = np.asarray(cell)/scale + offset
        upper = (np.asarray(cell)+1)/scale + offset
        for axis in range(3):
            for step in (-1, 1):
                other = list(cell)
                other[axis] += step
                if tuple(other) in grid:
                    continue
                plane = upper[axis] if step > 0 else lower[axis]
                vertical = directions[:, axis]
                distance = np.divide(plane - origins[:, axis], vertical, out=np.zeros(len(origins)),
                                     where=np.abs(vertical) > 1e-10)
                at = origins + directions*distance[:, None]
                mask = distance > 1e-6
                for dim in range(3):
                    if dim != axis:
                        mask &= (at[:, dim] >= lower[dim]) & (at[:, dim] < upper[dim])
                result[mask] *= clear
    return result


class CanopyPlaneTests(unittest.TestCase):
    def test_adjacent_half_cells_have_no_shared_face(self):
        cells = [(0, 4, 0, .4), (0, 5, 0, .4), (2, 4, 0, .5)]
        offset = np.zeros(3)
        origins = np.array([[.5,1.,.5], [.5,2.25,.5], [1.,1.,.5], [2.,1.,.5], [3.,1.,.5]])
        directions = np.tile([0.,1.,0.], (len(origins),1))
        result = shell_transmission(origins, directions, index_shell(cells, offset), offset)
        np.testing.assert_allclose(result, [.16, .4, 1., .25, 1.], rtol=0., atol=1e-15)

    def test_matches_analytic_face_scan(self):
        rng = np.random.default_rng(6114)
        coords = np.unique(rng.integers(-4, 5, (80, 3)), axis=0)
        cells = [(*cell, .2 + i % 3 * .21) for i, cell in enumerate(coords)]
        offset = np.array([.127, -.35, .45])
        origins = np.concatenate((rng.uniform(-7., 7., (1500, 3)),
                                  coords / [1., 2., 1.] + offset))
        directions = rng.uniform(-1., 1., origins.shape)
        directions[-len(coords):] = [0., 1., 0.]
        expected = scan_faces(cells, offset, origins, directions)
        actual = shell_transmission(origins, directions, index_shell(cells, offset), offset)
        np.testing.assert_allclose(actual, expected, rtol=0., atol=5e-16)

    def test_invalid_duplicates_and_coverage(self):
        with self.assertRaises(ValueError):
            index_shell([(0, 0, 0, .5), (0, 0, 0, .7)], np.zeros(3))
        with self.assertRaises(ValueError):
            index_shell([(0, 0, 0, np.nan)], np.zeros(3))

    def test_mist_field_reuses_lattice_and_respects_cutout(self):
        terrain = np.ones((4, 4), dtype=np.float32)
        baseline, origin = stack_sky(terrain, (0, 0), (1., 1.))
        transparent, transparent_origin = stack_sky(terrain, (0, 0), (1., 1.), [(1, 3, 1, 1.)])
        canopy, canopy_origin = stack_sky(terrain, (0, 0), (1., 1.), [(1, 3, 1, .3)])
        np.testing.assert_array_equal(transparent, baseline)
        self.assertEqual(origin, transparent_origin)
        self.assertEqual(origin, canopy_origin)
        self.assertEqual(canopy.shape, baseline.shape)
        self.assertTrue(np.all(canopy <= baseline))
        self.assertGreater(np.count_nonzero(canopy != baseline), 0)
