"""Updates the pinned yt-dlp version and hashes in one step.

Usage: python tool/update_ytdlp_pin.py release.json

release.json is the GitHub API release object for a yt-dlp release
(gh api repos/yt-dlp/yt-dlp/releases/latest > release.json). The script
rewrites the desktop pin in lib/core/engine/desktop_engine.dart (version
plus per-asset SHA-256) and the Chaquopy pin in android/app/build.gradle.kts
so both platforms always ship the same engine. It never touches git; the
scheduled workflow commits the result and opens a pull request where CI
verifies everything before merge.

Exit codes: 0 updated or already current, 1 missing asset digests or bad
input, 2 usage error.
"""

import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent

# Assets the app can install on the supported platforms. A missing digest
# for any of them would break an install, so the update is refused.
ASSET_NAMES = [
    'yt-dlp',
    'yt-dlp.exe',
    'yt-dlp_macos',
    'yt-dlp_linux',
    'yt-dlp_linux_aarch64',
    'yt-dlp_linux_armv7l.zip',
    'yt-dlp_musllinux',
]


def hashes_from_release(release):
    """Asset name to hex SHA-256, from the release's asset digests."""
    out = {}
    for asset in release.get('assets') or []:
        name = asset.get('name')
        digest = asset.get('digest') or ''
        if name in ASSET_NAMES and digest.startswith('sha256:'):
            out[name] = digest[len('sha256:'):]
    return out


def rewrite_desktop_engine(source, version, hashes):
    """Rewrites pinnedEngineVersion and every listed hash entry."""
    rewritten, count = re.subn(
        r"(static const String pinnedEngineVersion = ')[^']*(';)",
        r'\g<1>%s\g<2>' % version,
        source,
    )
    if count != 1:
        raise ValueError('pinnedEngineVersion not found exactly once')
    for asset, digest in hashes.items():
        pattern = r"('%s':\s*)'[0-9a-f]{64}'" % re.escape(asset)
        rewritten, count = re.subn(
            pattern, r"\g<1>'%s'" % digest, rewritten
        )
        if count != 1:
            raise ValueError('hash entry for %s not found exactly once' % asset)
    return rewritten


def rewrite_gradle(source, version):
    """Rewrites the Chaquopy yt-dlp pin to the same version."""
    rewritten, count = re.subn(
        r'install\("yt-dlp==[^"]*"\)',
        'install("yt-dlp==%s")' % version,
        source,
    )
    if count != 1:
        raise ValueError('yt-dlp pin not found exactly once in gradle')
    return rewritten


def update(version, hashes):
    """Applies the rewrite to the two files. Returns the changed paths."""
    changed = []
    engine_path = ROOT / 'lib' / 'core' / 'engine' / 'desktop_engine.dart'
    gradle_path = ROOT / 'android' / 'app' / 'build.gradle.kts'
    engine_source = engine_path.read_text(encoding='utf-8')
    new_engine = rewrite_desktop_engine(engine_source, version, hashes)
    if new_engine != engine_source:
        engine_path.write_text(new_engine, encoding='utf-8')
        changed.append(str(engine_path))
    gradle_source = gradle_path.read_text(encoding='utf-8')
    new_gradle = rewrite_gradle(gradle_source, version)
    if new_gradle != gradle_source:
        gradle_path.write_text(new_gradle, encoding='utf-8')
        changed.append(str(gradle_path))
    return changed


def main(argv):
    if len(argv) != 2:
        print(__doc__)
        return 2
    try:
        release = json.loads(pathlib.Path(argv[1]).read_text(encoding='utf-8'))
    except (OSError, ValueError) as exc:
        print('Could not read release JSON: %s' % exc)
        return 1
    tag = release.get('tag_name')
    if not isinstance(tag, str) or not tag:
        print('Release JSON has no tag_name')
        return 1
    version = tag.lstrip('v')
    hashes = hashes_from_release(release)
    missing = [asset for asset in ASSET_NAMES if asset not in hashes]
    if missing:
        print('Missing sha256 digests for: %s' % ', '.join(missing))
        return 1
    changed = update(version, hashes)
    if changed:
        print('Updated yt-dlp pin to %s in: %s' % (version, ', '.join(changed)))
    else:
        print('yt-dlp pin already at %s' % version)
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
