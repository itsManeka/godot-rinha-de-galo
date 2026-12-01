#!/usr/bin/env node
// Comparador de paridade da migracao Godot 3.6 -> 4.7.2 (Node puro, sem dependencia).
//
// Uso:
//   node test/paridade/comparar.mjs --ref=<dir referencia-3.6> --novo=<dir da captura 4.7.2>
//        --out=<dir fora do repo> [--relatorio=<arquivo .md>] [--aceito=<relatorio .md aceito>]
//
// Le os dois medidas.json por VALOR parseado (nao por bytes) e classifica cada campo em 3 categorias:
//   1. igualdade exata obrigatoria (determinada por codigo): diferenca ou ausencia no 4.7.2 = falha;
//   2. registrada, sem bloquear (RNG/fisica): campo fora das listas 1 e 3 cai aqui (nunca e ignorado);
//   3. difere por construcao (ignorada): versao_godot, commit e as strings origem/modo/legenda/aviso_prints/
//      inicio_contagem.
// Compara os 30 PNGs (15 telas x 2 resolucoes): grava o par lado a lado e o diff em --out e mede a % de pixels
// com algum canal acima de 24/255. Telas estaticas reprovam acima de 1%; Ringue_* so registra a metrica.
//
// Com --aceito=<relatorio>, o relatorio aceito pelo dono vira baseline: cada falha ja listada na secao "Falhas" dele nao
// reprova mais; falha nova (nao listada) ou tela estatica com % de pixels acima da % registrada no baseline reprova.
// Sem a flag o comportamento e o de sempre. O veredito mecanico continua impresso e gravado no relatorio.
//
// Exit 0 = aprovado (ou, com --aceito, nenhuma falha nova/pior); 1 = categoria 1 ou tela estatica reprovada (com
// --aceito: so as novas/piores); 2 = uso incorreto. A referencia so e lida.

import { createHash } from "node:crypto";
import { existsSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { dirname, isAbsolute, join, relative, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { deflateSync, inflateSync } from "node:zlib";

const RESOLUCOES = ["320x180", "640x360"];
const IMAGENS = [
  "MenuIniciar",
  "MenuIniciar_sobre",
  "SelecionarGalo",
  "SelecionarGalo_rei",
  "Ringue_inicio",
  "Ringue_meio",
  "Ringue_fim",
  "LutaConcluida_vitoria",
  "LutaConcluida_derrota",
  "LutaConcluida_empate",
  "LutaConcluida_rei_vencido",
  "LutaConcluida_rei_derrota",
  "Loja",
  "Aviario",
  "ReiDosGalos",
];
const ehEstatica = (nome) => !nome.startsWith("Ringue_");
const LIMIAR_CANAL = 24;
const LIMIAR_PCT = 1;
// O relatorio grava a % com 4 casas: alem dessa folga de arredondamento, a tela piorou em relacao ao baseline.
const FOLGA_PCT_BASELINE = 0.0001;
const ROTEIROS_CONHECIDOS = ["ataque_a_cada_30_frames", "sem_entrada"];
const CAT3_SEGMENTOS = new Set(["origem", "modo", "legenda", "aviso_prints", "inicio_contagem"]);
const RAIZ_REPO = resolve(dirname(fileURLToPath(import.meta.url)), "..", "..");

// ---------------------------------------------------------------------------------------------- PNG

const ASSINATURA_PNG = Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]);

function paeth(a, b, c) {
  const p = a + b - c;
  const pa = Math.abs(p - a);
  const pb = Math.abs(p - b);
  const pc = Math.abs(p - c);
  if (pa <= pb && pa <= pc) return a;
  return pb <= pc ? b : c;
}

/** Decodifica PNG 8 bits, color type 2 (RGB) ou 6 (RGBA), sem entrelacamento. Devolve RGBA. */
export function decodificarPng(buf) {
  if (buf.length < 8 || !buf.subarray(0, 8).equals(ASSINATURA_PNG)) throw new Error("assinatura PNG invalida");
  let pos = 8;
  let ihdr = null;
  const idat = [];
  while (pos + 8 <= buf.length) {
    const len = buf.readUInt32BE(pos);
    const tipo = buf.toString("latin1", pos + 4, pos + 8);
    const dados = buf.subarray(pos + 8, pos + 8 + len);
    if (dados.length < len) throw new Error("chunk truncado");
    if (tipo === "IHDR") ihdr = dados;
    else if (tipo === "IDAT") idat.push(dados);
    else if (tipo === "IEND") break;
    pos += 12 + len;
  }
  if (!ihdr || ihdr.length < 13) throw new Error("IHDR ausente");
  const w = ihdr.readUInt32BE(0);
  const h = ihdr.readUInt32BE(4);
  const profundidade = ihdr[8];
  const tipoCor = ihdr[9];
  const entrelacado = ihdr[12];
  if (w === 0 || h === 0) throw new Error("dimensao zero");
  if (profundidade !== 8) throw new Error(`bit depth ${profundidade} nao suportado`);
  if (tipoCor !== 2 && tipoCor !== 6) throw new Error(`color type ${tipoCor} nao suportado`);
  if (entrelacado !== 0) throw new Error("PNG entrelacado nao suportado");
  const bpp = tipoCor === 2 ? 3 : 4;
  const stride = w * bpp;
  const raw = inflateSync(Buffer.concat(idat));
  if (raw.length < h * (stride + 1)) throw new Error("dados IDAT insuficientes");
  const rgba = Buffer.alloc(w * h * 4);
  let ant = Buffer.alloc(stride);
  const atual = Buffer.alloc(stride);
  for (let y = 0; y < h; y++) {
    const base = y * (stride + 1);
    const filtro = raw[base];
    if (filtro > 4) throw new Error(`filtro PNG ${filtro} invalido`);
    for (let i = 0; i < stride; i++) {
      const x = raw[base + 1 + i];
      const a = i >= bpp ? atual[i - bpp] : 0;
      const b = ant[i];
      const c = i >= bpp ? ant[i - bpp] : 0;
      let v;
      if (filtro === 0) v = x;
      else if (filtro === 1) v = x + a;
      else if (filtro === 2) v = x + b;
      else if (filtro === 3) v = x + ((a + b) >> 1);
      else v = x + paeth(a, b, c);
      atual[i] = v & 255;
    }
    for (let px = 0; px < w; px++) {
      const o = (y * w + px) * 4;
      const s = px * bpp;
      rgba[o] = atual[s];
      rgba[o + 1] = atual[s + 1];
      rgba[o + 2] = atual[s + 2];
      rgba[o + 3] = bpp === 4 ? atual[s + 3] : 255;
    }
    ant = Buffer.from(atual);
  }
  return { w, h, rgba };
}

