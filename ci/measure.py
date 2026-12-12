"""Report the bounding box of visible content in a screenshot.

usage: measure.py <png>
"""
import sys
from PIL import Image


def main():
    im = Image.open(sys.argv[1]).convert('RGB')
    w, h = im.size
    px = im.load()
    minx, maxx, miny, maxy = w, 0, h, 0
    for y in range(0, h, 4):
        for x in range(0, w, 4):
            r, g, b = px[x, y]
            if r + g + b > 40:
                minx = min(minx, x); maxx = max(maxx, x)
                miny = min(miny, y); maxy = max(maxy, y)
    if maxx <= minx:
        print(f'{sys.argv[1]}: blank')
        return
    print(f'{sys.argv[1]}: {w}x{h} content x {minx}..{maxx} y {miny}..{maxy} '
          f'width_frac {round((maxx - minx) / w, 3)} height_frac {round((maxy - miny) / h, 3)}')


if __name__ == '__main__':
    main()
