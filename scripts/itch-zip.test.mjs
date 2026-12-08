import assert from 'node:assert/strict';
import { describe, it } from 'node:test';
import { join } from 'node:path';
import {
  caminhoBsdtar,
  conferirZip,
  executorPadrao,
  gerarZip,
  lerPasta,
  listarZip,
  validarListagem,
  validarPasta,
} from './itch-zip.mjs';

const MB = 1024 * 1024;
const ok = [
  { caminho: 'index.html', tamanho: 10 },
  { caminho: 'a.wasm', tamanho: 10 },
  { caminho: 'a.pck', tamanho: 10 },
];

function fsFalso() {
  const dirs = {
    [join('pasta')]: [
      { name: 'index.html', dir: false },
      { name: 'a.wasm', dir: false },
      { name: 'a.pck', dir: false },
      { name: 'sub', dir: true },
    ],
    [join('pasta', 'sub')]: [{ name: 'x.js', dir: false }],
  };
  const tamanhos = {
    [join('pasta', 'index.html')]: 5,
    [join('pasta', 'a.wasm')]: 6,
    [join('pasta', 'a.pck')]: 7,
    [join('pasta', 'sub', 'x.js')]: 8,
  };
  return {
    readdirSync: (d) => dirs[d].map((i) => ({ name: i.name, isDirectory: () => i.dir })),
    statSync: (p) => ({ size: tamanhos[p] }),
  };
}

function executorFalso(resposta = { status: 0, stdout: '', stderr: '' }) {
  const chamadas = [];
  const executor = (cmd, args, opcoes) => {
    chamadas.push({ cmd, args, opcoes });
    return resposta;
  };
  return { executor, chamadas };
}

describe('validarPasta e leitura da pasta', () => {
  it('C384 pasta valida devolve lista vazia e a leitura da pasta usa caminhos relativos', () => {
    const violacoes = validarPasta(ok);
    assert.ok(Array.isArray(violacoes));
    assert.deepEqual(violacoes, []);

    const lidas = lerPasta('pasta', fsFalso());
    assert.deepEqual(
      lidas.map((e) => e.caminho).sort(),
      ['a.pck', 'a.wasm', 'index.html', 'sub/x.js'],
    );
    assert.equal(lidas.find((e) => e.caminho === 'sub/x.js').tamanho, 8);
    assert.deepEqual(validarPasta(lidas), []);
  });

  it('C385 sem index.html na raiz (so sub/index.html) cita a regra index.html', () => {
    const entradas = [
      { caminho: 'sub/index.html', tamanho: 10 },
      { caminho: 'a.wasm', tamanho: 10 },
      { caminho: 'a.pck', tamanho: 10 },
    ];
    const violacoes = validarPasta(entradas);
    assert.equal(violacoes.length, 1);
    assert.match(violacoes[0], /^index\.html:/);
  });

  it('C386 .wasm de 0 byte cita a regra .wasm', () => {
    const entradas = ok.map((e) => (e.caminho === 'a.wasm' ? { ...e, tamanho: 0 } : e));
    const violacoes = validarPasta(entradas);
    assert.equal(violacoes.length, 1);
    assert.match(violacoes[0], /^\.wasm:/);
  });

  it('C387 .pck de 0 byte cita a regra .pck', () => {
    const entradas = ok.map((e) => (e.caminho === 'a.pck' ? { ...e, tamanho: 0 } : e));
    const violacoes = validarPasta(entradas);
    assert.equal(violacoes.length, 1);
    assert.match(violacoes[0], /^\.pck:/);
  });

  it('C388 1001 arquivos reprova e 1000 passa', () => {
    const mil = [...ok];
    for (let i = ok.length; i < 1000; i++) mil.push({ caminho: `f${i}.js`, tamanho: 1 });
    assert.equal(mil.length, 1000);
    assert.deepEqual(validarPasta(mil), []);

    const milEUm = [...mil, { caminho: 'extra.js', tamanho: 1 }];
    const violacoes = validarPasta(milEUm);
    assert.equal(violacoes.length, 1);
    assert.match(violacoes[0], /^max arquivos:/);
  });

  it('C389 caminho de 241 chars reprova e 240 passa', () => {
    const com = (n) => [...ok, { caminho: 'd/'.concat('x'.repeat(n - 2)), tamanho: 1 }];
    assert.equal(com(240).at(-1).caminho.length, 240);
    assert.deepEqual(validarPasta(com(240)), []);

    const violacoes = validarPasta(com(241));
    assert.equal(violacoes.length, 1);
    assert.match(violacoes[0], /^caminho longo:/);
  });

  it('C390 limites de tamanho por arquivo (200 MB) e total (500 MB) no valor exato e +1', () => {
    const grande = (tamanho) => [...ok, { caminho: 'g.bin', tamanho }];
    assert.deepEqual(validarPasta(grande(200 * MB)), []);
    const porArquivo = validarPasta(grande(200 * MB + 1));
    assert.equal(porArquivo.length, 1);
    assert.match(porArquivo[0], /^tamanho por arquivo:/);

    const base = [
      { caminho: 'index.html', tamanho: 1 },
      { caminho: 'a.wasm', tamanho: 1 },
      { caminho: 'a.pck', tamanho: 1 },
    ];
    const total = (resto) => [
      ...base,
      { caminho: 'b1.bin', tamanho: 200 * MB },
      { caminho: 'b2.bin', tamanho: 200 * MB },
      { caminho: 'b3.bin', tamanho: resto },
    ];
    const folga = 500 * MB - 3 - 400 * MB;
    assert.deepEqual(validarPasta(total(folga)), []);
    const acima = validarPasta(total(folga + 1));
    assert.equal(acima.length, 1);
    assert.match(acima[0], /^tamanho total:/);
  });
});

