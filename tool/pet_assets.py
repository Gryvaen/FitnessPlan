"""Turn the generated Kaka (pet) art into app assets + rig data.

Usage (from the repo root):
    python3 -I tool/pet_assets.py

Input:  design/goal/Cut/pet/gen/      (AI-drawn art on a pure-white ground)
Output: assets/cultivation/pet/       (transparent PNGs, one canvas per stage)
        lib/ui/profile/pet/pet_rig_data.dart   (generated pivots / face spec)

Why the parts are rebuilt instead of used as-is
------------------------------------------------
Image models never edit a part pixel-exactly onto its reference, so stacking
the raw parts gives a fatter, misaligned silhouette. Every *visible* pixel is
therefore taken from the stage's ``ref.png``; the drawn parts are only
registered onto it and used to decide which layer owns each pixel, plus to
supply the pixels a layer hides behind another (tail root behind the body,
leg roots, ...). At rest the rebuilt layers reproduce ``ref.png`` exactly.

All layers of one stage share the same canvas (the stage's bounding box), so
the app stacks them with ``Positioned.fill`` and only needs rotation pivots.
"""

import json
import os
from collections import deque

import numpy as np
from PIL import Image, ImageFilter

SRC = 'design/goal/Cut/pet/gen'
DST = 'assets/cultivation/pet'
DART = 'lib/ui/profile/pet/pet_rig_data.dart'

SOURCE_SIZE = 1024
MAX_SIDE = 768
PAPER = np.array([245, 239, 229], dtype=np.float64)

# Back-to-front draw order per stage. `body` is the default owner of any ref
# pixel that no part claims.
STAGES = {
    'baby': ['tail', 'flame', 'body'],
    'child': ['tail', 'flame', 'body', 'ear_l', 'ear_r'],
    'teen': ['leg_bl', 'leg_br', 'tail', 'flame', 'body', 'leg_fl', 'leg_fr',
             'ear_l', 'ear_r'],
    'youth': ['leg_bl', 'leg_br', 'tail', 'flame', 'body', 'leg_fl', 'leg_fr',
              'ear_l', 'ear_r'],
    'adult': ['tail', 'flame', 'body', 'ear_l', 'ear_r'],
}

# Effect overlays painted on a stage's body canvas (registered like the body).
BODY_OVERLAYS = {
    'baby': ['body_stars'],
    'youth': ['chest_cloud'],
    'adult': ['ruff_gold'],
}

# Free-standing effect sprites: cropped to their content.
FX_SPRITES = {
    'baby': ['nest', 'bubble'],
    'child': ['fluff_onblack', 'grass', 'flowers', 'petal'],
    'teen': ['claw_mark', 'whirlwind', 'wind_line'],
    'youth': ['cloud_wisp', 'cloud_band'],
    'adult': ['halo', 'gold_feather', 'ink_pool'],
}

EGG_LAYERS = ['shell_bottom', 'shell_top', 'glow']


# ── image helpers ──────────────────────────────────────────────────────────

def load_rgb(path):
    im = Image.open(path).convert('RGBA')
    bg = Image.new('RGBA', im.size, (255, 255, 255, 255))
    bg.alpha_composite(im)
    return np.asarray(bg.convert('RGB')).astype(np.float64)


def ink_mask(rgb, thresh=240):
    return rgb.min(axis=2) < thresh


def paper_mask(rgb):
    """Warm paper-coloured areas (face mask, chest, paw pads)."""
    return np.abs(rgb - PAPER).max(axis=2) < 12


def morph(mask, size, op):
    im = Image.fromarray(mask.astype(np.uint8) * 255)
    f = ImageFilter.MaxFilter if op == 'dilate' else ImageFilter.MinFilter
    while size > 1:
        step = min(size, 9)
        if step % 2 == 0:
            step -= 1
        im = im.filter(f(step))
        size -= step - 1
    return np.asarray(im) > 127


def dilate(mask, size):
    return morph(mask, size, 'dilate')


def close(mask, size):
    return morph(morph(mask, size, 'dilate'), size, 'erode')


