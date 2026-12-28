import assert from 'node:assert/strict';
import { spawn } from 'node:child_process';
import { once } from 'node:events';
import fs from 'node:fs';
import http from 'node:http';
import os from 'node:os';
import path from 'node:path';
import { Readable } from 'node:stream';
import { after, before, describe, it } from 'node:test';
import { fileURLToPath } from 'node:url';
import { criarServidor, gravar, lerOpcoes, MAX_CAMPOS } from './servidor-avaliacao.mjs';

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
  const abortar = () => {
    status.catch(() => {});
    req.destroy();
  };
  return { status, fechar: () => req.end(bytes.subarray(meio)), abortar };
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
    // Os cinco em voo, para todos chegarem a conferencia do teto de envios.
    const s = await subir(t, { maxEnvios: 1, maxSimultaneos: 5 });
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
    const corpo = JSON.stringify({ png_base64: PNG.toString('base64') });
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

// Corpo valido com um campo extra escrito como JSON cru (aninhamentos que o stringify do teste nao monta).
const comCampo = (cru) => `{"png_base64":"${PNG.toString('base64')}","extra":${cru}}`;
const aninhado = (niveis, fundo = '') => '['.repeat(niveis) + fundo + ']'.repeat(niveis);

// Manda o corpo e depois um envio valido num servidor com teto de um envio.
async function enviarAntesDoValido(t, corpo) {
  const s = await subir(t, { maxEnvios: 1 });
  const { status } = await pedir('POST', rota, corpo, s.porta);
  const arquivos = gravados(s.saida, '.png') + gravados(s.saida, '.json');
  const seguinte = (await pedir('POST', rota, envio(), s.porta)).status;
  return { status, arquivos, seguinte };
}

// O primeiro writeFileSync com a extensao grava um pedaco e falha, como em disco cheio.
function falharEscrita(t, extensao) {
  const original = fs.writeFileSync;
  let falhar = true;
  t.mock.method(fs, 'writeFileSync', (arquivo, conteudo, opcoes) => {
    if (falhar && String(arquivo).endsWith(extensao)) {
      falhar = false;
      original(arquivo, '{', opcoes);
      throw Object.assign(new Error('disco cheio'), { code: 'ENOSPC' });
    }
    return original(arquivo, conteudo, opcoes);
  });
}

