#!/usr/bin/env python3
"""Create a clean Godot-source ZIP (3D default, 2D fallbacks retained). This is NOT an APK.

Uses only Python stdlib. No addons, keys, downloads, caches or Git metadata.
"""
import argparse
import json
from pathlib import Path
from zipfile import ZipFile, ZipInfo, ZIP_DEFLATED

ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / 'exports/KanoDash-Prototype.zip'


def runtime_files():
    files = [ROOT / name for name in [
        'project.godot', 'default_bus_layout.tres', 'icon.svg',
        'tools/blender/build_refuge_kit.py', 'tools/local_death_settlement.py', 'docs/BLENDER_PIPELINE.md',
        'docs/DEMO_DESIGN.md', 'docs/REFUGE_PROTOTYPE.md', 'docs/POWER_TRANCHE.md', 'docs/CREATION_BLOCK.md',
        'docs/models/REPLACEMENT.md', 'docs/FOREST_REFERENCE.md',
        'docs/models/ARCHIVE_REPLACEMENT.md', 'docs/SYSTEMS_RULEBOOK.md', 'docs/PRODUCT_A.md', 'docs/ERA_SYSTEM.md', 'docs/WORLD_SIMULATION.md', 'docs/CHARACTERS_A2.md', 'docs/CHARACTER_REVIEW_DRAFT.md', 'docs/RULEBOOK_V1.md', 'docs/IMPLEMENTATION_STATUS.md', 'docs/models/HUMAN_BASE_LICENSE_REGISTER.md',
    ]]
    for folder in ['assets', 'autoload', 'scenes', 'scripts', 'edenvale_judge']:
        files.extend(p for p in (ROOT / folder).rglob('*')
                     if p.is_file() and p.suffix not in ['.import', '.pyc']
                     and '__pycache__' not in p.parts)
    # Include the audited manual reference and failure/transport evidence. The
    # package manifest hashes this ZIP externally, so never include it in itself.
    for evidence in ['manual-life', 'player-readiness']:
        files.extend(p for p in (ROOT / 'docs/validation' / evidence).rglob('*')
                     if p.is_file() and p.name != 'source-package.json')
    return sorted(files)


def build(output=OUTPUT):
    output.parent.mkdir(parents=True, exist_ok=True)
    with ZipFile(output, 'w', compression=ZIP_DEFLATED, compresslevel=9) as archive:
        for path in runtime_files():
            info = ZipInfo('KanoDash-Prototype/' + path.relative_to(ROOT).as_posix(),
                           date_time=(2026, 12, 3, 0, 0, 0))
            info.compress_type = ZIP_DEFLATED
            archive.writestr(info, path.read_bytes())
        info = ZipInfo('KanoDash-Prototype/README.md', date_time=(2026, 12, 3, 0, 0, 0))
        info.compress_type = ZIP_DEFLATED
        readme = ('> Rules authority: [approved v1](docs/RULEBOOK_V1.md). The village has separate legacy and provisional local/manual v1 economies; [exact runtime status](docs/IMPLEMENTATION_STATUS.md). Human sources are reference-only, not runtime replacements. [Unscripted human playtest handoff](docs/validation/player-readiness/HUMAN_PLAYTEST.md).\n\n' + (ROOT / 'docs/3D_PROTOTYPE.md').read_text())
        for guide in ['DEMO_DESIGN.md', 'REFUGE_PROTOTYPE.md', 'models/REPLACEMENT.md', 'FOREST_REFERENCE.md', 'models/ARCHIVE_REPLACEMENT.md', 'PRODUCT_A.md', 'ERA_SYSTEM.md', 'WORLD_SIMULATION.md', 'CHARACTERS_A2.md', 'CHARACTER_REVIEW_DRAFT.md']:
            readme = readme.replace('](' + guide + ')', '](docs/' + guide + ')')
        archive.writestr(info, readme.encode())
    return output


def launch_pool_ready(pool=None):
    if pool is None:
        pool = json.loads((ROOT / 'assets/rules/eligible_powers_v1.json').read_text())
    required = json.loads((ROOT / 'assets/rules/rulebook_v1.json').read_text())['luck']['minimum_launch_pool']
    entries = pool.get('entries', [])
    ids = [e.get('id') for e in entries]
    return (len(entries) >= required and len(set(ids)) == len(ids)
            and all(isinstance(i, str) and i for i in ids)
            and all(e.get('built') is True and e.get('tested') is True and e.get('setting_fit') is True
                    and e.get('implementation') and e.get('test_receipt') for e in entries))


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--launch', action='store_true', help='enforce the forty-power launch gate, not playtest admission')
    args = parser.parse_args()
    if args.launch and not launch_pool_ready():
        parser.error('Launch blocked: requires at least40 unique built/tested setting-fit powers. Eight admits playtest only.')
    path = build()
    print(f'{path.relative_to(ROOT)}: {path.stat().st_size:,} bytes (Godot source, not APK)')
