#!/usr/bin/env python3
"""Publish Kaka's downloadable animation packs (build/pet_packs/) to GitHub
and Gitee as the release named by kPetPackTag in lib/data/pet/pet_clips.dart.

    python3 -I tool/pet_clips.py                    # build/pet_packs/ first
    GITHUB_TOKEN="$(gh auth token)" GITEE_TOKEN="$(<~/.config/fitnessplan/gitee_token)" \\
      python3 tool/release/publish_pet_packs.py

Every file must match a sha256 in lib/data/pet/pet_clip_manifest.dart, so a
stale build is never uploaded. Idempotent like publish_release.py: files
already uploaded with identical content are skipped, conflicting ones abort.
Publish this before the app release so GitHub keeps the app as "latest".
"""
import argparse
import os
import re
import sys
from pathlib import Path

from publish_release import ApiError, Platform, publish
from release_manifest import digest

NOTES = '卡卡的动画包，App 会按需下载，不用手动安装。\n'


def tag_from_source():
    src = Path('lib/data/pet/pet_clips.dart').read_text(encoding='utf-8')
    match = re.search(r"kPetPackTag = '([^']+)'", src)
    if not match:
        raise ValueError('kPetPackTag not found')
    return match.group(1)


def pack_files(directory):
    manifest = Path('lib/data/pet/pet_clip_manifest.dart').read_text(encoding='utf-8')
    wanted = set(re.findall(r"'([0-9a-f]{64})'", manifest))
    # Clips and their sounds (.m4a) both live in the pack.
    paths = sorted([*directory.glob('*.webp'), *directory.glob('*.m4a')])
    if not paths:
        raise ValueError(f'No packs in {directory}; run tool/pet_clips.py first')
    have = {digest(p): p for p in paths}
    stale = [p.name for h, p in have.items() if h not in wanted]
    missing = wanted - have.keys()
    if stale or missing:
        raise ValueError(f'{directory} does not match the manifest '
                         f'({len(stale)} unexpected, {len(missing)} missing); rebuild it')
    return paths


def main():
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('--dir', type=Path, default=Path('build/pet_packs'))
    parser.add_argument('--github-repo', default='obsexion/FitnessPlan')
    parser.add_argument('--gitee-repo', default='obsexionx/FitnessPlan')
    args = parser.parse_args()
    tag = tag_from_source()
    paths = pack_files(args.dir)
    print(f'{tag}: {len(paths)} files, {sum(p.stat().st_size for p in paths) / 1e6:.1f} MB')
    failed = False
    for name in ('github', 'gitee'):
        token = os.environ.get(name.upper() + '_TOKEN')
        try:
            if not token:
                raise ValueError('Missing ' + name.upper() + '_TOKEN')
            platform = Platform(name, getattr(args, name + '_repo'), token, 'main')
            publish(platform, tag, NOTES, paths)
            print(f'{name}: published and verified {tag}')
        except Exception as error:
            # Do not print transport errors: URLs may contain access tokens.
            detail = str(error) if isinstance(error, (ValueError, ApiError)) else type(error).__name__
            print(f'{name}: FAILED ({detail}); check permissions and network', file=sys.stderr)
            failed = True
    return int(failed)


if __name__ == '__main__':
    sys.exit(main())
