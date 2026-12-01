# Prova 3D pixelado (f678)

Prova de que um galo 3D low-poly, desenhado em baixa resolucao e ampliado com filtro Nearest, convive com o pixel art
2D do jogo. Pasta isolada: nenhum codigo do jogo (Ringue, Jogador, Inimigo) usa estes arquivos, e a pasta fica fora do
export (`exclude_filter`).

## Resolucao interna

O galo 3D e desenhado num `SubViewport` de **320x180**, exibido em escala x1 num quadro de 320x180 (o mesmo quadro
logico do jogo, ADR 0006). Assim o pixel do galo 3D tem o mesmo tamanho do pixel do sprite 2D ao lado, sem densidade
mista. A resolucao vem de uma constante unica, `Prova.RESOLUCAO` em `prova/Prova.gd`; o texto acima e conferido pelo
teste `test/test_prova_cena.gd` contra essa constante. A resolucao final do mundo 3D fica para a f680.

## Conteudo

- `Prova.tscn`: o galo 3D (esquerda) e o sprite 2D atual `assets/galos/galo_american_game.png` (direita, o mesmo do
  `Jogador`), no mesmo quadro. A raca vem do parametro exportado `parametros` (padrao `racas/galo_comum.tres`).
- `MontadorGalo.gd` e `ParametrosGalo.gd`: montagem do galo por primitivas, sem modelo importado.
- `racas/*.tres`: proporcoes das 3 racas (alto, pesado, comum).

## Como abrir

`<godot> --path <repo> res://prova/Prova.tscn` (com janela; headless nao rasteriza o 3D).