def shift(a, dx, dy):
    out = np.zeros_like(a)
    h, w = a.shape[:2]
    xs, xd = (0, dx) if dx >= 0 else (-dx, 0)
    ys, yd = (0, dy) if dy >= 0 else (-dy, 0)
    out[yd:h - ys if ys else h, xd:w - xs if xs else w] = \
        a[ys:h - yd if yd else h, xs:w - xd if xd else w]
    return out


def register(part_rgb, ref_rgb, radius=64):
    """Best integer translation of a drawn part onto the reference.

    Scores the mean colour error over the part *plus a white halo around it*,
    so the silhouette edge counts: sliding a tail into the (equally dark)
    body is penalised because the halo then lands on ink.
    """
    part_lum = part_rgb.min(axis=2)
    ref_lum = ref_rgb.min(axis=2)
    region = dilate(part_lum < 240, 17)

    def down(a, k):
        h, w = a.shape
        return a.reshape(h // k, k, w // k, k).mean(axis=(1, 3))

    def search(k, cx, cy, r):
        p, t, m = down(part_lum, k), down(ref_lum, k), down(region, k) > 0.2
        n = m.sum()
        best, bd = np.inf, (cx, cy)
        for dy in range(cy // k - r, cy // k + r + 1):
            for dx in range(cx // k - r, cx // k + r + 1):
                sp = shift(p, dx, dy)
                sm = shift(m, dx, dy)
                e = np.abs(sp - t)[sm].sum() / n + 0.02 * (abs(dx) + abs(dy)) * k
                if e < best:
                    best, bd = e, (dx * k, dy * k)
        return bd

    cx, cy = search(4, 0, 0, radius // 4)
    return search(1, cx, cy, 4)


def rgba_from_ink(rgb, opaque=None):
    """White ground → alpha. `opaque` pixels (paper areas) stay solid."""
    a = (255.0 - rgb.min(axis=2)) / 255.0
    a[a < 0.03] = 0.0
    if opaque is not None:
        a[opaque] = 1.0
    safe = np.where(a > 0, a, 1.0)[..., None]
    col = np.clip((rgb - 255.0 * (1.0 - a[..., None])) / safe, 0, 255)
    return np.dstack([col, a * 255.0])


def rgba_from_black(rgb):
    a = rgb.max(axis=2) / 255.0
    a[a < 0.03] = 0.0
    safe = np.where(a > 0, a, 1.0)[..., None]
    col = np.clip(rgb / safe, 0, 255)
    return np.dstack([col, a * 255.0])


def save_rgba(arr, path, scale=1.0):
    im = Image.fromarray(arr.round().astype(np.uint8), 'RGBA')
    if scale != 1.0:
        im = im.resize((round(im.width * scale), round(im.height * scale)),
                       Image.LANCZOS)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    im.save(path, optimize=True)


def bbox(mask, margin=0, size=SOURCE_SIZE):
    ys, xs = np.nonzero(mask)
    return (max(0, xs.min() - margin), max(0, ys.min() - margin),
            min(size, xs.max() + 1 + margin), min(size, ys.max() + 1 + margin))


def components(mask):
    """4-connected components of a (small) boolean mask, largest first."""
    seen = np.zeros_like(mask)
    out = []
    h, w = mask.shape
    for y, x in zip(*np.nonzero(mask)):
        if seen[y, x]:
            continue
        comp = []
        q = deque([(y, x)])
        seen[y, x] = True
        while q:
            cy, cx = q.popleft()
            comp.append((cy, cx))
            for ny, nx in ((cy + 1, cx), (cy - 1, cx), (cy, cx + 1), (cy, cx - 1)):
                if 0 <= ny < h and 0 <= nx < w and mask[ny, nx] and not seen[ny, nx]:
                    seen[ny, nx] = True
                    q.append((ny, nx))
        out.append(np.array(comp))
    out.sort(key=len, reverse=True)
    return out


def preview(stage_dir, layers, face, path):
    """Debug: rebuilt layers stacked on paper, plus detected face marks."""
    from PIL import ImageDraw
    base = None
    for n in layers:
        im = Image.open(f'{stage_dir}/{n}.png').convert('RGBA')
        if base is None:
            base = Image.new('RGBA', im.size, (245, 239, 229, 255))
        base.alpha_composite(im)
    d = ImageDraw.Draw(base)
    w, h = base.size
    if face:
        for m in face['eyes'] + ([face['mouth']] if 'mouth' in face else []):
            cx, cy, mw, mh = m['x'] * w, m['y'] * h, m['w'] * w, m['h'] * h
            d.rectangle([cx - mw / 2, cy - mh / 2, cx + mw / 2, cy + mh / 2],
                        outline=(0, 160, 255, 255), width=2)
    base.convert('RGB').save(path)


# ── stage rebuild ──────────────────────────────────────────────────────────

# Eye boxes measured on each ref.png (source pixels, x0, y0, x1, y1), viewer's
# left eye first. Eyes become their own layer so the app can close them (blink,
# sleep, happy arcs) by drawing over a paper patch; mouths stay in the body.
EYE_BOXES = {
    'baby': [(415, 807, 464, 826), (516, 807, 566, 826)],
    'child': [(433, 635, 462, 664), (507, 611, 536, 639)],
    'teen': [(340, 734, 381, 758), (410, 723, 445, 745)],
    'youth': [(315, 411, 368, 452), (396, 441, 429, 464)],
    'adult': [(340, 431, 384, 447), (440, 431, 483, 447)],
}


# Mouth boxes (source pixels): where the app draws an open mouth when eating
# or yawning. The drawn mouth itself stays baked into the body.
MOUTH_BOXES = {
    'baby': (483, 832, 498, 849),
    'child': (471, 648, 511, 688),
    'teen': (373, 762, 426, 778),
    'youth': (351, 458, 395, 485),
    'adult': (397, 456, 427, 467),
}


def eye_marks(ref, stage):
    """Dark eye pixels inside the measured boxes (plus a 2px rim)."""
    marks = np.zeros(ref.shape[:2], bool)
    dark = ref.min(axis=2) < 215
    for x0, y0, x1, y1 in EYE_BOXES[stage]:
        box = np.zeros_like(marks)
        box[y0 - 2:y1 + 2, x0 - 2:x1 + 2] = True
        marks |= box & dark
    return dilate(marks, 3) & ~paper_mask(ref) | (marks)


def pivot_of(layer_mask, anchor_mask, fallback_toward):
    """Rotation pivot: centroid of where a part tucks under its anchor."""
    tucked = layer_mask & anchor_mask
    if tucked.sum() >= 30:
        ys, xs = np.nonzero(tucked)
        return float(xs.mean()), float(ys.mean())
    ys, xs = np.nonzero(layer_mask)
    tx, ty = fallback_toward
    i = np.argmin((xs - tx) ** 2 + (ys - ty) ** 2)
    return float(xs[i]), float(ys[i])


def build_stage(stage, layers):
    d = f'{SRC}/{stage}'
    ref = load_rgb(f'{d}/ref.png')
    ref_ink = ink_mask(ref)

    raw, masks, offsets = {}, {}, {}
    for name in layers:
        rgb = load_rgb(f'{d}/{name}.png')
        m = ink_mask(rgb)
        dx, dy = register(rgb, ref)
        raw[name] = shift(rgb, dx, dy)
        raw[name][~shift(np.ones_like(m), dx, dy)] = 255
        masks[name] = shift(m, dx, dy)
        offsets[name] = (dx, dy)

    # `solid` = the ref silhouette with hairline gaps between fur strokes
    # closed, so inner gaps are owned (and opaque) instead of letting a hidden
    # layer show through. Only the outer `edge` band keeps soft ink alpha.
    solid = close(ref_ink, 5)
    edge = solid & dilate(~solid, 5)

    # Ownership of every visible ref pixel: among the layers whose drawn mask
    # covers it, the one whose drawing matches the ref colour best (a small
    # bias resolves ties to draw order). Unclaimed → body.
    order = layers
    claim = {n: dilate(masks[n], 3) & solid for n in order}
    err = {n: np.abs(raw[n] - ref).sum(axis=2) for n in order}
    owner = np.full(ref_ink.shape, order.index('body'))
    best = np.full(ref_ink.shape, np.inf)
    for i, n in enumerate(order):
        score = np.where(claim[n], err[n] - i * 0.5, np.inf)
        take = score < best
        owner[take] = i
        best[take] = score[take]
    own_im = Image.fromarray((owner + 1).astype(np.uint8))
    owner = np.asarray(own_im.filter(ImageFilter.ModeFilter(5))).astype(int) - 1
    owner[~solid] = -1
    owner[solid & (owner < 0)] = order.index('body')

    eyes = eye_marks(ref, stage) & (owner == order.index('body'))

    out = {}
    for i, n in enumerate(order):
        mine = owner == i
        higher = np.zeros_like(mine)
        for j in range(i + 1, len(order)):
            higher |= owner == j
        hidden = masks[n] & higher & ~mine
        rgb = np.full_like(ref, 255.0)
        rgb[mine] = ref[mine]
        rgb[hidden] = raw[n][hidden]
        if n == 'body':
            rgb[eyes] = PAPER
        filled = (mine | hidden) & ~edge
        rgb[filled & (rgb.min(axis=2) >= 236)] = PAPER
        out[n] = (rgb, mine | hidden, filled)

    eye_rgb = np.full_like(ref, 255.0)
    eye_rgb[eyes] = ref[eyes]
    out['eyes'] = (eye_rgb, eyes, None)

    union = np.zeros_like(ref_ink)
    for _, m, _ in out.values():
        union |= m
    x0, y0, x1, y1 = bbox(union, margin=8)
    w, h = x1 - x0, y1 - y0
    scale = min(1.0, MAX_SIDE / max(w, h))

    body_mask = out['body'][1]
    body_centre = tuple(np.argwhere(body_mask).mean(axis=0)[::-1])
    pivots = {}
    for n in order:
        if n in ('body', 'eyes'):
            continue
        anchor = out['tail'][1] if n == 'flame' and 'tail' in out else body_mask
        px, py = pivot_of(out[n][1], dilate(anchor, 9), body_centre)
        pivots[n] = ((px - x0) / w, (py - y0) / h)

    for n, (rgb, _, opaque) in out.items():
        rgba = rgba_from_ink(rgb, opaque)
        save_rgba(rgba[y0:y1, x0:x1], f'{DST}/{stage}/{n}.png', scale)

    # the full reference (with its own face) for ghosts / static previews
    save_rgba(rgba_from_ink(ref, paper_mask(ref))[y0:y1, x0:x1],
              f'{DST}/{stage}/ref.png', scale)

    for name in BODY_OVERLAYS.get(stage, []):
        rgb = load_rgb(f'{d}/fx/{name}.png')
        dx, dy = offsets['body']
        rgb = shift(rgb, dx, dy)
        rgb[~shift(np.ones(rgb.shape[:2], bool), dx, dy)] = 255
        save_rgba(rgba_from_ink(rgb)[y0:y1, x0:x1],
                  f'{DST}/{stage}/fx/{name}.png', scale)

    for name in FX_SPRITES.get(stage, []):
        export_sprite(f'{d}/fx/{name}.png',
                      f'{DST}/{stage}/fx/{name.replace("_onblack", "")}.png',
                      on_black=name.endswith('_onblack'))

    def mark(bx0, by0, bx1, by1):
        return {'x': ((bx0 + bx1) / 2 - x0) / w, 'y': ((by0 + by1) / 2 - y0) / h,
                'w': (bx1 - bx0) / w, 'h': (by1 - by0) / h}

    face = {'eyes': [mark(*b) for b in EYE_BOXES[stage]],
            'mouth': mark(*MOUTH_BOXES[stage])}

    report = {n: offsets[n] for n in order}
    return {
        'rect': (x0, y0, w, h),
        'layers': order,
        'pivots': pivots,
        'face': face,
        'offsets': report,
    }


def export_sprite(src, dst, on_black=False, max_side=512):
    rgb = load_rgb(src) if not on_black else \
        np.asarray(Image.open(src).convert('RGB')).astype(np.float64)
    rgba = rgba_from_black(rgb) if on_black else rgba_from_ink(rgb)
    x0, y0, x1, y1 = bbox(rgba[..., 3] > 8, margin=6, size=max(rgb.shape))
    crop = rgba[y0:y1, x0:x1]
    scale = min(1.0, max_side / max(crop.shape[:2]))
    save_rgba(crop, dst, scale)


def build_egg():
    d = f'{SRC}/egg'
    ref = load_rgb(f'{d}/ref.png')
    ink = ink_mask(ref)
    x0, y0, x1, y1 = bbox(ink, margin=8)
    w, h = x1 - x0, y1 - y0
    for n in EGG_LAYERS:
        rgb = load_rgb(f'{d}/{n}.png')
        save_rgba(rgba_from_ink(rgb)[y0:y1, x0:x1], f'{DST}/egg/{n}.png')
    save_rgba(rgba_from_ink(ref)[y0:y1, x0:x1], f'{DST}/egg/ref.png')
    # split line between the two halves: lowest row of the top shell
    top = ink_mask(load_rgb(f'{d}/shell_top.png'))
    ys, xs = np.nonzero(top)
    return {'rect': (x0, y0, w, h),
            'hinge': (float((xs.mean() - x0) / w), float((ys.max() - y0) / h))}


def build_shared():
    export_sprite(f'{SRC}/shared/orb.png', f'{DST}/shared/orb.png', max_side=256)
    export_sprite(f'{SRC}/shared/ink_burst.png', f'{DST}/shared/ink_burst.png')
    bg = Image.open(f'{SRC}/shared/background.png').convert('RGB')
    os.makedirs(f'{DST}/shared', exist_ok=True)
    bg.save(f'{DST}/shared/background.jpg', quality=84, optimize=True)


# ── Dart output ────────────────────────────────────────────────────────────

def dart_num(v):
    return f'{v:.4f}'


def write_dart(stages, egg):
    lines = [
        '// GENERATED by tool/pet_assets.py — do not edit by hand.',
        '// Coordinates are fractions of each stage canvas; `rect` is the',
        '// canvas in the shared 1024² design space (same scale for all stages).',
        '',
        "part of 'pet_rig.dart';",
        '',
        'const _kGeneratedRigs = <PetStage, PetRig>{',
    ]
    for stage, info in stages.items():
        x, y, w, h = info['rect']
        lines.append(f'  PetStage.{stage}: PetRig(')
        lines.append(f'    rect: Rect.fromLTWH({x}, {y}, {w}, {h}),')
        lines.append('    layers: [')
        for n in info['layers']:
            p = info['pivots'].get(n)
            piv = 'null' if p is None else \
                f'Offset({dart_num(p[0])}, {dart_num(p[1])})'
            lines.append(f"      PetLayer('{n}', pivot: {piv}),")
        lines.append('    ],')
        face = info['face']
        if face:
            lines.append('    face: PetFace(')
            lines.append('      eyes: [')
            for e in face['eyes']:
                lines.append(
                    f"        PetMark(Offset({dart_num(e['x'])}, {dart_num(e['y'])}), "
                    f"Size({dart_num(e['w'])}, {dart_num(e['h'])})),")
            lines.append('      ],')
            m = face.get('mouth')
            if m:
                lines.append(
                    f"      mouth: PetMark(Offset({dart_num(m['x'])}, {dart_num(m['y'])}), "
                    f"Size({dart_num(m['w'])}, {dart_num(m['h'])})),")
            lines.append('    ),')
        lines.append('  ),')
    lines.append('};')
    lines.append('')
    x, y, w, h = egg['rect']
    lines.append(f'const _kEggRect = Rect.fromLTWH({x}, {y}, {w}, {h});')
    hx, hy = egg['hinge']
    lines.append(f'const _kEggHinge = Offset({dart_num(hx)}, {dart_num(hy)});')
    lines.append('')
    os.makedirs(os.path.dirname(DART), exist_ok=True)
    with open(DART, 'w', encoding='utf-8') as f:
        f.write('\n'.join(lines))


def main():
    stages = {}
    for stage, layers in STAGES.items():
        info = build_stage(stage, layers)
        stages[stage] = info
        print(stage, 'rect', info['rect'], 'offsets', info['offsets'])
        print('   pivots', {k: tuple(round(v, 3) for v in p)
                            for k, p in info['pivots'].items()})
        print('   face', json.dumps(info['face']))
        if os.environ.get('PET_PREVIEW'):
            preview(f'{DST}/{stage}', STAGES[stage] + ['eyes'], info['face'],
                    f"{os.environ['PET_PREVIEW']}/rig_{stage}.png")
    egg = build_egg()
    print('egg', egg)
    build_shared()
    write_dart(stages, egg)


if __name__ == '__main__':
    main()