const TABELA_CRC = (() => {
  const t = new Uint32Array(256);
  for (let n = 0; n < 256; n++) {
    let c = n;
    for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
    t[n] = c >>> 0;
  }
  return t;
})();

function crc32(buf) {
  let c = 0xffffffff;
  for (let i = 0; i < buf.length; i++) c = TABELA_CRC[(c ^ buf[i]) & 255] ^ (c >>> 8);
  return (c ^ 0xffffffff) >>> 0;
}

function chunk(tipo, dados) {
  const cab = Buffer.alloc(8);
  cab.writeUInt32BE(dados.length, 0);
  cab.write(tipo, 4, "latin1");
  const crc = Buffer.alloc(4);
  crc.writeUInt32BE(crc32(Buffer.concat([cab.subarray(4), dados])), 0);
  return Buffer.concat([cab, dados, crc]);
}

/** Codifica RGBA 8 bits como PNG color type 6. */
export function codificarPng(w, h, rgba) {
  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(w, 0);
  ihdr.writeUInt32BE(h, 4);
  ihdr[8] = 8;
  ihdr[9] = 6;
  const linhas = Buffer.alloc(h * (w * 4 + 1));
  for (let y = 0; y < h; y++) rgba.copy(linhas, y * (w * 4 + 1) + 1, y * w * 4, (y + 1) * w * 4);
  return Buffer.concat([
    ASSINATURA_PNG,
    chunk("IHDR", ihdr),
    chunk("IDAT", deflateSync(linhas, { level: 9 })),
    chunk("IEND", Buffer.alloc(0)),
  ]);
}

/** Metrica de P2 + imagens de saida (par lado a lado e diff). */
export function compararImagens(ref, novo) {
  if (ref.w !== novo.w || ref.h !== novo.h) {
    throw new Error(`dimensao diferente: 3.6 ${ref.w}x${ref.h}, 4.7.2 ${novo.w}x${novo.h}`);
  }
  const { w, h } = ref;
  const total = w * h;
  const diff = Buffer.alloc(total * 4);
  let alterados = 0;
  for (let i = 0; i < total; i++) {
    const o = i * 4;
    let maior = 0;
    for (let c = 0; c < 4; c++) maior = Math.max(maior, Math.abs(ref.rgba[o + c] - novo.rgba[o + c]));
    if (maior > LIMIAR_CANAL) {
      alterados++;
      diff[o] = 255;
      diff[o + 1] = 0;
      diff[o + 2] = 0;
    } else {
      const lum = (ref.rgba[o] * 30 + ref.rgba[o + 1] * 59 + ref.rgba[o + 2] * 11) / 100;
      const v = Math.round(lum / 4);
      diff[o] = v;
      diff[o + 1] = v;
      diff[o + 2] = v;
    }
    diff[o + 3] = 255;
  }
  const sep = 4;
  const larg = w * 2 + sep;
  const par = Buffer.alloc(larg * h * 4, 128);
  for (let y = 0; y < h; y++) {
    ref.rgba.copy(par, y * larg * 4, y * w * 4, (y + 1) * w * 4);
    novo.rgba.copy(par, (y * larg + w + sep) * 4, y * w * 4, (y + 1) * w * 4);
  }
  return {
    pct: (alterados * 100) / total,
    alterados,
    total,
    w,
    h,
    par: codificarPng(larg, h, par),
    diff: codificarPng(w, h, diff),
  };
}

// ---------------------------------------------------------------------------------------- achatar JSON

const chave = (segs) => JSON.stringify(segs);

function exibir(segs) {
  let s = "";
  for (const x of segs) s += typeof x === "number" ? `[${x}]` : (s ? "." : "") + x;
  return s;
}

function achatar(v, segs, saida) {
  if (Array.isArray(v) && v.length > 0) {
    v.forEach((x, i) => achatar(x, [...segs, i], saida));
  } else if (v !== null && typeof v === "object" && !Array.isArray(v) && Object.keys(v).length > 0) {
    for (const k of Object.keys(v)) achatar(v[k], [...segs, k], saida);
  } else {
    saida.set(chave(segs), { segs, valor: v });
  }
  return saida;
}

function compararSegs(a, b) {
  const n = Math.min(a.length, b.length);
  for (let i = 0; i < n; i++) {
    if (a[i] === b[i]) continue;
    const na = typeof a[i] === "number";
    const nb = typeof b[i] === "number";
    if (na && nb) return a[i] - b[i];
    if (na) return -1;
    if (nb) return 1;
    return a[i] < b[i] ? -1 : 1;
  }
  return a.length - b.length;
}

