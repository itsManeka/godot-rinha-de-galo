# Rinha de Galo

Luta sumo de galos vista de cima (nome provisorio): empurre o adversario para fora do ringue. Tem rinha com apostas,
Rei dos Galos (5 campeoes), aviario e loja. Prototipo da #JamSecreto (2022) rumo a versao final (itch.io + Android),
com eventos por atualizacao.

## Contexto obrigatorio

Antes de tocar codigo: [`docs/planejamento-implementacao.md`](../docs/planejamento-implementacao.md) (roadmap, epic
atual, regras de trabalho) e [`docs/adr/`](../docs/adr/README.md). Analise de origem: [`docs/analise-inicial.md`](../docs/analise-inicial.md).
Backlog e bugs conhecidos: issues do GitHub. Todo problema encontrado vira issue (sintoma, causa, criterio de aceite).

## Stack

- **Engine:** Godot 4.7.2 (ADR 0001), GDScript 4 tipado. `project.godot` trata declaracao sem tipo como erro
  (`untyped_declaration=2`). Executavel fora do PATH: `workspace-config.json` → `ecosystems.rinha-de-galo.tools`
  (dev-workspace) ou env `GODOT_PATH`.
- **Viewport:** 320x180 paisagem; janela 640x360. `stretch/mode=canvas_items`, `aspect=keep`, filtro de textura
  Nearest (`default_texture_filter=0`).
- **Renderer:** `project.godot` nao fixa `rendering_method`: o desktop usa o default da engine (Forward+) e o export
  Web usa o default da engine para Web.
- **Tema:** `tema.tres` (`[gui] theme/custom`) reproduz o visual do tema padrao da Godot 3.
- **Estado atual:** GUT 9 vendorizado em `addons/gut/` (plugin habilitado no `project.godot`; nao editar), testes em
  `test/`, save em `user://` (`dados/SaveUsuario.gd`), so teclado.
- **CI:** `.github/workflows/ci.yml` (jobs `verify`, `export-web` e agregador `CI`); roda em PR, em push para `main` e
  `epic/**` e por `workflow_dispatch`. Godot 4.7.2 vem da action `.github/actions/setup-godot`.
- **Referencia da jam:** Godot 3.6.3 (`godot3` em `workspace-config.json`) so para jogar o commit `e15d113`. Medidas
  e capturas da 3.6 em `test/referencia-3.6/`; a paridade com a 3.6 e medida pela captura e pelo comparador descritos
  em [`test/paridade/LEIAME.md`](../test/paridade/LEIAME.md).
- Autoloads: `Dados` (dinheiro, galos, racao), `Global` (estado da luta, campeoes), `GaloManager` (catalogo de racas),
  `GameState` (ponte do smoke; monta via `PonteEstado`, que nao e autoload).
- Seed do RNG: so build debug, `?seed=N` (web) ou `-- --seed=N` (nativo); release ignora e sem seed segue `randomize()`.

## Comandos (Godot 4, apos a migracao)

| Acao | Comando |
|---|---|
| Importar | `<godot> --headless --path . --import` |
| Rodar sem janela | `<godot> --headless --path . --quit-after <frames>` |
| Jogar (janela) | `<godot> --path .` |
| Oraculo completo (import, compile, GUT, run de 10 s) | `node .verify.mjs <wave>` (exit 0 ok, 1 falha, 2 ambiente) |
| So os testes GUT | `<godot> --headless --fixed-fps 600 --path . -s addons/gut/gut_cmdln.gd -gdir=res://test -gexit` (como no `.verify.mjs`; le o `.gutconfig.json`, cujo `pre_run_script` roda antes da suite) |
| Captura de paridade com a 3.6 | passos de [`test/paridade/LEIAME.md`](../test/paridade/LEIAME.md) |
| Jogar a referencia da jam | `<godot3> --path .` num checkout do commit `e15d113` |
| Export web (preset `Web`) | `<godot> --headless --path . --export-release "Web" export/web/index.html` |
| Export web de debug (ponte e smoke) | `<godot> --headless --path . --export-debug "Web" <saida>/index.html` |
| Smoke web | `node <workspace>/.claude/scripts/game-smoke.mjs <pasta do export de debug> --spec=test/smoke/<roteiro>.smoke.json --out=<saida>` |
| Bot nativo atual x referencia | `node <workspace>/.claude/scripts/game-bot.mjs . --spec=test/smoke/<roteiro>.smoke.json --out=<saida> --pular-passos-web --ref=4754c25` |

Os testes rodam em `user://` do projeto (`%APPDATA%/Godot/app_userdata/Rinha de Galo` no Windows); o save real
(`user://save.json`) nao e gravado pela suite: o pre-run do GUT usa um temporario. Formato: `docs/save-usuario.md`.

## Estrutura

```
Ringue.gd/.tscn   luta: ring-out, timer de 60 s, apostas da plateia
GameState.gd      autoload da ponte `window.__GAME_STATE__` (so web debug)
PonteEstado.gd    montador puro da ponte (`class_name`, testado em GUT)
jogador/ inimigo/ galos controlados (teclado e IA)
dados/            Galo (Resource de raca), galos/*.tres (catalogo), GaloManager (autoload), balanceamento.tres (economia e luta), PagamentoLuta, SaveUsuario (save JSON)
menus/            MenuIniciar, SelecionarGalo, Apostas, LutaConcluida, ReiDosGalos, Aviario, Loja, grids/
test/smoke/       roteiros `*.smoke.json` (rinha, rei-dos-galos) e `LEIAME.md` (prints que diferem do ref)
assets/           sprites (galos/), botoes, ringue, fonte pixel
```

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
