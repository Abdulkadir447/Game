# How to Play — Aether Isle (v3)

You begin in a neural capsule. The login is a **full dive** — cyan System
text, a `[ SYSTEM ]` window calling you *Player* — and then you open your
eyes **first person** in a small beginner village. Past its palisade, the
whole island is a forest full of monsters.

**v3 is the full visual rework.** Everything you see is textured PBR
material: timber-framed plaster houses with tile roofs and glowing windows,
a stone temple with an eternal flame, a forge that lights its own smithy.
The island's ground is coloured per vertex from the biome rules — grass in the
clearings, forest floor under the trees, packed earth on the paths, sand at
the shore, grey rock on the cliffs — so the land reads as one continuous,
varied island rather than a flat sheet. Beyond the beach an animated ocean
carries sun glints and shoreline foam. Pines and oaks sway in the wind, with
ferns and wildflowers underneath. The ground itself is generated in layers —
continental shape, rolling hills, ridged mountain ranges and walking-scale
detail — then run through a thermal-erosion pass so slopes relax into valleys
and crests. Steep faces turn to bare rock and the high peaks carry snow, while
the beginner village sits in a gentle green meadow with hills rising right
behind the palisade. Days have a warm sun over a blue sky;
nights have a cool moon, lanterns glowing in the village and fog on the
water. Characters — you, every villager, every enemy — are fully modelled
and **animated**: arms and legs swing when they walk, blades arc when they
strike, bodies crumple when they fall.

**Character creation (v3): choose MALE or FEMALE.** The creation screen
shows your avatar as a live 3D model in an A-pose — body type, skin tone,
hair colour, hair style and your class outfit, all rotating on a plinth
while you pick. Body shape is cosmetic only; it never changes your stats.

**The Status window (C) now shows your ENTIRE BODY standing in an A-pose**
inside the panel — drag it to rotate — with your equipped weapon displayed
beside your hand.

## Controls

| Input | Action |
| --- | --- |
| **W A S D** | Move (A/D strafe, S backpedal) |
| **Mouse** | Look around (first person — you ARE the eyes) |
| **Shift** | Sprint (drains stamina; disabled while overweight) |
| **Space** | Jump / swim up |
| **Ctrl** | Crouch — enemies detect you at a third of the range (stealth). **While sprinting: slide.** |
| **Alt** | Dodge — a burst of invulnerability, costs stamina |
| **Left mouse** | Attack — with your weapon, or **bare fists** when stowed |
| **V** | Heavy attack (haymaker when unarmed) — slower, more damage, staggers |
| **X** | **Stow / draw your weapon — every class can fight hand to hand** |
| **Right mouse (hold)** | Block — halves frontal physical damage, costs stamina |
| **Right mouse (just before a hit)** | Manual parry — negates the hit and staggers the attacker |
| **Q / E / R** | Your **3 active skills** (rank them up with skill points) |
| **F** | Interact — talk, gather, fish, open chests, rest, attune waystones, take crystals |
| **1 / 2 / 3** | Drink health / mana / food |
| **C** | **Status window** — your full body in an **A-pose** (drag to rotate), identity, attribute chart, skills, passive, affinity |
| **I** or **Tab** | **Inventory — exactly 10 slots, stacks of max 5** |
| **J** | Quest journal — track quests here (tracked quest shows on the HUD) |
| **M** | Map of the isle — discovered landmarks, attuned waystones, **fast travel** |
| **Esc** | Pause — resume, save, settings, quit to menu |

## Hand-to-hand (every class, even the mage)

Press **X** at any time: the staff, bow or shield goes away and the fists
come up. The unarmed combo is **jab → jab → cross → hook** — fast, short
reach, and the hook stuns and crits more often. Heavy unarmed is a
**haymaker**. It scales with STR and AGI, so any class can punch its way
out of trouble.

## The six classes — 3 active skills + 1 passive each

