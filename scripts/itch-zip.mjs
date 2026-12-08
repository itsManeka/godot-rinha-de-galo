// Validacao da pasta export/web e zip pela ferramenta do sistema (sem escritor/leitor de zip proprio).
// Windows: bsdtar em System32 (o `tar` do Git Bash e GNU e nao gera zip). Linux: `zip`/`unzip`.
import { spawnSync } from 'node:child_process';
import { readdirSync, statSync } from 'node:fs';
import { join, relative, sep } from 'node:path';

const MB = 1024 * 1024;

export const LIMITES = Object.freeze({
  maxArquivos: 1000,
  maxTotal: 500 * MB,
  maxPorArquivo: 200 * MB,
  maxCaminho: 240,
});

/** Valida a lista `{caminho, tamanho}` (caminhos relativos a pasta). Devolve violacoes (lista vazia = ok). */
export function validarPasta(entradas) {
  const violacoes = [];
  const norm = (c) => c.replaceAll('\\', '/');

  if (!entradas.some((e) => norm(e.caminho) === 'index.html')) {
    violacoes.push('index.html: ausente na raiz da pasta');
  }
  for (const ext of ['.wasm', '.pck']) {
    const achados = entradas.filter((e) => e.caminho.toLowerCase().endsWith(ext));
    if (achados.length === 0) {
      violacoes.push(`${ext}: nenhum arquivo ${ext} na pasta`);
    }
    for (const e of achados) {
      if (e.tamanho === 0) violacoes.push(`${ext}: arquivo vazio (0 byte): ${e.caminho}`);
    }
  }
  if (entradas.length > LIMITES.maxArquivos) {
    violacoes.push(`max arquivos: ${entradas.length} arquivos (limite ${LIMITES.maxArquivos})`);
  }
  for (const e of entradas) {
    if (e.caminho.length > LIMITES.maxCaminho) {
      violacoes.push(
        `caminho longo: ${e.caminho.length} caracteres (limite ${LIMITES.maxCaminho}): ${e.caminho.slice(0, 60)}...`,
      );
    }
    if (e.tamanho > LIMITES.maxPorArquivo) {
      violacoes.push(
        `tamanho por arquivo: ${e.caminho} tem ${e.tamanho} bytes (limite ${LIMITES.maxPorArquivo})`,
      );
    }
  }
  const total = entradas.reduce((soma, e) => soma + e.tamanho, 0);
  if (total > LIMITES.maxTotal) {
    violacoes.push(`tamanho total: ${total} bytes (limite ${LIMITES.maxTotal})`);
  }
  return violacoes;
}

/** Le a pasta recursivamente (fs injetavel) e devolve `{caminho, tamanho}` com caminho relativo e `/`. */
export function lerPasta(pasta, fs = { readdirSync, statSync }) {
  const saida = [];
  const andar = (dir) => {
    for (const item of fs.readdirSync(dir, { withFileTypes: true })) {
      const completo = join(dir, item.name);
      if (item.isDirectory()) {
        andar(completo);
      } else {
        saida.push({
          caminho: relative(pasta, completo).split(sep).join('/'),
          tamanho: fs.statSync(completo).size,
        });
      }
    }
  };
  andar(pasta);
  return saida;
}

/** Caminho do bsdtar do Windows; nunca o `tar` do PATH. */
export function caminhoBsdtar(env = process.env) {
  const raiz = env.SystemRoot || 'C:\\Windows';
  return `${raiz}\\System32\\tar.exe`;
}

/** Executor padrao: `{status, stdout, stderr, error}` sem lancar. */
export function executorPadrao(cmd, args, opcoes = {}) {
  const r = spawnSync(cmd, args, { cwd: opcoes.cwd, env: opcoes.env, encoding: 'utf8', windowsHide: true });
  return { status: r.status, stdout: r.stdout ?? '', stderr: r.stderr ?? '', error: r.error };
}

function rodar(executor, cmd, args, opcoes, ferramenta) {
  const r = executor(cmd, args, opcoes);
  if (r.error) {
    throw new Error(`${ferramenta}: nao foi possivel executar (${r.error.message ?? r.error})`);
  }
  if (r.status !== 0) {
    const detalhe = (r.stderr || '').trim();
    throw new Error(`${ferramenta}: saiu com codigo ${r.status}${detalhe ? ` - ${detalhe}` : ''}`);
  }
  return r;
}

/** Gera o zip. `zip` deve ser caminho absoluto (no linux o cwd muda para a pasta). */
export function gerarZip(pasta, zip, { plataforma = process.platform, executor = executorPadrao, env = process.env } = {}) {
  if (plataforma === 'win32') {
    rodar(executor, caminhoBsdtar(env), ['-a', '-cf', zip, '-C', pasta, '.'], { env }, 'bsdtar (tar.exe)');
  } else {
    rodar(executor, 'zip', ['-r', zip, '.'], { cwd: pasta, env }, 'zip');
  }
}

/** Lista o conteudo do zip. Listagem vazia = erro claro. */
export function listarZip(zip, { plataforma = process.platform, executor = executorPadrao, env = process.env } = {}) {
  const r =
    plataforma === 'win32'
      ? rodar(executor, caminhoBsdtar(env), ['-tf', zip], { env }, 'bsdtar (tar.exe)')
      : rodar(executor, 'unzip', ['-Z1', zip], { env }, 'unzip');
  const linhas = (r.stdout || '')
    .split(/\r?\n/)
    .map((l) => l.trim())
    .filter((l) => l !== '');
  if (linhas.length === 0) {
    throw new Error(`zip vazio: a listagem de ${zip} nao devolveu entradas`);
  }
  return linhas;
}

/** Violacoes da listagem do zip: `index.html` precisa estar na raiz (aceita prefixo `./`). */
export function validarListagem(linhas) {
  const raiz = linhas.some((l) => l.replaceAll('\\', '/').replace(/^\.\//, '') === 'index.html');
  return raiz ? [] : ['index.html: ausente na raiz do zip'];
}

/** Lista o zip e confere `index.html` na raiz. */
export function conferirZip(zip, opcoes = {}) {
  return validarListagem(listarZip(zip, opcoes));
}
