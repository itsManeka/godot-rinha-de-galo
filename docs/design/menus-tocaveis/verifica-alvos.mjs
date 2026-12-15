// Verificador de alvos de toque dos mockups de menu (ADR 0006, decisao 4).
// Abre cada HTML com Playwright (o do workspace, resolvido subindo ate <workspace>/node_modules; sem dependencia
// nova no repo) e confere, por quadro `.q`, todo elemento `.alvo`:
//   - largura e altura >= 24 px logicos;
//   - folga >= 4 px logicos entre dois alvos do mesmo quadro (separados em x ou em y);
//   - dentro da area segura do quadro (padrao x 24-296, y 0-168; `data-seg="x0,y0,x1,y1"` no `.q` sobrescreve);
//   - fonte alterebro carregada (a pagina que usa texto do jogo `.j` nao pode cair em fonte de reserva).
// Uso: node verifica-alvos.mjs [arquivo.html ...]   (sem argumento: as 7 telas). Exit 0 ok, 1 reprovado, 2 uso/ambiente.
import { existsSync } from "node:fs";
import { dirname, resolve, basename } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

export const MINIMO = 24;
export const FOLGA = 4;
export const AREA_SEGURA = { x0: 24, y0: 0, x1: 296, y1: 168 };
export const TELAS = [
  "menu-iniciar.html",
  "sobre.html",
  "selecionar-galo.html",
  "aviario.html",
  "loja.html",
  "luta-concluida.html",
  "rei-dos-galos.html",
];
const EPS = 0.01;

/** Distancia livre entre dois retangulos {x,y,w,h}: negativa = sobrepostos; separados em x OU em y conta. */
export function folgaEntre(a, b) {
  const dx = Math.max(a.x - (b.x + b.w), b.x - (a.x + a.w));
  const dy = Math.max(a.y - (b.y + b.h), b.y - (a.y + a.h));
  return Math.max(dx, dy);
}

/** Regras de "Alvos" sobre a lista de um quadro. Devolve problemas: {alvo, regra, detalhe}. */
export function avaliarAlvos(alvos, seg = AREA_SEGURA) {
  const problemas = [];
  for (const a of alvos) {
    if (a.w < MINIMO - EPS || a.h < MINIMO - EPS) {
      problemas.push({ alvo: a.nome, regra: "tamanho", detalhe: `${fmt(a.w)}x${fmt(a.h)} < ${MINIMO}x${MINIMO}` });
    }
    if (a.x < seg.x0 - EPS || a.y < seg.y0 - EPS || a.x + a.w > seg.x1 + EPS || a.y + a.h > seg.y1 + EPS) {
      problemas.push({
        alvo: a.nome,
        regra: "area-segura",
        detalhe: `x ${fmt(a.x)}-${fmt(a.x + a.w)}, y ${fmt(a.y)}-${fmt(a.y + a.h)} fora de x ${seg.x0}-${seg.x1}, y ${seg.y0}-${seg.y1}`,
      });
    }
  }
  for (let i = 0; i < alvos.length; i++) {
    for (let j = i + 1; j < alvos.length; j++) {
      const f = folgaEntre(alvos[i], alvos[j]);
      if (f < FOLGA - EPS) {
        problemas.push({ alvo: `${alvos[i].nome} / ${alvos[j].nome}`, regra: "folga", detalhe: `folga ${fmt(f)} < ${FOLGA}` });
      }
    }
  }
  return problemas;
}

function fmt(n) {
  return String(Math.round(n * 100) / 100);
}

