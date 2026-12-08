import assert from 'node:assert/strict';
import { describe, it } from 'node:test';
import { join, relative, resolve, sep } from 'node:path';
import { executar, mascarar, parseArgs } from './itch-push.mjs';

const CWD = resolve('repo-falso');
const PASTA = join(CWD, 'export', 'web');
const SENTINELA = 'chave-sentinela-9f3a';

// fs falso: arquivos relativos a pasta de export -> tamanho
function fsFalso(arquivos = { 'index.html': 5, 'a.wasm': 6, 'a.pck': 7 }) {
  const abs = Object.entries(arquivos).map(([c, t]) => [join(PASTA, ...c.split('/')), t]);
  const removidos = [];
  return {
    removidos,
    readdirSync: (dir) => {
      const nomes = new Map();
      for (const [p] of abs) {
        const rel = relative(dir, p);
        if (rel.startsWith('..')) continue;
        const [primeiro, ...resto] = rel.split(sep);
        nomes.set(primeiro, resto.length > 0);
      }
      return [...nomes].map(([name, dir]) => ({ name, isDirectory: () => dir }));
    },
    statSync: (p) => ({ size: abs.find(([a]) => a === p)[1] }),
    rmSync: (p) => removidos.push(p),
  };
}

// executor falso: grava chamadas; responde por comando
function ambiente({ env = {}, arquivos, listagem = 'index.html\na.wasm\na.pck\n', butler, godot, tarZip } = {}) {
  const chamadas = [];
  const out = [];
  const err = [];
  const executor = (cmd, args, opcoes) => {
    chamadas.push({ cmd, args, opcoes });
    if (cmd === 'godot' || cmd === env.GODOT_PATH) return godot ?? { status: 0, stdout: '', stderr: '' };
    if (cmd === 'butler') return butler ?? { status: 0, stdout: 'ok', stderr: '' };
    if (cmd === 'unzip') return { status: 0, stdout: listagem, stderr: '' };
    return tarZip ?? { status: 0, stdout: '', stderr: '' };
  };
  const deps = {
    executor,
    env,
    cwd: CWD,
    plataforma: 'linux',
    fs: fsFalso(arquivos),
    out: (t) => out.push(t),
    err: (t) => err.push(t),
  };
  const por = (cmd) => chamadas.filter((c) => c.cmd === cmd);
  return { deps, chamadas, out, err, por, tudo: () => [...out, ...err].join('\n') };
}

const ENV_COMPLETA = { BUTLER_API_KEY: SENTINELA, ITCH_DESTINO: 'dono/jogo' };

describe('parseArgs e mascarar', () => {
  it('flags e destino posicional', () => {
    const o = parseArgs(['a/b', '--so-zip', '--sem-export', '--publicar', '--x']);
    assert.equal(o.destino, 'a/b');
    assert.equal(o.soZip && o.semExport && o.publicar, true);
    assert.deepEqual(o.desconhecidos, ['--x']);
    assert.equal(mascarar(`k=${SENTINELA} ${SENTINELA}`, SENTINELA), 'k=*** ***');
    assert.equal(mascarar('sem chave', undefined), 'sem chave');
  });
});

describe('butler dry-run e publicar', () => {
  it('C396 sem --publicar o argv do butler tem --dry-run, termina em destino:html5 e nunca ha push sem --dry-run', () => {
    const a = ambiente({ env: ENV_COMPLETA });
    const codigo = executar(['--sem-export'], a.deps);
    assert.equal(codigo, 0);
    const pushes = a.por('butler');
    assert.equal(pushes.length, 1);
    assert.equal(pushes[0].args[0], 'push');
    assert.ok(pushes[0].args.includes('--dry-run'));
    assert.equal(pushes[0].args.at(-1), 'dono/jogo:html5');
    assert.equal(pushes[0].args.at(-2), resolve(CWD, 'export', 'rinha-web.zip'));
    assert.equal(pushes.filter((c) => c.args[0] === 'push' && !c.args.includes('--dry-run')).length, 0);
  });

  it('C397 com --publicar e env completa o argv nao tem --dry-run e o canal e html5', () => {
    const a = ambiente({ env: ENV_COMPLETA });
    const codigo = executar(['--sem-export', '--publicar'], a.deps);
    assert.equal(codigo, 0);
    const push = a.por('butler')[0];
    assert.equal(push.args.includes('--dry-run'), false);
    assert.equal(push.args[0], 'push');
    assert.equal(push.args.at(-1), 'dono/jogo:html5');
    assert.equal(push.opcoes.env.BUTLER_API_KEY, SENTINELA);
  });
});

