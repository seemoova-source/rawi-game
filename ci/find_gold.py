"""Find a gold UI button in a game screenshot and print 'x y' of the one to tap.

usage: find_gold.py <png> <open|open-left|badge|idea|send>

open  -> the "افتح" pill of the first playable book card (rightmost)
open-left -> the "افتح" pill of the last visible book card (leftmost)
badge -> the "ابدأ" pill on the first chapter card (top, right side)
idea  -> the "اقترح فكرة" pill in the shelf top bar (far left, above the cards)
send  -> the "ابعت الفكرة" pill in the idea form (right of the two buttons)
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


def filled(b):
    """A solid gold button, not just a gold border ring (a focused input's outline)."""
    box = max(1, (b['x1'] - b['x0']) * (b['y1'] - b['y0']))
    return b['area'] >= 0.45 * box


def pill(b, w, min_area, max_area, min_frac, max_frac):
    """A gold pill: wide relative to its height, and not spanning the whole row."""
    if not (min_area <= b['area'] <= max_area):
        return False
    if b['bh'] <= 0:
        return False
    ratio = b['bw'] / b['bh']
    frac = b['bw'] / float(w)
    return 1.3 <= ratio <= 8.0 and min_frac <= frac <= max_frac


def main():
    path, mode = sys.argv[1], sys.argv[2]
    bs, w, h = blobs(path)
    if mode in ('open', 'open-left'):
        cand = [b for b in bs if pill(b, w, 500, 40000, 0.05, 0.22) and b['cy'] > 0.2 * h]
        cand.sort(key=lambda b: -b['cx'] if mode == 'open' else b['cx'])
        if not cand:
            print('ERR no open button', file=sys.stderr)
            sys.exit(2)
        print(cand[0]['cx'], cand[0]['cy'])
    elif mode == 'idea':
        cand = [b for b in bs if pill(b, w, 1200, 60000, 0.02, 0.35) and filled(b)
                and b['cy'] < 0.18 * h and b['cx'] < 0.45 * w]
        cand.sort(key=lambda b: b['cx'])
        if not cand:
            print('ERR no idea button', file=sys.stderr)
            sys.exit(4)
        print(cand[0]['cx'], cand[0]['cy'])
    elif mode == 'send':
        cand = [b for b in bs if pill(b, w, 1500, 60000, 0.03, 0.40) and filled(b)
                and b['cy'] > 0.45 * h and b['cx'] > 0.5 * w]
        cand.sort(key=lambda b: -b['cx'])
        if not cand:
            print('ERR no send button', file=sys.stderr)
            sys.exit(5)
        print(cand[0]['cx'], cand[0]['cy'])
    else:
        cand = [b for b in bs
                if pill(b, w, 200, 9000, 0.015, 0.09)
                and b['cx'] > w * 0.45 and 0.25 * h < b['cy'] < 0.85 * h]
        cand.sort(key=lambda b: (b['cy'], -b['cx']))
        if not cand:
            print('ERR no badge', file=sys.stderr)
            sys.exit(3)
        print(cand[0]['cx'], cand[0]['cy'])


if __name__ == '__main__':
    main()
