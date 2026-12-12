"""Find the gold UI buttons in a game screenshot and print 'x y' of the one to tap.

usage: find_gold.py <png> <open|badge>

open  -> the "افتح" button of the rightmost playable book card
badge -> the "ابدأ" badge of chapter 1 on the chapters screen
"""
import sys
from PIL import Image


def blobs(path, step=2, min_area=120):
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
        if len(comp) * step * step < min_area:
            continue
        xs = [c[0] for c in comp]
        ys = [c[1] for c in comp]
        out.append({'n': len(comp) * step * step, 'cx': sum(xs) // len(xs), 'cy': sum(ys) // len(ys),
                    'x0': min(xs), 'x1': max(xs), 'y0': min(ys), 'y1': max(ys)})
    return out, w, h


def main():
    path, mode = sys.argv[1], sys.argv[2]
    bs, w, h = blobs(path)
    if mode == 'open':
        cand = [b for b in bs if b['cy'] > h * 0.45 and b['n'] > 400]
        cand.sort(key=lambda b: -b['cx'])
        if not cand:
            print('ERR no open button', file=sys.stderr)
            sys.exit(2)
        print(cand[0]['cx'], cand[0]['cy'])
    else:
        cand = [b for b in bs if 150 < b['n'] < 4000 and b['cx'] > w * 0.5]
        cand.sort(key=lambda b: (b['cy'], -b['cx']))
        if not cand:
            print('ERR no badge', file=sys.stderr)
            sys.exit(3)
        print(cand[0]['cx'], cand[0]['cy'])


if __name__ == '__main__':
    main()
