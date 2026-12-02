"""Writes the 32x32 demo park used for the rung 5b video to stdout."""
W = H = 32
grid = [["."] * W for _ in range(H)]
for k in (4, 11, 18, 25):
    for i in range(3, 29):
        grid[k][i] = "#"
        grid[i][k] = "#"
for i in range(25, 32):
    grid[i][15] = "#"
for i in range(11, 26):
    grid[25][i] = "#"
grid[31][15] = "*"
rides = [(7, 3), (14, 5), (21, 3), (3, 8), (26, 14), (8, 19), (19, 21), (12, 15)]
for i, (x, y) in enumerate(rides):
    grid[y][x] = chr(ord("A") + i)
records = [
    (8, 6, 4, [(20, 30, 0, 1), (-40, 20, 7, 3), (-60, 30, 2, 0)]),
    (4, 12, 8, [(35, 17, 8, 3), (-53, 33, 1, 1)]),
    (16, 4, 2, [(28, 15, 2, 3), (43, 35, 2, 3), (24, 26, 2, 1)]),
    (2, 20, 12, [(23, 37, 0, 1), (-10, 29, 5, 0), (-50, 20, 5, 1), (-37, 35, 8, 3), (-56, 24, 10, 3)]),
    (6, 9, 5, [(20, 25, 5, 3), (-45, 21, 0, 2), (-28, 26, 1, 3), (-11, 33, 1, 2)]),
    (12, 3, 1, [(45, 37, 4, 3), (-24, 36, 4, 3), (-54, 24, 9, 2)]),
    (3, 15, 10, [(27, 18, 7, 3), (1, 30, 4, 0), (-42, 18, 5, 2), (1, 37, 2, 0), (-34, 31, 5, 1)]),
    (1, 1, 100, [(30, 30, 0, 1), (-60, 60, 0, 0)]),
]
out = [f"{W} {H}"] + ["".join(r) for r in grid] + [str(len(records))]
for cap, dur, price, segs in records:
    out.append(f"{cap} {dur} {price} {len(segs)}")
    out += [" ".join(map(str, s)) for s in segs]
out.append("2000 20261203")
print("\n".join(out))