describe('gerarZip', () => {
  it('C391 win32 chama o bsdtar de System32 com -a -cf zip -C pasta .', () => {
    const { executor, chamadas } = executorFalso();
    gerarZip('D:/p/export/web', 'D:/p/out.zip', {
      plataforma: 'win32',
      executor,
      env: { SystemRoot: 'C:\\Win' },
    });
    assert.equal(chamadas.length, 1);
    assert.equal(chamadas[0].cmd, 'C:\\Win\\System32\\tar.exe');
    assert.deepEqual(chamadas[0].args, ['-a', '-cf', 'D:/p/out.zip', '-C', 'D:/p/export/web', '.']);
    assert.equal(caminhoBsdtar({}), 'C:\\Windows\\System32\\tar.exe');
  });

  it('C391 linux chama zip -r zip . com cwd na pasta', () => {
    const { executor, chamadas } = executorFalso();
    gerarZip('/p/export/web', '/p/out.zip', { plataforma: 'linux', executor });
    assert.equal(chamadas.length, 1);
    assert.equal(chamadas[0].cmd, 'zip');
    assert.deepEqual(chamadas[0].args, ['-r', '/p/out.zip', '.']);
    assert.equal(chamadas[0].opcoes.cwd, '/p/export/web');
  });

  it('C391 saida != 0 do executor vira erro citando a ferramenta', () => {
    const falha = executorFalso({ status: 3, stdout: '', stderr: 'boom' });
    assert.throws(
      () => gerarZip('/p', '/z.zip', { plataforma: 'linux', executor: falha.executor }),
      /zip: saiu com codigo 3 - boom/,
    );
    assert.throws(
      () => gerarZip('C:/p', 'C:/z.zip', { plataforma: 'win32', executor: falha.executor, env: {} }),
      /bsdtar \(tar\.exe\): saiu com codigo 3/,
    );
    const ausente = executorFalso({ status: null, error: new Error('ENOENT') });
    assert.throws(
      () => gerarZip('/p', '/z.zip', { plataforma: 'linux', executor: ausente.executor }),
      /zip: nao foi possivel executar \(ENOENT\)/,
    );
  });
});

describe('executorPadrao', () => {
  it('repassa opcoes.env ao processo filho', () => {
    const r = executorPadrao(process.execPath, ['-e', 'process.stdout.write(process.env.SENTINELA_F687 ?? "")'], {
      env: { ...process.env, SENTINELA_F687: 'x1' },
    });
    assert.equal(r.status, 0);
    assert.equal(r.stdout, 'x1');
    const herda = executorPadrao(process.execPath, ['-e', 'process.stdout.write("ok")']);
    assert.equal(herda.stdout, 'ok');
  });
});

describe('listarZip e conferencia', () => {
  it('C392 win32 lista com tar -tf e linux com unzip -Z1', () => {
    const w = executorFalso({ status: 0, stdout: './index.html\r\n./a.wasm\r\n' });
    const linhasW = listarZip('D:/z.zip', { plataforma: 'win32', executor: w.executor, env: { SystemRoot: 'C:\\Win' } });
    assert.deepEqual(linhasW, ['./index.html', './a.wasm']);
    assert.equal(w.chamadas[0].cmd, 'C:\\Win\\System32\\tar.exe');
    assert.deepEqual(w.chamadas[0].args, ['-tf', 'D:/z.zip']);

    const l = executorFalso({ status: 0, stdout: 'index.html\na.wasm\n' });
    assert.deepEqual(listarZip('/z.zip', { plataforma: 'linux', executor: l.executor }), ['index.html', 'a.wasm']);
    assert.equal(l.chamadas[0].cmd, 'unzip');
    assert.deepEqual(l.chamadas[0].args, ['-Z1', '/z.zip']);
  });

  it('C392 listagem sem index.html na raiz (so sub/index.html) cita a regra index.html', () => {
    const { executor } = executorFalso({ status: 0, stdout: 'sub/index.html\na.wasm\n' });
    const violacoes = conferirZip('/z.zip', { plataforma: 'linux', executor });
    assert.equal(violacoes.length, 1);
    assert.match(violacoes[0], /^index\.html:/);
    assert.equal(validarListagem(['sub/index.html']).length, 1);
  });

  it('C392 ./index.html e index.html passam', () => {
    assert.deepEqual(validarListagem(['./index.html', 'a.pck']), []);
    assert.deepEqual(validarListagem(['index.html']), []);
    const { executor } = executorFalso({ status: 0, stdout: './index.html\n' });
    assert.deepEqual(conferirZip('D:/z.zip', { plataforma: 'win32', executor, env: {} }), []);
  });

  it('C392 listagem vazia e erro claro', () => {
    const { executor } = executorFalso({ status: 0, stdout: '\n' });
    assert.throws(() => listarZip('/z.zip', { plataforma: 'linux', executor }), /zip vazio/);
    assert.throws(() => conferirZip('/z.zip', { plataforma: 'linux', executor }), /zip vazio/);
  });
});
