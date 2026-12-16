"""Bake local creases into the articulated hero's existing palette coordinate.

Each direction supplies two depth maps. A point down in a cuff, under a
pauldron or between overlapping locks sees less of the sky than the outer
surface. Bake per part so nothing on a moving joint leaves a stationary
shadow behind. One unit is one pixel at the original drawing scale.
"""
import numpy as np


def coverage(points, faces, direction):
    axis = np.array(direction, dtype=np.float64)
    axis /= np.linalg.norm(axis)
    side = np.cross(axis, (0, 0, 1) if abs(axis[2]) < .95 else (1, 0, 0))
    side /= np.linalg.norm(side)
    view = points @ np.array([side * 3, np.cross(side, axis) * 3, axis]).T
    # Two depth extrema at 3 samples per pixel, before projection into
    # the live atlas. Tiny faces that miss the grid still cast at vertices.
    xy = view[:, :2]
    xy -= np.floor(xy.min(axis=0))
    pixel = np.rint(xy).astype(int)
    width, height = pixel.max(axis=0) + 1
    index = pixel[:, 0] + width * pixel[:, 1]
    near = np.full(width * height, -np.inf)
    far = -near
    np.maximum.at(near, index, view[:, 2])
    np.minimum.at(far, index, view[:, 2])
    tris = view[faces]
    a, b, c = tris.transpose(1, 0, 2)
    u, v = b - a, c - a
    det = u[:, 0] * v[:, 1] - v[:, 0] * u[:, 1]
    low = np.ceil(tris[:, :, :2].min(axis=1)).astype(int)
    spans = np.floor(tris[:, :, :2].max(axis=1)).astype(int) + 1 - low
    size = np.where(abs(det) > 1e-8, spans[:, 0] * spans[:, 1], 0)
    tri = np.repeat(np.arange(len(tris)), size)
    i = np.arange(len(tri)) - (np.cumsum(size) - size)[tri]
    x = low[tri, 0] + i % spans[tri, 0]
    y = low[tri, 1] + i // spans[tri, 0]
    dx = x - a[tri, 0]
    dy = y - a[tri, 1]
    s = (dx * v[tri, 1] - dy * v[tri, 0]) / det[tri]
    t = (dy * u[tri, 0] - dx * u[tri, 1]) / det[tri]
    visible = (s >= -1e-7) & (t >= -1e-7) & (s + t <= 1.0000001)
    where = (x + y * width)[visible]
    depth = (a[tri, 2] + s * u[tri, 2] + t * v[tri, 2])[visible]
    np.maximum.at(near, where, depth)
    np.minimum.at(far, where, depth)
    # Test the closer of the two outer skins. No assumptions about winding
    # on mirrored sleeves and other deliberately two-sided pieces.
    gap = np.minimum(near[index] - view[:, 2], view[:, 2] - far[index])
    return np.clip((gap - .42) * .85, 0, 1)


def paint(name, data, indices):
    # The high bit of the material selects the character's palette treatment.
    if not name.startswith(('chest', 'helm', 'shoulder', 'skirt', 'cape', 'shin',
                            'knee', 'boot', 'weapon')) and name not in (
            'arm','bracer','fist','thigh','tunic','hem','wool','band','traveler',
            'trousers','shoe','leather','breeches','forearm','rolled','sleeve','hand','worn'):
        return
    data[:, 3] += 128
    # Reserve motion group 3 for the cloth below the belt. The same
    # coordinates drive the embroidered edge and its backing.
    if name.startswith('skirt') or name == 'hem':
        data[:, 3] += 3 * 16
    # Fixed palette embroidery, glints and blade facets keep their exact ink.
    if name.startswith(('cape','weapon')) or name in ('wool','worn'):
        return
    lit = data[:, 4] < 10
    if not lit.any():
        return
    axes = [(1,y,z) for y in (-1,0,1) for z in (-1,0,1)] + [(0,1,z) for z in (-1,0,1)] + [(0,0,1)]
    amount = sum(coverage(data[:, :3], indices.reshape(-1,3), axis) for axis in axes)
    # Quantize the wash before serialization so the bake is deterministic.
    # A full recess is just over one shade below the cloth around it.
    shade = np.rint(np.clip((amount - 1.) / 10., 0, 1) * 10.) / 8.
    data[lit, 4] -= shade[lit]
