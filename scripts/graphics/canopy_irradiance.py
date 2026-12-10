"""Bake sky transmission from exposed half-cell faces of imported leaves."""

import numpy as np


def exposed_faces(records, offset):
    scale = np.array([1., 2., 1.])
    cells = {(x, y, z): clear for x, y, z, clear in records}
    if len(cells) != len(records) or any(not 0. <= value <= 1. for value in cells.values()):
        raise ValueError("Invalid leaf coverage")
    for cell, clear in cells.items():
        low = np.asarray(cell) / scale + offset
        high = (np.asarray(cell) + 1) / scale + offset
        for axis in range(3):
            for side in (-1, 1):
                neighbor = list(cell)
                neighbor[axis] += side
                if tuple(neighbor) not in cells:
                    yield (axis, high[axis] if side > 0 else low[axis], low, high, clear)


def shell_transmission(origins, directions, faces):
    transmission = np.ones(len(origins))
    for axis, plane, low, high, clear in faces:
        denominator = directions[:, axis]
        crossing = np.divide(plane - origins[:, axis], denominator,
                             out=np.zeros(len(origins)), where=np.abs(denominator) > 1e-10)
        inside = crossing > 1e-6
        for side_axis in range(3):
            if side_axis != axis:
                intersection = origins[:, side_axis] + crossing * directions[:, side_axis]
                inside &= (intersection >= low[side_axis]) & (intersection < high[side_axis])
        transmission[inside] *= clear
    return transmission


def diffuse_ratio(scene, origins, normals, directions, sky, faces):
    result = np.ones((len(origins), 3))
    stride = len(directions)
    for first in range(0, len(origins), 128):
        batch = origins[first:first+128]
        count = len(batch)
        ray_start = np.repeat(batch, stride, axis=0)
        ray_direction = np.tile(directions, (count, 1))
        hit, _ = scene.trace(ray_start, ray_direction)
        weight = np.maximum(normals[first:first+count] @ directions.T, 0.) * (hit < 0).reshape(count, stride)
        transmission = shell_transmission(ray_start, ray_direction, faces).reshape(count, stride)
        open_terrain = weight @ sky
        transmitted = (weight * transmission) @ sky
        result[first:first+count] = np.divide(transmitted, open_terrain,
                                             out=np.ones_like(transmitted), where=open_terrain > 1e-9)
    return np.clip(result, 0., 1.)
