#!/usr/bin/env python3
"""Ordered public ~1B Q4 acquisition only. Stops at first real GGUF; no mock/fourth source.

Run in the assistant sandbox, not on the user's PC. Weights and CLI archives stay
under .cache. An unavailable Ollama CLI/server is recorded as failure, not inference.
"""
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import time

ROOT = Path(__file__).resolve().parents[1]
CACHE = ROOT / '.cache/model-acquisition'
REPORT = ROOT / 'docs/validation/creation-block/acquisition.json'
REPO = 'TheBloke/TinyLlama-1.1B-Chat-v1.0-GGUF'
FILE = 'tinyllama-1.1b-chat-v1.0.Q4_K_M.gguf'


def run(command, env, timeout=100):
    start = time.monotonic()
    try:
        p = subprocess.run(command, cwd=ROOT, env=env, capture_output=True, text=True, timeout=timeout)
        return {'command': command, 'exit_code': p.returncode, 'seconds': round(time.monotonic()-start, 3),
                'stdout': p.stdout, 'failure_text': p.stderr if p.returncode else ''}
    except FileNotFoundError as e:
        return {'command': command, 'exit_code': 127, 'seconds': round(time.monotonic()-start, 3), 'stdout': '', 'failure_text': str(e)}
    except subprocess.TimeoutExpired as e:
        def text(v):
            return v.decode(errors='replace') if isinstance(v, bytes) else v or ''
        return {'command': command, 'exit_code': 124, 'seconds': round(time.monotonic()-start, 3),
                'stdout': text(e.stdout), 'failure_text': text(e.stderr) + '\nAcquisition command timed out.'}


def gguf(path):
    if not path.is_file():
        return False
    with path.open('rb') as f:
        return f.read(4) == b'GGUF'


def main():
    CACHE.mkdir(parents=True, exist_ok=True)
    REPORT.parent.mkdir(parents=True, exist_ok=True)
    if REPORT.exists():
        raise SystemExit('Report already exists; do not silently repeat acquisition or its ordered attempts.')
    env = os.environ.copy()
    for key in ['HF_TOKEN', 'HUGGING_FACE_HUB_TOKEN', 'MODELSCOPE_API_TOKEN']:
        env.pop(key, None)
    env.update(HF_HUB_DISABLE_IMPLICIT_TOKEN='1', HF_HUB_DISABLE_TELEMETRY='1', HF_HUB_DISABLE_XET='1',
               HF_HUB_ETAG_TIMEOUT='8', HF_HUB_DOWNLOAD_TIMEOUT='15', MODELSCOPE_CACHE=str(CACHE/'modelscope'),
               HF_HOME=str(CACHE/'hf-home'))
    report = {'purpose': 'ordered public ~1B Q4 acquisition for 50-call transport check', 'attempts': [],
              'success': False, 'transport': 'unverified', 'quality': 'unmeasured', 'model_calls': 0}

    def record(name, result, path=None):
        row = dict(source=name, **result)
        if path and gguf(path):
            if not path.is_relative_to(ROOT):
                saved = CACHE / 'ollama-acquired.gguf'
                shutil.copyfile(path, saved)
                path = saved
            with path.open('rb') as f:
                sha = hashlib.file_digest(f, 'sha256').hexdigest()
            row.update(success=True, file=str(path.relative_to(ROOT)), bytes=path.stat().st_size, sha256=sha)
            report.update(success=True, file=row['file'], bytes=row['bytes'], sha256=row['sha256'])
        else:
            row['success'] = False
            if row['exit_code'] == 0:
                row['failure_text'] += '\nCommand completed but no GGUF file was acquired.'
        report['attempts'].append(row)
        REPORT.write_text(json.dumps(report, indent=2)+'\n')
        print(name, row['exit_code'], 'success' if row['success'] else 'failed', flush=True)
        return row['success']

    hf = str(Path(sys.executable).parent/'hf')
    target = CACHE/'hf'
    if record('Hugging Face', run([hf, 'download', REPO, FILE, '--local-dir', str(target)], env), target/FILE):
        return
    bootstrap = None
    executable = shutil.which('ollama')
    if executable is None:
        # Tool bootstrap only, NOT another weights source. Pinned official release.
        bootstrap = run(['curl', '--fail', '--location', '--max-time', '40', '-o', str(CACHE/'ollama-linux-amd64.tar.zst'),
                         'https://github.com/ollama/ollama/releases/download/v0.40.21/ollama-linux-amd64.tar.zst'], env, 45)
        if bootstrap['exit_code'] == 0:
            extracted = CACHE/'ollama-cli'
            extracted.mkdir(exist_ok=True)
            unpack = run(['tar', '--zstd', '-xf', str(CACHE/'ollama-linux-amd64.tar.zst'), '-C', str(extracted), 'bin/ollama'], env, 45)
            bootstrap['unpack'] = unpack
            if (extracted/'bin/ollama').is_file():
                executable = str(extracted/'bin/ollama')
    result = run([executable or 'ollama', 'pull', 'tinyllama:1.1b-chat-v1-q4_K_M'], env)
    if bootstrap:
        result['cli_bootstrap'] = bootstrap
    # Ollama model files use SHA-named blobs. Identify real GGUF only after pull success.
    blob = None
    if result['exit_code'] == 0:
        blob_dir = Path(env.get('OLLAMA_MODELS', str(Path.home()/'.ollama/models')))/'blobs'
        manifest = blob_dir.parent/'manifests/registry.ollama.ai/library/tinyllama/1.1b-chat-v1-q4_K_M'
        if manifest.is_file():
            layers = json.loads(manifest.read_text()).get('layers', [])
            digest = next((x['digest'] for x in layers if x.get('mediaType') == 'application/vnd.ollama.image.model'), '')
            candidate = blob_dir/digest.replace(':', '-')
            blob = candidate if gguf(candidate) else None
    if record('Ollama', result, blob):
        return
    code = ('from modelscope.hub.file_download import model_file_download; '
            f'print(model_file_download({REPO!r}, {FILE!r}, cache_dir={str(CACHE/"modelscope")!r}))')
    result = run([sys.executable, '-c', code], env)
    blob = next((p for p in (CACHE/'modelscope').rglob(FILE) if gguf(p)), None)
    if record('ModelScope', result, blob):
        return
    report['stopped'] = 'All three prescribed attempts failed. No fourth source attempted. No stub or model call.'
    REPORT.write_text(json.dumps(report, indent=2)+'\n')
    print(report['stopped'])


if __name__ == '__main__':
    main()
