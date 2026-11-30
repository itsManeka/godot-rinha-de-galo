# Roteiros de smoke (`*.smoke.json`)

Rodados pelo `game-smoke` (export web debug, ponte `window.__GAME_STATE__` do autoload `GameState`) e, com
`--pular-passos-web`, pelo `game-bot` (nativo, atual x referencia `4754c25`). Formato e operadores: cabecalho de
`.claude/scripts/game-smoke.mjs` no workspace; chaves aceitas em `expect`: `PonteEstado.CHAVES_PUBLICADAS`.
O formato dos roteiros e conferido pelo GUT `test/test_smoke_roteiros.gd`.

| Roteiro | Fluxo |
|---|---|
| `rinha.smoke.json` | menu -> `Rinha` -> selecao (`dinheiro` 160) -> `Batalhar` -> luta (`Space`, seta) -> resultado |
| `rei-dos-galos.smoke.json` | menu -> `Mestre` -> selecao (`campeao` -1) -> `Batalhar` -> rei (`Wendel`) -> `Lutar` -> luta |

Convencoes: viewport `[640, 360]` (clique = centro logico do `.tscn` x2); `?seed=42` no `path`; todo `expect` de
transicao tem um `wait` imediatamente antes (o bot pula `expect` e os prints precisam cair na mesma tela). A luta da
Rinha espera `wait` 65000 + `expect fase=resultado` com `timeout_ms` 70000 (60 s do empate + 1,5 s do
`TimerTerminou`; o `game-smoke` nao tem teto de `timeout_ms`). Seta segurada com `down` e solta com `up` no fim.

## Prints que se espera diferir (`game-bot --ref`)

A luta e o resultado dependem de sorteio (galo adversario, IA, apostas): o `pairs[].same` desses prints nao e exigido.
Os prints de menu, selecao e tela do campeao do Rei sao deterministicos e devem dar `same == true`.

- `luta-rinha-inicio`
- `luta-rinha-seta`
- `resultado-rinha`
- `luta-rei-inicio`
