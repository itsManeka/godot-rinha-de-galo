# Rinha de Galo

Luta sumo de galos vista de cima (nome provisorio): empurre o adversario para fora do ringue. Tem rinha com apostas,
Rei dos Galos (5 campeoes), aviario e loja. Prototipo da #JamSecreto (2022) rumo a versao final (itch.io + Android),
com eventos por atualizacao.

## Contexto obrigatorio

Antes de tocar codigo: [`docs/planejamento-implementacao.md`](../docs/planejamento-implementacao.md) (roadmap, epic
atual, regras de trabalho) e [`docs/adr/`](../docs/adr/README.md). Analise de origem: [`docs/analise-inicial.md`](../docs/analise-inicial.md).
Backlog e bugs conhecidos: issues do GitHub. Todo problema encontrado vira issue (sintoma, causa, criterio de aceite).

## Stack

- **Hoje (ate o E1):** Godot 3 (`config_version=4`, `KinematicBody2D`), sem testes, sem save, so teclado. Viewport
  320x180 (janela 640x360).
- **Alvo:** Godot 4.7.2, GDScript 4 tipado, GUT 9 headless (ADR 0001). Executavel fora do PATH:
  `workspace-config.json` → `ecosystems.rinha-de-galo.tools` (dev-workspace) ou env `GODOT_PATH`.
- Autoloads: `Dados` (dinheiro, galos, racao), `Global` (estado da luta, campeoes), `GaloManager` (catalogo de racas).

## Comandos (Godot 4, apos a migracao)

| Acao | Comando |
|---|---|
| Importar | `<godot> --headless --path . --import` |
| Rodar sem janela | `<godot> --headless --path . --quit-after <frames>` |
| Jogar (janela) | `<godot> --path .` |
| Jogar a referencia da jam | `<godot3> --path .` num checkout do commit `e15d113` |

O oraculo (`.verify.mjs`), os testes GUT e o export web nascem no E1; atualize esta tabela quando existirem.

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
