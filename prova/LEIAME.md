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

## Captura (evidencias em PNG)

`Captura.tscn` + `Captura.gd` gravam, por quadro, o PNG em tamanho real (`_1x`, 320x180) e ampliado 4x com Nearest
(`_4x`, 1280x720): rotacao 360 (12 quadros + grade 4x3), andar e golpe dos dois lados (8 quadros cada, `dir`/`esq`), as 3
racas lado a lado e a silhueta delas (cor solida). Sao 94 arquivos com nomes fixos (sem timestamp; lista em
`Captura.nomes`); sem RNG, entao duas rodadas dao PNGs byte a byte iguais na mesma maquina.

```
<godot> --path <repo> res://prova/Captura.tscn -- --saida=<dir absoluto fora do repo>
```

Exemplo (Windows, Godot do workspace):

```
D:/Dev/.tools/godot-4.7.2/Godot_v4.7.2-stable_win64_console.exe --path D:/Dev/dev-workspace/ecossistemas/rinha-de-galo/godot-rinha-de-galo res://prova/Captura.tscn -- --saida=D:/Dev/dev-workspace/artifacts/f678-prova-3d-pixelado-codigo/evidencias/<rodada>
```

- Precisa de janela e GPU locais: com `--headless` (renderer dummy) o script recusa e sai com codigo 3.
- `--saida=` e obrigatorio e fica fora do repo (o helper recusa ausente, vazio, relativo, `res://`, `user://` ou dentro
  do repo, exit 2), para o Godot nao importar os PNGs. Os PNGs nao sao versionados: so o script e este LEIAME.
- Os helpers puros (caminho de saida, ampliacao 4x, angulos, silhueta, nomes) sao testados em
  `test/test_prova_captura.gd`.
