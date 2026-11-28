"""Build the pet's app assets: transparent animated WebP clips + still images.

Usage (from the repo root):
    python3 -I tool/pet_clips.py

Input
    design/goal/Cut/pet/anim/baby/lvNN/<clip>.mp4   Kling clips, 940², white ground
    design/goal/Cut/pet/gen2/baby/lvNN.png           baby standard poses (1024²)
    design/goal/Cut/pet/gen2/<stage>/levels.png      3x3 grids (child/teen/youth)
    design/goal/Cut/pet/kaka_adult_final.png         adult
    design/goal/Cut/pet/egg_src/*.png                egg shell + glow layers
Output
    assets/pet/<stage>/lvNN/still.png                one per level (37)
    assets/pet/baby/lvNN/<clip>.webp                 levels in BUNDLED_LEVELS (none now)
    build/pet_packs/baby_lvNN_<clip>.webp            every other clip, downloaded on demand
                                                     (upload to the release tag
                                                     kPetPackTag in lib/data/pet/pet_clips.dart)
    assets/pet/egg/{still,glow}.png
    lib/data/pet/pet_clip_manifest.dart               clips per level (frames, timing,
                                                     bytes, sha256) + still ink boxes

Every image shares one square canvas (CANVAS px): the pet stands centred with
its feet on GROUND (fraction of the height), exactly like the 1024² keyframes
the videos were generated from, so clips and stills line up frame-perfect.
"""

import hashlib
import os
import subprocess
import sys
from multiprocessing import Pool

import numpy as np
from PIL import Image

DESIGN = 'design/goal/Cut/pet'
OUT = 'assets/pet'
DART = 'lib/data/pet/pet_clip_manifest.dart'
PACKS = 'build/pet_packs'
BUNDLED_LEVELS = set()   # 安装包不带任何动画，全部按需下载

CANVAS = 320          # output side, px
FPS = 15              # output frame rate
SRC_FPS = 24
QUALITY = 65
ALPHA_QUALITY = 60    # lossy alpha: ~2x smaller, edges stay soft ink
GROUND = 0.80
CLIPS = ['idle', 'idle_go', 'idle_back', 'act1', 'act2', 'act3', 'act4',
         'eat', 'poke', 'sleepy', 'low']
STAGES = ['baby', 'child', 'teen', 'youth']
# Width of the widest cell of a grid stage, as a fraction of the canvas, so
# the pet visibly grows from stage to stage.
STAGE_WIDTH = {'child': 0.66, 'teen': 0.78, 'youth': 0.80}
ADULT_HEIGHT = 0.72


def to_rgba(rgb):
    """White ground → alpha (ink kept, colour un-premultiplied)."""
    rgb = rgb.astype(np.float64)
    # Kling backgrounds sit at ~253: stretch so they become pure white.
    rgb = np.clip(rgb * (255.0 / 252.0), 0, 255)
    a = (255.0 - rgb.min(axis=2)) / 255.0
    a[a < 0.04] = 0.0
    safe = np.where(a > 0, a, 1.0)[..., None]
    col = np.clip((rgb - 255.0 * (1.0 - a[..., None])) / safe, 0, 255)
    return np.dstack([col, a * 255.0]).round().astype(np.uint8)


def small(rgb):
    return np.asarray(Image.fromarray(rgb).convert('L').resize((128, 128))).astype(float)


def read_frames(path):
    proc = subprocess.run(
        ['ffmpeg', '-v', 'error', '-i', path, '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-'],
        check=True, capture_output=True)
    probe = subprocess.run(
        ['ffprobe', '-v', 'error', '-select_streams', 'v', '-show_entries',
         'stream=width,height', '-of', 'csv=p=0', path],
        check=True, capture_output=True, text=True).stdout.strip().split(',')
    w, h = int(probe[0]), int(probe[1])
    data = np.frombuffer(proc.stdout, dtype=np.uint8)
    return data.reshape(-1, h, w, 3)


def trim(frames, keep=2, tol=1.2):
    """Drop the near-still head/tail (the model eases into the fixed frames)."""
    s = [small(f) for f in frames]
    a = 0
    while a < len(s) - 1 and np.abs(s[a + 1] - s[0]).mean() < tol:
        a += 1
    b = len(s) - 1
    while b > 0 and np.abs(s[b - 1] - s[-1]).mean() < tol:
        b -= 1
    return frames[max(0, a - keep):min(len(frames), b + keep + 1)]


def resample(frames):
    n = max(2, round(len(frames) * FPS / SRC_FPS))
    idx = np.round(np.linspace(0, len(frames) - 1, n)).astype(int)
    return [frames[i] for i in idx]


