import sys
from collections import Counter

def main():
    path = sys.argv[1] if len(sys.argv) > 1 else "rom/build/fbemu.raw"
    data = open(path, "rb").read()
    px = data[11:]
    w, h = 256, 240
    if len(px) != w * h * 4:
        print("unexpected pixel bytes:", len(px))
        return
    colors = Counter()
    grid = []
    for y in range(h):
        row = []
        for x in range(w):
            i = (y * w + x) * 4
            r, g, b = px[i + 1], px[i + 2], px[i + 3]
            colors[(r, g, b)] += 1
            row.append((r, g, b))
        grid.append(row)
    print("Color histogram:")
    for c, n in colors.most_common():
        print("   %s : %d" % (c, n))
    print("\nPer-row non-black count (rows 0..24):")
    for y in range(25):
        nb = sum(1 for x in range(w) if grid[y][x] != (0, 0, 0))
        print("   row %2d: %d" % (y, nb))
    print("\n8x8 block map (X=has non-black, .=black):")
    for by in range(0, h, 8):
        line = ""
        for bx in range(0, w, 8):
            nb = sum(1 for y in range(by, min(by + 8, h))
                     for x in range(bx, min(bx + 8, w)) if grid[y][x] != (0, 0, 0))
            line += "X" if nb > 0 else "."
        print("   " + line)

if __name__ == "__main__":
    main()
