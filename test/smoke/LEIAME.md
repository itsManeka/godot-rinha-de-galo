# Roteiros de smoke (`*.smoke.json`)

Rodados pelo `game-smoke` (export web debug, ponte `window.__GAME_STATE__` do autoload `GameState`) e, com
`--pular-passos-web`, pelo `game-bot` (nativo, atual x referencia `4754c25`). Formato e operadores: cabecalho de
`.claude/scripts/game-smoke.mjs` no workspace; chaves aceitas em `expect`: `PonteEstado.CHAVES_PUBLICADAS`.
O formato dos roteiros e conferido pelo GUT `test/test_smoke_roteiros.gd`.

| Roteiro | Fluxo |
|---|---|
| `rinha.smoke.json` | menu -> `Rinha` -> selecao (`dinheiro` 160) -> `Batalhar` -> luta (`Space` x5, seta) -> resultado |
| `rei-dos-galos.smoke.json` | menu -> `Mestre` -> selecao (`campeao` -1) -> `Batalhar` -> rei (`Wendel`) -> `Lutar` -> luta |
| `loja.smoke.json` | menu -> `Loja` -> loja (`dinheiro` 160) -> compra de `Ração Especial` (R$ 100) -> `dinheiro` 60 |

Convencoes: viewport `[640, 360]` (clique = centro logico do `.tscn` x2); `?seed=42` no `path`; todo `expect` de
transicao tem um `wait` imediatamente antes (o bot pula `expect` e os prints precisam cair na mesma tela). A luta da
Rinha espera `wait` 65000 + `expect fase=resultado` com `timeout_ms` 70000 (60 s do empate + 1,5 s do
`TimerTerminou`; o `game-smoke` nao tem teto de `timeout_ms`). Seta segurada com `down` e solta com `up` no fim.

Rajada de golpes da Rinha (`Space` x5): cada golpe e `down` (150 ms), `up`, `wait` 380 ms e um `expect` de
`jogador.ataques` com `gte` = numero do golpe. A animacao `ataque` dura 0,5 s (`Jogador.tscn`) e o Space so conta com o
galo em movimento: 530 ms entre dois `down` deixam o golpe seguinte contar. O `expect` confirma o golpe pela ponte, sem
`wait` fixo de 400 ms.

## Prints que se espera diferir (`game-bot --ref`)

A luta e o resultado dependem de sorteio (galo adversario, IA, apostas): o `pairs[].same` desses prints nao e exigido.
Os prints de menu, selecao e tela do campeao do Rei sao deterministicos e devem dar `same == true`.

- `luta-rinha-inicio`
- `luta-rinha-seta`
- `resultado-rinha`
- `luta-rei-inicio`

No `game-smoke` (web, `?seed=42`) os mesmos prints de luta tambem nao se repetem entre rodadas: a posicao dos galos
no instante do print depende do timing do navegador (o inimigo perambula desde o inicio da luta). Compare a luta pelo
estado da ponte (`fase`, `ataques`, `resultado`, `dinheiro`), nao pelo PNG.

## Diferencas esperadas contra a ancora `4754c25` (textos e cheats)

Depois da ancora, os textos de algumas telas foram corrigidos; contra `--ref=4754c25` esses prints diferem so pelo texto:

- Loja: item "Ração Especial" (era "Racao Especial") e mensagem "Comprou ração especial." (era "epecial").
- Aviario: botao "Usar ração" (era "Usar racao").
- PainelGalo: "Força:" e "Resistência:" (eram "Forca:" e "Resistença:").
- LutaConcluida: botao "Início" (era "Inicio").
- Menu: descricao do Aviario "Visualize e gerencie seus galos." (era "gerêncie").

Cheat codes da Loja (campo `CheatCodes` e botao `Cheat`) so existem em build debug: o `game-bot` nativo e o export de
debug do `game-smoke` os mostram; num export de release (`--export-release "Web"`) a Loja abre sem os dois nos.