/* Roda dentro da pagina: mede alvos por quadro em px logicos (CSS px / --k). */
function medirPagina() {
  const k = Number.parseFloat(getComputedStyle(document.documentElement).getPropertyValue("--k")) || 1;
  const quadros = [...document.querySelectorAll(".q")].map((q, qi) => {
    const qr = q.getBoundingClientRect();
    const alvos = [...q.querySelectorAll(".alvo:not(.atual)")]
      .filter((el) => el.getClientRects().length > 0)
      .map((el, i) => {
        const r = el.getBoundingClientRect();
        const rotulo = el.getAttribute("data-nome") || (el.textContent || "").trim().replace(/\s+/g, " ").slice(0, 24) || `alvo${i + 1}`;
        return { nome: rotulo, x: (r.left - qr.left) / k, y: (r.top - qr.top) / k, w: r.width / k, h: r.height / k };
      });
    return { id: q.id || `q${qi + 1}`, seg: q.getAttribute("data-seg"), alvos };
  });
  const faces = [...document.fonts].map((f) => ({ familia: f.family.replace(/"/g, ""), estado: f.status }));
  return { quadros, faces, temTextoJogo: document.querySelector(".j, .btn, .desenho, .galo-panel .nome") !== null };
}

function parseSeg(texto) {
  if (!texto) return AREA_SEGURA;
  const n = texto.split(",").map(Number);
  if (n.length !== 4 || n.some(Number.isNaN)) throw new Error(`data-seg invalido: ${texto}`);
  return { x0: n[0], y0: n[1], x1: n[2], y1: n[3] };
}

/** Abre o HTML e devolve {arquivo, quadros:[{id, alvos, problemas}], fonte:{ok, detalhe}, ok}. */
export async function verificarPagina(page, arquivo) {
  await page.goto(pathToFileURL(resolve(arquivo)).href);
  await page.evaluate(() => document.fonts.ready);
  const med = await page.evaluate(medirPagina);
  const quadros = med.quadros.map((q) => ({ id: q.id, alvos: q.alvos, problemas: avaliarAlvos(q.alvos, parseSeg(q.seg)) }));
  if (quadros.length === 0) {
    quadros.push({ id: "-", alvos: [], problemas: [{ alvo: "-", regra: "quadro", detalhe: "pagina sem elemento .q" }] });
  }
  const alterebro = med.faces.filter((f) => f.familia === "Alterebro");
  let fonte = { ok: true, detalhe: "alterebro carregada" };
  if (alterebro.length === 0) fonte = { ok: false, detalhe: "sem @font-face Alterebro (base.css nao ligado)" };
  else if (alterebro.some((f) => f.estado === "error")) fonte = { ok: false, detalhe: "alterebro com erro de carga" };
  else if (med.temTextoJogo && !alterebro.some((f) => f.estado === "loaded")) fonte = { ok: false, detalhe: "alterebro nao carregou" };
  const ok = fonte.ok && quadros.every((q) => q.problemas.length === 0);
  return { arquivo, quadros, fonte, ok };
}

export async function verificarArquivos(arquivos, abrir = abrirNavegador) {
  const { navegador, page } = await abrir();
  try {
    const resultados = [];
    for (const arq of arquivos) {
      if (!existsSync(arq)) {
        resultados.push({ arquivo: arq, quadros: [], fonte: { ok: false, detalhe: "-" }, ok: false, ausente: true });
        continue;
      }
      resultados.push(await verificarPagina(page, arq));
    }
    return resultados;
  } finally {
    await navegador.close();
  }
}

async function abrirNavegador() {
  const { chromium } = await import("playwright");
  const navegador = await chromium.launch();
  const page = await navegador.newPage({ viewport: { width: 700, height: 700 } });
  return { navegador, page };
}

export function formatarTabela(resultados) {
  const linhas = [];
  for (const r of resultados) {
    const nome = basename(r.arquivo);
    if (r.ausente) {
      linhas.push(`${nome}: AUSENTE`);
      continue;
    }
    linhas.push(`${nome}: ${r.ok ? "OK" : "REPROVADO"} (fonte: ${r.fonte.detalhe})`);
    for (const q of r.quadros) {
      for (const a of q.alvos) {
        const ruins = q.problemas.filter((p) => p.alvo === a.nome || p.alvo.split(" / ").includes(a.nome));
        linhas.push(`  [${q.id}] ${a.nome.padEnd(24)} x=${fmt(a.x)} y=${fmt(a.y)} w=${fmt(a.w)} h=${fmt(a.h)}  ${ruins.length ? "FALHA" : "ok"}`);
      }
      for (const p of q.problemas) linhas.push(`  [${q.id}] ${p.regra}: ${p.alvo}: ${p.detalhe}`);
    }
    if (!r.fonte.ok) linhas.push(`  fonte: ${r.fonte.detalhe}`);
  }
  return linhas.join("\n");
}

async function main(argv) {
  const aqui = dirname(fileURLToPath(import.meta.url));
  const args = argv.filter((a) => !a.startsWith("--"));
  if (argv.some((a) => a.startsWith("--"))) {
    console.error("uso: node verifica-alvos.mjs [arquivo.html ...]");
    return 2;
  }
  const arquivos = args.length > 0 ? args : TELAS.map((t) => resolve(aqui, t));
  let resultados;
  try {
    resultados = await verificarArquivos(arquivos);
  } catch (e) {
    console.error(`ambiente: ${e instanceof Error ? e.message : String(e)}`);
    return 2;
  }
  console.log(formatarTabela(resultados));
  return resultados.every((r) => r.ok) ? 0 : 1;
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  process.exit(await main(process.argv.slice(2)));
}
