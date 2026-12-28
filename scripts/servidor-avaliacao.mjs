// Servidor local da avaliacao de playtest: serve o export web e grava o que o jogo envia (PNG + JSON).
// Uso: node scripts/servidor-avaliacao.mjs [--dir=export/web] [--porta=8765] [--saida=avaliacoes] [--threads] [--rede]
// Escuta so em 127.0.0.1; `--rede` abre para a rede local. `--threads` manda COOP/COEP.
// O envio exige `?avaliar=<token>`. Sem PLAYTEST_TOKEN, o token e gerado e impresso na URL; com ela (12 ou mais de
// A-Z a-z 0-9 _ -), e usada e nao impressa; definida e invalida, sai com 1 sem escutar.
// Teto por execucao: MAX_ENVIOS avaliacoes e MAX_BYTES de corpo somados; acima disso, 429.
import { spawnSync } from 'node:child_process';
import crypto from 'node:crypto';
import fs from 'node:fs';
import http from 'node:http';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const RAIZ_DO_REPO = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
export const LIMITE_CORPO = 16 * 1024 * 1024;
export const MAX_ENVIOS = 100;
export const MAX_BYTES = 256 * 1024 * 1024;
const TOKEN_DO_AMBIENTE = /^[A-Za-z0-9_-]{12,}$/;
const MIMES = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.wasm': 'application/wasm',
  '.pck': 'application/octet-stream',
  '.png': 'image/png',
  '.json': 'application/json; charset=utf-8',
};

export function lerOpcoes(args) {
  const valor = (nome, padrao) => {
    const achado = args.find((a) => a.startsWith(`--${nome}=`));
    return achado ? achado.slice(nome.length + 3) : padrao;
  };
  return {
    dir: path.resolve(valor('dir', 'export/web')),
    porta: Number(valor('porta', '8765')),
    saida: path.resolve(valor('saida', 'avaliacoes')),
    rede: args.includes('--rede'),
    threads: args.includes('--threads'),
  };
}

export function commitDoRepo() {
  const r = spawnSync('git', ['-C', RAIZ_DO_REPO, 'rev-parse', '--short', 'HEAD'], { encoding: 'utf8' });
  return r.status === 0 ? r.stdout.trim() : null;
}

function tokenConfere(recebido, esperado) {
  if (!esperado) return false;
  const a = Buffer.from(recebido ?? '');
  const b = Buffer.from(esperado);
  return a.length === b.length && crypto.timingSafeEqual(a, b);
}

function responder(res, status, corpo) {
  res.writeHead(status, { 'Content-Type': MIMES['.json'], 'Cache-Control': 'no-store' });
  res.end(JSON.stringify(corpo));
}

