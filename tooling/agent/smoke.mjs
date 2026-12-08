// Offline agent-tool smoke checks. Exports go to ignored exports/, not the game.
import assert from 'node:assert/strict';
import { mkdir, writeFile, readFile } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';
import path from 'node:path';

// These tools should work without accounts/network after installation. Block
// fetch during this test; this is a regression check, not a general OS sandbox.
globalThis.fetch = () => { throw new Error('Network fetch is forbidden in offline smoke tests'); };
const { render, wav, names } = await import('plinkfx');
const { loadSculta, exportMesh, renderPng } = await import('sculta-3d');
const { MeshoptEncoder, MeshoptDecoder } = await import('meshoptimizer');
const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const output = path.join(root, 'exports/agent-toolkit');
await mkdir(output, { recursive: true });
const report = { schema: 1, node: process.version, offline_fetch_blocked: true, checks: [], outputs: [] };

for (const name of ['click', 'confirm', 'equip', 'sword-hit', 'swing', 'spell-cast', 'step-stone', 'hurt']) {
  assert(names.includes(name), `Missing catalog sound ${name}`);
  const samples = render(name, { seed: 0, sampleRate: 48000 });
  const again = render(name, { seed: 0, sampleRate: 48000 });
  assert(samples.length > 480 && samples.length < 48000 * 10);
  assert.deepEqual(samples, again, `Non-deterministic sound ${name}`);
  let peak = 0;
  for (const value of samples) {
    assert(Number.isFinite(value));
    peak = Math.max(peak, Math.abs(value));
  }
  assert(peak > 0 && peak <= 1, `Invalid peak ${peak} in ${name}`);
  const bytes = wav(samples, 48000);
  const data = Buffer.from(bytes);
  assert.equal(data.toString('ascii', 0, 4), 'RIFF');
  assert.equal(data.toString('ascii', 8, 12), 'WAVE');
  assert.equal(data.readUInt32LE(24), 48000);
  await writeFile(path.join(output, `${name}.wav`), data);
  report.outputs.push({ file: `${name}.wav`, bytes: data.length, duration_seconds: samples.length / 48000, peak });
}
report.checks.push(`plinkfx: ${names.length} named sounds available; 8 deterministic 48kHz mono WAV exports, finite/unclipped`);
await writeFile(path.join(output, 'LICENSE-SOUNDS'), await readFile(new URL('./node_modules/plinkfx/LICENSE-SOUNDS', import.meta.url)));

// Original test geometry only. Not upstream examples, character assets or game art.
const code = 'units("m")\ncrate = box(1.2, 0.8, 0.8) | bevel(vertical, 0.04) | mat("wood", color=(0.45, 0.28, 0.12), roughness=0.8)';
const engine = await loadSculta();
const session = engine.createSession();
try {
  session.eval(code, { strict: true });
  const invariants = session.invariants('crate');
  assert.equal(invariants.watertight, true);
  assert.equal(invariants.non_manifold_edges, 0);
  assert(invariants.volume > 0);
  report.sculta_invariants = invariants;
} finally {
  session.free();
}
const glb = Buffer.from(await exportMesh(code, 'glb', { strict: true }));
assert.equal(glb.toString('ascii', 0, 4), 'glTF');
assert.equal(glb.readUInt32LE(4), 2);
assert.equal(glb.readUInt32LE(8), glb.length);
const jsonSize = glb.readUInt32LE(12);
assert.equal(glb.readUInt32LE(16), 0x4E4F534A);
const gltf = JSON.parse(glb.subarray(20, 20 + jsonSize).toString());
assert(gltf.meshes.length > 0);
assert(!gltf.buffers.some(buffer => buffer.uri), 'Test model must be self-contained');
const png = Buffer.from(await renderPng(code, 384, { strict: true, view: 'iso' }));
assert(png.subarray(0, 8).equals(Buffer.from([137, 80, 78, 71, 13, 10, 26, 10])));
await writeFile(path.join(output, 'crate.glb'), glb);
await writeFile(path.join(output, 'crate.png'), png);
await writeFile(path.join(output, 'crate.sculta'), code + '\n');
report.outputs.push({ file: 'crate.glb', bytes: glb.length }, { file: 'crate.png', bytes: png.length });
report.checks.push('sculta: CPU/WASM strict manifold evaluation, self-contained GLB and PNG export (no Blender/GPU/server)');

await Promise.all([MeshoptEncoder.ready, MeshoptDecoder.ready]);
const vertices = new Uint8Array(new Float32Array([0, 0, 0, 1, 0, 0, 0, 1, 0]).buffer);
const packed = MeshoptEncoder.encodeVertexBuffer(vertices, 3, 12);
const restored = new Uint8Array(vertices.length);
MeshoptDecoder.decodeVertexBuffer(restored, 3, 12, packed);
assert.deepEqual(restored, vertices);
report.checks.push('meshoptimizer: vertex-buffer encode/decode round-trip is byte-identical');
report.limits = [
  'No game feature, plugin, controller, camera, input, save or renderer setting was changed.',
  'Smoke geometry/audio is not installed in game assets; listening/art review is separate.',
  'No .blend export attempted with Sculta; that bridge can require Blender. Full bpy pipeline remains in existing cloud CI.',
  'Only local WASM/PCM operations tested; no MCP/browser/deployment/AAA performance claim.'
];
await writeFile(path.join(output, 'smoke-report.json'), JSON.stringify(report, null, 2) + '\n');
console.log(JSON.stringify(report, null, 2));