function casa(padrao, segs) {
  for (let i = 0; i < padrao.length; i++) {
    const p = padrao[i];
    if (p === "**") return segs.length > i;
    if (i >= segs.length) return false;
    if (p === "*") continue;
    if (p instanceof RegExp) {
      if (!p.test(String(segs[i]))) return false;
      continue;
    }
    if (String(segs[i]) !== p) return false;
  }
  return padrao.length === segs.length;
}

const ler = (mapa, segs) => mapa.get(chave(segs))?.valor;

// ------------------------------------------------------------------------------------ regras de categoria

const D = ["medidas", "d_ganhos"];
const FATOR_GANHO = { vitoria: 0.25, empate: 0.1, derrota: 0, rei_derrota: 0 };

/** Regras da categoria 1. A 1a que casa vence. `derivar` calcula o esperado a partir do proprio 4.7.2. */
const REGRAS_CAT1 = [
  { p: ["seed"] },
  { p: ["fps"] },
  { p: ["janela", "*"] },
  { p: ["pngs", "*"] },
  { p: ["cobertura_tscn", "*"] },
  { p: ["campeao_reidosgalos"] },
  { p: ["ringue_meio", "tempo"] },
  { p: ["ringue_meio", "terminou_antes"] },
  { p: ["ringue_fim", "resultado"] },
  { p: ["ringue_fim", "label_fim"] },
  { p: ["medidas", "e_valores_iniciais", "**"] },
  { p: ["medidas", "f_racao", "**"] },
  {
    // delta de ganhos: 25% / 10% / 0 do pote_usado da propria rodada (RNG muda o pote), 5000 no Rei
    p: [...D, "casos", "*", "delta_dinheiro"],
    derivar: (segs, mapaNovo) => {
      if (segs[3] === "rei_vencido") return { exp: 5000, tol: 1e-4 };
      const pote = ler(mapaNovo, [...D, "pote_usado"]);
      if (typeof pote !== "number") return { exp: undefined };
      return { exp: pote * FATOR_GANHO[segs[3]], tol: 1e-4 };
    },
  },
  {
    // texto do ganho derivado do pote: tem de ser o delta da propria rodada com 2 casas
    p: [...D, "casos", /^(vitoria|empate)$/, "valor_label"],
    derivar: (segs, mapaNovo) => {
      const delta = ler(mapaNovo, [...D, "casos", segs[3], "delta_dinheiro"]);
      return { exp: typeof delta === "number" ? delta.toFixed(2) : undefined };
    },
  },
  { p: [...D, "casos", "*", /^(titulo|valor_label|valor_label_visivel)$/] },
  {
    // empurrao: |forca - resistencia| do proprio caso, e igual a 3.6
    p: ["medidas", "b_empurrao", "casos", "*", "modulo_medido"],
    derivar: (segs, mapaNovo) => {
      const caso = ["medidas", "b_empurrao", "casos", segs[3]];
      const f = ler(mapaNovo, [...caso, "forca_atacante"]);
      const r = ler(mapaNovo, [...caso, "resistencia_alvo"]);
      if (typeof f !== "number" || typeof r !== "number") return { exp: undefined, igualRef: true };
      return { exp: Math.abs(f - r), tol: 0, igualRef: true };
    },
  },
  { p: ["medidas", "b_empurrao", "casos", "*", "divergencia_modulo_menos_abs_formula"] },
  { p: ["medidas", "b_empurrao", "casos", "*", "velocidade_aponta_para_longe_do_atacante"] },
  { p: ["medidas", "c_pote", "pote_inicial_medido"] },
  { p: ["medidas", "a_duracao_luta", "roteiros", "*", "medido", "ataques_recebidos_jogador"] },
  { p: ["medidas", "a_duracao_luta", "roteiros", "*", "medido", "ataques_recebidos_inimigo"] },
  { p: ["medidas", "a_duracao_luta", "roteiros", "*", "medido", "jogador", /^(raca|forca|resistencia)$/] },
  { p: ["medidas", "a_duracao_luta", "roteiros", "*", "medido", "jogador", "pos_ini", "*"] },
  { p: [/^png_/, /^(w|h|erro)$/] },
  { p: ["projeto", /^(viewport_width|viewport_height)$/], novo: true },
  // todo valor nulo inicial tem de ser null (a 3.6 nao tem o campo)
  { p: ["valores_nulos_iniciais", "**"], novo: true, derivar: () => ({ exp: null }) },
];

function classificar(segs) {
  if (segs.length === 1 && (segs[0] === "versao_godot" || segs[0] === "commit")) return { cat: 3 };
  if (segs.some((s) => typeof s === "string" && CAT3_SEGMENTOS.has(s))) return { cat: 3 };
  const regra = REGRAS_CAT1.find((r) => casa(r.p, segs));
  if (regra) return { cat: 1, regra };
  return { cat: 2 };
}