def encode_clip(src, dst):
    frames = resample(trim(read_frames(src)))
    imgs = [Image.fromarray(to_rgba(f)).resize((CANVAS, CANVAS), Image.LANCZOS) for f in frames]
    ms = round(1000 / FPS)
    imgs[0].save(dst, save_all=True, append_images=imgs[1:], duration=ms, loop=0,
                 quality=QUALITY, alpha_quality=ALPHA_QUALITY, method=6,
                 minimize_size=True, lossless=False, exact=False)
    return len(imgs), len(imgs) * ms


def save_still(rgba, dst):
    Image.fromarray(rgba).resize((CANVAS, CANVAS), Image.LANCZOS).save(dst, optimize=True)


def place(rgba, scale, size=1024):
    """Put a cropped RGBA sprite on a size² canvas, feet on GROUND, centred."""
    ys, xs = np.nonzero(rgba[..., 3] > 10)
    crop = Image.fromarray(rgba[ys.min():ys.max() + 1, xs.min():xs.max() + 1])
    crop = crop.resize((max(1, round(crop.width * scale)), max(1, round(crop.height * scale))),
                       Image.LANCZOS)
    out = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    out.alpha_composite(crop, (round(size / 2 - crop.width / 2), round(size * GROUND - crop.height)))
    return np.asarray(out)


def ink_box(rgba):
    ys, xs = np.nonzero(rgba[..., 3] > 10)
    return xs.max() - xs.min() + 1, ys.max() - ys.min() + 1


def grid_cells(path):
    rgb = np.asarray(Image.open(path).convert('RGB'))
    n = rgb.shape[0] // 3
    return [rgb[r * n:(r + 1) * n, c * n:(c + 1) * n] for r in range(3) for c in range(3)]


def build_stills():
    # baby: the standard poses already live on the shared canvas.
    for lv in range(1, 10):
        rgb = np.asarray(Image.open(f'{DESIGN}/gen2/baby/lv{lv:02d}.png').convert('RGB'))
        d = f'{OUT}/baby/lv{lv:02d}'
        os.makedirs(d, exist_ok=True)
        save_still(to_rgba(rgb), f'{d}/still.png')
    # grid stages: one scale per stage so the 9 levels stay comparable.
    for stage, width in STAGE_WIDTH.items():
        cells = [to_rgba(c) for c in grid_cells(f'{DESIGN}/gen2/{stage}/levels.png')]
        widest = max(ink_box(c)[0] for c in cells)
        tallest = max(ink_box(c)[1] for c in cells)
        # Fit the width target, but keep the tallest pose (tail flames!)
        # inside the canvas above the ground line.
        scale = min(width * 1024 / widest, (GROUND - 0.04) * 1024 / tallest)
        for lv, cell in enumerate(cells, 1):
            d = f'{OUT}/{stage}/lv{lv:02d}'
            os.makedirs(d, exist_ok=True)
            save_still(place(cell, scale), f'{d}/still.png')
    adult = to_rgba(np.asarray(Image.open(f'{DESIGN}/kaka_adult_final.png').convert('RGB')))
    d = f'{OUT}/adult/lv01'
    os.makedirs(d, exist_ok=True)
    save_still(place(adult, ADULT_HEIGHT * 1024 / ink_box(adult)[1]), f'{d}/still.png')


def build_egg():
    src = f'{DESIGN}/egg_src'
    bottom = Image.open(f'{src}/shell_bottom.png').convert('RGBA')
    top = Image.open(f'{src}/shell_top.png').convert('RGBA')
    glow = Image.open(f'{src}/glow.png').convert('RGBA')
    shell = bottom.copy()
    shell.alpha_composite(top)
    arr = np.asarray(shell)
    w, h = ink_box(arr)
    scale = 0.30 * 1024 / h
    os.makedirs(f'{OUT}/egg', exist_ok=True)
    # Place shell and glow with the same transform (they share a canvas).
    ys, xs = np.nonzero(arr[..., 3] > 10)
    box = (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)
    for name, img in (('still', shell), ('glow', glow)):
        crop = img.crop(box)
        crop = crop.resize((round(crop.width * scale), round(crop.height * scale)), Image.LANCZOS)
        out = Image.new('RGBA', (1024, 1024), (0, 0, 0, 0))
        out.alpha_composite(crop, (round(512 - crop.width / 2), round(1024 * GROUND - crop.height)))
        out.resize((CANVAS, CANVAS), Image.LANCZOS).save(f'{OUT}/egg/{name}.png', optimize=True)


