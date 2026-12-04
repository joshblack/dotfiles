import assert from 'node:assert/strict';
import {
  mkdtempSync,
  mkdirSync,
  readFileSync,
  rmSync,
  symlinkSync,
  writeFileSync,
} from 'node:fs';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { spawnSync } from 'node:child_process';
import { test } from 'node:test';

const launcher = resolve(import.meta.dirname, 'start');
const config = JSON.parse(readFileSync(
  resolve(import.meta.dirname, '../lsp-config.json'), 'utf8',
));

function fixture(t) {
  const root = mkdtempSync(join(tmpdir(), 'copilot-lsp-'));
  t.after(() => rmSync(root, { recursive: true, force: true }));
  const home = join(root, 'home with spaces');
  const project = join(root, 'project');
  const bin = join(root, 'bin');
  for (const directory of [home, project, bin]) {
    mkdirSync(directory, { recursive: true });
  }
  mkdirSync(join(home, '.copilot'));
  symlinkSync(import.meta.dirname, join(home, '.copilot/lsp'), 'dir');
  symlinkSync('/bin/bash', join(bin, 'bash'));
  const env = {
    HOME: home,
    PATH: bin,
    XDG_DATA_HOME: join(home, '.local/share'),
    NVIM_APPNAME: 'nvim',
  };
  return {
    env,
    project,
    bin,
    server(directory, name, version, label = name) {
      mkdirSync(directory, { recursive: true });
      writeFileSync(join(directory, name), [
        '#!/bin/bash',
        'if [[ "${1:-}" == "--version" ]]; then',
        `  echo 'Version ${version}'`,
        'else',
        `  printf '${label}:%s\\n' "$*"`,
        'fi',
        '',
      ].join('\n'), { mode: 0o755 });
    },
    run(language) {
      const definition = config.lspServers[language];
      const args = definition ? ['-c', definition.bash] : [launcher, language];
      return spawnSync('/bin/bash', args, {
        cwd: project,
        env,
        encoding: 'utf8',
      });
    },
  };
}

test('prefers project TypeScript and forwards stdio flags', (t) => {
  const f = fixture(t);
  f.server(join(f.project, 'node_modules/.bin'), 'tsc', '7.0.0', 'local');
  f.server(f.bin, 'tsc', '7.1.0', 'global');
  const result = f.run('typescript');
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stdout, 'local:--lsp --stdio\n');
});

test('skips old project TypeScript and uses Mason with XDG/NVIM overrides', (t) => {
  const f = fixture(t);
  f.env.XDG_DATA_HOME = join(f.env.HOME, 'custom data');
  f.env.NVIM_APPNAME = 'custom-nvim';
  f.server(join(f.project, 'node_modules/.bin'), 'tsc', '5.9.0');
  f.server(join(f.env.XDG_DATA_HOME, f.env.NVIM_APPNAME, 'mason/bin'),
    'tsc', '7.0.0', 'mason');
  f.server(f.bin, 'tsc', '7.1.0', 'global');
  const result = f.run('typescript');
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stdout, 'mason:--lsp --stdio\n');
});

test('falls back to project tsgo when tsc lacks LSP support', (t) => {
  const f = fixture(t);
  f.server(f.bin, 'tsc', '6.0.0');
  f.server(join(f.project, 'node_modules/.bin'), 'tsgo', '7.0.0-dev.1');
  const result = f.run('typescript');
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stdout, 'tsgo:--lsp --stdio\n');
});

test('finds Rust in the default Mason directory without XDG variables', (t) => {
  const f = fixture(t);
  delete f.env.XDG_DATA_HOME;
  delete f.env.NVIM_APPNAME;
  f.server(join(f.env.HOME, '.local/share/nvim/mason/bin'),
    'rust-analyzer', '1.0.0', 'mason-rust');
  const result = f.run('rust');
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stdout, 'mason-rust:\n');
});

test('uses Rust from the inherited PATH', (t) => {
  const f = fixture(t);
  f.server(f.bin, 'rust-analyzer', '1.0.0');
  const result = f.run('rust');
  assert.equal(result.status, 0, result.stderr);
  assert.equal(result.stdout, 'rust-analyzer:\n');
});

test('reports missing or unsupported servers without protocol output', (t) => {
  const f = fixture(t);
  f.server(f.bin, 'tsc', '5.9.0');
  for (const [language, message] of [
    ['typescript', /no TypeScript 7\+/],
    ['rust', /rust-analyzer not found/],
    ['unknown', /Usage:/],
  ]) {
    const result = f.run(language);
    assert.equal(result.status, 1);
    assert.equal(result.stdout, '');
    assert.match(result.stderr, message);
  }
});