/** Campos da categoria 1 que o 4.7.2 tem de ter, com o valor esperado (undefined = so presenca/igualdade a 3.6). */
function montarEsperados(res, nomesRoteiro) {
  const [w, h] = res.split("x").map(Number);
  const m = new Map();
  const E = (segs, v) => m.set(chave(segs), { segs, v });
  E(["seed"], 633);
  E(["fps"], 60);
  E(["janela", 0], w);
  E(["janela", 1], h);
  E(["campeao_reidosgalos"], 0);
  E(["ringue_meio", "tempo"], 30);
  E(["ringue_meio", "terminou_antes"], false);
  E(["ringue_fim", "resultado"], 2);
  E(["ringue_fim", "label_fim"], true);
  const ev = ["medidas", "e_valores_iniciais"];
  E([...ev, "dinheiro_inicial", "valor"], 160);
  E([...ev, "galo_inicial", "raca"], "Rhode Island Red");
  E([...ev, "galo_inicial", "forca"], 90);
  E([...ev, "galo_inicial", "velocidade_maxima"], 80);
  E([...ev, "galo_inicial", "resistencia"], 20);
  E([...ev, "entrada", "valor"], 20);
  E([...ev, "entrada", "botao_desabilitado_com_19_99"], true);
  E([...ev, "entrada", "botao_desabilitado_com_20_00"], false);
  E([...ev, "precos_loja", "galo_normal"], 200);
  E([...ev, "precos_loja", "galo_especial"], 500);
  E([...ev, "precos_loja", "racao"], 100);
  E([...ev, "precos_loja", "texto_galo_normal"], "R$ 200.00");
  E([...ev, "precos_loja", "texto_galo_especial"], "R$ 500.00");
  E([...ev, "precos_loja", "texto_racao"], "R$ 100.00");
  const fr = ["medidas", "f_racao"];
  for (const [k, f, r, v] of [
    ["depois_1a_racao", 99, 22, 88],
    ["depois_2a_racao", 108, 24, 96],
  ]) {
    E([...fr, k, "forca"], f);
    E([...fr, k, "resistencia"], r);
    E([...fr, k, "velocidade_maxima"], v);
  }
  E(["medidas", "c_pote", "pote_inicial_medido"], 40);
  const direcoes = [true, true, false, false];
  for (let i = 0; i < 4; i++) {
    const c = ["medidas", "b_empurrao", "casos", i];
    E([...c, "modulo_medido"], undefined);
    E([...c, "divergencia_modulo_menos_abs_formula"], 0);
    E([...c, "velocidade_aponta_para_longe_do_atacante"], direcoes[i]);
  }
  for (const caso of ["vitoria", "empate", "derrota", "rei_vencido", "rei_derrota"]) {
    for (const campo of ["titulo", "valor_label", "valor_label_visivel", "delta_dinheiro"]) {
      E([...D, "casos", caso, campo], undefined);
    }
  }
  for (const nome of nomesRoteiro) {
    const med = ["medidas", "a_duracao_luta", "roteiros", nome, "medido"];
    E([...med, "ataques_recebidos_jogador"], 0);
    E([...med, "ataques_recebidos_inimigo"], 0);
    E([...med, "jogador", "raca"], "Rhode Island Red");
    E([...med, "jogador", "forca"], 90);
    E([...med, "jogador", "resistencia"], 20);
    E([...med, "jogador", "pos_ini", 0], 104);
    E([...med, "jogador", "pos_ini", 1], 88);
  }
  for (const nome of IMAGENS) {
    E([`png_${nome}`, "w"], w);
    E([`png_${nome}`, "h"], h);
    E([`png_${nome}`, "erro"], 0);
  }
  E(["projeto", "viewport_width"], 320);
  E(["projeto", "viewport_height"], 180);
  for (const k of ["Global.resultado_luta", "Global.tipo_luta_iniciado", "Ringue.resultado_luta"]) {
    E(["valores_nulos_iniciais", k], null);
  }
  return m;
}

// --------------------------------------------------------------------------------------------- formato

function fmt(v) {
  if (v === undefined) return "(ausente)";
  let s = typeof v === "string" ? JSON.stringify(v) : String(v);
  if (s.length > 70) s = `${s.slice(0, 67)}...`;
  return s;
}

const celula = (s) => `\`${String(s).replace(/\|/g, "\\|").replace(/[\r\n]+/g, " ")}\``;

function deltaTexto(r, n) {
  if (typeof r !== "number" || typeof n !== "number") return "-";
  const d = n - r;
  if (d === 0) return "0";
  return `${d > 0 ? "+" : ""}${Number(d.toPrecision(6))}`;
}

function confere(a, b, tol) {
  if (typeof a === "number" && typeof b === "number") return tol ? Math.abs(a - b) <= tol : a === b;
  return JSON.stringify(a) === JSON.stringify(b);
}

// ------------------------------------------------------------------------------------------ comparacao

function lerMedidas(dir) {
  try {
    const txt = readFileSync(join(dir, "medidas.json"), "utf8").replace(/^\uFEFF/, "");
    const json = JSON.parse(txt);
    if (json === null || typeof json !== "object" || Array.isArray(json)) throw new Error("raiz nao e objeto");
    return { json, mapa: achatar(json, [], new Map()) };
  } catch (e) {
    return { erro: e.message };
  }
}

function avaliarCat1(segs, rEnt, nEnt, regra, mapaNovo, esperados) {
  const exp = esperados.get(chave(segs));
  let esperado = exp ? exp.v : undefined;
  let tol = 0;
  let igualRef = true;
  const motivos = [];
  if (regra.derivar) {
    const d = regra.derivar(segs, mapaNovo);
    esperado = d.exp;
    tol = d.tol ?? 0;
    igualRef = d.igualRef === true;
    if (esperado === undefined) motivos.push("base do calculo ausente no 4.7.2");
  }
  if (!nEnt) {
    motivos.push("ausente no 4.7.2");
  } else {
    if (esperado !== undefined && !confere(nEnt.valor, esperado, tol)) motivos.push(`esperado ${fmt(esperado)}`);
    if (igualRef) {
      if (rEnt) {
        if (!confere(nEnt.valor, rEnt.valor, 0)) motivos.push("difere da 3.6");
      } else if (!regra.novo) {
        motivos.push("campo ausente na 3.6");
      }
    }
  }
  return motivos;
}

