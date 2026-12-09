# Character authoring / 500-profile validation

Tested runtime revision: **`9e9e0b5`**, exact **Godot 4.3-stable**.
[Successful CI run](https://github.com/Abdulkadir447/Game/actions/runs/48246993649).
Godot job `148107815424`; Blender job `148107815183`; both successful.
Later evidence-only commits do not imply a new engine run.

## Results

| Suite | Passed | Failed |
|---|---:|---:|
| Python content, assets, rules and packaging | 99 | 0 |
| New character catalogue/creator/roster domain | 51 | 0 |
| New actual creator/directory/checkpoint/rebirth scene | 30 | 0 |
| Existing village gameplay | 139 | 0 |
| World simulation domain / real scene | 77 / 30 | 0 |
| Era B / era foundation / Product A | 76 / 73 / 64 | 0 |
| LifeRun / prototype loop / 3D refuge | 56 / 51 / 50 | 0 |
| Combat / forest / courtyard / desktop | 37 / 31 / 30 / 16 | 0 |

**61 scripts compile, 0 broken. Pixel-effect lifecycle failures: 0.**
The clean packaged project was freshly imported and tested, not the editor-addon
checkout. 3D tests use Xvfb/software OpenGL, not Godot 4.3 dummy mesh storage.
The dense forest remains 1,999 trees / 69 spatial chunks / 136 batches.
Software-renderer capture timing (~1,001ms/frame) is diagnostic only, not a playable
PC-performance benchmark. No Windows executable or physical-PC playtest is claimed.

Checks cover all 1,000 IDs including duplicate spellings, profile/relationship
integrity, older-profile enrichment, memory persistence, draft validation, fresh
roles/traits each body, JSON/checkpoint roundtrips, forged/stale review rejection,
TEST-policy approval freeze, actual menu interactions, protected nearby civilians,
streaming/unloading identities, atomic corrupt-save refusal and 720p layout fit.

The old village test explicitly reset only AcademyStart to test a second role.
It now resets CharacterCreator too **as a test fixture**. Playable same-body roles
remain locked; the test fix does not permit a player role reroll. LineEdit search
coverage emits the real typing signal rather than assuming `.text =` emits it.
Exact-engine validation also caught the reserved `trait` keyword, missed by the
third-party parser; that variable was renamed before these successful runs.

## Actual renderer capture

![Actual character creator, body 2 after same-era rebirth](creator.jpg)

This is a real renderer readback from the scene test, not a concept render or
mock-up. The contrast pass replaced inherited translucent panels with opaque
surfaces after visual inspection. Window **1280×720**; preview **768×432**.
JPEG **37,679 bytes**, reassembled from **17** check-annotation chunks, SHA-256:

`d24897b28032dbca873a1126980affe000b8b7467c371fcceb6a3ca3010a5e69`

`capture.json` records transport metadata. Bytes/hash/full Pillow decode were
verified after reconstruction. Current-deliverable chunks precede legacy captures
to stay within GitHub's observed 50-annotation/job retention limit.

## Deliverable

`exports/Edenvale-Characters-A2-Prototype-Source.zip` — **Godot source**, not EXE/APK.
171 files, 22 reused GLBs, 10,487,232 bytes. SHA-256:

`e0362ebe8b1c853c9c45783571ceacc2b50e4a695623d92c89bb302de2e3966b`

The ZIP retains its legacy internal `KanoDash-Prototype/` folder/project identity
for compatibility. Extract fresh, import `project.godot` in Godot 4.3 and run.
It includes the catalogue, 500 profiles, creator/directory, current guides and
[review draft](../../CHARACTER_REVIEW_DRAFT.md). Tests/caches/editor addons/keys
are not included. ZIP CRC/content counts were checked after building.

## What this evidence does not establish

The roster is **nine existing authored identities + 491 generated profile drafts**.
All trait assignments, even those added to the nine originals, are generated
contextual proposals. These are not 500 unique models/voices/trained NPC AIs or
500 fully simulated economy workers. The prototype has a two-extra-body render
budget; its existing seven-worker economy is unchanged.

The player creator saves usable **drafts**. The eight proposed review checks remain
**unapproved**, and no hosted semantic reviewer/Judge is connected. The successful
review tests use TEST-ONLY rules, not production approvals or Faith weights. Final
A2's approval/spawn/Judge integration is therefore not fully complete. See
[creator guide and scope](../../CHARACTERS_A2.md).
