"""Build the goal picker's scroll assets from the Codex drawings.

Usage (from the repo root):
    python3 -I tool/picker_assets.py

Input   design/goal/picker/{hall,frame,tassels}.png
        design/goal/picker/art_{maintain,cut,bulk}.png   tall paintings, drawn
                                                inside the middle strip
        design/goal/picker/bg_{locked,cut,maintain,bulk}.png   locked pages
Output  assets/goals/picker_hall.jpg            background
        assets/goals/picker_frame.png           scroll mounting above the bottom
                                                rod (white ground and the
                                                painting window made transparent)
        assets/goals/picker_rod.png             the bottom rod alone (it moves
                                                down while the scroll unrolls)
        assets/goals/picker_tassel_<goal>.png   one tassel per goal
        assets/goals/picker_art_<goal>.jpg      paintings cropped to the window
        assets/goals/picker_scroll_<goal>.webp  looping animation of the whole
                                                scroll (cloth, tassels, painting),
                                                from anim/scroll_<goal>.mp4
        assets/goals/picker_unroll_<goal>.webp  the scroll unrolling once on entry
                                                (anim/unroll_<goal>.mp4, sped up)
        assets/goals/picker_hall.webp           looping background (anim/hall.mp4)
        assets/goals/picker_unroll_<goal>.m4a   the unroll clip's own sound, sped
                                                up with it (pitch kept)
        assets/goals/picker_tap.m4a             a short paper sound for taps
        assets/goals/picker_hall.m4a            the hall's ambience, a seamless loop
        design/goal/picker/kling/*_key.png      the keyframes those clips start
                                                and end on
        lib/ui/pet/goal_scroll_layout.dart      where everything sits, as
                                                fractions of the mounting
"""

import os
import subprocess
from collections import deque

import numpy as np
from PIL import Image

SRC = 'design/goal/picker'
OUT = 'assets/goals'
DART = 'lib/ui/pet/goal_scroll_layout.dart'
GOALS = ['maintain', 'cut', 'bulk']     # tassels.png order, left to right
WHITE = 250                             # min channel at/above this = paper white
FRAME = 'frame.png'
ART = 'art_{goal}.png'
# Locked / coming-soon backgrounds (bg_*.png) → the asset names the pages use.
BACKGROUNDS = {
    'bg_locked.png': 'locked_bg.jpg',
    'bg_cut.png': 'goal_cut_background.jpg',
    'bg_maintain.png': 'goal_maintain_background.jpg',
    'bg_bulk.png': 'goal_bulk_background.jpg',
}
ART_INSET = 0.015       # crop a little inside the painted strip (its edge can
                        # show a paper-tone seam)
ART_WIDTH = 480
LOOP_FPS = 15
LOOP_QUALITY = 65
LOOP_ALPHA_QUALITY = 60

# Kling keyframes: each whole scroll (mounting + painting + tassels) on white,
# at a 1:2 canvas (Kling's narrowest allowed ratio is 2:5). The scroll sits at
# KEY_SCROLL (x, y, width, height of the mounting) — the clips come back with
# the scroll in the same place, so the same numbers crop them.
KEY_SIZE = (768, 1536)
KEY_SCROLL = (203, 70, 361, 1180)
KEY_TASSEL = 0.16       # tassel height / mounting height
# Crop around the mounting for the loops: room for the tassels hanging below
# and for them (and the cloth) swaying sideways.
CROP_PAD_X = 0.22       # × mounting width, each side
CROP_PAD_TOP = 10       # px above the rings
CROP_BOTTOM = 1520      # px, below the tassel tips
SCROLL_LOOP_SCALE = 1.0 # of the clip's own pixels (no upscaling)
# Unrolling on entry: Kling's 3s clip (rolled → unrolled) sped up to this.
UNROLL_MS = 1300
UNROLL_FRAME_MS = 33
HALL_LOOP_SIZE = (540, 810)


def to_rgba(rgb, clear=None, gain=1.6):
    """White ground → alpha (colour un-premultiplied); [clear] is forced clear.
    [gain] > 1 makes light colours (silk threads) more opaque."""
    rgb = rgb.astype(np.float64)
    a = np.clip((255.0 - rgb.min(axis=2)) / 255.0 * gain, 0, 1)
    if clear is not None:
        a[clear] = 0
    safe = np.where(a > 0, a, 1.0)[..., None]
    col = np.clip((rgb - 255.0 * (1.0 - a[..., None])) / safe, 0, 255)
    return np.dstack([col, a * 255.0]).round().astype(np.uint8)


