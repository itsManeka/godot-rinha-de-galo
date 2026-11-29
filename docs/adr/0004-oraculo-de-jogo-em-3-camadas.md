# 0004 — Gate de "pronto" em 3 camadas

- **Status:** aceito
- **Data:** 2026-11-29
- **Decisores:** itsManeka + Claude

## Contexto

O dono nao deve ser o oraculo de cada mudanca. O Gecko Jump ja usa um gate em 3 camadas (ADR 0006 do
`godot-gecko-jump`) com as ferramentas do workspace: `.verify.mjs` do repo, `game-smoke` (export web) e `game-bot`
(nativo, atual x referencia), lidos pelo agente `game-tester`.

## Decisao

Mesmo modelo:

1. **Sem efeito jogavel ou logica deterministica** (rename, refactor, build, economia, odds, tontura, save, catalogos,
   validacao de pacote de evento) = teste GUT headless.
2. **Mudanca jogavel** = smoke do export web (`test/smoke/*.smoke.json`) + `game-bot` + `game-tester` no PASSO 6 da
   `/feature`. O jogo expoe uma ponte de estado (posicao dos galos, tontura, fase da luta, dinheiro) para os roteiros.
3. **O dono joga** so sensacao, dificuldade, legibilidade, audio e toque, com a camada 2 verde.

O E1 cria o `.verify.mjs` (import, compile com autoloads, GUT, run curto), o GUT vendorizado e a ponte de estado.

## Consequencias

- **Positivas:** regressao detectada sem o dono; a migracao e comparada com a referencia da jam.
- **Negativas:** cada mecanica nova precisa expor estado na ponte e ganhar roteiro de smoke.

## Alternativas consideradas

- **So o dono jogando:** lento e nao escala para eventos frequentes.
