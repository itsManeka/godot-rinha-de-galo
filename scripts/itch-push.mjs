// CLI: exporta o preset Web (release), valida e zipa a pasta e envia ao itch.io com `butler`.
// Sem --publicar o butler roda com --dry-run. Destino (usuario/jogo) vem de ITCH_DESTINO ou argumento; canal fixo html5.
// A chave pode vir da env BUTLER_API_KEY ou da credencial salva pelo `butler login`; quando vem da env nunca aparece
// na saida e so vai ao butler (godot, tar e zip rodam sem ela). O destino e validado (usuario/jogo) antes de qualquer chamada externa.
import { readdirSync, rmSync, statSync } from 'node:fs';
import { resolve } from 'node:path';
import { pathToFileURL } from 'node:url';
import { conferirZip, executorPadrao, gerarZip, lerPasta, validarPasta } from './itch-zip.mjs';

export const CANAL = 'html5';
export const PASTA_EXPORT = 'export/web';
export const SAIDA_HTML = 'export/web/index.html';
export const ARQUIVO_ZIP = 'export/rinha-web.zip';
export const URL_BUTLER = 'https://itch.io/docs/butler/installing.html';

export const AJUDA = `Uso: node scripts/itch-push.mjs [destino] [--sem-export] [--so-zip] [--publicar] [--ajuda]

  destino        usuario/jogo (vence ITCH_DESTINO)
  --sem-export   nao chama o godot; usa o conteudo atual de export/web
  --so-zip       exporta (se couber), valida e gera o zip; sai 0 sem chamar o butler
  --publicar     push real (sem ele o butler roda com --dry-run); exige destino
  --ajuda        mostra esta ajuda

Env: GODOT_PATH (executavel do godot), ITCH_DESTINO, BUTLER_API_KEY (opcional: sem ela o butler usa a
credencial salva por \`butler login\`).`;

export function parseArgs(argv) {
  const opcoes = { semExport: false, soZip: false, publicar: false, ajuda: false, destino: undefined, desconhecidos: [] };
  for (const a of argv) {
    if (a === '--sem-export') opcoes.semExport = true;
    else if (a === '--so-zip') opcoes.soZip = true;
    else if (a === '--publicar') opcoes.publicar = true;
    else if (a === '--ajuda' || a === '-h' || a === '--help') opcoes.ajuda = true;
    else if (a.startsWith('--')) opcoes.desconhecidos.push(a);
    else opcoes.destino = a;
  }
  return opcoes;
}

/** Destino `usuario/jogo` (ASCII, `.`, `_`, `-`); nenhum segmento pode comecar por `-` (viraria flag do butler). */
export function destinoValido(destino) {
  if (!/^[\w.-]+\/[\w.-]+$/.test(destino)) return false;
  return destino.split('/').every((s) => !s.startsWith('-') && s !== '.' && s !== '..');
}

/** Troca toda ocorrencia da chave por `***`. */
export function mascarar(texto, chave) {
  const t = String(texto ?? '');
  return chave ? t.split(chave).join('***') : t;
}

/**
 * Roda o fluxo e devolve o exit code. Tudo que toca o mundo entra por `deps`:
 * executor(cmd, args, opcoes) -> {status, stdout, stderr, error}, env, fs, cwd, plataforma, out, err.
 */
