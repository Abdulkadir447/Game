// Seeded selection of third-party CC0 plinkfx definitions. Run agent-side only.
import { render, wav } from 'plinkfx';
import { mkdir, writeFile, copyFile } from 'node:fs/promises';
import { createHash } from 'node:crypto';
const output = new URL('../../assets/audio/demo/', import.meta.url);
await mkdir(output, {recursive: true});
const files = [];
for (const name of ['swing', 'sword-hit', 'spell-cast', 'step-stone', 'hurt', 'confirm'].sort()) {
  const samples = render(name, {seed: 0, sampleRate: 48000});
  const bytes = wav(samples, 48000);
  await writeFile(new URL(`${name}.wav`, output), bytes);
  files.push({file: `${name}.wav`, definition: name, seed: 0, sample_rate: 48000,
    channels: 1, frames: samples.length, sha256: createHash('sha256').update(bytes).digest('hex')});
}
await copyFile(new URL('node_modules/plinkfx/LICENSE-SOUNDS', import.meta.url), new URL('LICENSE-SOUNDS.txt', output));
await writeFile(new URL('PROVENANCE.json', output), JSON.stringify({
  generator: 'plinkfx', version: '0.3.0', license: 'CC0-1.0',
  source: 'https://github.com/maximilianfeix/plinkfx',
  rebuild: 'node tooling/agent/bake-demo-audio.mjs', files
}, null, 2) + '\n');
console.log('Baked six CC0 WAV files with provenance; no runtime Node dependency.');
