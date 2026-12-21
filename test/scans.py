# Writes KITTI-style .bin scans of a box-shaped room, seen from a sensor that moves forward 0.5 m per scan
import sys, pathlib
import numpy as np
out = pathlib.Path(sys.argv[1]); out.mkdir(parents=True, exist_ok=True)
rng = np.random.default_rng(0)
def room(n=60000):
    # walls of a 40 x 20 x 4 m room, plus some pillars so that the scans are not featureless
    p = rng.uniform([-20, -10, 0], [20, 10, 4], (n, 3))
    face = rng.integers(0, 6, n)
    p[face == 0, 0] = -20; p[face == 1, 0] = 20; p[face == 2, 1] = -10; p[face == 3, 1] = 10
    p[face == 4, 2] = 0; p[face == 5, 2] = 4
    pillars = []
    for x, y in [(-12, 4), (-5, -6), (3, 5), (9, -3), (15, 6)]:
        a = rng.uniform(0, 2 * np.pi, 4000); z = rng.uniform(0, 4, 4000)
        pillars.append(np.c_[x + 0.5 * np.cos(a), y + 0.5 * np.sin(a), z])
    return np.vstack([p, *pillars])
world = room()
for i in range(20):
    scan = world - [i * 0.5 - 5, 0, 1.5]
    scan = scan[np.linalg.norm(scan, axis=1) < 30]
    np.c_[scan, np.ones(len(scan))].astype(np.float32).tofile(out / f"{i:06d}.bin")
print(f"{i + 1} scans in {out}")