describe('disco por envio', () => {
  it('100 000 arrays aninhados sao recusados sem gravar e sem consumir o teto', async (t) => {
    const r = await enviarAntesDoValido(t, comCampo(aninhado(100_000)));
    assert.ok([400, 413].includes(r.status), `status ${r.status}`);
    assert.deepEqual([r.arquivos, r.seguinte], [0, 200]);
  });

  it('texto grande de caracteres de controle = 413 sem gravar', async (t) => {
    const r = await enviarAntesDoValido(t, envio({ texto: '\u0001'.repeat(20_000) }));
    assert.deepEqual(r, { status: 413, arquivos: 0, seguinte: 200 });
  });

  it('objeto com 100 mil chaves = 413 sem gravar', async (t) => {
    const extra = Object.fromEntries(Array.from({ length: 100_000 }, (_, i) => [`k${i}`, 0]));
    const r = await enviarAntesDoValido(t, envio({ extra }));
    assert.deepEqual(r, { status: 413, arquivos: 0, seguinte: 200 });
  });

  it('campos acima de 64 KB em bytes = 413 e exatamente 64 KB = 200', async (t) => {
    const s = await subir(t);
    const sobra = MAX_CAMPOS - Buffer.byteLength(JSON.stringify({ texto: '' }));
    const texto = 'ç'.repeat(Math.floor(sobra / 2)) + 'x'.repeat(sobra % 2);
    assert.equal(MAX_CAMPOS, 64 * 1024);
    assert.equal(Buffer.byteLength(JSON.stringify({ texto })), MAX_CAMPOS);
    assert.equal((await pedir('POST', rota, envio({ texto: `${texto}x` }), s.porta)).status, 413);
    assert.equal(gravados(s.saida, '.png'), 0);
    assert.equal((await pedir('POST', rota, envio({ texto }), s.porta)).status, 200);
  });

  it('o JSON gravado nao tem indentacao', async (t) => {
    const s = await subir(t);
    const r = await pedir('POST', rota, comCampo(aninhado(1000)), s.porta);
    assert.equal(r.status, 200);
    const { arquivo } = JSON.parse(r.corpo);
    const texto = fs.readFileSync(path.join(s.saida, `${arquivo}.json`), 'utf8');
    assert.equal(
      texto,
      `{"extra":${aninhado(1000)},"arquivo_png":"${arquivo}.png","commit":"abc1234"}\n`,
    );
  });

  it('1 000 niveis com 10 000 zeros no fundo grava um arquivo menor que 64 KB', async (t) => {
    const s = await subir(t);
    const r = await pedir('POST', rota, comCampo(aninhado(1000, Array(10_000).fill(0).join(','))), s.porta);
    assert.equal(r.status, 200);
    const { arquivo } = JSON.parse(r.corpo);
    assert.ok(fs.statSync(path.join(s.saida, `${arquivo}.json`)).size < MAX_CAMPOS);
  });

  it('registro que nao serializa nao deixa PNG no disco', (t) => {
    const { saida: pasta } = pastaDoCaso(t);
    assert.throws(() => gravar(pasta, { grande: 1n }, PNG), TypeError);
    assert.equal(gravados(pasta, '.png'), 0);
    assert.equal(gravados(pasta, '.json'), 0);
  });

  it('falha na escrita do JSON apaga o PNG e o envio seguinte no mesmo segundo vale', async (t) => {
    t.mock.timers.enable({ apis: ['Date'], now: Date.UTC(2030, 0, 1, 12) });
    const s = await subir(t, { maxEnvios: 1 });
    falharEscrita(t, '.json');
    assert.equal((await pedir('POST', rota, envio(), s.porta)).status, 500);
    assert.equal(gravados(s.saida, '.png'), 0);
    assert.equal(gravados(s.saida, '.json'), 0);
    assert.equal((await pedir('POST', rota, envio(), s.porta)).status, 200);
    assert.equal(gravados(s.saida, '.png'), 1);
  });

  it('falha no meio da escrita do PNG nao deixa arquivo parcial', async (t) => {
    const s = await subir(t, { maxEnvios: 1 });
    falharEscrita(t, '.png');
    assert.equal((await pedir('POST', rota, envio(), s.porta)).status, 500);
    assert.equal(gravados(s.saida, '.png'), 0);
    assert.equal(gravados(s.saida, '.json'), 0);
    assert.equal((await pedir('POST', rota, envio(), s.porta)).status, 200);
  });

  it('PNG que ja existia nao e apagado pela limpeza', (t) => {
    const { saida: pasta } = pastaDoCaso(t);
    fs.mkdirSync(pasta);
    const antigo = path.join(pasta, '20300101-120000-1.png');
    fs.writeFileSync(antigo, 'antigo');
    assert.throws(() => gravar(pasta, {}, PNG, { agora: new Date(2030, 0, 1, 12) }), { code: 'EEXIST' });
    assert.equal(fs.readFileSync(antigo, 'utf8'), 'antigo');
  });

  it('PNG sem a assinatura de 8 bytes = 400 sem gravar', async (t) => {
    const s = await subir(t);
    for (const base64 of ['AA==', PNG.subarray(0, 7).toString('base64'), '']) {
      const r = await pedir('POST', rota, envio({ png_base64: base64 }), s.porta);
      assert.equal(r.status, 400, base64);
    }
    assert.equal(gravados(s.saida, '.png'), 0);
    assert.equal((await pedir('POST', rota, envio(), s.porta)).status, 200);
  });
});

// Envios pela metade ja recebidos pelo servidor; devolve os dois lados.
async function abrirEmVoo(s, quantos) {
  const recebidos = [];
  const todos = new Promise((resolve) => {
    const anotar = (req) => {
      recebidos.push(req);
      if (recebidos.length < quantos) return;
      s.servidor.off('request', anotar);
      resolve();
    };
    s.servidor.on('request', anotar);
  });
  const abertos = Array.from({ length: quantos }, () => abrirEnvio(s.porta, envio()));
  await todos;
  return { abertos, recebidos };
}