| Class | Skills (Q / E / R) | Passive |
| --- | --- | --- |
| **Swordsman / Warrior** | Whirlwind · Lunging Strike · Battle Fury | **Blade Discipline** +10% melee, +5% block |
| **Archer / Ranger** | Piercing Shot · Arrow Rain · Leaping Volley | **Eagle Eye** +15% crit chance |
| **Assassin / Rogue** | Shadow Step · Smoke Veil · Venom Strike | **Backstabber** +25% stealth damage |
| **Mage / Sorcerer** | Magic Bullet · Magic Barrier · **Affinity spell** | **Attunement** +20% affinity damage, +30% mana regen |
| **Tank / Guardian** | Shield Parry · Taunt · Shield Bash | **Immovable** +20% max health |
| **Healer / Cleric** | Mending Light · Holy Bolt · Benediction | **Grace** +25% healing, +10% max mana |

**Mage affinity**: choosing the mage **rolls one of four affinities —
fire, water, earth or wind** (a chance, not a choice). Your third skill
becomes **Fireball** (burn), **Water Ball** (slow), **Earth Spikes**
(close-range stun) or **Wind Gale** (piercing gust). The Status window
shows which affinity resonated with you.

**Tank parry rule**: Shield Parry opens a stance for ~1.6 s. **Land the
parry and the skill stays ready — no cooldown.** Whiff it and the skill
goes on its 8-second cooldown. Skill beats spam.

## Magic crystals and the 10-slot bag

Killed monsters have a **chance to drop a magic crystal** — a glowing
pickup. The rules of the bag are strict:

- The bag is **exactly 10 slots**.
- A stack holds **at most 5** of the same item.
- **"Same crystal" = same monster AND same rank.** Wolf rank-1 crystals
  share a stack; a bandit crystal takes a **different slot**; a rank-2
  skeleton crystal takes yet another. More than 5 spills into a new slot.
- Quest items ride in a separate pouch, so a full bag can never break a
  quest.

Borin buys crystals and wants three different kinds for his codex; Maren
wants wolf crystals for hers; the Warden's crystal ends the story.

## The isle

- **The beginner village (Oakheart)** is small — everything sits inside a
  palisade: Elder Maren (quests), Borin the merchant, Ketta the smith,
  Priestess Amara (temple), Mara (inn), Captain Aldric (trainer), Tobin
  the forager, Sigrid the hunter and Leif the lookout. Nine villagers, one
  gate.
- **Everything past the palisade is monster forest.** The further from the
  village you walk, the worse it gets: **wolves** prowl just past the tree
  line, **bandits and their archers** hold the mid-forest, **skeletons**
  walk the deep wood, and rank 3–5 horrors (and the Ashen Warden) wait at
  the edge of the world. Every monster shows its **rank** over its head.
- **Points of interest in the forest**: the Bandit Glade, the Whispering
  Ruins (and their guardian), Mirrorlake.
- **Waystones** (blue runestones): press F once to attune (+15 XP), then
  fast-travel between attuned stones from the map (M).
- **Night** (after 20:00): lanterns light the village; the forest gets
  hungrier.

## Rules of the road

- **Death** wakes you at Amara's temple in the village, whole, minus a
  10% gold tithe. Quest progress is never lost.
- The game **autosaves** silently every 5 minutes and when you rest at the
  inn; save manually any time from **Esc → Save Game**.
- **Overweight?** Carry limit is 20 + STR×2.5 + VIT×0.5. Over it you
  cannot sprint.
- Weapon upgrades at Ketta's forge: tier 1 → 2 → 3, each needs gold and ore.
- Defeating the **Ashen Warden** deep in the forest and bringing its
  crystal home to Elder Maren completes the story — the isle then stays
  open for free play.

## For the floor spec (4 GB RAM / 1.10 GHz)

Defaults are tuned for you: 30 fps cap, render scale 0.75, short view
distance, shadows off. In **Settings** you can lower render scale to 0.5 if
the shore still stutters, or raise everything on a stronger machine. If the
mouse feels heavy, nudge mouse sensitivity in the same menu.
