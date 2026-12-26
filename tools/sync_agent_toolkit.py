#!/usr/bin/env python3
"""Verify pinned, licensed reference subsets; optionally fetch missing files only.

Default/--verify is offline. --fetch uses gh to read exact GitHub blob IDs. It
never executes upstream scripts, enables plugins, or overwrites existing files.
Runtime npm packages are restored separately with npm ci --ignore-scripts.
"""
import argparse
import base64
import hashlib
import json
from pathlib import Path, PurePosixPath
import re
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
LOCK = ROOT / 'tooling/vendor-lock.json'
MAX_FILE_BYTES = 150_000


def destination(root, relative):
    """Confine writes to the dedicated vendor tree, including through symlinks."""
    path = PurePosixPath(relative)
    if path.is_absolute() or '\\' in relative or '..' in path.parts:
        raise ValueError('Unsafe vendor path: ' + relative)
    if path.parts[:2] != ('tooling', 'vendor'):
        raise ValueError('Destination outside tooling/vendor: ' + relative)
    target = root.joinpath(*path.parts)
    anchor = root / 'tooling/vendor'
    if not anchor.resolve().is_relative_to(root.resolve()):
        raise ValueError('Vendor root escapes workspace')
    if any(parent.is_symlink() for parent in [target, *target.parents] if parent != root and root in parent.parents):
        raise ValueError('Refusing symlink in vendor path')
    if not target.resolve().is_relative_to(anchor.resolve()):
        raise ValueError('Vendor path escapes through symlink: ' + relative)
    if target.is_symlink():
        raise ValueError('Refusing symlink destination: ' + relative)
    return target


def validate_entry(entry):
    if not re.fullmatch(r'[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+', entry['repo']):
        raise ValueError('Invalid GitHub owner/repo')
    for key in ['revision', 'git_blob_sha']:
        if not re.fullmatch(r'[0-9a-f]{40}', entry[key]):
            raise ValueError('Invalid pinned Git ID: ' + key)
    if not re.fullmatch(r'[0-9a-f]{64}', entry['sha256']):
        raise ValueError('Invalid SHA-256')
    if not isinstance(entry['size'], int) or not 0 < entry['size'] <= MAX_FILE_BYTES:
        raise ValueError('File exceeds reference size budget')


def check_bytes(entry, data):
    if len(data) != entry['size']:
        raise ValueError('Size mismatch: ' + entry['destination'])
    if hashlib.sha256(data).hexdigest() != entry['sha256']:
        raise ValueError('SHA-256 mismatch: ' + entry['destination'])
    git_hash = hashlib.sha1(b'blob ' + str(len(data)).encode() + b'\0' + data).hexdigest()
    if git_hash != entry['git_blob_sha']:
        raise ValueError('Git blob mismatch: ' + entry['destination'])


def sync(root=ROOT, fetch=False, lock=None):
    manifest = json.loads((lock or (root / 'tooling/vendor-lock.json')).read_text())
    if manifest['schema'] != 1:
        raise ValueError('Unsupported lock schema')
    seen = set()
    for entry in manifest['files']:
        validate_entry(entry)
        if entry['destination'] in seen:
            raise ValueError('Duplicate destination')
        seen.add(entry['destination'])
        target = destination(root, entry['destination'])
        if target.exists():
            # A modified file is an error, not permission to overwrite user edits.
            check_bytes(entry, target.read_bytes())
            continue
        if not fetch:
            raise FileNotFoundError(str(target) + ' (restore with --fetch)')
        response = subprocess.run(
            ['gh', 'api', f"repos/{entry['repo']}/git/blobs/{entry['git_blob_sha']}"],
            check=True, capture_output=True, text=True, timeout=45,
        )
        obj = json.loads(response.stdout)
        if obj.get('encoding') != 'base64' or obj.get('size') != entry['size']:
            raise ValueError('Unexpected GitHub blob response')
        data = base64.b64decode(obj['content'])
        check_bytes(entry, data)
        target.parent.mkdir(parents=True, exist_ok=True)
        # Exclusive creation avoids accidentally clobbering a concurrent edit.
        with target.open('xb') as handle:
            handle.write(data)
    return len(seen)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    action = parser.add_mutually_exclusive_group()
    action.add_argument('--verify', action='store_true', help='Offline integrity check (default)')
    action.add_argument('--fetch', action='store_true', help='Fetch missing blobs from GitHub; never overwrite')
    args = parser.parse_args()
    try:
        count = sync(fetch=args.fetch)
    except (OSError, ValueError, KeyError, subprocess.SubprocessError) as error:
        print('Toolkit verification failed:', error, file=sys.stderr)
        return 1
    print(f'Verified {count} pinned reference files (size, SHA-256 and Git blob SHA).')
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
