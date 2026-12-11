"""Check the sunlight atlas against a layout with a traversable air gap."""

from hashlib import sha256
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

import numpy as np


SCRIPT = Path(__file__).resolve().parents[1] / "bake_terrain_mist_sunlight.py"


class TerrainMistSunlightTest(unittest.TestCase):
    def test_low_sun_can_reach_air_under_an_elevated_slab(self):
        # Two levels of the same columns are occupied. The space between the
        # floor and the bridge is open to shallow rays arriving from the west.
        layout = {
            "offset": [-6, -2, -6],
            "palette": [
                {"category": "terrain", "height": 1, "base_y_offset": 0},
                {"category": "terrain", "height": .5, "base_y_offset": .5},
            ],
            "cells": [[x, -1, z, 0] for x in range(12) for z in range(12)]
            + [[x, 3, z, 1] for x in range(3, 8) for z in range(3, 9)],
        }
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            runtime = root / "runtime.json"
            canopy = root / "canopy.json"
            track = root / "directions.json"
            output = root / "sun"
            payload = json.dumps(layout).encode()
            runtime.write_bytes(payload)
            digest = sha256(payload).hexdigest()
            canopy.write_text(json.dumps({
                "source_runtime_sha256": digest,
                "cutout_canopy": {"source_signature": "f" * 64, "cells": [[11, 9, 11, .35]]},
            }), encoding="utf-8")
            track.write_text(json.dumps({
                "layout_sha256": digest,
                "samples": [
                    {"hour": 7, "incoming": [-.96, .28, 0]},
                    {"hour": 16.5, "incoming": [0., 1., 0.]},
                ],
            }), encoding="utf-8")
            result = subprocess.run(
                [sys.executable, str(SCRIPT), str(runtime), str(canopy), str(track), str(output)],
                capture_output=True, text=True,
            )
            self.assertEqual(result.returncode, 0, result.stderr)
            meta = json.loads(output.with_suffix(".json").read_bytes())
            volume = np.fromfile(output.with_suffix(".r8"), dtype=np.uint8).reshape(meta["dimensions"][::-1])

        def sample(position, tile):
            x, y, z = np.rint((np.array(position) - meta["origin"]) / meta["step"]).astype(int)
            np.testing.assert_allclose(
                np.array(meta["origin"]) + np.array([x, y, z]) * meta["step"], position
            )
            self.assertTrue(all(0 <= index < size for index, size in zip((x, y, z), meta["size"])))
            return volume[z, y, x + tile * meta["size"][0]]

        point = (3.5 - 6, 2.25 - 2, 4.75 - 6)
        self.assertGreater(sample(point, 0), 0, "low sun reaches the bridge opening")
        self.assertEqual(sample(point, 1), 0, "the same slab still blocks overhead light")


if __name__ == "__main__":
    unittest.main()