export function executar(argv, deps = {}) {
  const env = deps.env ?? process.env;
  const executor = deps.executor ?? executorPadrao;
  const cwd = deps.cwd ?? process.cwd();
  const plataforma = deps.plataforma ?? process.platform;
  const fs = deps.fs ?? { readdirSync, statSync, rmSync };
  const chave = env.BUTLER_API_KEY;
  const saida = deps.out ?? ((t) => process.stdout.write(`${t}\n`));
  const erro = deps.err ?? ((t) => process.stderr.write(`${t}\n`));
  const out = (t) => saida(mascarar(t, chave));
  const err = (t) => erro(mascarar(t, chave));

  const opcoes = parseArgs(argv);
  if (opcoes.ajuda) {
    out(AJUDA);
    return 0;
  }
  if (opcoes.desconhecidos.length > 0) {
    err(`opcao desconhecida: ${opcoes.desconhecidos.join(' ')}\n${AJUDA}`);
    return 2;
  }

  const destino = opcoes.destino || env.ITCH_DESTINO || '';
  if (destino && !destinoValido(destino)) {
    err(`destino invalido: "${destino}" (formato usuario/jogo, so letras, numeros, ".", "_" e "-", sem comecar por "-"); nada foi executado`);
    return 1;
  }
  if (opcoes.publicar && !opcoes.soZip && !destino) {
    err('--publicar exige destino (ITCH_DESTINO ou argumento usuario/jogo); nada foi executado');
    return 1;
  }

  const pasta = resolve(cwd, PASTA_EXPORT);
  const zip = resolve(cwd, ARQUIVO_ZIP);

  // so o butler recebe a chave: godot, tar e zip/unzip rodam com a env sem ela
  const { BUTLER_API_KEY: _chaveButler, ...envSemChave } = env;

  try {
    if (!opcoes.semExport) {
      const godot = env.GODOT_PATH || 'godot';
      out('exportando preset Web (release)');
      const r = executor(godot, ['--headless', '--path', '.', '--export-release', 'Web', SAIDA_HTML], { cwd, env: envSemChave });
      if (r.error || r.status !== 0) {
        err(`export do godot falhou (${godot}): ${r.error?.message ?? `codigo ${r.status}`}`);
        if (r.stderr) err(String(r.stderr).trim());
        return 1;
      }
    }

    const violacoesPasta = validarPasta(lerPasta(pasta, fs));
    if (violacoesPasta.length > 0) {
      err(`pasta ${PASTA_EXPORT} invalida:\n- ${violacoesPasta.join('\n- ')}`);
      return 1;
    }

    fs.rmSync(zip, { force: true });
    gerarZip(pasta, zip, { plataforma, executor, env: envSemChave });
    const violacoesZip = conferirZip(zip, { plataforma, executor, env: envSemChave });
    if (violacoesZip.length > 0) {
      err(`zip invalido:\n- ${violacoesZip.join('\n- ')}`);
      return 1;
    }
    out(`zip valido: ${ARQUIVO_ZIP}`);
  } catch (e) {
    err(`falha ao preparar o zip: ${e.message}`);
    return 1;
  }

  if (opcoes.soZip) {
    if (opcoes.publicar) out('aviso: --publicar ignorado com --so-zip (nada foi enviado)');
    out('--so-zip: butler nao chamado');
    return 0;
  }
  if (opcoes.publicar && !chave) out('sem BUTLER_API_KEY: o butler usa a credencial salva pelo `butler login`');

  if (!destino) {
    err('butler: falta o destino (ITCH_DESTINO ou argumento usuario/jogo)');
    return 1;
  }
  const args = ['push', ...(opcoes.publicar ? [] : ['--dry-run']), zip, `${destino}:${CANAL}`];
  out(`butler ${args.join(' ')}`);
  const r = executor('butler', args, { cwd, env });
  if (r.error) {
    if (r.error.code === 'ENOENT' || /ENOENT/.test(String(r.error.message ?? r.error))) {
      err(`butler nao encontrado no PATH. Instale: ${URL_BUTLER} (confira com \`butler -V\`)`);
    } else {
      err(`butler: nao foi possivel executar (${r.error.message ?? r.error})`);
    }
    return 1;
  }
  if (r.stdout) out(String(r.stdout).trimEnd());
  if (r.status !== 0) {
    if (r.stderr) err(String(r.stderr).trimEnd());
    err(`butler saiu com codigo ${r.status}`);
    return 1;
  }
  if (r.stderr) out(String(r.stderr).trimEnd());
  out(opcoes.publicar ? 'push concluido' : 'dry-run concluido (use --publicar para enviar)');
  return 0;
}

if (import.meta.url === pathToFileURL(process.argv[1] ?? '').href) {
  process.exitCode = executar(process.argv.slice(2));
}
