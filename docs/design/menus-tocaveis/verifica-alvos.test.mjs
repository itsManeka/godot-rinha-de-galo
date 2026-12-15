import { test } from "node:test";
import assert from "node:assert/strict";
import { dirname, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { avaliarAlvos, folgaEntre, verificarArquivos } from "./verifica-alvos.mjs";

const aqui = dirname(fileURLToPath(import.meta.url));
const alvo = (nome, x, y, w, h) => ({ nome, x, y, w, h });

test("lista vazia: sem problemas", () => {
  assert.deepEqual(avaliarAlvos([]), []);
});

test("alvos validos (24x24, folga 4, dentro da area segura): sem problemas", () => {
  assert.deepEqual(avaliarAlvos([alvo("a", 24, 0, 24, 24), alvo("b", 52, 0, 24, 24), alvo("c", 272, 144, 24, 24)]), []);
});

test("alvo 23x24 reprova por tamanho", () => {
  const p = avaliarAlvos([alvo("curto", 40, 10, 23, 24)]);
  assert.equal(p.length, 1);
  assert.equal(p[0].regra, "tamanho");
});

test("folga 3 reprova; folga 4 em x ou em y passa; sobreposicao reprova", () => {
  assert.equal(avaliarAlvos([alvo("a", 40, 60, 24, 24), alvo("b", 67, 60, 24, 24)])[0].regra, "folga");
  assert.deepEqual(avaliarAlvos([alvo("a", 40, 60, 24, 24), alvo("b", 40, 88, 24, 24)]), []);
  assert.equal(folgaEntre(alvo("a", 0, 0, 24, 24), alvo("b", 10, 10, 24, 24)) < 0, true);
});

test("alvo fora da area segura reprova (x < 24, x > 296, y > 168)", () => {
  assert.equal(avaliarAlvos([alvo("esq", 23, 10, 24, 24)])[0].regra, "area-segura");
  assert.equal(avaliarAlvos([alvo("dir", 273, 10, 24, 24)])[0].regra, "area-segura");
  assert.equal(avaliarAlvos([alvo("base", 100, 145, 24, 24)])[0].regra, "area-segura");
});

test("pagina de autoteste: invalida reprova os dois casos, valida passa e carrega a alterebro", async () => {
  const [inv, val] = await verificarArquivos([resolve(aqui, "autoteste-invalido.html"), resolve(aqui, "autoteste-valido.html")]);
  assert.equal(inv.ok, false);
  const regras = inv.quadros[0].problemas.map((p) => p.regra).sort();
  assert.deepEqual(regras, ["folga", "tamanho"]);
  assert.equal(val.ok, true, JSON.stringify(val.quadros[0].problemas));
  assert.equal(val.fonte.ok, true);
});

test("arquivo inexistente reprova como ausente", async () => {
  const [r] = await verificarArquivos([resolve(aqui, "nao-existe.html")]);
  assert.equal(r.ok, false);
  assert.equal(r.ausente, true);
});
