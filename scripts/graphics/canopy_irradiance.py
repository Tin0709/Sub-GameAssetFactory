"""Bake sky transmission from exposed half-cell faces of imported leaves."""

from collections import defaultdict
from typing import NamedTuple

import numpy as np


GRID_SCALE = np.array([1., 2., 1.])
TANGENT_AXES = ((1, 2), (0, 2), (0, 1))


class LeafPlane(NamedTuple):
    axis: int
    depth: float
    tangent: tuple[int, int]
    first: np.ndarray
    low: np.ndarray
    high: np.ndarray
    stride: int
    keys: np.ndarray
    clear: np.ndarray


def index_shell(records, offset):
    cells = {(x, y, z): clear for x, y, z, clear in records}
    if len(cells) != len(records) or any(not 0. <= value <= 1. for value in cells.values()):
        raise ValueError("Invalid leaf coverage")

    grouped = defaultdict(list)
    for cell, clear in cells.items():
        for axis, tangent in enumerate(TANGENT_AXES):
            for side in (-1, 1):
                neighbor = list(cell)
                neighbor[axis] += side
                if tuple(neighbor) not in cells:
                    plane = cell[axis] + int(side > 0)
                    grouped[(axis, plane, tangent)].append((cell[tangent[0]], cell[tangent[1]], clear))

    planes = []
    for (axis, depth, tangent), faces in grouped.items():
        tiles = np.asarray([row[:2] for row in faces], dtype=np.int64)
        first = tiles.min(axis=0)
        extent = tiles.max(axis=0) - first + 1
        relative = tiles - first
        keys = relative[:, 0] * extent[1] + relative[:, 1]
        order = np.argsort(keys)
        clear = np.asarray([row[2] for row in faces])
        scale = GRID_SCALE[list(tangent)]
        base = offset[list(tangent)]
        planes.append(LeafPlane(axis, depth / GRID_SCALE[axis] + offset[axis], tangent,
                                first, first / scale + base, (first + extent) / scale + base,
                                int(extent[1]), keys[order], clear[order]))
    return planes


def _half_open_cell(points, offset, scale):
    cell = np.floor((points - offset) * scale).astype(np.int64)
    # Match world-space lower/upper comparisons at shared grid edges.
    cell -= points < cell / scale + offset
    cell += points >= (cell + 1) / scale + offset
    return cell


def shell_transmission(origins, directions, planes, offset):
    transmission = np.ones(len(origins))
    for plane in planes:
        denominator = directions[:, plane.axis]
        distance = np.divide(plane.depth - origins[:, plane.axis], denominator,
                             out=np.zeros(len(origins)), where=np.abs(denominator) > 1e-10)
        u, v = plane.tangent
        point_u = origins[:, u] + distance * directions[:, u]
        hits = np.flatnonzero((distance > 1e-6) & (point_u >= plane.low[0]) & (point_u < plane.high[0]))
        if not len(hits):
            continue
        point_v = origins[hits, v] + distance[hits] * directions[hits, v]
        bounded = (point_v >= plane.low[1]) & (point_v < plane.high[1])
        if not np.any(bounded):
            continue
        hits = hits[bounded]
        grid_u = _half_open_cell(point_u[hits], offset[u], GRID_SCALE[u]) - plane.first[0]
        grid_v = _half_open_cell(point_v[bounded], offset[v], GRID_SCALE[v]) - plane.first[1]
        keys = grid_u * plane.stride + grid_v
        rows = np.searchsorted(plane.keys, keys).clip(max=len(plane.keys) - 1)
        matched = plane.keys[rows] == keys
        transmission[hits[matched]] *= plane.clear[rows[matched]]
    return transmission


def diffuse_ratio(scene, origins, normals, directions, sky, planes):
    result = np.ones((len(origins), 3))
    stride = len(directions)
    for first in range(0, len(origins), 128):
        batch = origins[first:first+128]
        count = len(batch)
        cosine = np.maximum(normals[first:first+count] @ directions.T, 0.).reshape(-1)
        positive = np.flatnonzero(cosine > 0.)
        if not len(positive):
            continue
        ray_start = batch[positive // stride]
        ray_direction = directions[positive % stride]
        hit, _ = scene.trace(ray_start, ray_direction)
        visible = hit < 0
        cosine[positive[~visible]] = 0.
        transmission = np.ones(len(cosine))
        transmission[positive[visible]] = shell_transmission(
            ray_start[visible], ray_direction[visible], planes, scene.offset
        )
        weight = cosine.reshape(count, stride)
        open_terrain = weight @ sky
        transmitted = (weight * transmission.reshape(count, stride)) @ sky
        result[first:first+count] = np.divide(transmitted, open_terrain,
                                             out=np.ones_like(transmitted), where=open_terrain > 1e-9)
    return np.clip(result, 0., 1.)
