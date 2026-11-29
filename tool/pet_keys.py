"""Slice a keyframe sheet into 1024² frames aligned with a level's pose.

Usage (from the repo root):
    python3 -I tool/pet_keys.py <stage> <NN> [keys|acts|idle]
    e.g. python3 -I tool/pet_keys.py baby 01
         python3 -I tool/pet_keys.py baby 02 acts

Input:  design/goal/Cut/pet/gen2/<stage>/lv<NN>_keys.png   (4x4 grid: shared poses)
        design/goal/Cut/pet/gen2/<stage>/lv<NN>_acts.png   (3x3 grid: this level's
                                                            idle + 4 own actions)
        design/goal/Cut/pet/gen2/<stage>/lv<NN>_idle.png   (2x3 grid: 10s idle beats)
        design/goal/Cut/pet/gen2/<stage>/lv<NN>.png        (standard pose)
Output: design/goal/Cut/pet/anim/<stage>/lv<NN>/keys/k01.png … k16.png  (keys)
                                                    a01.png … a09.png  (acts)
                                                    i01.png … i06.png  (idle)

Each cell is cleaned and placed so the pet keeps the size and ground line of
the standard pose (the video's first/last frame); otherwise Kling would zoom
between keyframes. Detached marks (manga motion lines, sweat drops, the food
orb, which the app draws in code) are removed by keeping only the connected
ink/flame blobs that are large enough.
"""

import os
import sys
from collections import deque

import numpy as np
from PIL import Image, ImageFilter

GEN = 'design/goal/Cut/pet/gen2'
OUT = 'design/goal/Cut/pet/anim'
SIZE = 1024
GROUND = 0.80          # pose bottom sits at 80% of the frame height
INK = 235              # min channel below this = drawn pixel


def blobs(mask):
    """8-connected components, largest first (boolean masks)."""
    h, w = mask.shape
    seen = np.zeros_like(mask)
    out = []
    for y, x in zip(*np.nonzero(mask)):
        if seen[y, x]:
            continue
        pts = []
        q = deque([(y, x)])
        seen[y, x] = True
        while q:
            cy, cx = q.popleft()
            pts.append((cy, cx))
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    ny, nx = cy + dy, cx + dx
                    if 0 <= ny < h and 0 <= nx < w and mask[ny, nx] and not seen[ny, nx]:
                        seen[ny, nx] = True
                        q.append((ny, nx))
        m = np.zeros_like(mask)
        ys, xs = zip(*pts)
        m[list(ys), list(xs)] = True
        out.append(m)
    out.sort(key=lambda m: m.sum(), reverse=True)
    return out


def clean(cell):
    """Keep the pet: blobs (after a small dilation that joins fur wisps; 3px so motion marks next to the body stay separate) whose
    area is at least 6% of the largest one."""
    drawn = cell.min(axis=2) < INK
    joined = np.asarray(
        Image.fromarray((drawn * 255).astype('uint8')).filter(ImageFilter.MaxFilter(3))
    ) > 0
    parts = blobs(joined)
    keep = np.zeros_like(drawn)
    for p in parts:
        if p.sum() >= 0.06 * parts[0].sum():
            keep |= p
    out = cell.copy()
    out[~keep] = 255
    out[out.min(axis=2) >= 246] = 255
    return out


def bbox(a):
    ys, xs = np.nonzero(a.min(axis=2) < INK)
    return xs.min(), xs.max(), ys.min(), ys.max()


def ink_area(a):
    return int((a.min(axis=2) < INK).sum())


# sheet kind -> (rows, cols, output prefix)
SHEETS = {'keys': (4, 4, 'k'), 'acts': (3, 3, 'a'), 'idle': (2, 3, 'i')}


def main(stage, nn, kind='keys'):
    rows, cols, prefix = SHEETS[kind]
    sheet = np.asarray(Image.open(f'{GEN}/{stage}/lv{nn}_{kind}.png').convert('RGB')).copy()
    pose = np.asarray(Image.open(f'{GEN}/{stage}/lv{nn}.png').convert('RGB'))
    ch, cw = sheet.shape[0] // rows, sheet.shape[1] // cols
    cells = [
        clean(sheet[r * ch:(r + 1) * ch, c * cw:(c + 1) * cw])
        for r in range(rows)
        for c in range(cols)
    ]

    # One scale for the whole sheet: the first cell matches the pose's ink
    # area. Matching width instead overshoots whenever the sheet draws the
    # tail flame closer to the body (奶狐 Lv.10 came out 57% bigger).
    pose_area = ink_area(pose)
    scale = (pose_area / ink_area(cells[0])) ** 0.5

    # Idle sheets are small pose changes of the same body, so every cell is
    # scaled to the pose's ink area: Codex tends to draw the second pose
    # bigger, and the video would visibly grow and shrink between poses.

    dst = f'{OUT}/{stage}/lv{nn}/keys'
    os.makedirs(dst, exist_ok=True)
    for i, cell in enumerate(cells, 1):
        k = (pose_area / ink_area(cell)) ** 0.5 if kind == 'idle' else scale
        x0, x1, y0, y1 = bbox(cell)
        img = Image.fromarray(cell).crop((x0, y0, x1 + 1, y1 + 1))
        img = img.resize((round(img.width * k), round(img.height * k)), Image.LANCZOS)
        frame = Image.new('RGB', (SIZE, SIZE), 'white')
        frame.paste(img, (round(SIZE / 2 - img.width / 2), round(SIZE * GROUND - img.height)))
        frame.save(f'{dst}/{prefix}{i:02d}.png')
    print(f'{stage} lv{nn} {kind}: scale {scale:.2f} -> {dst}')


if __name__ == '__main__':
    main(*sys.argv[1:4])