function compararResolucao(res, dirRef, dirNovo) {
  const r = lerMedidas(join(dirRef, res));
  const n = lerMedidas(join(dirNovo, res));
  const saida = { res, cat1: [], cat2: [], cat3: [], falhas: [], erros: [], p27: [], commitRef: "?", commitNovo: "?" };
  if (r.erro) saida.erros.push(`medidas.json da 3.6 (${res}): ${r.erro}`);
  if (n.erro) saida.erros.push(`medidas.json do 4.7.2 (${res}): ${n.erro}`);
  if (saida.erros.length) return saida;
  saida.commitRef = String(r.json.commit ?? "?");
  saida.commitNovo = String(n.json.commit ?? "?");
  saida.versaoRef = String(r.json.versao_godot ?? "?");
  saida.versaoNovo = String(n.json.versao_godot ?? "?");

  const nomesRoteiro = new Set(ROTEIROS_CONHECIDOS);
  for (const mapa of [r.mapa, n.mapa]) {
    for (const { segs } of mapa.values()) {
      if (casa(["medidas", "a_duracao_luta", "roteiros", "*", "**"], segs)) nomesRoteiro.add(String(segs[3]));
    }
  }
  const esperados = montarEsperados(res, [...nomesRoteiro].sort());

  const todas = new Map();
  for (const mapa of [r.mapa, n.mapa]) for (const [k, e] of mapa) todas.set(k, e.segs);
  for (const [k, e] of esperados) todas.set(k, e.segs);
  const ordenadas = [...todas.values()].sort(compararSegs);

  for (const segs of ordenadas) {
    const k = chave(segs);
    const rEnt = r.mapa.get(k);
    const nEnt = n.mapa.get(k);
    const { cat, regra } = classificar(segs);
    const linha = {
      campo: exibir(segs),
      ref: rEnt ? rEnt.valor : undefined,
      novo: nEnt ? nEnt.valor : undefined,
    };
    linha.delta = deltaTexto(linha.ref, linha.novo);
    if (cat === 3) {
      linha.veredito = "ignorado (difere por construcao)";
      saida.cat3.push(linha);
    } else if (cat === 1) {
      const motivos = avaliarCat1(segs, rEnt, nEnt, regra, n.mapa, esperados);
      linha.ok = motivos.length === 0;
      linha.veredito = linha.ok ? "igual" : `FALHA: ${motivos.join("; ")}`;
      saida.cat1.push(linha);
      if (!linha.ok) saida.falhas.push(`${linha.campo}: ${motivos.join("; ")}`);
    } else {
      if (!rEnt) linha.veredito = "so no 4.7.2 (registrado)";
      else if (!nEnt) linha.veredito = "ausente no 4.7.2 (registrado)";
      else if (confere(linha.ref, linha.novo, 0)) linha.veredito = "igual";
      else if (typeof linha.ref === "number" && typeof linha.novo === "number" && Math.abs(linha.novo - linha.ref) <= 1e-6) {
        linha.veredito = "igual (arredondamento da 3.6, 6 casas)";
      } else linha.veredito = "difere (registrado)";
      saida.cat2.push(linha);
    }
  }
  for (const nome of [...nomesRoteiro].sort()) {
    const segs = ["medidas", "a_duracao_luta", "roteiros", nome, "medido", "inimigo", "raca"];
    saida.p27.push({ roteiro: nome, ref: ler(r.mapa, segs), novo: ler(n.mapa, segs) });
  }
  return saida;
}

function compararPngs(res, dirRef, dirNovo, dirOut) {
  mkdirSync(join(dirOut, res), { recursive: true });
  const linhas = [];
  for (const nome of IMAGENS) {
    const arq = `${nome}.png`;
    const linha = { res, nome, estatica: ehEstatica(nome), sha_ref: "-", sha_novo: "-", par: "-", diff: "-" };
    let bufR = null;
    let bufN = null;
    const erros = [];
    try {
      bufR = readFileSync(join(dirRef, res, arq));
      linha.sha_ref = createHash("sha256").update(bufR).digest("hex");
    } catch (e) {
      erros.push(`3.6 ilegivel: ${e.message}`);
    }
    try {
      bufN = readFileSync(join(dirNovo, res, arq));
      linha.sha_novo = createHash("sha256").update(bufN).digest("hex");
    } catch (e) {
      erros.push(`4.7.2 ilegivel: ${e.message}`);
    }
    if (bufR && bufN) {
      try {
        const m = compararImagens(decodificarPng(bufR), decodificarPng(bufN));
        const relPar = `${res}/${nome}_par.png`;
        const relDiff = `${res}/${nome}_diff.png`;
        writeFileSync(join(dirOut, res, `${nome}_par.png`), m.par);
        writeFileSync(join(dirOut, res, `${nome}_diff.png`), m.diff);
        linha.pct = m.pct;
        linha.alterados = m.alterados;
        linha.total = m.total;
        linha.par = relPar;
        linha.diff = relDiff;
      } catch (e) {
        erros.push(e.message);
      }
    }
    if (erros.length) {
      linha.erro = erros.join("; ");
      linha.veredito = linha.estatica ? `FALHA de leitura: ${linha.erro}` : `falha de leitura (registrada): ${linha.erro}`;
      linha.reprova = linha.estatica;
    } else if (linha.estatica) {
      linha.reprova = linha.pct > LIMIAR_PCT;
      linha.veredito = linha.reprova ? `REPROVA (acima de ${LIMIAR_PCT}%)` : `passa (<= ${LIMIAR_PCT}%)`;
    } else {
      linha.reprova = false;
      linha.veredito = "registrada (julgamento por estrutura, na revisao visual)";
    }
    linhas.push(linha);
  }
  return linhas;
}

