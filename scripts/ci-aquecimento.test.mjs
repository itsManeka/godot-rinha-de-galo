import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { describe, it } from 'node:test';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const read = (p) => fs.readFileSync(path.join(root, p), 'utf8');

describe('aquecimento do import na CI', () => {
  it('.verify.mjs: import de aquecimento fora de step() vem antes do step import', () => {
    const src = read('.verify.mjs');
    const lines = src.split(/\r?\n/);
    const stepIdx = lines.findIndex((l) => l.startsWith("step('import'"));
    assert.ok(stepIdx > 0, "step('import', ...) nao encontrado");
    const warmIdx = lines.findIndex((l) => /^run\(bin, \[.*'--import'.*\]\);?\s*$/.test(l));
    assert.ok(warmIdx >= 0, 'run(bin, [... --import]) fora de step() nao encontrado');
    assert.ok(warmIdx < stepIdx, 'aquecimento deve vir antes do step import');
  });

  it('ci.yml: aquecimento sem tee antes do import com tee, e o grep so le import.log e export.log', () => {
    const lines = read('.github/workflows/ci.yml').split(/\r?\n/);
    const teeIdx = lines.findIndex((l) => l.includes('tee "$RUNNER_TEMP/import.log"'));
    assert.ok(teeIdx > 0, 'linha com tee import.log nao encontrada');
    const warmIdx = lines.findIndex((l) => l.includes('--headless --path . --import') && !l.includes('tee'));
    assert.ok(warmIdx >= 0, 'aquecimento --import sem tee nao encontrado');
    assert.ok(warmIdx < teeIdx, 'aquecimento deve vir antes da linha com tee import.log');
    const grepLine = lines.find((l) => l.includes('grep -E') && l.includes('ERROR:'));
    assert.ok(grepLine, 'grep de ERROR: nao encontrado');
    assert.ok(grepLine.includes('"$RUNNER_TEMP/import.log" "$RUNNER_TEMP/export.log"'), 'grep deve ler import.log e export.log');
    assert.equal((grepLine.match(/\$RUNNER_TEMP\/\S+\.log/g) ?? []).length, 2, 'grep so le import.log e export.log');
  });

  it('.gitattributes: text eol=lf para cada glob de arquivo Godot', () => {
    const lines = read('.gitattributes')
      .split(/\r?\n/)
      .map((l) => l.trim().split(/\s+/).join(' '));
    for (const g of ['*.gd', '*.tres', '*.tscn', '*.cfg', '*.godot', '*.import']) {
      assert.ok(lines.includes(`${g} text eol=lf`), `.gitattributes sem "${g} text eol=lf"`);
    }
  });
});
