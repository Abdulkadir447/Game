// Original seeded selection of CC0 plinkfx definitions. Run agent-side only.
import { render, wav } from 'plinkfx';
import { mkdir, writeFile, copyFile } from 'node:fs/promises';
const output = new URL('../../assets/audio/demo/', import.meta.url);
await mkdir(output, {recursive: true});
for (const name of ['swing', 'sword-hit', 'spell-cast', 'step-stone', 'hurt', 'confirm']) {
  await writeFile(new URL(`${name}.wav`, output), wav(render(name, {seed: 0, sampleRate: 48000}), 48000));
}
await copyFile(new URL('node_modules/plinkfx/LICENSE-SOUNDS', import.meta.url), new URL('LICENSE-SOUNDS.txt', output));
console.log('Baked six CC0 WAV files; no runtime Node dependency.');