function agregado(linhas, campo) {
  const h = createHash("sha256");
  for (const l of linhas) h.update(`${l.res}/${l.nome}.png ${l[campo]}\n`);
  return h.digest("hex");
}

// ----------------------------------------------------------------------------------------------- relatorio

function tabela(cabecalho, linhas) {
  const out = [`| ${cabecalho.join(" | ")} |`, `| ${cabecalho.map(() => "---").join(" | ")} |`];
  for (const l of linhas) out.push(`| ${l.join(" | ")} |`);
  return out;
}

/**
 * Le um relatorio gerado por este script e devolve o baseline: as linhas da secao "Falhas" e, por tela,
 * a % de pixels acima do limiar e o sha256 da captura 4.7.2 (tabela "Prints").
 */
export function lerBaseline(texto) {
  const falhas = new Set();
  const telas = new Map();
  let secao = "";
  let res = "";
  let achouFalhas = false;
  for (const linha of texto.split(/\r?\n/)) {
    const h2 = /^## (.+)$/.exec(linha);
    if (h2) {
      secao = h2[1].trim();
      res = "";
      if (secao === "Falhas") achouFalhas = true;
      continue;
    }
    if (secao === "Falhas") {
      if (linha.startsWith("- ")) falhas.add(linha.slice(2).trim());
    } else if (secao === "Prints") {
      const h3 = /^### (\d+x\d+)\s*$/.exec(linha);
      if (h3) {
        res = h3[1];
        continue;
      }
      const t = /^\| `([^`]+\.png)` \| [^|]*\| ([0-9.]+)% \([^)]*\) \|.*\| `([0-9a-f]{64})` \| `([0-9a-f]{64})` \|/.exec(linha);
      if (t && res) telas.set(`${res}/${t[1]}`, { pct: Number(t[2]), shaNovo: t[4] });
    }
  }
  if (!achouFalhas) throw new Error('secao "## Falhas" ausente: nao e um relatorio do comparar.mjs');
  return { falhas, telas };
}

/** Falhas do run atual que o baseline nao cobre (nova ou pior). `pngs` so as reprovadas; `falhasMedidas` ja com [res]. */
export function falhasNovas(baseline, falhasMedidas, pngsReprovadas) {
  const novas = [];
  for (const f of falhasMedidas) {
    if (!baseline.falhas.has(f)) novas.push(`${f} (nova: nao esta no baseline)`);
  }
  for (const p of pngsReprovadas) {
    const texto = `[${p.res}] ${p.nome}.png: ${p.veredito}`;
    const base = baseline.telas.get(`${p.res}/${p.nome}.png`);
    if (!baseline.falhas.has(texto) || !base) {
      novas.push(`${texto} (nova: nao esta no baseline)`);
    } else if (p.sha_novo !== base.shaNovo && p.pct !== undefined && p.pct > base.pct + FOLGA_PCT_BASELINE) {
      novas.push(`[${p.res}] ${p.nome}.png: piorou, ${p.pct.toFixed(4)}% contra ${base.pct.toFixed(4)}% no baseline`);
    }
  }
  return novas;
}

function montarRelatorio(medidas, pngs, aprovado, aceite) {
  const L = [];
  const todos = medidas[0];
  const cmd =
    "node test/paridade/comparar.mjs --ref=test/referencia-3.6 --novo=<saida da captura 4.7.2> --out=<pasta fora do repo> --relatorio=test/paridade/RELATORIO-<sha>.md";
  L.push("# Relatorio de paridade: referencia 3.6 x captura 4.7.2", "");
  L.push("Gerado por `test/paridade/comparar.mjs`; nao edite a mao (rodar de novo com a mesma entrada da o mesmo arquivo).", "");
  L.push("## Resumo", "");
  L.push(`- Referencia: commit \`${todos.commitRef}\`, Godot ${todos.versaoRef} (\`test/referencia-3.6/\`, so lida).`);
  L.push(`- Captura medida: commit \`${todos.commitNovo}\`, Godot ${todos.versaoNovo}.`);
  for (const m of medidas) {
    const ok = m.cat1.filter((l) => l.ok).length;
    const dif2 = m.cat2.filter((l) => l.veredito.startsWith("difere")).length;
    L.push(
      `- ${m.res}: categoria 1 = ${ok} iguais, ${m.cat1.length - ok} com falha; categoria 2 = ${m.cat2.length} campos (${dif2} diferem); categoria 3 = ${m.cat3.length} ignorados.`,
    );
  }
  for (const res of RESOLUCOES) {
    const est = pngs.filter((p) => p.res === res && p.estatica);
    L.push(
      `- ${res}: telas estaticas que passam o limiar de ${LIMIAR_PCT}%: ${est.filter((p) => !p.reprova).length} de ${est.length}.`,
    );
  }
  L.push(`- Veredito: **${aprovado ? "APROVADO" : "REPROVADO"}**.`);
  if (aceite) {
    L.push(
      `- Baseline aceito: \`${aceite.arquivo}\`; falhas novas ou piores: ${aceite.novas.length}${aceite.novas.length === 0 ? " (exit 0)" : " (exit 1)"}.`,
    );
  }
  L.push("");

  const falhas = [
    ...medidas.flatMap((m) => m.falhas.map((f) => `[${m.res}] ${f}`)),
    ...pngs.filter((p) => p.reprova).map((p) => `[${p.res}] ${p.nome}.png: ${p.veredito}`),
  ];
  L.push("## Falhas", "");
  if (falhas.length === 0) L.push("Nenhuma.");
  else for (const f of falhas) L.push(`- ${f}`);
  L.push("");

  L.push("## sha256 das rodadas", "");
  L.push(
    "Agregado = sha256 do texto com uma linha `<resolucao>/<arquivo>.png <sha256 do arquivo>` por imagem, na ordem das telas abaixo (320x180 e depois 640x360). O sha de cada PNG esta na tabela de prints.",
    "",
  );
  L.push(
    ...tabela(
      ["Rodada", "Commit", "Agregado dos 30 PNGs"],
      [
        ["3.6 (referencia)", celula(todos.commitRef), celula(agregado(pngs, "sha_ref"))],
        ["4.7.2 (captura)", celula(todos.commitNovo), celula(agregado(pngs, "sha_novo"))],
      ],
    ),
    "",
  );

  L.push("## Primeira leitura de RNG", "");
  L.push("`inimigo.raca` com a seed 633: \"Plymouth Rock\" na 4.7.2 = a sequencia de RNG se reproduziu.", "");
  const p27 = [];
  for (const m of medidas) {
    for (const p of m.p27) {
      const veredito =
        p.novo === undefined
          ? "ausente no 4.7.2"
          : p.novo === p.ref
            ? p.novo === "Plymouth Rock"
              ? "sequencia de RNG reproduzida"
              : "igual a 3.6"
            : "DIFERE: medidas de RNG viram faixa (nao bloqueia)";
      p27.push([m.res, celula(p.roteiro), celula(fmt(p.ref)), celula(fmt(p.novo)), veredito]);
    }
  }
  L.push(...tabela(["Resolucao", "Roteiro", "3.6", "4.7.2", "Leitura"], p27), "");

  const cab = ["Campo", "3.6", "4.7.2", "Delta", "Veredito"];
  const linhasTab = (ls) => ls.map((l) => [celula(l.campo), celula(fmt(l.ref)), celula(fmt(l.novo)), l.delta, l.veredito]);
  L.push("## Categoria 1: igualdade exata obrigatoria", "");
  L.push(
    "Valor parseado do JSON (nao bytes). `d_ganhos.*.delta_dinheiro` = 25% / 10% / 0 do `pote_usado` da propria rodada (5000 no Rei), tolerancia 1e-4; `valor_label` de vitoria/empate = esse delta com 2 casas; `modulo_medido` = |forca_atacante - resistencia_alvo|. `projeto.*` e `valores_nulos_iniciais.*` so existem no 4.7.2 (campos novos da captura).",
    "",
  );
  for (const m of medidas) {
    L.push(`### ${m.res}`, "", ...tabela(cab, linhasTab(m.cat1)), "");
  }
  L.push("## Categoria 2: registrado, sem bloquear (RNG, fisica e campo fora das listas 1 e 3)", "");
  L.push(
    "Campo desconhecido cai aqui e nunca e ignorado. A 3.6 grava floats com 6 casas; diferenca de ate 1e-6 e arredondamento. Cada diferenca restante e esperada (RNG/fisica) e vira issue ou justificativa \"dentro da faixa registrada\" na revisao.",
    "",
  );
  for (const m of medidas) {
    L.push(`### ${m.res}`, "", ...tabela(cab, linhasTab(m.cat2)), "");
  }
  L.push("## Categoria 3: difere por construcao (ignorado)", "");
  for (const m of medidas) {
    L.push(`### ${m.res}`, "", ...tabela(cab, linhasTab(m.cat3)), "");
  }

  L.push("## Prints", "");
  L.push(
    `Metrica: % de pixels com algum canal (RGBA) acima de ${LIMIAR_CANAL}/255; limiar ${LIMIAR_PCT}% nas telas estaticas. \`Ringue_*\` so registra a metrica (julgamento por estrutura: HUD, ringue, sprites, fonte, contorno). Par = 3.6 | 4.7.2 lado a lado; diff = vermelho onde passa do limiar, cinza escuro no resto. Caminhos relativos ao \`--out\`.`,
    "",
  );
  for (const res of RESOLUCOES) {
    L.push(`### ${res}`, "");
    L.push(
      ...tabela(
        ["Imagem", "Tipo", "Pixels acima do limiar", "Veredito", "sha256 3.6", "sha256 4.7.2", "Par", "Diff"],
        pngs
          .filter((p) => p.res === res)
          .map((p) => [
            celula(`${p.nome}.png`),
            p.estatica ? "estatica" : "Ringue",
            p.pct === undefined ? "-" : `${p.pct.toFixed(4)}% (${p.alterados} de ${p.total})`,
            p.veredito,
            celula(p.sha_ref),
            celula(p.sha_novo),
            celula(p.par),
            celula(p.diff),
          ]),
      ),
      "",
    );
  }

  L.push("## Como repetir", "");
  L.push(
    "1. Capture o commit a medir nas duas resolucoes com `test/paridade/CapturaRef.gd.txt` (passos 1 a 5 de `test/paridade/LEIAME.md`).",
    `2. Compare (Node ${"18+"}, sem dependencia; \`--out\` fora do repo, nunca PNG dentro dele):`,
    "",
    "   ```",
    `   ${cmd}`,
    "   ```",
    "",
    "3. Exit 0 = categoria 1 igual e telas estaticas dentro do limiar; exit 1 = reprovado (lista na secao Falhas). Com `--aceito=<relatorio aceito>`, exit 0 tambem quando todas as falhas ja estao nesse relatorio e nenhuma tela piorou. As telas `Ringue_*` e a leitura dos glifos/contorno sao julgadas pelo par e pelo diff em `--out`.",
    "4. A referencia nao muda: `git diff --stat -- test/referencia-3.6` tem de sair vazio.",
    "",
  );
  return `${L.join("\n")}\n`;
}

