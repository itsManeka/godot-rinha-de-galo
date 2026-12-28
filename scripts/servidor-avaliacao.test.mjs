import assert from 'node:assert/strict';
import { spawn } from 'node:child_process';
import fs from 'node:fs';
import http from 'node:http';
import os from 'node:os';
import path from 'node:path';
import { after, before, describe, it } from 'node:test';
import { fileURLToPath } from 'node:url';
import { criarServidor, lerOpcoes } from './servidor-avaliacao.mjs';

const SCRIPT = fileURLToPath(new URL('./servidor-avaliacao.mjs', import.meta.url));

const TOKEN = 'token-de-teste';
const PNG = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]);
let base;
let saida;
let servidor;
let porta;

function pedir(method, caminho, corpo, alvo = porta) {
  return new Promise((resolve, reject) => {
    const req = http.request({ host: '127.0.0.1', port: alvo, method, path: caminho }, (res) => {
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

function pastaDoCaso(t) {
  const raiz = fs.mkdtempSync(path.join(os.tmpdir(), 'avaliacao-caso-'));
  const dir = path.join(raiz, 'web');
  fs.mkdirSync(dir);
  fs.writeFileSync(path.join(dir, 'index.html'), '<p>jogo</p>');
  t.after(() => fs.rmSync(raiz, { recursive: true, force: true, maxRetries: 5 }));
  return { dir, saida: path.join(raiz, 'saida') };
}

async function subir(t, opcoes = {}) {
  const pastas = pastaDoCaso(t);
  const s = criarServidor({ ...pastas, token: TOKEN, commit: () => 'abc1234', ...opcoes });
  await new Promise((resolve) => s.listen(0, '127.0.0.1', resolve));
  t.after(() => {
    s.closeAllConnections();
    return new Promise((resolve) => s.close(resolve));
  });
  return { servidor: s, porta: s.address().port, saida: pastas.saida };
}

const gravados = (pasta, extensao) =>
  fs.existsSync(pasta) ? fs.readdirSync(pasta).filter((nome) => nome.endsWith(extensao)).length : 0;

async function portaLivre() {
  const s = http.createServer();
  await new Promise((resolve) => s.listen(0, '127.0.0.1', resolve));
  const { port } = s.address();
  await new Promise((resolve) => s.close(resolve));
  return port;
}

// Roda o CLI; `token` undefined remove PLAYTEST_TOKEN do ambiente do filho.
async function rodarCli(t, { token, args = [] } = {}) {
  const pastas = pastaDoCaso(t);
  const alvo = await portaLivre();
  const env = { ...process.env };
  delete env.PLAYTEST_TOKEN;
  if (token !== undefined) env.PLAYTEST_TOKEN = token;
  const filho = spawn(
    process.execPath,
    [SCRIPT, `--dir=${pastas.dir}`, `--porta=${alvo}`, `--saida=${pastas.saida}`, ...args],
    { env },
  );
  const cli = { porta: alvo, saida: pastas.saida, stdout: '', stderr: '' };
  filho.stdout.on('data', (p) => (cli.stdout += p));
  filho.stderr.on('data', (p) => (cli.stderr += p));
  cli.fim = new Promise((resolve) => filho.on('close', resolve));
  cli.parar = () => {
    filho.kill();
    return cli.fim;
  };
  t.after(cli.parar);
  // Resolve quando a saida casa com o padrao, o filho sai ou o prazo acaba.
  cli.esperar = (padrao) =>
    new Promise((resolve) => {
      const conferir = () => padrao.test(cli.stdout) && acabar();
      const acabar = () => {
        clearTimeout(prazo);
        filho.stdout.off('data', conferir);
        resolve();
      };
      const prazo = setTimeout(acabar, 8000);
      filho.stdout.on('data', conferir);
      cli.fim.then(acabar);
      conferir();
    });
  return cli;
}

async function conferirRecusa(t, token) {
  const cli = await rodarCli(t, { token });
  await cli.esperar(/Servindo/);
  const escutou = /Servindo/.test(cli.stdout);
  if (escutou) await cli.parar();
  const codigo = await cli.fim;
  assert.equal(escutou, false, 'nao pode escutar');
  assert.equal(codigo, 1);
  assert.match(cli.stderr, /PLAYTEST_TOKEN invalida/);
  if (token) assert.equal((cli.stdout + cli.stderr).includes(token), false, 'o valor nao pode ser ecoado');
  return codigo;
}

// Abre o POST e manda cabecalhos e a primeira metade do corpo; `fechar` manda o resto.
function abrirEnvio(alvo, corpo) {
  const bytes = Buffer.from(corpo);
  const meio = Math.floor(bytes.length / 2);
  let req;
  const status = new Promise((resolve, reject) => {
    req = http.request({ host: '127.0.0.1', port: alvo, method: 'POST', path: rota, agent: false }, (res) => {
      res.resume();
      res.on('end', () => resolve(res.statusCode));
    });
    req.on('error', reject);
    req.write(bytes.subarray(0, meio));
  });
  return { status, fechar: () => req.end(bytes.subarray(meio)) };
}

describe('token e cabecalhos pelo CLI', () => {
  it('PLAYTEST_TOKEN valida e usada e nao aparece na saida', async (t) => {
    const token = 'abcdEF12_-zz';
    const cli = await rodarCli(t, { token });
    await cli.esperar(/Servindo/);
    const r = await pedir('POST', `/avaliacao?avaliar=${token}`, envio(), cli.porta);
    await cli.parar();
    assert.equal(r.status, 200);
    assert.equal(cli.stdout.includes(token), false);
    assert.equal(cli.stderr.includes(token), false);
  });

  it('PLAYTEST_TOKEN vazia sai com 1 sem escutar', async (t) => {
    assert.equal(await conferirRecusa(t, ''), 1);
  });

  it('PLAYTEST_TOKEN de 11 caracteres sai com 1 sem ecoar o valor', async (t) => {
    assert.equal(await conferirRecusa(t, 'abcdEF12_-z'), 1);
  });

  it('PLAYTEST_TOKEN com & sai com 1 sem ecoar o valor', async (t) => {
    assert.equal(await conferirRecusa(t, 'abcdefgh&ijkl'), 1);
  });

  it('sem PLAYTEST_TOKEN imprime a URL com um token que vale', async (t) => {
    const cli = await rodarCli(t);
    const url = new RegExp(`http://localhost:${cli.porta}/index\\.html\\?avaliar=([A-Za-z0-9_-]{12,})`);
    await cli.esperar(url);
    assert.match(cli.stdout, url);
    const token = url.exec(cli.stdout)[1];
    const r = await pedir('POST', `/avaliacao?avaliar=${token}`, envio(), cli.porta);
    assert.equal(r.status, 200);
  });

  it('--threads serve com COOP e COEP', async (t) => {
    const cli = await rodarCli(t, { args: ['--threads'] });
    await cli.esperar(/Servindo/);
    const r = await pedir('GET', '/index.html', undefined, cli.porta);
    assert.equal(r.status, 200);
    assert.equal(r.headers['cross-origin-opener-policy'], 'same-origin');
    assert.equal(r.headers['cross-origin-embedder-policy'], 'require-corp');
  });

  it('sem --threads nao manda COOP nem COEP', async (t) => {
    const cli = await rodarCli(t);
    await cli.esperar(/Servindo/);
    const r = await pedir('GET', '/index.html', undefined, cli.porta);
    assert.equal(r.status, 200);
    assert.equal(r.headers['cross-origin-opener-policy'], undefined);
    assert.equal(r.headers['cross-origin-embedder-policy'], undefined);
  });
});

describe('teto por execucao', () => {
  it('token vazio no servidor nunca e aceito', async (t) => {
    const s = await subir(t, { token: '' });
    assert.equal((await pedir('POST', '/avaliacao', envio(), s.porta)).status, 403);
    assert.equal((await pedir('POST', '/avaliacao?avaliar=', envio(), s.porta)).status, 403);
    assert.equal(fs.existsSync(s.saida), false);
  });

  it('acima de maxEnvios responde 429 sem gravar e o GET continua', async (t) => {
    const s = await subir(t, { maxEnvios: 2 });
    const status = [];
    for (let i = 0; i < 3; i += 1) status.push((await pedir('POST', rota, envio(), s.porta)).status);
    assert.deepEqual(status, [200, 200, 429]);
    assert.equal(gravados(s.saida, '.png'), 2);
    assert.equal(gravados(s.saida, '.json'), 2);
    assert.equal((await pedir('GET', '/index.html', undefined, s.porta)).status, 200);
  });

  it('maxBytes soma bytes do corpo e aceita o limite exato', async (t) => {
    const corpo = envio({ texto: 'ção'.repeat(20) });
    assert.notEqual(Buffer.byteLength(corpo), corpo.length);
    const s = await subir(t, { maxBytes: 2 * Buffer.byteLength(corpo) });
    const status = [];
    for (let i = 0; i < 3; i += 1) status.push((await pedir('POST', rota, corpo, s.porta)).status);
    assert.deepEqual(status, [200, 200, 429]);
    assert.equal(gravados(s.saida, '.png'), 2);
  });

  it('envios simultaneos nao passam de maxEnvios', async (t) => {
    const s = await subir(t, { maxEnvios: 1 });
    let chegaram = 0;
    const todos = new Promise((resolve) => {
      s.servidor.on('request', () => {
        chegaram += 1;
        if (chegaram === 5) resolve();
      });
    });
    const abertos = Array.from({ length: 5 }, () => abrirEnvio(s.porta, envio()));
    await todos;
    for (const aberto of abertos) aberto.fechar();
    const status = await Promise.all(abertos.map((aberto) => aberto.status));
    assert.deepEqual(status.sort(), [200, 429, 429, 429, 429]);
    assert.equal(gravados(s.saida, '.png'), 1);
  });

  it('400, 413 e 403 nao consomem o teto', async (t) => {
    const s = await subir(t, { maxEnvios: 1, limite: 4096 });
    assert.equal((await pedir('POST', rota, '{}', s.porta)).status, 400);
    assert.equal((await pedir('POST', rota, envio({ texto: 'x'.repeat(8192) }), s.porta)).status, 413);
    assert.equal((await pedir('POST', '/avaliacao?avaliar=errado', envio(), s.porta)).status, 403);
    assert.equal((await pedir('POST', rota, envio(), s.porta)).status, 200);
  });

  it('sem maxEnvios o teto padrao e de 100 envios', async (t) => {
    const s = await subir(t);
    const corpo = '{"png_base64":"AA=="}';
    for (let i = 1; i <= 100; i += 1) {
      assert.equal((await pedir('POST', rota, corpo, s.porta)).status, 200, `envio ${i}`);
    }
    assert.equal((await pedir('POST', rota, corpo, s.porta)).status, 429);
  });

  it('o commit gravado e o do servidor, nao o do cliente', async (t) => {
    const s = await subir(t);
    const r = await pedir('POST', rota, envio({ commit: 'forjado' }), s.porta);
    const { arquivo } = JSON.parse(r.corpo);
    const dados = JSON.parse(fs.readFileSync(path.join(s.saida, `${arquivo}.json`), 'utf8'));
    assert.equal(dados.commit, 'abc1234');
  });
});
