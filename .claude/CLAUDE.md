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
- **Estado atual:** sem GUT (alvo: GUT 9 headless, ADR 0001), sem save, so teclado.
- **Referencia da jam:** Godot 3.6.3 (`godot3` em `workspace-config.json`) so para jogar o commit `e15d113`. Medidas
  e capturas da 3.6 em `test/referencia-3.6/`; a paridade com a 3.6 e medida pela captura e pelo comparador descritos
  em [`test/paridade/LEIAME.md`](../test/paridade/LEIAME.md).
- Autoloads: `Dados` (dinheiro, galos, racao), `Global` (estado da luta, campeoes), `GaloManager` (catalogo de racas).

## Comandos (Godot 4, apos a migracao)

| Acao | Comando |
|---|---|
| Importar | `<godot> --headless --path . --import` |
| Rodar sem janela | `<godot> --headless --path . --quit-after <frames>` |
| Jogar (janela) | `<godot> --path .` |
| Jogar a referencia da jam | `<godot3> --path .` num checkout do commit `e15d113` |
| Export web (preset `Web`) | `<godot> --headless --path . --export-release "Web" export/web/index.html` |

O oraculo (`.verify.mjs`) e os testes GUT nascem no E1; atualize esta tabela quando existirem.

## Estrutura

```
Ringue.gd/.tscn   luta: ring-out, timer de 60 s, apostas da plateia
jogador/ inimigo/ galos controlados (teclado e IA)
dados/            Galo (racas e atributos), GaloManager (catalogo)
menus/            MenuIniciar, SelecionarGalo, Apostas, LutaConcluida, ReiDosGalos, Aviario, Loja, grids/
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
