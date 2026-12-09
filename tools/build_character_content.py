#!/usr/bin/env python3
"""Reproducible content drafts from the user's exact ordered traits; no model calls.

500 named profiles != 500 unique models, trained adapters or approved personalities.
Re-running must be explicit: runtime loads the checked-in JSON, never regenerates it.
"""
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / 'assets/characters/traits.user.txt'
ORIGINALS = [
    ('Imani', 32, 'trail ranger', [2.4, 0, -13.8], 'Keeps Linden Vale’s north trail open and offers optional contracts.'),
    ('Mira', 36, 'market keeper', [5.2, 0, 1.8], 'Maintains the market and shares warm meals with travellers.'),
    ('Orin', 72, 'retired teacher', [-5.2, 0, 9.6], 'Teaches caution from a lifetime of watching the forest road.'),
    ('Tavi', 34, 'woodworker', [-6.7, 0, -7], 'Repairs village tools and keeps a practice dummy for beginners.'),
    ('Edda', 68, 'gardener', [7, 0, 9.5], 'Tends herbs and warns visitors to respect dangerous clearings.'),
    ('Nia', 11, 'student', [-1.7, 0, 4.3], 'Races Ben around the village square and stays inside the fence.'),
    ('Ben', 12, 'student', [2.3, 0, 9], 'Dreams of exploring the pass but plays safely in the village today.'),
    ('Sefu', 43, 'farmer', [29, 0, 8], 'Works the wheat rows and wants reliable trade with neighbouring towns.'),
    ('Lale', 27, 'village resident', [-2, 0, -3], 'Visits the well and notices the changing rhythms of the square.'),
]
FIRST = 'Adara Belen Caden Dalia Elian Farah Garen Hana Idris Jora Kellan Liora Merek Nadira Oren Petra Qadir Rhea Soren Tala Ulric Veda Wren Xara Yara Zerin Amara Brin Corin Dena Esen Femi'.split()
LAST = 'Ashbrook Bellreed Cedarwell Dawnfield Elmward Fernvale Greenhollow Hearthford Ironleaf Juniperfall Kestrelbank Lindenmere Mossbridge Northwillow Oakfen Pinewatch'.split()
JOBS = ['seed keeper', 'potter', 'weaver', 'stoneworker', 'herbalist', 'carpenter', 'scribe', 'cook', 'cartwright', 'mapmaker', 'beekeeper', 'basket maker', 'water keeper', 'scholar', 'trail guide', 'storekeeper']
GOALS = ['restore the shared tool store', 'keep a reliable seed reserve', 'record the changing forest paths', 'start an evening reading circle', 'improve community food storage', 'repair a neglected footbridge', 'learn a new material-working procedure', 'settle a dispute without violence', 'catalogue useful local plants', 'share a practical discovery', 'open a small cooperative workshop', 'organise help for isolated neighbours']
HOMES = {'linden': (0, 8), 'woodcutters': (34, -68), 'herb_glade': (-29, -48)}


def build():
    labels = SOURCE.read_text().splitlines()
    assert len(labels) == 1000 and all(label and label == label.strip() for label in labels)
    catalogue = {'schema': 1, 'version': 'user-traits-1000-v1', 'source': 'User-supplied numbered list; line N in traits.user.txt is source entry N.',
                 'source_sha256': hashlib.sha256(SOURCE.read_bytes()).hexdigest(),
                 'semantic_rules_approved': False, 'scoring_weights': None,
                 'traits': [{'id': f'trait_{i:04}', 'source_index': i, 'label': label} for i, label in enumerate(labels, 1)]}
    profiles = []
    for index in range(500):
        if index < len(ORIGINALS):
            name, age, job, position, biography = ORIGINALS[index]
            identity, home, state = name, 'linden', 'authored'
        else:
            i = index - len(ORIGINALS)
            name = FIRST[i % len(FIRST)] + ' ' + LAST[i // len(FIRST)]
            age, job = 18 + (i * 7) % 57, JOBS[i % len(JOBS)]
            home = list(HOMES)[(i // 8) % 3]
            x, z = HOMES[home]
            # Start points remain inside existing reserved settlement clearings.
            position = [x + ((i % 7) - 3) * 0.7, 0, z + (((i // 7) % 7) - 3) * 0.7]
            identity, state = f'npc_{index + 1:04}', 'generated'
            biography = (f'{name}, a {job} based at {home.replace("_", " ")}, keeps a personal ledger of local obligations. '
                         f'At {age}, their current project is to {GOALS[i % len(GOALS)]}. '
                         f'They arrived by the {list(["river path", "old quarry road", "eastern trail", "market route"])[i % 4]} '
                         f'and keep an annotated {list(["seed pouch", "route notebook", "tool roll", "recipe folio", "plant journal"])[i % 5]}.')
        traits = [
            {'trait_id': f'trait_{2 * index + 1:04}', 'context': 'In familiar, low-pressure community situations.'},
            {'trait_id': f'trait_{2 * index + 2:04}', 'context': 'When stressed or dealing with unfamiliar authority; a tension to explore, not a moral score.'},
        ]
        profiles.append({'id': identity, 'name': name, 'biography': biography, 'content_state': state,
                         'position': position, 'age': age, 'home': home, 'occupation': job,
                         'traits': traits, 'goals': [GOALS[index % len(GOALS)], GOALS[(index + 5) % len(GOALS)]],
                         'schedule': ['morning: community square', 'midday: local work or study', 'evening: shared meal', 'night: home'],
                         'relationships': [], 'persona_source': 'generated_contextual_draft_from_user_traits',
                         'trait_catalogue_hash': hashlib.sha256((json.dumps(catalogue, ensure_ascii=False, indent=2) + '\n').encode()).hexdigest(),
                         'appearance': {'kind': 'child' if age < 16 else ('elder' if age >= 65 else 'villager'), 'palette': index % 12}})
    for i, profile in enumerate(profiles):
        profile['relationships'] = [{'entity_id': profiles[(i + 1) % 500]['id'], 'kind': 'neighbour'},
                                    {'entity_id': profiles[(i + 37) % 500]['id'], 'kind': 'acquaintance'}]
    data = {'schema': 1, 'version': 'initial-500-profiles-v1', 'trait_catalogue_version': catalogue['version'],
            'authorship': 'Nine existing authored identities plus 491 generated profile drafts. All trait/context assignments are generated drafts awaiting content review.',
            'unique_models': False, 'trained_npc_models': False, 'profiles': profiles}
    return catalogue, data


def write():
    catalogue, profiles = build()
    for name, data in [('trait_catalogue.json', catalogue), ('initial_roster.json', profiles)]:
        (SOURCE.parent / name).write_text(json.dumps(data, ensure_ascii=False, indent=2) + '\n')
    print(f'{len(catalogue["traits"])} source entries; {len(profiles["profiles"])} persistent character profiles')


if __name__ == '__main__':
    write()