def flood(mask, start):
    h, w = mask.shape
    seen = np.zeros_like(mask)
    q = deque([start])
    seen[start] = True
    while q:
        y, x = q.popleft()
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            ny, nx = y + dy, x + dx
            if 0 <= ny < h and 0 <= nx < w and mask[ny, nx] and not seen[ny, nx]:
                seen[ny, nx] = True
                q.append((ny, nx))
    return seen


def solid_rgba(rgb, outside):
    """The mounting is opaque cloth and wood: only [outside] (ground and the
    painting window) turns clear, with a 2px soft edge so it isn't jagged."""
    from PIL import ImageFilter
    hard = Image.fromarray(((~outside) * 255).astype(np.uint8))
    soft = np.asarray(hard.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.8)))
    a = soft.astype(np.float64)
    # Keep the anti-aliased rim: pixels near the edge blend by their ink.
    ink = np.clip((255.0 - rgb.astype(np.float64).min(axis=2)) / 40.0, 0, 1) * 255
    a = np.where(outside, 0, np.maximum(a, ink))
    return np.dstack([rgb, a]).round().astype(np.uint8)


def bbox(mask):
    ys, xs = np.nonzero(mask)
    return xs.min(), ys.min(), xs.max() + 1, ys.max() + 1


def build_frame():
    rgb = np.asarray(Image.open(f'{SRC}/{FRAME}').convert('RGB'))
    white = rgb.min(axis=2) >= WHITE
    h, w = white.shape
    window = flood(white, (h // 2, w // 2))
    wx0, wy0, wx1, wy1 = bbox(window)
    ink = ~white
    bx0, by0, bx1, by1 = bbox(ink)

    # The silk's width at the window's middle row; the rods stick out beyond.
    row = np.nonzero(ink[(wy0 + wy1) // 2])[0]
    silk_l, silk_r = row.min(), row.max()
    wide = [y for y in range(wy1, by1) if ink[y].any() and np.nonzero(ink[y])[0].min() < silk_l - 8]
    rod_top, rod_bottom = min(wide), max(wide) + 1

    # The cloth and wood never contain pure white (checked when the drawing
    # was accepted), so every white pixel is ground: the outside, the window
    # and the triangle the hanging cord encloses above the top rod.
    rgba = solid_rgba(rgb, outside=white)
    body = rgba[by0:rod_top, bx0:bx1]
    rod = rgba[rod_top:rod_bottom, bx0:bx1]
    Image.fromarray(body).save(f'{OUT}/picker_frame.png', optimize=True)
    Image.fromarray(rod).save(f'{OUT}/picker_rod.png', optimize=True)

    # Everything as fractions of the whole mounting (top of the top rod and
    # its rings to the bottom of the bottom rod).
    W, H = bx1 - bx0, rod_bottom - by0
    rod_ink = np.nonzero(ink[(rod_top + rod_bottom) // 2])[0]
    # The rings on the top rod's ends, where the ceiling cords tie on: the
    # outermost ink in the top rod's rows.
    top_rows = ink[by0:wy0]
    top_cols = np.nonzero(top_rows.any(axis=0))[0]
    ring_y = by0 + int(np.argmax(top_rows[:, top_cols.min():top_cols.min() + 6].any(axis=1)))
    return {
        'aspect': W / H,
        'body': (by0, rod_top),
        'window': ((wx0 - bx0) / W, (wy0 - by0) / H, (wx1 - bx0) / W, (wy1 - by0) / H),
        'rodTop': (rod_top - by0) / H,
        'rodLeft': (rod_ink.min() - bx0) / W,
        'rodRight': (rod_ink.max() + 1 - bx0) / W,
        'silk': ((silk_l - bx0) / W, (silk_r + 1 - bx0) / W),
        # Ring centres: a few px in from the outermost ink, at the ring's top.
        'rings': ((top_cols.min() + 4 - bx0) / W, (top_cols.max() - 3 - bx0) / W,
                  (ring_y + 4 - by0) / H),
        'size': (W, H),
    }


def build_tassels():
    rgb = np.asarray(Image.open(f'{SRC}/tassels.png').convert('RGB'))
    n = rgb.shape[1] // 3
    aspect = None
    for i, goal in enumerate(GOALS):
        cell = to_rgba(rgb[:, i * n:(i + 1) * n], gain=3.0)
        x0, y0, x1, y1 = bbox(cell[..., 3] > 8)
        out = Image.fromarray(cell[y0:y1, x0:x1])
        out.save(f'{OUT}/picker_tassel_{goal}.png', optimize=True)
        aspect = out.width / out.height
    return aspect


def build_art(window_aspect):
    for goal in GOALS:
        im = Image.open(f'{SRC}/{ART.format(goal=goal)}').convert('RGB')
        h = round(im.height * (1 - 2 * ART_INSET))
        w = round(h * window_aspect)
        x, y = (im.width - w) // 2, (im.height - h) // 2
        im = im.crop((x, y, x + w, y + h))
        im = im.resize((ART_WIDTH, round(ART_WIDTH / window_aspect)), Image.LANCZOS)
        im.save(f'{OUT}/picker_art_{goal}.jpg', quality=86, optimize=True)


def build_kling_keys(frame, tassel_aspect):
    """Keyframes for Kling: the static scroll composited exactly as the app
    draws it, so the clip's first frame matches the still layers."""
    os.makedirs(f'{SRC}/kling', exist_ok=True)
    W, H = KEY_SIZE
    sx, sy, sw, sh = KEY_SCROLL
    # Use the layout file's 4-decimal fractions — the keyframes sent to Kling
    # were built from them, and the crop must line up with those pixels.
    q = lambda v: round(v, 4)
    frame = {**frame, 'window': tuple(map(q, frame['window'])), 'rodTop': q(frame['rodTop']),
             'silk': tuple(map(q, frame['silk']))}
    l, t, r, b = frame['window']
    body = Image.open(f'{OUT}/picker_frame.png').resize(
        (sw, round(sh * frame['rodTop'])), Image.LANCZOS)
    rod = Image.open(f'{OUT}/picker_rod.png').resize(
        (sw, sh - round(sh * frame['rodTop'])), Image.LANCZOS)
    for goal in GOALS:
        c = Image.new('RGBA', (W, H), (255, 255, 255, 255))
        art = Image.open(f'{OUT}/picker_art_{goal}.jpg').convert('RGBA')
        wx0, wy0 = sx + round(l * sw), sy + round(t * sh)
        wx1, wy1 = sx + round(r * sw), sy + round(b * sh)
        c.alpha_composite(art.resize((wx1 - wx0, wy1 - wy0), Image.LANCZOS), (wx0, wy0))
        c.alpha_composite(body, (sx, sy))
        c.alpha_composite(rod, (sx, sy + round(sh * frame['rodTop'])))
        tas = Image.open(f'{OUT}/picker_tassel_{goal}.png')
        th = round(sh * KEY_TASSEL)
        # The layout file's 4-decimal ratio: what the keyframes sent to Kling
        # were built with.
        tas = tas.resize((round(th * round(tassel_aspect, 4)), th), Image.LANCZOS)
        inset = round(frame['silk'][0] / 2 * sw)
        top = sy + sh - round((1 - frame['rodTop']) * sh * 0.45)
        for cx in (sx + inset, sx + sw - inset):
            c.alpha_composite(tas, (cx - tas.width // 2, top))
        c.convert('RGB').save(f'{SRC}/kling/scroll_{goal}_key.png')
    Image.open(f'{SRC}/hall.png').convert('RGB').save(f'{SRC}/kling/hall_key.png')


def read_clip(src, size=None):
    vf = f'fps={LOOP_FPS}' + (f',scale={size[0]}:{size[1]}:flags=lanczos' if size else '')
    probe = subprocess.run(
        ['ffprobe', '-v', 'error', '-select_streams', 'v', '-show_entries',
         'stream=width,height', '-of', 'csv=p=0', src],
        check=True, capture_output=True, text=True).stdout.strip().split(',')
    w, h = size or (int(probe[0]), int(probe[1]))
    raw = subprocess.run(
        ['ffmpeg', '-v', 'error', '-i', src, '-vf', vf,
         '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-'],
        check=True, capture_output=True).stdout
    frames = np.frombuffer(raw, dtype=np.uint8).reshape(-1, h, w, 3)
    # The last frame repeats the first (same keyframe): drop it so the loop
    # doesn't hold that pose twice.
    return frames[:-1]


def white_to_alpha(rgb):
    """Kling's white ground (~253) → transparent; colour un-premultiplied."""
    rgb = np.clip(rgb.astype(np.float64) * (255.0 / 252.0), 0, 255)
    a = (255.0 - rgb.min(axis=2)) / 255.0
    a[a < 0.04] = 0.0
    # The cloth and wood are never near-white: make them fully opaque so the
    # side scrolls don't show through.
    a = np.clip(a * 3.0, 0, 1)
    safe = np.where(a > 0, a, 1.0)[..., None]
    col = np.clip((rgb - 255.0 * (1.0 - a[..., None])) / safe, 0, 255)
    return np.dstack([col, a * 255.0]).round().astype(np.uint8)


def save_loop(imgs, dst, **kw):
    imgs[0].save(dst, save_all=True, append_images=imgs[1:], loop=0,
                 duration=round(1000 / LOOP_FPS), quality=LOOP_QUALITY,
                 method=6, minimize_size=True, **kw)


def scroll_crop():
    """The crop around the mounting, in keyframe pixels, and the same box as
    fractions of the mounting (what the app needs to place the loop)."""
    sx, sy, sw, sh = KEY_SCROLL
    pad = round(CROP_PAD_X * sw)
    box = (sx - pad, sy - CROP_PAD_TOP, sx + sw + pad, CROP_BOTTOM)
    rect = ((box[0] - sx) / sw, (box[1] - sy) / sh, (box[2] - sx) / sw, (box[3] - sy) / sh)
    return box, rect


def build_scroll_loops():
    done = []
    box, _ = scroll_crop()
    for goal in GOALS:
        src = f'{SRC}/anim/scroll_{goal}.mp4'
        if not os.path.exists(src):
            continue
        frames = read_clip(src)
        # Clip px per keyframe px (Kling rounds its output size, so the two
        # axes can differ slightly: 684×1372 for a 768×1536 keyframe).
        kx = frames.shape[2] / KEY_SIZE[0]
        ky = frames.shape[1] / KEY_SIZE[1]
        x0, x1 = round(box[0] * kx), round(box[2] * kx)
        y0, y1 = round(box[1] * ky), round(box[3] * ky)
        w = round((x1 - x0) * SCROLL_LOOP_SCALE)
        h = round((y1 - y0) * SCROLL_LOOP_SCALE)
        imgs = [Image.fromarray(white_to_alpha(f[y0:y1, x0:x1])).resize((w, h), Image.LANCZOS)
                for f in frames]
        save_loop(imgs, f'{OUT}/picker_scroll_{goal}.webp', alpha_quality=LOOP_ALPHA_QUALITY)
        done.append(goal)
    return done


def build_unroll_clips():
    """Kling's rolled → unrolled clips, cropped like the loops and sped up to
    UNROLL_MS. They end on the unrolled keyframe — the loop's first frame."""
    done = []
    box, _ = scroll_crop()
    for goal in GOALS:
        src = f'{SRC}/anim/unroll_{goal}.mp4'
        if not os.path.exists(src):
            continue
        probe = subprocess.run(
            ['ffprobe', '-v', 'error', '-select_streams', 'v', '-show_entries',
             'stream=width,height', '-of', 'csv=p=0', src],
            check=True, capture_output=True, text=True).stdout.strip().split(',')
        w, h = int(probe[0]), int(probe[1])
        raw = subprocess.run(
            ['ffmpeg', '-v', 'error', '-i', src, '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-'],
            check=True, capture_output=True).stdout
        frames = np.frombuffer(raw, dtype=np.uint8).reshape(-1, h, w, 3)
        kx, ky = w / KEY_SIZE[0], h / KEY_SIZE[1]
        x0, x1 = round(box[0] * kx), round(box[2] * kx)
        y0, y1 = round(box[1] * ky), round(box[3] * ky)
        cw = round((x1 - x0) * SCROLL_LOOP_SCALE)
        ch = round((y1 - y0) * SCROLL_LOOP_SCALE)
        cache = {}

        def frame(i):
            if i not in cache:
                cache[i] = Image.fromarray(white_to_alpha(frames[i][y0:y1, x0:x1])).resize(
                    (cw, ch), Image.LANCZOS)
            return cache[i]

        def save(name, ms, reverse):
            n = ms // UNROLL_FRAME_MS
            # Keep both end frames: rolled and unrolled poses.
            idx = np.round(np.linspace(0, len(frames) - 1, n)).astype(int)
            if reverse:
                idx = idx[::-1]
            imgs = [frame(i) for i in idx]
            # loop=1: play once and hold the last frame.
            imgs[0].save(f'{OUT}/picker_{name}_{goal}.webp', save_all=True,
                         append_images=imgs[1:], loop=1, duration=UNROLL_FRAME_MS,
                         quality=LOOP_QUALITY, alpha_quality=LOOP_ALPHA_QUALITY,
                         method=6, minimize_size=True)

        save('unroll', UNROLL_MS, reverse=False)
        done.append(goal)
    return done


def build_hall_loop():
    src = f'{SRC}/anim/hall.mp4'
    dst = f'{OUT}/picker_hall.webp'
    if not os.path.exists(src):
        if os.path.exists(dst):
            os.remove(dst)
        return False
    frames = read_clip(src, HALL_LOOP_SIZE)
    save_loop([Image.fromarray(f) for f in frames], dst)
    return True


# Deterministic AAC (no timestamps / encoder strings).
AAC = ['-ac', '1', '-c:a', 'aac', '-b:a', '64k', '-map_metadata', '-1',
       '-fflags', '+bitexact', '-flags:a', '+bitexact', '-movflags', '+faststart']
AUDIO_RATE = 44100
TAP_S = 0.28
HALL_XFADE_S = 0.8


def read_audio(src):
    raw = subprocess.run(
        ['ffmpeg', '-v', 'error', '-i', src, '-vn', '-ac', '1', '-ar', str(AUDIO_RATE),
         '-f', 'f32le', '-'], check=True, capture_output=True).stdout
    return np.frombuffer(raw, dtype=np.float32).astype(np.float64)


def write_audio(samples, dst, af=None):
    pcm = (np.clip(samples, -1, 1) * 32767).astype(np.int16)
    subprocess.run(
        ['ffmpeg', '-v', 'error', '-y', '-f', 's16le', '-ar', str(AUDIO_RATE), '-ac', '1',
         '-i', '-', *(['-af', af] if af else []), *AAC, dst],
        input=pcm.tobytes(), check=True)


def fade(samples, seconds=0.03):
    n = min(len(samples) // 2, int(seconds * AUDIO_RATE))
    out = samples.copy()
    ramp = np.linspace(0, 1, n)
    out[:n] *= ramp
    out[-n:] *= ramp[::-1]
    return out


def build_sounds():
    """The Kling clips' own sounds: unroll (sped up like the frames), a tap
    cut from the crispest bit of the cut scroll's unroll, the hall's loop."""
    for f in os.listdir(OUT):
        if f.startswith('picker_') and f.endswith('.m4a'):
            os.remove(f'{OUT}/{f}')
    for goal in GOALS:
        src = f'{SRC}/anim/unroll_{goal}.mp4'
        if not os.path.exists(src):
            continue
        a = read_audio(src)
        # Same speed-up as the frames; atempo keeps the pitch (two stages
        # stay inside every ffmpeg's 0.5–2.0 range).
        step = ((len(a) / AUDIO_RATE) / (UNROLL_MS / 1000)) ** 0.5
        write_audio(fade(a), f'{OUT}/picker_unroll_{goal}.m4a',
                    af=f'atempo={step:.5f},atempo={step:.5f}')
    src = f'{SRC}/anim/unroll_cut.mp4'
    if os.path.exists(src):
        a = read_audio(src)
        n = int(TAP_S * AUDIO_RATE)
        hop = AUDIO_RATE // 100
        energy = [np.sqrt(np.mean(a[i:i + n] ** 2)) for i in range(0, len(a) - n, hop)]
        i = int(np.argmax(energy)) * hop
        tap = a[i:i + n]
        tap = fade(tap / max(1e-6, np.abs(tap).max()) * 0.7, 0.02)
        write_audio(tap, f'{OUT}/picker_tap.m4a')
    src = f'{SRC}/anim/hall.mp4'
    if os.path.exists(src):
        a = read_audio(src)
        x = int(HALL_XFADE_S * AUDIO_RATE)
        # Seamless loop: the tail fades into the head.
        body = a[:len(a) - x].copy()
        ramp = np.linspace(0, 1, x)
        body[:x] = a[:x] * ramp + a[len(a) - x:] * (1 - ramp)
        write_audio(body / max(1e-6, np.abs(body).max()) * 0.6, f'{OUT}/picker_hall.m4a')


def build_backgrounds():
    for src, dst in BACKGROUNDS.items():
        im = Image.open(f'{SRC}/{src}').convert('RGB')
        im.save(f'{OUT}/{dst}', quality=85, optimize=True)


def write_layout(frame, tassel_aspect, animated, hall_animated, unrolled):
    l, t, r, b = frame['window']
    sl, sr = frame['silk']
    lines = [
        '// GENERATED by tool/picker_assets.py — do not edit by hand.',
        '',
        "import 'dart:ui' show Rect;",
        '',
        '/// Where the parts of a goal scroll sit, as fractions of the whole',
        '/// mounting (top of the hanging cord to the bottom of the rod).',
        'abstract final class GoalScrollLayout {',
        '  /// Width / height of the whole mounting.',
        f"  static const double aspect = {frame['aspect']:.4f};",
        '',
        '  /// The painting window.',
        f'  static const Rect window = Rect.fromLTRB({l:.4f}, {t:.4f}, {r:.4f}, {b:.4f});',
        '',
        '  /// Top of the bottom rod; `picker_frame.png` covers everything above.',
        f"  static const double rodTop = {frame['rodTop']:.4f};",
        '',
        '  /// Horizontal extent of the bottom rod (tassels hang from its ends).',
        f"  static const double rodLeft = {frame['rodLeft']:.4f};",
        f"  static const double rodRight = {frame['rodRight']:.4f};",
        '',
        '  /// The rings on the top rod (x left, x right, y): the ceiling cords tie',
        '  /// on here.',
        f"  static const double ringLeft = {frame['rings'][0]:.4f};",
        f"  static const double ringRight = {frame['rings'][1]:.4f};",
        f"  static const double ringY = {frame['rings'][2]:.4f};",
        '',
        '  /// Horizontal extent of the silk (between the rod caps).',
        f'  static const double silkLeft = {sl:.4f};',
        f'  static const double silkRight = {sr:.4f};',
        '',
        '  /// Width / height of one tassel image.',
        f'  static const double tasselAspect = {tassel_aspect:.4f};',
        '',
        '  /// Goals (FitnessGoal.name) with a looping whole-scroll animation',
        '  /// (`picker_scroll_<goal>.webp`).',
        '  static const Set<String> animated = {'
        + ', '.join(f"'{g}'" for g in animated) + '};',
        '',
        '  /// Where the scroll loop sits, as fractions of the mounting (it',
        '  /// reaches past the mounting for the tassels and their sway).',
        '  static const Rect loopRect = Rect.fromLTRB('
        + ', '.join(f'{v:.4f}' for v in scroll_crop()[1]) + ');',
        '',
        '  /// Goals with an unrolling clip (`picker_unroll_<goal>.webp`), and',
        '  /// how long it plays.',
        '  static const Set<String> unrollAnimated = {'
        + ', '.join(f"'{g}'" for g in unrolled) + '};',
        f'  static const int unrollMs = {UNROLL_MS};',

        '',
        '  /// Whether `picker_hall.webp` (the looping background) exists.',
        f"  static const bool animatedHall = {'true' if hall_animated else 'false'};",
        '}',
    ]
    with open(DART, 'w') as f:
        f.write('\n'.join(lines) + '\n')


def main():
    os.makedirs(OUT, exist_ok=True)
    hall = Image.open(f'{SRC}/hall.png').convert('RGB')
    hall.save(f'{OUT}/picker_hall.jpg', quality=85, optimize=True)
    build_backgrounds()
    frame = build_frame()
    l, t, r, b = frame['window']
    W, H = frame['size']
    window_aspect = (r - l) * W / ((b - t) * H)
    build_art(window_aspect)
    tassel_aspect = build_tassels()
    build_kling_keys(frame, tassel_aspect)
    for f in os.listdir(OUT):
        if f.startswith('picker_art_') and f.endswith('.webp'):
            os.remove(f'{OUT}/{f}')     # painting-only loops of an older design
    animated = build_scroll_loops()
    hall_animated = build_hall_loop()
    unrolled = build_unroll_clips()
    build_sounds()
    write_layout(frame, tassel_aspect, animated, hall_animated, unrolled)
    print(f"mounting {W}x{H} aspect {frame['aspect']:.3f}, window aspect {window_aspect:.3f}")
    for f in sorted(os.listdir(OUT)):
        if f.startswith('picker_') or f in BACKGROUNDS.values():
            print(f'  {f:28s} {os.path.getsize(f"{OUT}/{f}") / 1024:6.0f} KB')


if __name__ == '__main__':
    main()
