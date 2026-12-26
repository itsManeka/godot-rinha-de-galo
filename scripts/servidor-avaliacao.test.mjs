import assert from 'node:assert/strict';
import fs from 'node:fs';
import http from 'node:http';
import os from 'node:os';
import path from 'node:path';
import { after, before, describe, it } from 'node:test';
import { criarServidor, lerOpcoes } from './servidor-avaliacao.mjs';

const TOKEN = 'token-de-teste';
const PNG = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]);
let base;
let saida;
let servidor;
let porta;

function pedir(method, caminho, corpo) {
  return new Promise((resolve, reject) => {
    const req = http.request({ host: '127.0.0.1', port: porta, method, path: caminho }, (res) => {
      const partes = [];
      res.on('data', (p) => partes.push(p));
      res.on('end', () =>
        resolve({ status: res.statusCode, headers: res.headers, corpo: Buffer.concat(partes).toString('utf8') }),
      );
    });
    req.on('error', reject);
    req.end(corpo);
  });
}

const envio = (extra = {}) => JSON.stringify({ texto: 'Ação boa', png_base64: PNG.toString('base64'), ...extra });
const rota = `/avaliacao?tela=x&avaliar=${TOKEN}`;

before(async () => {
  base = fs.mkdtempSync(path.join(os.tmpdir(), 'avaliacao-'));
  const dir = path.join(base, 'web');
  saida = path.join(base, 'saida');
  fs.mkdirSync(dir);
  fs.writeFileSync(path.join(dir, 'index.html'), '<p>jogo</p>');
  fs.writeFileSync(path.join(dir, 'index.wasm'), 'w');
  fs.writeFileSync(path.join(base, 'segredo.txt'), 'segredo');
  servidor = criarServidor({ dir, saida, token: TOKEN, limite: 4096, commit: () => 'abc1234' });
  await new Promise((resolve) => servidor.listen(0, '127.0.0.1', resolve));
  porta = servidor.address().port;
});

after(async () => {
  servidor.closeAllConnections();
  await new Promise((resolve) => servidor.close(resolve));
  fs.rmSync(base, { recursive: true, force: true });
});

describe('servidor de avaliacao', () => {
  it('serve os arquivos com o MIME certo e sem cache', async () => {
    const html = await pedir('GET', '/index.html?avaliar=x');
    assert.equal(html.status, 200);
    assert.equal(html.corpo, '<p>jogo</p>');
    assert.match(html.headers['content-type'], /^text\/html/);
    assert.equal(html.headers['cache-control'], 'no-store');
    const wasm = await pedir('GET', '/index.wasm');
    assert.equal(wasm.headers['content-type'], 'application/wasm');
  });

  it('nao sai da pasta servida', async () => {
    for (const caminho of ['/../segredo.txt', '/%2e%2e/segredo.txt', '/..%5csegredo.txt']) {
      const r = await pedir('GET', caminho);
      assert.notEqual(r.status, 200, caminho);
      assert.doesNotMatch(r.corpo, /segredo$/, caminho);
    }
  });

  it('POST sem token ou com token errado = 403 e nada gravado', async () => {
    assert.equal((await pedir('POST', '/avaliacao', envio())).status, 403);
    assert.equal((await pedir('POST', '/avaliacao?avaliar=errado', envio())).status, 403);
    assert.equal(fs.existsSync(saida), false);
  });

  it('POST valido grava PNG, JSON sem o base64 e .gdignore', async () => {
    const r = await pedir('POST', rota, envio({ arquivo_png: '../../fora.png' }));
    assert.equal(r.status, 200);
    const { ok, arquivo } = JSON.parse(r.corpo);
    assert.equal(ok, true);
    assert.match(arquivo, /^\d{8}-\d{6}-\d+$/);
    assert.deepEqual(fs.readFileSync(path.join(saida, `${arquivo}.png`)), PNG);
    const dados = JSON.parse(fs.readFileSync(path.join(saida, `${arquivo}.json`), 'utf8'));
    assert.equal(dados.texto, 'Ação boa');
    assert.equal(dados.arquivo_png, `${arquivo}.png`);
    assert.equal(dados.commit, 'abc1234');
    assert.equal('png_base64' in dados, false);
    assert.equal(fs.readFileSync(path.join(saida, '.gdignore'), 'utf8'), '');
  });

  it('corpo invalido = 400', async () => {
    assert.equal((await pedir('POST', rota, 'isto nao e json')).status, 400);
    assert.equal((await pedir('POST', rota, '{"texto":"sem imagem"}')).status, 400);
    assert.equal((await pedir('POST', rota, 'null')).status, 400);
  });

  it('corpo acima do limite = 413', async () => {
    const r = await pedir('POST', rota, envio({ texto: 'x'.repeat(8192) }));
    assert.equal(r.status, 413);
  });

  it('opcoes de linha de comando com os padroes', () => {
    const padrao = lerOpcoes([]);
    assert.equal(padrao.porta, 8765);
    assert.equal(padrao.rede, false);
    assert.equal(padrao.saida, path.resolve('avaliacoes'));
    const outra = lerOpcoes(['--porta=9000', '--rede', '--dir=a']);
    assert.equal(outra.porta, 9000);
    assert.equal(outra.rede, true);
    assert.equal(outra.dir, path.resolve('a'));
  });
});