describe('segredo', () => {
  it('C398 a chave sentinela nunca aparece em stdout/stderr (dry-run, publicar e erro do butler)', () => {
    const vaza = { status: 0, stdout: `eco ${SENTINELA}`, stderr: `aviso ${SENTINELA}` };
    for (const args of [['--sem-export'], ['--sem-export', '--publicar']]) {
      const a = ambiente({ env: ENV_COMPLETA, butler: vaza });
      assert.equal(executar(args, a.deps), 0);
      assert.ok(a.out.length > 0);
      assert.equal(a.tudo().includes(SENTINELA), false);
      assert.ok(a.tudo().includes('eco ***'));
    }
    const falha = ambiente({
      env: ENV_COMPLETA,
      butler: { status: 1, stdout: '', stderr: `erro de auth ${SENTINELA}` },
    });
    assert.equal(executar(['--sem-export', '--publicar'], falha.deps) !== 0, true);
    assert.equal(falha.tudo().includes(SENTINELA), false);
    assert.ok(falha.tudo().includes('erro de auth ***'));
  });
});

describe('butler ausente', () => {
  const enoent = { status: null, stdout: '', stderr: '', error: Object.assign(new Error('spawn butler ENOENT'), { code: 'ENOENT' }) };

  it('C399 sem butler: valida e zipa antes, depois exit != 0 com "butler nao encontrado" e a dica; --so-zip sai 0 sem butler', () => {
    const a = ambiente({ env: ENV_COMPLETA, butler: enoent });
    const codigo = executar(['--sem-export'], a.deps);
    assert.notEqual(codigo, 0);
    assert.match(a.err.join('\n'), /butler nao encontrado/);
    assert.match(a.err.join('\n'), /butler -V/);
    const ordem = a.chamadas.map((c) => c.cmd);
    assert.deepEqual(ordem, ['zip', 'unzip', 'butler']);

    const b = ambiente({ env: ENV_COMPLETA, butler: enoent });
    assert.equal(executar(['--sem-export', '--so-zip'], b.deps), 0);
    assert.equal(b.por('butler').length, 0);
    assert.deepEqual(b.chamadas.map((c) => c.cmd), ['zip', 'unzip']);
  });
});

describe('--publicar sem requisitos', () => {
  it('C400 --publicar sem destino (ITCH_DESTINO/arg) sai != 0 citando o destino sem chamar o executor; com destino e sem BUTLER_API_KEY chama o butler (credencial do butler login) sem --dry-run; argumento vence ITCH_DESTINO', () => {
    const semChave = ambiente({ env: { ITCH_DESTINO: 'dono/jogo' } });
    assert.equal(executar(['--sem-export', '--publicar'], semChave.deps), 0);
    const push = semChave.por('butler');
    assert.equal(push.length, 1);
    assert.equal(push[0].args.includes('--dry-run'), false);
    assert.equal(push[0].args.at(-1), 'dono/jogo:html5');

    const semDestino = ambiente({ env: { BUTLER_API_KEY: SENTINELA } });
    assert.notEqual(executar(['--sem-export', '--publicar'], semDestino.deps), 0);
    assert.match(semDestino.err.join('\n'), /destino/);
    assert.equal(semDestino.chamadas.length, 0);
    assert.equal(semDestino.tudo().includes(SENTINELA), false);

    const arg = ambiente({ env: ENV_COMPLETA });
    assert.equal(executar(['outro/jogo', '--sem-export'], arg.deps), 0);
    assert.equal(arg.por('butler')[0].args.at(-1), 'outro/jogo:html5');
  });
});

describe('destino invalido nunca chega ao executor', () => {
  const adversarias = ['-flag/jogo', 'usuario/-jogo', 'usuario/jogo:canal-extra', 'usuario/jogo/extra', 'usuario jogo/x', 'usuário/jogo', '/jogo', 'usuario/', 'usuario/..', './jogo'];

  for (const destino of adversarias) {
    it(`destino adversario "${destino}" recusado antes de qualquer executor (dry-run e publicar)`, () => {
      for (const args of [[destino], [destino, '--publicar'], [destino, '--so-zip']]) {
        const a = ambiente({ env: ENV_COMPLETA });
        assert.notEqual(executar(['--sem-export', ...args], a.deps), 0);
        assert.match(a.err.join('\n'), /destino invalido/);
        assert.match(a.err.join('\n'), /usuario\/jogo/);
        assert.equal(a.chamadas.length, 0);
      }
      const comExport = ambiente({ env: { ...ENV_COMPLETA, GODOT_PATH: 'godot' } });
      assert.notEqual(executar([destino], comExport.deps), 0);
      assert.equal(comExport.chamadas.length, 0);
    });
  }

  it('destino invalido vindo de ITCH_DESTINO tambem e recusado sem chamar o executor', () => {
    const a = ambiente({ env: { BUTLER_API_KEY: SENTINELA, ITCH_DESTINO: '-flag/jogo' } });
    assert.notEqual(executar(['--sem-export', '--publicar'], a.deps), 0);
    assert.match(a.err.join('\n'), /destino invalido/);
    assert.equal(a.chamadas.length, 0);
  });

  it('destino valido real chega intacto em <destino>:html5', () => {
    const a = ambiente({ env: {} });
    assert.equal(executar(['itsmaneka/super-galo-fighter-alpha-zero', '--sem-export'], a.deps), 0);
    assert.equal(a.por('butler')[0].args.at(-1), 'itsmaneka/super-galo-fighter-alpha-zero:html5');
  });
});

