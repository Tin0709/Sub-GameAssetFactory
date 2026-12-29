"""Measure high-frequency luminance residuals in the Godot corn_motion replay.

Pass one or more review directories captured with frozen_clouds and still_leaf
at 1280x720. Compare matching camera paths only. A single homography describes
the nominal canopy plane, so some residual is parallax or disocclusion.
"""
import argparse
import json
from pathlib import Path

import cv2
import numpy as np


def measure(directory: Path):
    frames = json.loads((directory / "corn_motion.json").read_text())
    for distance in (38, 58, 72, 112, 170):
        path = directory / f"pass{distance}.png"
        rgb = cv2.imread(str(path))
        batch = [(i, q) for d, i, q in frames if d == distance]
        if rgb is None or rgb.shape != (5120, 256, 3) or [i for i, _ in batch] != list(range(32)):
            raise ValueError(f"Incomplete camera pass at {path}")
        gray = cv2.cvtColor(rgb, cv2.COLOR_BGR2GRAY).reshape(32, 160, 256).astype(np.float32)
        # Godot screen coordinates refer to pixel edges. OpenCV uses centres.
        points = [np.float32(q) - .5 for _, q in batch]

        def align(j, i):
            transform = cv2.getPerspectiveTransform(points[j], points[i])
            return cv2.warpPerspective(gray[j], transform, (256, 160), flags=cv2.INTER_CUBIC)

        errors = []
        for i in range(1, 31):
            delta = gray[i] - .5 * (align(i - 1, i) + align(i + 1, i))
            errors.append(np.abs(delta[8:-8, 10:-10]))
        err = np.array(errors)
        print(directory.name, distance, f"{err.mean():.3f}", f"{np.percentile(err, 95):.3f}",
              f"{100 * (err > 10).mean():.3f}", f"{gray.std():.3f}", f"{gray.mean():.3f}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directories", type=Path, nargs="+")
    print("capture distance_m mean_abs p95_abs above10_pct contrast mean_luma")
    for directory in parser.parse_args().directories:
        measure(directory)
