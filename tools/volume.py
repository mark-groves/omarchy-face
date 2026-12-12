"""Bake the CC0 MakeHuman head into a lossless signed distance field.

Use the OBJ linked from README.md. This tool runs offline.
The shader reads 8 x 8 RGB tiles, each 192 x 256 samples at 80 samples/unit.
"""
import hashlib
from pathlib import Path
import sys

import igl
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter


def head(path):
    data = path.read_bytes()
    if hashlib.sha256(data).hexdigest() != "8e761e6624b8f54536409135d1636da63b32486a90d4897f84e121d144f6fb4c":
        raise ValueError("expected the MakeHuman hm08 base.obj")
    group = ""
    vertices, faces = [], []
    for line in data.decode().splitlines():
        if line.startswith("v "):
            vertices.append([float(x) for x in line.split()[1:4]])
        elif line.startswith("g "):
            group = line.split()[1]
        elif line.startswith("f ") and group == "body":
            a, b, c, d = [int(x.split("/")[0]) - 1 for x in line.split()[1:]]
            faces.extend(((a, b, c), (a, c, d)))
    v = np.array(vertices) - [0, 7.30, 0.60]
    f = np.array(faces)
    f = f[v[f, 1].max(axis=1) > -1.83]
    indices, triangles = np.unique(f, return_inverse=True)
    return igl.loop(v[indices], triangles.reshape(-1, 3), 2)


def bake(v, f):
    z, y, x = np.mgrid[-96:96, -128:128, -96:96].astype(np.float32)
    points = (np.stack((x, -y, z), axis=-1).reshape(-1, 3) + [0.5, -0.5, 0.5]) / 80
    distance, *_ = igl.signed_distance(points, v, f, igl.SIGNED_DISTANCE_TYPE_PSEUDONORMAL)
    field = distance.reshape(z.shape)
    # Fill the eye openings with smooth, untextured globes.
    eye = ((np.abs(x + 0.5) - 24.62)**2 + (y + 0.5 - 1.27)**2 + (z + 0.5 - 51.63)**2)**0.5
    field = gaussian_filter(np.minimum(field, eye / 80 - 0.15), 1.25)
    packed = np.clip(np.rint((field + 0.1) * 600), 0, 255).astype(np.uint8)
    # Keep three consecutive z slices in one RGB texel. Qt uploads a
    # grayscale image as RGBA too. This cuts texture memory by two thirds.
    atlas = packed.reshape(8, 8, 3, 256, 192).transpose(0, 3, 1, 4, 2)
    Image.fromarray(atlas.reshape(2048, 1536, 3)).save("volume.png", compress_level=9)


if __name__ == "__main__":
    bake(*head(Path(sys.argv[1])))
