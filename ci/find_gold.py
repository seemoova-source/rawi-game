"""Find a gold UI button in a game screenshot and print 'x y' of the one to tap.

usage: find_gold.py <png> <open|badge>

open  -> the "افتح" pill of the first playable book card (rightmost)
badge -> the "ابدأ" pill on the first chapter card (top, right side)
"""
import sys
from PIL import Image


def blobs(path, step=2, min_area=200):
    im = Image.open(path).convert('RGB')
    w, h = im.size
    px = im.load()
    pts = []
    for y in range(0, h, step):
        for x in range(0, w, step):
            r, g, b = px[x, y]
            if r > 165 and g > 130 and b < 195 and r >= g > b and (r - b) > 45:
                pts.append((x, y))
    ptset = set(pts)
    seen = set()
    out = []
    for p in pts:
        if p in seen:
            continue
        stack = [p]
        seen.add(p)
        comp = []
        while stack:
            cx, cy = stack.pop()
            comp.append((cx, cy))
            for dx in (-step, 0, step):
                for dy in (-step, 0, step):
                    q = (cx + dx, cy + dy)
                    if q in ptset and q not in seen:
                        seen.add(q)
                        stack.append(q)
        area = len(comp) * step * step
        if area < min_area:
            continue
        xs = [c[0] for c in comp]
        ys = [c[1] for c in comp]
        bw = max(xs) - min(xs)
        bh = max(ys) - min(ys)
        out.append({'area': area, 'cx': sum(xs) // len(xs), 'cy': sum(ys) // len(ys),
                    'x0': min(xs), 'x1': max(xs), 'y0': min(ys), 'y1': max(ys),
                    'bw': bw, 'bh': bh})
    return out, w, h


def pill(b, min_area, max_area):
    if not (min_area <= b['area'] <= max_area):
        return False
    if b['bh'] <= 0:
        return False
    ratio = b['bw'] / b['bh']
    return 1.5 <= ratio <= 8.0


def main():
    path, mode = sys.argv[1], sys.argv[2]
    bs, w, h = blobs(path)
    if mode == 'open':
        cand = [b for b in bs if pill(b, 500, 9000)]
        cand.sort(key=lambda b: -b['cx'])
        if not cand:
            print('ERR no open button', file=sys.stderr)
            sys.exit(2)
        print(cand[0]['cx'], cand[0]['cy'])
    else:
        cand = [b for b in bs if pill(b, 250, 5000) and b['cx'] > w * 0.4]
        cand.sort(key=lambda b: (b['cy'], -b['cx']))
        if not cand:
            print('ERR no badge', file=sys.stderr)
            sys.exit(3)
        print(cand[0]['cx'], cand[0]['cy'])


if __name__ == '__main__':
    main()
