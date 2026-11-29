# 0001 — Migrar de Godot 3 para Godot 4.7.2

- **Status:** aceito
- **Data:** 2026-11-29
- **Decisores:** itsManeka + Claude

## Contexto

O prototipo e Godot 3 (`config_version=4`, `KinematicBody2D`, export `HTML5`), ~970 linhas de GDScript em um commit
(`e15d113`). Existiu uma tentativa local de conversao para 4.2, nunca commitada: scripts convertidos, mas cenas ainda
em `format=2`, fontes `DynamicFont` viradas `FontFile` sem tamanho/contorno, `window/stretch/mode="2d"` invalido,
importer defaults do Godot 3 (pixel art borrada) e `export_presets.cfg` ainda `HTML5`.

O jogo final precisa de export web e Android atuais, toque, GUT e o ferramental de jogo do workspace (`game-smoke`,
`game-bot`), todos pensados para Godot 4. O Gecko Jump ja migrou para 4.7.2 (mesma toolchain).

## Decisao

Migrar para **Godot 4.7.2** (ultima estavel em 2026-11-29) a partir do commit da jam, antes de qualquer feature nova,
mantendo a mecanica identica. A tentativa 4.2 serve so de referencia (patch fora do repo). GDScript passa a ser tipado.
O Godot 3.6.3 fica instalado para jogar a referencia ate o fim do E1.

## Consequencias

- **Positivas:** export web/Android atuais; CLI headless; GUT 9; mesma toolchain e CI do Gecko.
- **Negativas / trade-offs:** cenas regravadas no formato 4; fontes refeitas (`FontVariation`/`LabelSettings` ou
  overrides de tema); filtro Nearest global; `stretch/mode=canvas_items`; export `Web` sem threads.
- **Riscos aceitos:** pequenas diferencas de fisica entre 3 e 4 (`CharacterBody2D`, `CapsuleShape2D.height` agora e
  altura total); o dono confirma jogando que a luta ficou igual.

## Alternativas consideradas

- **Continuar da tentativa 4.2:** economiza a conversao dos scripts, mas herda cenas meio convertidas e quebras
  silenciosas de fonte e filtro; refazer e mais barato de verificar.
- **Ficar no Godot 3.6:** sem toque decente, export e ferramental desatualizados.
