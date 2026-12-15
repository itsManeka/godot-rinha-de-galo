// Guarda de release: o export web publicado tem de ser release (sem ponte debug) e o zip so leva o jogo exportado.
// Funcoes puras sobre texto (workflow, preset, listagem do zip); a CLI le os arquivos reais e devolve exit != 0 com a regra.
import { readFileSync } from 'node:fs';
import { pathToFileURL } from 'node:url';

export const FLAGS_PROIBIDAS = Object.freeze(['--export-debug', '--debug']);

/** Violacoes do texto de um workflow: flag de export debug (inclusive em comentario). */
export function violacoesWorkflow(texto) {
  const violacoes = [];
  for (const flag of FLAGS_PROIBIDAS) {
    const re = new RegExp(`(^|[^\\w-])${flag}(?![\\w-])`);
    if (re.test(texto)) violacoes.push(`flag proibida no workflow: ${flag}`);
  }
  return violacoes;
}

/** Violacoes do preset: `custom_features` com o token `debug` (separado por virgula; `nodebug` nao reprova). */
export function violacoesPreset(texto) {
  const violacoes = [];
  for (const m of texto.matchAll(/^custom_features="([^"]*)"/gm)) {
    const tokens = m[1].split(',').map((t) => t.trim());
    if (tokens.includes('debug')) violacoes.push('custom_features contem "debug" no preset de export');
  }
  return violacoes;
}

/** Violacoes da listagem do zip: entradas `export/`, `test/` ou `*.gd`, uma violacao por categoria. */
export function violacoesZip(linhas) {
  const entradas = linhas.map((l) => l.trim().replaceAll('\\', '/').replace(/^\.\//, '')).filter((l) => l !== '');
  const violacoes = [];
  if (entradas.some((e) => e === 'export' || e.startsWith('export/'))) {
    violacoes.push('zip contem entrada export/');
  }
  if (entradas.some((e) => e === 'test' || e.startsWith('test/'))) {
    violacoes.push('zip contem entrada test/');
  }
  if (entradas.some((e) => e.endsWith('.gd'))) {
    violacoes.push('zip contem script *.gd');
  }
  return violacoes;
}

function main(argv) {
  const violacoes = [
    ...violacoesWorkflow(readFileSync('.github/workflows/ci.yml', 'utf8')),
    ...violacoesPreset(readFileSync('export_presets.cfg', 'utf8')),
  ];
  if (argv.includes('--zip-stdin')) {
    violacoes.push(...violacoesZip(readFileSync(0, 'utf8').split(/\r?\n/)));
  }
  if (violacoes.length > 0) {
    process.stderr.write(`guarda de release reprovou:\n- ${violacoes.join('\n- ')}\n`);
    return 1;
  }
  process.stdout.write('guarda de release ok\n');
  return 0;
}

if (import.meta.url === pathToFileURL(process.argv[1] ?? '').href) {
  process.exitCode = main(process.argv.slice(2));
}