// Caminho dentro de `dir`, ou null (`..`, barra invertida, byte nulo ou escape malformado).
export function caminhoSeguro(dir, url) {
  let caminho;
  try {
    caminho = decodeURIComponent(url.split(/[?#]/)[0]);
  } catch {
    return null;
  }
  const partes = caminho.split(/[\\/]/);
  if (caminho.includes('\0') || partes.includes('..')) return null;
  const alvo = path.join(dir, ...partes.filter(Boolean));
  const relativo = path.relative(dir, alvo);
  if (relativo.startsWith('..') || path.isAbsolute(relativo)) return null;
  return relativo === '' ? path.join(dir, 'index.html') : alvo;
}

function servirArquivo(res, dir, url) {
  const alvo = caminhoSeguro(dir, url);
  if (!alvo) return responder(res, 403, { ok: false, erro: 'caminho recusado' });
  fs.stat(alvo, (erro, info) => {
    if (erro || !info.isFile()) return responder(res, 404, { ok: false, erro: 'nao encontrado' });
    res.writeHead(200, {
      'Content-Type': MIMES[path.extname(alvo).toLowerCase()] ?? 'application/octet-stream',
      'Content-Length': info.size,
      'Cache-Control': 'no-store',
    });
    fs.createReadStream(alvo).pipe(res);
  });
}

function carimbo(data) {
  const p = (n) => String(n).padStart(2, '0');
  return `${data.getFullYear()}${p(data.getMonth() + 1)}${p(data.getDate())}-${p(data.getHours())}${p(data.getMinutes())}${p(data.getSeconds())}`;
}

// O nome sai do servidor; nada que venha do cliente entra no caminho.
export function gravar(saida, registro, png, { agora = new Date(), commit = null } = {}) {
  fs.mkdirSync(saida, { recursive: true });
  const marcador = path.join(saida, '.gdignore');
  if (!fs.existsSync(marcador)) fs.writeFileSync(marcador, '');
  const base = carimbo(agora);
  let n = 1;
  while (fs.existsSync(path.join(saida, `${base}-${n}.json`))) n += 1;
  const nome = `${base}-${n}`;
  fs.writeFileSync(path.join(saida, `${nome}.png`), png, { flag: 'wx' });
  const dados = { ...registro, arquivo_png: `${nome}.png`, commit };
  fs.writeFileSync(path.join(saida, `${nome}.json`), `${JSON.stringify(dados, null, 2)}\n`, { flag: 'wx' });
  return nome;
}

function receber(req, res, opcoes) {
  const partes = [];
  let total = 0;
  let estourou = false;
  const { contador } = opcoes;
  // Conferidas no fim do corpo, no mesmo trecho sincrono da gravacao: envios simultaneos nao passam do teto.
  const semVaga = () => contador.envios >= opcoes.maxEnvios;
  const semEspaco = () => contador.bytes + total > opcoes.maxBytes;
  req.on('data', (parte) => {
    if (estourou) return;
    total += parte.length;
    if (total > opcoes.limite) {
      estourou = true;
      partes.length = 0;
      responder(res, 413, { ok: false, erro: 'corpo grande demais' });
      return;
    }
    partes.push(parte);
  });
  req.on('end', () => {
    if (estourou) return;
    let registro;
    let png;
    try {
      const { png_base64: base64, ...resto } = JSON.parse(Buffer.concat(partes).toString('utf8'));
      if (typeof base64 !== 'string' || base64 === '') throw new Error('sem png_base64');
      registro = resto;
      png = Buffer.from(base64, 'base64');
    } catch {
      responder(res, 400, { ok: false, erro: 'corpo invalido' });
      return;
    }
    if (semVaga() || semEspaco()) {
      responder(res, 429, { ok: false, erro: 'limite de envios atingido' });
      return;
    }
    try {
      const nome = gravar(opcoes.saida, registro, png, { commit: opcoes.commit() });
      contador.envios += 1;
      contador.bytes += total;
      responder(res, 200, { ok: true, arquivo: nome });
    } catch (erro) {
      console.error(`servidor-avaliacao: falha ao gravar: ${erro.message}`);
      responder(res, 500, { ok: false, erro: 'falha ao gravar' });
    }
  });
}

export function criarServidor({
  dir,
  saida,
  token,
  limite = LIMITE_CORPO,
  commit = commitDoRepo,
  threads = false,
  maxEnvios = MAX_ENVIOS,
  maxBytes = MAX_BYTES,
}) {
  const contador = { envios: 0, bytes: 0 };
  const opcoes = { dir: path.resolve(dir), saida: path.resolve(saida), limite, commit, maxEnvios, maxBytes, contador };
  return http.createServer((req, res) => {
    if (threads) {
      res.setHeader('Cross-Origin-Opener-Policy', 'same-origin');
      res.setHeader('Cross-Origin-Embedder-Policy', 'require-corp');
    }
    const [caminho, consulta = ''] = (req.url ?? '/').split(/\?(.*)/s);
    if (req.method === 'POST' && caminho === '/avaliacao') {
      if (!tokenConfere(new URLSearchParams(consulta).get('avaliar'), token)) {
        req.resume();
        responder(res, 403, { ok: false, erro: 'token invalido' });
        return;
      }
      receber(req, res, opcoes);
      return;
    }
    if (req.method !== 'GET' && req.method !== 'HEAD') {
      responder(res, 405, { ok: false, erro: 'metodo nao aceito' });
      return;
    }
    servirArquivo(res, opcoes.dir, caminho);
  });
}

function enderecosDaRede() {
  return Object.values(os.networkInterfaces())
    .flat()
    .filter((i) => i && i.family === 'IPv4' && !i.internal)
    .map((i) => i.address);
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const { dir, porta, saida, rede, threads } = lerOpcoes(process.argv.slice(2));
  const doAmbiente = process.env.PLAYTEST_TOKEN;
  if (doAmbiente !== undefined && !TOKEN_DO_AMBIENTE.test(doAmbiente)) {
    console.error('servidor-avaliacao: PLAYTEST_TOKEN invalida (12 ou mais caracteres entre A-Z a-z 0-9 _ -)');
    process.exit(1);
  }
  const token = doAmbiente ?? crypto.randomBytes(9).toString('base64url');
  criarServidor({ dir, saida, token, threads }).listen(porta, rede ? '0.0.0.0' : '127.0.0.1', () => {
    console.log(`Servindo ${dir}; avaliacoes em ${saida}`);
    if (doAmbiente !== undefined) return;
    for (const host of ['localhost', ...(rede ? enderecosDaRede() : [])]) {
      console.log(`http://${host}:${porta}/index.html?avaliar=${token}`);
    }
  });
}