describe('env do godot', () => {
  it('o godot nao recebe BUTLER_API_KEY e mantem as outras variaveis; o butler recebe a chave', () => {
    const a = ambiente({ env: { ...ENV_COMPLETA, GODOT_PATH: 'godot', SENTINELA_OUTRA: 'v1' } });
    assert.equal(executar(['--publicar'], a.deps), 0);
    const envGodot = a.por('godot')[0].opcoes.env;
    assert.ok(envGodot, 'godot recebe env explicita');
    assert.equal('BUTLER_API_KEY' in envGodot, false);
    assert.equal(envGodot.SENTINELA_OUTRA, 'v1');
    assert.equal(envGodot.GODOT_PATH, 'godot');
    assert.equal(a.por('butler')[0].opcoes.env.BUTLER_API_KEY, SENTINELA);
  });

  it('--publicar com --so-zip avisa que o --publicar foi ignorado e nao chama o butler', () => {
    const a = ambiente({ env: ENV_COMPLETA });
    assert.equal(executar(['--sem-export', '--so-zip', '--publicar'], a.deps), 0);
    assert.match(a.out.join('\n'), /--publicar ignorado com --so-zip/);
    assert.equal(a.por('butler').length, 0);
  });

  it('--publicar sem BUTLER_API_KEY avisa que usa a credencial do butler login; com a chave nao avisa', () => {
    const semChave = ambiente({ env: { ITCH_DESTINO: 'dono/jogo' } });
    assert.equal(executar(['--sem-export', '--publicar'], semChave.deps), 0);
    assert.match(semChave.out.join('\n'), /credencial salva pelo `butler login`/);
    const comChave = ambiente({ env: ENV_COMPLETA });
    assert.equal(executar(['--sem-export', '--publicar'], comChave.deps), 0);
    assert.doesNotMatch(comChave.out.join('\n'), /credencial salva/);
  });

  it('zip e unzip recebem a env sem BUTLER_API_KEY; so o butler recebe a chave', () => {
    const a = ambiente({ env: { ...ENV_COMPLETA, SENTINELA_OUTRA: 'v2' } });
    assert.equal(executar(['--sem-export', '--publicar'], a.deps), 0);
    for (const cmd of ['zip', 'unzip']) {
      const envCmd = a.por(cmd)[0].opcoes.env;
      assert.ok(envCmd, `${cmd} recebe env explicita`);
      assert.equal('BUTLER_API_KEY' in envCmd, false, `${cmd} nao recebe a chave`);
      assert.equal(envCmd.SENTINELA_OUTRA, 'v2');
    }
    assert.equal(a.por('butler')[0].opcoes.env.BUTLER_API_KEY, SENTINELA);
  });
});

describe('export e validacao', () => {
  it('C401 zip sem index.html na raiz sai != 0 citando a regra antes do butler', () => {
    const a = ambiente({ env: ENV_COMPLETA, listagem: 'sub/index.html\na.wasm\n' });
    assert.notEqual(executar(['--sem-export'], a.deps), 0);
    assert.match(a.err.join('\n'), /index\.html:/);
    assert.equal(a.por('butler').length, 0);
  });

  it('C401 pasta sem index.html para antes de gerar o zip', () => {
    const a = ambiente({ env: ENV_COMPLETA, arquivos: { 'a.wasm': 1, 'a.pck': 1 } });
    assert.notEqual(executar(['--sem-export'], a.deps), 0);
    assert.match(a.err.join('\n'), /index\.html:/);
    assert.equal(a.chamadas.length, 0);
  });

  it('C401 --sem-export nao chama o godot; sem ele o godot roda com --export-release "Web" e nunca --export-debug', () => {
    const sem = ambiente({ env: { ...ENV_COMPLETA, GODOT_PATH: 'godot' } });
    executar(['--sem-export', '--so-zip'], sem.deps);
    assert.equal(sem.por('godot').length, 0);

    const com = ambiente({ env: { ...ENV_COMPLETA, GODOT_PATH: 'godot' } });
    assert.equal(executar(['--so-zip'], com.deps), 0);
    const g = com.por('godot');
    assert.equal(g.length, 1);
    assert.deepEqual(g[0].args, ['--headless', '--path', '.', '--export-release', 'Web', 'export/web/index.html']);
    assert.equal(g[0].args.includes('--export-debug'), false);
    assert.equal(com.chamadas[0].cmd, 'godot');

    const quebra = ambiente({ env: { ...ENV_COMPLETA, GODOT_PATH: 'godot' }, godot: { status: 1, stdout: '', stderr: 'boom' } });
    assert.notEqual(executar([], quebra.deps), 0);
    assert.equal(quebra.por('zip').length, 0);
  });
});