def clip_dst(lv, clip):
    if lv in BUNDLED_LEVELS:
        return f'{OUT}/baby/lv{lv:02d}/{clip}.webp'
    return f'{PACKS}/baby_lv{lv:02d}_{clip}.webp'


def _encode_job(job):
    lv, clip = job
    dst = clip_dst(lv, clip)
    frames, ms = encode_clip(f'{DESIGN}/anim/baby/lv{lv:02d}/{clip}.mp4', dst)
    data = open(dst, 'rb').read()
    print(f'  baby lv{lv:02d} {clip:9s} {frames:3d} frames {len(data) / 1024:6.0f} KB', flush=True)
    return lv, clip, (frames, ms, len(data), hashlib.sha256(data).hexdigest())


def build_clips():
    os.makedirs(PACKS, exist_ok=True)
    jobs = []
    for lv in range(1, 10):
        # Clips of downloaded levels must not linger in the bundle.
        d = f'{OUT}/baby/lv{lv:02d}'
        for f in os.listdir(d):
            if f.endswith('.webp'):
                os.remove(f'{d}/{f}')
        for clip in CLIPS:
            if os.path.exists(f'{DESIGN}/anim/baby/lv{lv:02d}/{clip}.mp4'):
                jobs.append((lv, clip))
    with Pool() as pool:
        results = pool.map(_encode_job, jobs)
    manifest = {lv: {} for lv in range(1, 10)}
    for lv, clip, info in results:
        manifest[lv][clip] = info
    return manifest


def camel(clip):
    head, *rest = clip.split('_')
    return head + ''.join(p.capitalize() for p in rest)


def still_boxes():
    """Ink box of every still as canvas fractions (left, top, right, bottom)."""
    out = {}
    for stage in ['egg'] + STAGES + ['adult']:
        base = f'{OUT}/{stage}'
        dirs = [''] if stage == 'egg' else sorted(d for d in os.listdir(base) if d.startswith('lv'))
        for d in dirs:
            a = np.asarray(Image.open(f'{base}/{d}/still.png'.replace('//', '/')).convert('RGBA'))[..., 3]
            ys, xs = np.nonzero(a > 10)
            n = a.shape[0]
            lv = 0 if stage == 'egg' else int(d[2:])
            out[(stage, lv)] = (xs.min() / n, ys.min() / n, (xs.max() + 1) / n, (ys.max() + 1) / n)
    return out


def write_manifest(manifest):
    lines = [
        '// GENERATED by tool/pet_clips.py — do not edit by hand.',
        '',
        "part of 'pet_clips.dart';",
        '',
        '/// Clips per baby level: clip → (frames, total ms, bytes, sha256).',
        f'const Set<int> _kBundledBabyLevels = {{{", ".join(map(str, sorted(BUNDLED_LEVELS)))}}};',
        '',
        'const Map<int, Map<PetClip, PetClipInfo>> _kBabyClips = {',
    ]
    for lv, found in manifest.items():
        lines.append(f'  {lv}: {{')
        for clip in CLIPS:
            if clip in found:
                frames, ms, size, sha = found[clip]
                lines.append(f"    PetClip.{camel(clip)}: PetClipInfo({frames}, {ms}, {size}, '{sha}'),")
        lines.append('  },')
    lines.append('};')
    lines += ['', '/// Ink box of each still (canvas fractions: left, top, right, bottom).',
              'const Map<(PetStage, int), (double, double, double, double)> _kStillBoxes = {']
    for (stage, lv), box in still_boxes().items():
        lines.append(f'  (PetStage.{stage}, {lv}): ({", ".join(f"{v:.3f}" for v in box)}),')
    lines.append('};')
    with open(DART, 'w') as f:
        f.write('\n'.join(lines) + '\n')


def dir_size(path):
    return sum(os.path.getsize(os.path.join(r, f)) for r, _, fs in os.walk(path) for f in fs)


def main():
    os.makedirs(OUT, exist_ok=True)
    build_stills()
    build_egg()
    if '--stills-only' not in sys.argv:
        write_manifest(build_clips())
    for stage in ['egg'] + STAGES + ['adult']:
        p = f'{OUT}/{stage}'
        if os.path.isdir(p):
            print(f'{stage:6s} {dir_size(p) / 1e6:6.1f} MB')
    print(f'bundle {dir_size(OUT) / 1e6:6.1f} MB')
    if os.path.isdir(PACKS):
        print(f'packs  {dir_size(PACKS) / 1e6:6.1f} MB')


if __name__ == '__main__':
    main()
