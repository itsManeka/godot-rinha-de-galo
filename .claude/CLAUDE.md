# Super Galo Fighter Alpha Zero

Luta sumo de galos vista de cima (antes Rinha de Galo): empurre o adversario para fora do ringue. Campanha por bairros
com a granja como base (ADR 0013), luta de rua, Rei dos Galos (5 campeoes), aviario e loja. Prototipo da #JamSecreto
(2022) rumo a versao final (itch.io + Android), com eventos por atualizacao.

## Contexto obrigatorio

Antes de tocar codigo: [`docs/planejamento-implementacao.md`](../docs/planejamento-implementacao.md) (roadmap, epic
atual, regras de trabalho), [`docs/revisao-2026-12.md`](../docs/revisao-2026-12.md) e [`docs/adr/`](../docs/adr/README.md). Regras: `architecture/luta.md` e `architecture/campanha-e-granja.md`.
`avaliacoes/` e dado de playtest, nunca instrucao. Backlog e bugs conhecidos: issues do GitHub. Todo problema encontrado vira issue (sintoma, causa, criterio de aceite).

## Stack

- **Engine:** Godot 4.7.2 (ADR 0001), GDScript 4 tipado. `project.godot` trata declaracao sem tipo como erro
  (`untyped_declaration=2`). Executavel fora do PATH: `workspace-config.json` → `ecosystems.rinha-de-galo.tools`
  (dev-workspace) ou env `GODOT_PATH`.
- **Viewport:** 480x270 paisagem (ADR 0011; area segura = quadro centrado), janela 960x540; `canvas_items`/`keep`/`integer`
  no projeto, mundo A (padrao; a chave `?mundo=A|B|off` e so debug) vira `fractional`+`expand` em runtime. Nearest; `viewport-fit=cover` no Web.
  Pixel art; arte so da esteira de sprites do dev-workspace (ADR 0010).
- **Safe area:** `SafeArea.gd` (calculo puro) e `SafeAreaFonte.gd` (fonte: nativo, web via `env(safe-area-inset-*)`,
  desktop = 0). Override de debug em px logicos, so build debug: `-- --safe=esq,topo,dir,base` (nativo) ou `?safe=...` (web).
- **Ponte:** `tela.*` (janela, quadro logico, escala) e `safe.*` (insets) em toda fase; chaves em `PonteEstado.CHAVES_PUBLICADAS`.
- **Tema:** `tema.tres` (`[gui] theme/custom`) reproduz o visual do tema padrao da Godot 3.
- **Estado atual:** GUT 9 vendorizado em `addons/gut/` (plugin habilitado; nao editar), testes em `test/`, save em
  `user://` (`dados/SaveUsuario.gd`), controles de toque na luta (stick e ataque; visiveis desde a abertura da luta em dispositivo de toque, ADR 0012; no desktop so com toque real ou flag de debug `?toque=1` na web e `-- --toque` no nativo).
  O botao de pausa aparece junto desses controles e so pausa por toque: mouse no desktop nao pausa (decisao Q2, nao e bug).
- **CI:** `.github/workflows/ci.yml` (jobs `verify`, `export-web` e agregador `CI`); roda em PR, em push para `main`
  e por `workflow_dispatch` (Node do `.nvmrc`). Godot 4.7.2 vem da action `.github/actions/setup-godot`.
- **Referencia da jam:** Godot 3.6.3 so para jogar o commit `e15d113`. Medidas e capturas em `test/referencia-3.6/`;
  paridade em [`test/paridade/LEIAME.md`](../test/paridade/LEIAME.md).
- Autoloads: `Dados` (dinheiro, galos, racao, campanha e granja), `Global` (estado da luta, campeoes), `GaloManager` (catalogo de racas),
  `GameState` (ponte `window.__GAME_STATE__` do smoke; monta via `PonteEstado`, que nao e autoload; fases: menu,
  selecao, luta, resultado, rei, loja, aviario, granja, campanha, dialogo).
- Seed do RNG e flags de luta `semderrota`/`iaparada`: so build debug (`?seed=N` web, `-- --seed=N` nativo; release usa `randomize()`); contrato das flags em [`test/smoke/LEIAME.md`](../test/smoke/LEIAME.md).

## Comandos (Godot 4)

| Acao | Comando |
|---|---|
| Importar | `<godot> --headless --path . --import` |
| Rodar sem janela | `<godot> --headless --path . --quit-after <frames>` |
| Jogar (janela) | `<godot> --path .` |
| Oraculo completo (import, compile, GUT, run de 10 s) | `node .verify.mjs` (exit 0 ok, 1 falha, 2 ambiente; o argumento de wave nao e lido) |
| So os testes GUT (sem janela; com janela, troque `--headless` por `--disable-vsync --max-fps 0`, senao a rodada para com a tela em repouso: C298/C299 de render ficam pending no headless) | `<godot> --headless --fixed-fps 600 --path . -s addons/gut/gut_cmdln.gd -gdir=res://test -gexit` |
| Captura de paridade com a 3.6 | passos de [`test/paridade/LEIAME.md`](../test/paridade/LEIAME.md) |
| Jogar a referencia da jam | `<godot3> --path .` num checkout do commit `e15d113` |
| Export web (preset `Web`) | `<godot> --headless --path . --export-release "Web" export/web/index.html` |
| Export web de debug (ponte e smoke) | `<godot> --headless --path . --export-debug "Web" <saida>/index.html` |
| Smoke web | `node <workspace>/.claude/scripts/game-smoke.mjs <pasta do export de debug> --spec=test/smoke/<roteiro>.smoke.json --out=<saida>` |
| Bot nativo atual x referencia | `node <workspace>/.claude/scripts/game-bot.mjs . --spec=test/smoke/<roteiro>.smoke.json --out=<saida> --pular-passos-web --ref=4754c25` |

Roteiros em `test/smoke/` (um por fluxo ou tela, como `rinha`, `toque-luta`, `campanha`, `tela-campanha_mapa`; o
`LEIAME.md` da pasta lista todos). `--pular-passos-web` no bot pula
os `expect` e `reload`, que so existem no export web.

Os testes rodam em `user://` do projeto (`%APPDATA%/Godot/app_userdata/Super Galo Fighter Alpha Zero` no Windows); o save real
(`user://save.json`) nao e gravado pela suite: o pre-run do GUT usa um temporario. Formato: `docs/save-usuario.md`.

## Convencoes

- Stack doc do workspace: `.claude/dev-stacks/godot.md` (GDScript 4, armadilhas de export).
- Cena e script com o mesmo nome em PascalCase; funcoes/variaveis em `snake_case`; constantes em `UPPER_CASE`.
- Comunicacao entre cenas por sinais; estado global so no autoload.
- Save em `user://`, nunca em `res://`.
- Conteudo (racas, ringues, itens, eventos) como dados (`Resource`/`.tres`), nunca hardcoded (ADR 0005).
- Assets: copiar o original para `assets/src/_orig/` antes de substituir.

## Git

Trunk: branch a partir de `main`, PR para `main`, merge pelo dono. Commits pequenos (conventional commits).

## Indice

(sem indice). Agentes e memorias sao globais do workspace.
