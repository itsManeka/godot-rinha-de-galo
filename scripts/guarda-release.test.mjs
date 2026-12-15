import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { describe, it } from 'node:test';
import { fileURLToPath } from 'node:url';
import { violacoesPreset, violacoesWorkflow, violacoesZip } from './guarda-release.mjs';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const read = (p) => fs.readFileSync(path.join(root, p), 'utf8');

describe('guarda de release: workflow', () => {
  it('C402: --export-debug no export reprova nomeando a flag', () => {
    const v = violacoesWorkflow('run: godot --headless --export-debug "Web" export/web/index.html');
    assert.deepEqual(v, ['flag proibida no workflow: --export-debug']);
  });

  it('C402: --debug no export reprova nomeando a flag', () => {
    const v = violacoesWorkflow('run: godot --headless --debug --export-release "Web" x');
    assert.deepEqual(v, ['flag proibida no workflow: --debug']);
  });

  it('C402: export release devolve lista vazia', () => {
    assert.deepEqual(violacoesWorkflow('run: godot --headless --export-release "Web" x'), []);
  });
});

describe('guarda de release: preset', () => {
  it('C403: custom_features com debug reprova', () => {
    assert.equal(violacoesPreset('custom_features="web,debug"\n').length, 1);
    assert.equal(violacoesPreset('custom_features="debug"\n').length, 1);
  });

  it('C403: custom_features vazio, outra feature ou nodebug passa', () => {
    assert.deepEqual(violacoesPreset('custom_features=""\n'), []);
    assert.deepEqual(violacoesPreset('custom_features="web,mobile"\n'), []);
    assert.deepEqual(violacoesPreset('custom_features="nodebug"\n'), []);
  });
});

describe('guarda de release: zip', () => {
  it('C404: export/, test/ e *.gd reprovam por categoria', () => {
    assert.deepEqual(violacoesZip(['index.html', 'export/x']), ['zip contem entrada export/']);
    assert.deepEqual(violacoesZip(['index.html', './test/a.txt']), ['zip contem entrada test/']);
    assert.deepEqual(violacoesZip(['index.html', 'sub/Galo.gd']), ['zip contem script *.gd']);
    assert.equal(violacoesZip(['export/a', 'test/b', 'c.gd']).length, 3);
  });

  it('C404: zip so com index.html, wasm, pck, js e png passa', () => {
    const v = violacoesZip(['index.html', 'a.wasm', 'a.pck', 'a.js', 'a.icon.png']);
    assert.deepEqual(v, []);
  });
});

describe('guarda de release: arquivos reais do repo', () => {
  it('C405: o ci.yml real passa na guarda e tem os passos de teste, zip e upload', () => {
    const ci = read('.github/workflows/ci.yml');
    assert.deepEqual(violacoesWorkflow(ci), []);
    assert.ok(ci.includes('node --test scripts/*.test.mjs'), 'passo node --test ausente');
    assert.ok(ci.includes('itch-push.mjs --sem-export --so-zip'), 'passo itch-push --so-zip ausente');
    assert.ok(ci.includes('export/rinha-web.zip'), 'upload do zip ausente');
    assert.ok(ci.includes('guarda-release.mjs'), 'passo da guarda ausente');
  });

  it('C406: o preset Web real passa na guarda e mantem a config web', () => {
    const preset = read('export_presets.cfg');
    assert.deepEqual(violacoesPreset(preset), []);
    assert.ok(preset.includes('html/canvas_resize_policy=2'));
    assert.ok(preset.includes('variant/thread_support=false'));
    assert.ok(preset.includes('viewport-fit=cover'));
  });
});
