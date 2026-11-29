#!/usr/bin/env python3
"""Compare two ASCII STL files by geometry, not bytes.

Different OpenSCAD builds can print the same mesh with slightly different
float formatting, so CI compares what matters instead: facet count, bounding
box and enclosed volume. Exits 1 if they differ beyond a small tolerance.

Usage: compare_stl.py COMMITTED.stl RENDERED.stl
"""

import sys

BBOX_TOL_MM = 1e-3
VOLUME_TOL_REL = 1e-5


def measure(path):
    facets, volume = 0, 0.0
    lo, hi = [float("inf")] * 3, [float("-inf")] * 3
    verts = []
    with open(path) as f:
        for line in f:
            parts = line.split()
            if not parts or parts[0] != "vertex":
                continue
            v = tuple(float(p) for p in parts[1:4])
            for i in range(3):
                lo[i], hi[i] = min(lo[i], v[i]), max(hi[i], v[i])
            verts.append(v)
            if len(verts) == 3:
                (ax, ay, az), (bx, by, bz), (cx, cy, cz) = verts
                volume += (ax * (by * cz - bz * cy)
                           - ay * (bx * cz - bz * cx)
                           + az * (bx * cy - by * cx)) / 6.0
                facets += 1
                verts = []
    if facets == 0:
        sys.exit(f"{path}: no facets (not an ASCII STL?)")
    return facets, lo, hi, abs(volume)


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    a_path, b_path = sys.argv[1:]
    fa, loa, hia, va = measure(a_path)
    fb, lob, hib, vb = measure(b_path)
    problems = []
    if fa != fb:
        problems.append(f"facets {fa} vs {fb}")
    for name, x, y in (("min", loa, lob), ("max", hia, hib)):
        if any(abs(p - q) > BBOX_TOL_MM for p, q in zip(x, y)):
            problems.append(f"bbox {name} {x} vs {y}")
    if abs(va - vb) > VOLUME_TOL_REL * max(va, vb):
        problems.append(f"volume {va:.4f} vs {vb:.4f} mm^3")
    if problems:
        print(f"MISMATCH {a_path}: " + "; ".join(problems))
        sys.exit(1)
    print(f"ok {a_path}: {fa} facets, volume {va:.2f} mm^3")


if __name__ == "__main__":
    main()