describe('envios em voo', () => {
  it('acima de maxSimultaneos = 429 e a vaga volta quando um envio e abortado', async (t) => {
    const s = await subir(t, { maxSimultaneos: 2 });
    const { abertos, recebidos } = await abrirEmVoo(s, 2);
    assert.equal((await pedir('POST', rota, envio(), s.porta)).status, 429);
    assert.equal(gravados(s.saida, '.png'), 0);
    const fechado = Promise.race(recebidos.map((req) => new Promise((resolve) => req.once('close', resolve))));
    abertos[0].abortar();
    await fechado;
    assert.equal((await pedir('POST', rota, envio(), s.porta)).status, 200);
    abertos[1].fechar();
    assert.equal(await abertos[1].status, 200);
  });

  it('sem maxSimultaneos o quinto envio em voo recebe 429', async (t) => {
    const s = await subir(t);
    const { abertos } = await abrirEmVoo(s, 4);
    assert.equal((await pedir('POST', rota, envio(), s.porta)).status, 429);
    for (const aberto of abertos) aberto.fechar();
    assert.deepEqual(await Promise.all(abertos.map((a) => a.status)), [200, 200, 200, 200]);
  });

  it('um envio concluido devolve a vaga uma vez so', async (t) => {
    const s = await subir(t, { maxSimultaneos: 2 });
    assert.equal((await pedir('POST', rota, envio(), s.porta)).status, 200);
    const { abertos } = await abrirEmVoo(s, 2);
    const terceiro = abrirEnvio(s.porta, envio());
    let prazo;
    const semResposta = new Promise((resolve) => (prazo = setTimeout(resolve, 2000, 'em voo')));
    const status = await Promise.race([terceiro.status, semResposta]);
    clearTimeout(prazo);
    for (const aberto of [...abertos, terceiro]) aberto.abortar();
    assert.equal(status, 429);
  });

  it('a vaga volta depois de 400, 413, 500, 200 e 429', async (t) => {
    const s = await subir(t, { maxSimultaneos: 1, maxEnvios: 1, limite: 4096 });
    falharEscrita(t, '.json');
    const respostas = [];
    for (const corpo of ['{}', envio({ texto: 'x'.repeat(8192) }), envio(), envio(), envio(), envio()]) {
      const r = await pedir('POST', rota, corpo, s.porta);
      respostas.push([r.status, JSON.parse(r.corpo).erro]);
    }
    assert.deepEqual(respostas, [
      [400, 'corpo invalido'],
      [413, 'corpo grande demais'],
      [500, 'falha ao gravar'],
      [200, undefined],
      [429, 'limite de envios atingido'],
      [429, 'limite de envios atingido'],
    ]);
  });
});

async function ate(condicao, prazo = 3000) {
  const fim = Date.now() + prazo;
  while (!condicao() && Date.now() < fim) await new Promise((resolve) => setTimeout(resolve, 10));
}

// GET que o cliente derruba no primeiro bloco recebido.
function abortarNoPrimeiroBloco(alvo, caminho) {
  return new Promise((resolve, reject) => {
    const req = http.request({ host: '127.0.0.1', port: alvo, path: caminho, agent: false }, (res) => {
      res.once('data', () => {
        req.destroy();
        resolve();
      });
    });
    req.on('error', reject);
    req.end();
  });
}

// Aborta `quantos` GET e devolve o `destroyed` de cada stream aberto e o status do GET seguinte.
async function abortarDownloads(t, quantos) {
  const s = await subir(t);
  const pasta = path.join(path.dirname(s.saida), 'web');
  fs.writeFileSync(path.join(pasta, 'grande.pck'), Buffer.alloc(16 * 1024 * 1024));
  const original = fs.createReadStream;
  const abertos = [];
  t.mock.method(fs, 'createReadStream', (...args) => {
    const stream = original(...args);
    abertos.push(stream);
    return stream;
  });
  await Promise.all(Array.from({ length: quantos }, () => abortarNoPrimeiroBloco(s.porta, '/grande.pck')));
  await ate(() => abertos.every((stream) => stream.destroyed));
  const destruidos = abertos.map((stream) => stream.destroyed);
  const seguinte = (await pedir('GET', '/index.html', undefined, s.porta)).status;
  return { destruidos, seguinte };
}

describe('leitura dos arquivos servidos', () => {
  it('GET abortado no primeiro bloco destroi o stream de leitura', async (t) => {
    const r = await abortarDownloads(t, 1);
    assert.deepEqual(r, { destruidos: [true], seguinte: 200 });
  });

  it('GETs abortados em paralelo destroem todos os streams de leitura', async (t) => {
    const r = await abortarDownloads(t, 10);
    assert.deepEqual(r, { destruidos: Array(10).fill(true), seguinte: 200 });
  });

  it('stream que emite error ao abrir nao derruba o servidor', async (t) => {
    const s = await subir(t);
    const falho = new Readable({ read() {} });
    const leitura = t.mock.method(fs, 'createReadStream', () => falho);
    const resposta = pedir('GET', '/index.html', undefined, s.porta).catch(() => null);
    await ate(() => leitura.mock.callCount() === 1);
    assert.equal(leitura.mock.callCount(), 1);
    assert.doesNotThrow(() => falho.emit('error', new Error('arquivo sumiu')));
    await resposta;
    leitura.mock.restore();
    assert.equal((await pedir('GET', '/index.html', undefined, s.porta)).status, 200);
  });
});