// ----------------------------------------------------------------------------------------------------- CLI

function args(argv) {
  const o = {};
  for (const a of argv) {
    const m = /^--([a-z]+)=(.*)$/.exec(a);
    if (!m) return { erro: `argumento invalido: ${a}` };
    o[m[1]] = m[2];
  }
  return o;
}

function main() {
  const a = args(process.argv.slice(2));
  const uso =
    "uso: node test/paridade/comparar.mjs --ref=<dir referencia-3.6> --novo=<dir captura> --out=<dir fora do repo> [--relatorio=<arquivo .md>] [--aceito=<relatorio .md aceito>]";
  if (a.erro || !a.ref || !a.novo || !a.out) {
    console.error(a.erro ? `${a.erro}\n${uso}` : uso);
    return 2;
  }
  const dirRef = resolve(a.ref);
  const dirNovo = resolve(a.novo);
  const dirOut = resolve(a.out);
  const relOut = relative(RAIZ_REPO, dirOut);
  if (relOut === "" || (!relOut.startsWith("..") && !isAbsolute(relOut))) {
    console.error(`--out dentro do repo (${dirOut}): grave os PNGs fora dele`);
    return 2;
  }
  for (const d of [dirRef, dirNovo]) {
    if (!existsSync(d)) {
      console.error(`diretorio inexistente: ${d}`);
      return 2;
    }
  }

  let baseline = null;
  if (a.aceito !== undefined) {
    try {
      baseline = lerBaseline(readFileSync(resolve(a.aceito), "utf8"));
    } catch (e) {
      console.error(`--aceito ilegivel (${a.aceito}): ${e.message}`);
      return 2;
    }
  }

  const medidas = RESOLUCOES.map((res) => compararResolucao(res, dirRef, dirNovo));
  const erros = medidas.flatMap((m) => m.erros);
  if (erros.length) {
    for (const e of erros) console.log(`FALHA leitura: ${e}`);
    console.log("EXIT 1 (medidas.json ilegivel)");
    return 1;
  }
  const pngs = RESOLUCOES.flatMap((res) => compararPngs(res, dirRef, dirNovo, dirOut));
  const falhas1 = medidas.reduce((n, m) => n + m.falhas.length, 0);
  const reprovadas = pngs.filter((p) => p.reprova);
  const aprovado = falhas1 === 0 && reprovadas.length === 0;

  for (const m of medidas) {
    const ok = m.cat1.filter((l) => l.ok).length;
    console.log(
      `[${m.res}] categoria 1: ${ok} iguais, ${m.cat1.length - ok} falhas | categoria 2: ${m.cat2.length} campos, ${m.cat2.filter((l) => l.veredito.startsWith("difere")).length} diferem | categoria 3: ${m.cat3.length}`,
    );
    for (const f of m.falhas) console.log(`FALHA cat1 [${m.res}] ${f}`);
    for (const p of m.p27) console.log(`P27 [${m.res}] ${p.roteiro}: inimigo.raca 3.6=${fmt(p.ref)} 4.7.2=${fmt(p.novo)}`);
    for (const l of m.cat2.filter((x) => x.veredito.startsWith("difere"))) {
      console.log(`cat2 [${m.res}] ${l.campo}: 3.6=${fmt(l.ref)} 4.7.2=${fmt(l.novo)} delta=${l.delta}`);
    }
  }
  for (const p of pngs) {
    console.log(
      `PNG [${p.res}] ${p.nome}: ${p.pct === undefined ? "-" : `${p.pct.toFixed(4)}%`} ${p.estatica ? "estatica" : "Ringue"} ${p.veredito}`,
    );
  }
  let aceite = null;
  if (baseline) {
    const falhasMedidas = medidas.flatMap((m) => m.falhas.map((f) => `[${m.res}] ${f}`));
    const novas = falhasNovas(baseline, falhasMedidas, reprovadas);
    const rel = relative(RAIZ_REPO, resolve(a.aceito)).split("\\").join("/");
    aceite = { arquivo: rel.startsWith("..") || isAbsolute(rel) ? a.aceito : rel, novas };
    for (const n of novas) console.log(`FALHA NOVA vs baseline: ${n}`);
  }
  if (a.relatorio) {
    const destino = resolve(a.relatorio);
    mkdirSync(dirname(destino), { recursive: true });
    writeFileSync(destino, montarRelatorio(medidas, pngs, aprovado, aceite), "utf8");
    console.log(`relatorio: ${a.relatorio}`);
  }
  if (aceite) {
    const ok = aceite.novas.length === 0;
    console.log(
      ok
        ? `EXIT 0 (aceito pelo baseline ${aceite.arquivo}; veredito mecanico: ${aprovado ? "APROVADO" : "REPROVADO"})`
        : `EXIT 1 (${aceite.novas.length} falha(s) nova(s) ou pior(es) que o baseline ${aceite.arquivo})`,
    );
    return ok ? 0 : 1;
  }
  console.log(aprovado ? "EXIT 0 (aprovado)" : "EXIT 1 (reprovado)");
  return aprovado ? 0 : 1;
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  process.exitCode = main();
}
