# Porte do galo x torcedor da plateia

Medida do porte relativo entre o galo da luta e o torcedor da plateia, na resolucao logica de hoje (320x180) e nas
candidatas (384x216 a 1280x720). Documento de medida: nao decide nada. Nenhum `.tres`, `.gd` ou `.tscn` foi alterado.

Convencoes: "px" = pixel logico; altura = altura do retangulo que envolve os pixels com alfa > 0 do quadro (cabeca ate o
pe, com o que o render incluir, como sombra de contato). Valores com `premissa a confirmar` nao tem fonte medida no
jogo rodando.

## 1. Fontes lidas (HEAD do repo)

| Dado | Valor | Fonte |
|---|---|---|
| Quadro de render do galo | `96 * tamanho` px (arredondado) | `scripts/GaloVisual.gd:11`, `:39-40`, `:82` |
| Pixels por unidade do mundo | `20 * tamanho` | `scripts/GaloVisual.gd:12`, `:43-44`, `:83`, `:94` |
| Porte nunca vira `scale` do no (filtro Nearest) | comentario de projeto | `scripts/GaloVisual.gd:5-6` |
| `tamanho` padrao quando o `.tres` nao traz | 1.0 | `dados/Galo.gd:8` |
| Camera da luta | 50 graus | `scripts/ProjecaoChao.gd:8` |
| `tamanho` tambem escala colisao e area de limite | `corpo`, `area_colisao`, `area_limite` | `jogador/Jogador.gd:63-66`, `inimigo/Inimigo.gd:72-75` |
| Torcedor: 11 `Sprite2D` com recorte `96x96` | `region_rect` em cada um | `Ringue.tscn:189-280` (`region_rect` nas linhas 195, 203, 211, 219, 228, 237, 246, 254, 262, 271, 280) |
| Torcedor sem `scale` no no | nenhuma linha `scale` em `Ringue.tscn` | `Ringue.tscn` (busca por `scale`) |
| Recorte `64x50` | e o **ladrilho do chao** (`chao_ringue.png`), nao o torcedor | `Ringue.tscn:7`, `:47-185` (ex. `:52`) |

Racas lidas (`tamanho =` na linha 10 de cada `dados/galos/<raca>.tres`): `american_game` 0,8; `brahma` 0,9; `e_galo` 0,8;
`galo_16_bits` 0,8; `galo_sem_cabeca` 1,3; `hell_galo` 1,6; `indio_gigante` 1,3; `plymouth_rock` 0,7;
`rhode_island_red` 0,8; `shamo` 1,1. `asil` e `galo_3d` nao trazem `tamanho` (padrao 1,0, `dados/Galo.gd:8`). Sao
**12 racas** no HEAD (`dados/galos/*.tres`), nao 10.

## 2. Torcedor: altura util medida

Medida no PNG (`assets/plateia/torcedor_<bone|careca|chapeu|palha>.png`, folha 768 px de largura, quadros 96x96), em
cada um dos 11 recortes usados em `Ringue.tscn` (coluna 0, linhas `y` = 96, 192, 288 ou 384):

| Torcedor | Altura util (px) | Recortes usados (`y`) |
|---|---|---|
| bone | 43 a 44 | 192 (43), 288 (44) |
| careca | 38 a 39 | 96 (38), 192 (38) |
| chapeu | 46 | 96, 288 |
| palha | 42 a 43 | 192 (43), 384 (42) |

Os 11 recortes dao `[44, 38, 46, 43, 44, 38, 46, 42, 43, 38, 46]`: minimo 38, maximo 46, mediana 43, media 42,55. Em todos
os quadros das folhas (225 por torcedor) a altura vai de 30 (careca) a 53 (chapeu). Os pes ficam em y = 69/70 do quadro de
96, o que e coerente com o `offset = Vector2(-48, -64)` do `Sprite2D` (`Ringue.tscn:193`). Referencias usadas abaixo:
torcedor **mediano 43 px**, **menor 38 px** (careca), **maior 46 px** (chapeu).

O recorte do torcedor nao e `64x50`: o `64x50` do relato do handoff pertence ao ladrilho do chao. O torcedor e `96x96`
(quadro inteiro da esteira) com ~43 px de figura util dentro.

## 3. Galo: altura efetiva em px logicos

O galo e renderizado em tempo de execucao (`QuadroLinhas`, SubViewport); nao ha como medir o pixel final sem GPU.
A altura abaixo parte dos quadros que a esteira exporta em porte 1,0 (quadro 96, 1 px = 0,05 unidade = 20 px por
unidade, `esteira-sprites/jogos/rinha-de-galo/export/<raca>/<raca>.png` + `.json`, ver `PADRAO.md:31`) e aplica o porte:

`altura_no_jogo = altura_em_porte_1,0 * tamanho`  (o quadro e o px por unidade crescem juntos, `GaloVisual.gd:82-83`)

`premissa a confirmar`: a linearidade (a Godot nao foi rodada com GPU para conferir o pixel final nem a camada de
sombra) e a camera do jogo igual a da exportacao.

Alturas em porte 1,0, de todos os quadros `idle_*` (5 direcoes) e de todos os clipes:

| Fonte (export) | Mediana idle | Maximo idle | Maximo de qualquer clipe |
|---|---|---|---|
| `galo_base` | 46 | 53 | 61 |
| `brahma` | 45 | 53 | 59 |
| `galo_16_bits` | 46 | 51 | 61 |
| `galo_3d` | 47,5 | 57 | 67 |
| `galo_sem_cabeca` | 51,5 | 67 | 72 |
| `hell_galo` | 52 | 59 | 65 |
| `shamo` | 50 | 55 | 64 |

Racas sem export proprio (`american_game`, `asil`, `e_galo`, `indio_gigante`, `plymouth_rock`, `rhode_island_red`) usam
`galo_base` (a esteira diz que a raca muda proporcao, nao tamanho total: `PADRAO.md:57-60`): `premissa a confirmar`.

## 4. Razao galo / torcedor por raca, hoje (320x180)

Razao mediana = (mediana idle x `tamanho`) / 43. Razao de pico = (maximo de qualquer clipe x `tamanho`) / 38 (pior caso:
galo no ponto mais alto de um clipe ao lado do torcedor mais baixo).

| Raca | `tamanho` | Quadro (px) | px/unidade | Fonte da altura | Altura mediana (px) | Razao mediana | Altura de pico (px) | Razao de pico |
|---|---|---|---|---|---|---|---|---|
| plymouth_rock | 0,7 | 67 | 14 | galo_base (premissa) | 32,2 | 0,75 | 42,7 | 1,12 |
| american_game | 0,8 | 77 | 16 | galo_base (premissa) | 36,8 | 0,86 | 48,8 | 1,28 |
| e_galo | 0,8 | 77 | 16 | galo_base (premissa) | 36,8 | 0,86 | 48,8 | 1,28 |
| galo_16_bits | 0,8 | 77 | 16 | galo_16_bits | 36,8 | 0,86 | 48,8 | 1,28 |
| rhode_island_red | 0,8 | 77 | 16 | galo_base (premissa) | 36,8 | 0,86 | 48,8 | 1,28 |
| brahma | 0,9 | 86 | 18 | brahma | 40,5 | 0,94 | 53,1 | 1,40 |
| asil | 1,0 | 96 | 20 | galo_base (premissa) | 46,0 | 1,07 | 61,0 | 1,61 |
| galo_3d | 1,0 | 96 | 20 | galo_3d | 47,5 | 1,10 | 67,0 | 1,76 |
| shamo | 1,1 | 106 | 22 | shamo | 55,0 | 1,28 | 70,4 | 1,85 |
| indio_gigante | 1,3 | 125 | 26 | galo_base (premissa) | 59,8 | 1,39 | 79,3 | 2,09 |
| galo_sem_cabeca | 1,3 | 125 | 26 | galo_sem_cabeca | 67,0 | 1,56 | 93,6 | 2,46 |
| hell_galo | 1,6 | 154 | 32 | hell_galo | 83,2 | 1,93 | 104,0 | 2,74 |

**Maior razao atual em altura:** `hell_galo`, **1,93x** pela mediana e **2,74x** no pico (104 px de galo contra 38 px de
torcedor careca). Nenhuma raca chega a 3x em altura. A hipotese do handoff ("porte x quadro") so explica o crescimento
linear do porte (quadro 154 contra 96 do torcedor = 1,6x), nao o 3x. A origem medida do "3x ou mais" esta na secao 4.1
(largura na vista lateral).

Na tela de 180 px de altura: `hell_galo` mediano = 46 % da altura (pico 58 %); torcedor mediano = 24 %.

### 4.1 Razao em largura (vista lateral, a dominante na luta)

Os dois galos se encaram no eixo x (`Ringue.tscn:297` e `:300`, posicoes 104 e 216 com y = 88; `GaloVisual.gd:15`,
`YAW_INICIAL_GRAUS = 90`, de lado), entao a largura da figura de lado e o que o olho compara com o torcedor, que e
estreito (de frente/costas). Largura do torcedor nos 11 recortes usados: `[26, 24, 24, 30, 26, 20, 24, 32, 28, 20, 24]`,
minimo 20, maximo 32, **mediana 24 px**. Largura do galo: mediana dos 8 quadros `idle_e_*` da exportacao em porte 1,0
(`galo_base` 55,5; `brahma` 50; `galo_16_bits` 52,5; `galo_3d` 48,5; `galo_sem_cabeca` 61; `hell_galo` 59; `shamo`
39,5), vezes `tamanho` (mesma linearidade e mesma `premissa a confirmar` da secao 3), dividida por 24:

| Raca | `tamanho` | Largura (px) | Razao em largura (torcedor 24 px) | Contra 32 px / 20 px |
|---|---|---|---|---|
| plymouth_rock (galo_base, premissa) | 0,7 | 38,9 | 1,62 | 1,22 / 1,94 |
| american_game, e_galo, rhode_island_red (galo_base, premissa) | 0,8 | 44,4 | 1,85 | 1,39 / 2,22 |
| galo_16_bits | 0,8 | 42,0 | 1,75 | 1,31 / 2,10 |
| brahma | 0,9 | 45,0 | 1,88 | 1,41 / 2,25 |
| shamo | 1,1 | 43,5 | 1,81 | 1,36 / 2,17 |
| galo_3d | 1,0 | 48,5 | 2,02 | 1,52 / 2,43 |
| asil (galo_base, premissa) | 1,0 | 55,5 | 2,31 | 1,73 / 2,78 |
| indio_gigante (galo_base, premissa) | 1,3 | 72,2 | 3,01 | 2,26 / 3,61 |
| galo_sem_cabeca | 1,3 | 79,3 | 3,30 | 2,48 / 3,97 |
| hell_galo | 1,6 | 94,4 | **3,93** | 2,95 / 4,72 |

Resultado: o "3x ou mais" do dono **reproduz-se em largura de lado** para `hell_galo` (3,93x), `galo_sem_cabeca`
(3,30x) e `indio_gigante` (3,01x, `premissa a confirmar`), e nao em altura. Em area do retangulo (altura x largura) a razao
e maior ainda (`hell_galo`: 1,93 x 3,93 = 7,6). Esta e a origem medida; o relato continua sem print anexado.

### 4.2 Conferencia com o modelo do jogo (`.glb`)

Seis racas (`american_game`, `asil`, `e_galo`, `indio_gigante`, `plymouth_rock`, `rhode_island_red`) nao tem export
proprio, e o bbox dos `.glb` do HEAD (`assets/modelos/<raca>/<raca>.glb`, accessor `POSITION`, pose de repouso, sem
animacao) mostra modelos de alturas diferentes (1,77 a 3,24 unidades: `rhode_island_red` 1,77; `plymouth_rock` 1,92;
`e_galo` 2,02; `asil` 2,75; `american_game` 2,79; `indio_gigante` 3,03; `shamo` 3,24), o que enfraquece a premissa de
`galo_base`. Estimativa grosseira da altura maxima idle em px (porte 1,0, camera 50 graus):
`(altura_glb * cos 50 + profundidade_glb * sin 50) * 20`, conferida contra as 6 racas com export (estimativa x maximo
idle exportado: `brahma` 57 x 53; `galo_16_bits` 47 x 51; `galo_3d` 51 x 57; `galo_sem_cabeca` 63 x 67; `hell_galo` 56 x 59;
`shamo` 62 x 55; erro de ate ~11 %). Para as 6 racas sem export: `plymouth_rock` 49; `rhode_island_red` 50; `e_galo` 51;
`asil` 56; `indio_gigante` 64; `american_game` 67 (contra 53 do `galo_base`). Com isso a altura maxima idle no jogo
seria: `american_game` 54 px (hoje 42), `indio_gigante` 83 px (hoje 69), `asil` 56 px (hoje 53), `plymouth_rock` 34 px (hoje 37),
`rhode_island_red` 40 px (hoje 42), `e_galo` 41 px (hoje 42). `hell_galo` continua a maior (94 px de maximo idle). As
razoes em altura de `american_game` e `indio_gigante` (`.glb` ~25 % mais alto que `galo_base`) sobem na mesma proporcao:
nas tabelas acima as linhas "premissa" sao um piso para elas; so um quadro renderizado pela esteira em porte 1,0 as
fecha. A conferencia e so de altura; a largura de lado dessas racas segue `premissa a confirmar`.

## 5. O que cada politica produziria

Alvo de razao `R` e decisao do dono (nao medida aqui); tabelas com `R` = 1,5 e `R` = 2,0 pela razao mediana (torcedor
mediano 43 px). Formulas (`h1` = mediana idle em porte 1,0, `t` = `tamanho` atual):

- **A. Reduzir porte do galo** (novo `tamanho`, so nas racas acima de `R`): `t_novo = R * 43 / h1`.
- **B. Refazer plateia** (torcedor ampliado por `k`, re-render na esteira, quadro `96k`, px/unidade `20k`): `k = (h1 * t) / (R * 43)`.
- **C. Ambos**: plateia fixa em `k = 1,25` (`premissa a confirmar`, valor so de exemplo), galo: `t_novo = R * 43 * k / h1`.

Racas com razao ja abaixo de `R` ficam como estao.

| Raca (razao mediana) | `R` = 1,5: A (`tamanho` novo, altura) | `R` = 1,5: B (`k`, torcedor) | `R` = 1,5: C (`tamanho`, altura) |
|---|---|---|---|
| galo_sem_cabeca (1,56) | 1,25 (64,5 px) | 1,04 (44,6 px) | 1,57 (80,6 px, torcedor 53,8) |
| hell_galo (1,93) | 1,24 (64,5 px) | 1,29 (55,5 px) | 1,55 (80,6 px, torcedor 53,8) |
| demais 10 racas | sem mudanca | sem mudanca | sem mudanca |

Com `R` = 2,0, nenhuma raca passa pela razao mediana (o maximo e 1,93): nada a mudar nas tres politicas.

Pela razao de pico (galo mais alto de um clipe contra o torcedor careca de 38 px), `R` = 2,0:

| Raca (razao de pico) | A (`tamanho` novo) | B (`k`) |
|---|---|---|
| hell_galo (2,74) | 1,17 | 1,37 |
| galo_sem_cabeca (2,46) | 1,06 | 1,23 |
| indio_gigante (2,09, premissa) | 1,25 | 1,04 |

(A: `t_novo = R * 38 / pico_1,0`; B: `k = pico * t / (R * 38)`.)

Pela razao em largura de lado (secao 4.1, torcedor mediano 24 px; mesmas formulas com `w1` = largura em porte 1,0 e 24 no
lugar de 43; A: `t_novo = R * 24 / w1`; B: `k = w1 * t / (R * 24)`), `R` = 3,0 e `R` = 2,0:

| Raca (razao em largura) | `R` = 3,0: A (`tamanho`) | `R` = 3,0: B (`k`) | `R` = 2,0: A (`tamanho`) | `R` = 2,0: B (`k`) |
|---|---|---|---|---|
| hell_galo (3,93) | 1,22 | 1,31 | 0,81 | 1,97 |
| galo_sem_cabeca (3,30) | 1,18 | 1,10 | 0,79 | 1,65 |
| indio_gigante (3,01, premissa) | 1,30 | 1,00 | 0,86 | 1,50 |
| asil (2,31, premissa) | sem mudanca | sem mudanca | 0,86 | 1,16 |
| galo_3d (2,02) | sem mudanca | sem mudanca | 0,99 | 1,01 |
| demais 6 racas | sem mudanca | sem mudanca | sem mudanca | sem mudanca |

`R` = 2,0 em largura obriga a reduzir 5 racas (o `galo_sem_cabeca` iria de 1,3 a 0,79 e o `hell_galo` de 1,6 a 0,81,
nivel das racas pequenas de hoje), ou a ampliar o torcedor em 97 % (`k` = 1,97, dominado pelo `hell_galo`). A razao e a mesma em todas as resolucoes candidatas (secao 6): `tamanho` novo e `k` nao mudam com `f`; so os
px absolutos multiplicam por `f`.

Custos e efeitos que a medida mostrou:

- **A mexe na mecanica:** `tamanho` tambem escala `Corpo`, `AreaColisao` e `AreaLimite` (`jogador/Jogador.gd:63-66`,
  `inimigo/Inimigo.gd:72-75`). Reduzir o `tamanho` muda a colisao/empurrao, nao so a arte. Separar "porte visual" de
  "tamanho de colisao" e decisao fora desta medida.
- **A reduz o quadro** (menos pixels por galo: `hell_galo` 154 -> 119 px de lado com `tamanho` 1,24) e reduz o detalhe
  do toon pixel (contorno e tons em degraus ficam em menos pixels).
- **B exige refazer a plateia na esteira:** os PNG de torcedor sao `96x96` e `Ringue.tscn` nao usa `scale` (o filtro Nearest
  deixaria pixel desigual, `GaloVisual.gd:5-6`); com `k` fracionario (1,04, 1,29, 1,37) so um novo render na esteira serve.
  `k` unico serve a todas as racas, entao ele e ditado pela maior (aqui `hell_galo`).
- **B muda o espaco da plateia:** torcedor maior (55 px contra 43) ocupa mais da faixa em volta do ringue (11 torcedores
  com posicao fixa em `Ringue.tscn:190-279`).

## 6. Efeito das resolucoes candidatas

O render e feito com `quadro = 96 * tamanho * f` e `px/unidade = 20 * tamanho * f` (`f` = largura candidata / 320;
`premissa a confirmar`: o quadro da esteira passa a ser re-renderizado em `f` vezes mais pixels). Com a mesma arte, galo e
torcedor crescem juntos: **a razao galo/torcedor nao muda com a resolucao** (so muda se o galo e o torcedor forem
re-renderizados em densidades diferentes). O que muda e o tamanho absoluto, o quadro (custo de render, 3 SubViewports por
galo, `GaloVisual.gd:184`) e a fracao da tela, que e constante (`hell_galo` mediano = 46 % da altura em qualquer candidata).

| Candidata | `f` | torcedor mediano (px) | plymouth_rock 0,7: altura / quadro | asil 1,0: altura / quadro | hell_galo 1,6: altura / quadro | area do quadro de `hell_galo` (relativa a 320x180) |
|---|---|---|---|---|---|---|
| 320x180 | 1 | 43 | 32 / 67 | 46 / 96 | 83 / 154 | 1x |
| 384x216 | 1,2 | 52 | 39 / 81 | 55 / 115 | 100 / 185 | 1,44x |
| 480x270 | 1,5 | 65 | 48 / 101 | 69 / 144 | 125 / 231 | 2,25x |
| 640x360 | 2 | 86 | 64 / 134 | 92 / 192 | 166 / 307 | 4x |
| 960x540 | 3 | 129 | 97 / 202 | 138 / 288 | 250 / 461 | 9x |
| 1280x720 | 4 | 172 | 129 / 269 | 184 / 384 | 333 / 614 | 16x |

Fatores nao inteiros (`f` = 1,2 e 1,5) so valem se o torcedor e o galo forem re-renderizados naquela densidade (nao se
pode ampliar o PNG de 96 px por escala sem pixel desigual, `GaloVisual.gd:5-6`); `f` inteiro (2, 3, 4) permite ampliar o
torcedor por um fator inteiro sem re-render, ao custo de pixel maior que o do galo renderizado nativo (`premissa a
confirmar`: perde-se a coerencia de densidade de pixel galo x plateia).

## 7. Nao verificado

- Pixel final do galo no jogo rodando (precisa de GPU); a altura e a largura vem do export da esteira em porte 1,0.
- Altura e largura de `american_game`, `asil`, `e_galo`, `indio_gigante`, `plymouth_rock`, `rhode_island_red` (sem export
  proprio em `esteira-sprites/jogos/rinha-de-galo/export/`; usado `galo_base`, com a estimativa pelo `.glb` da secao 4.2).
- Se `Ringue.gd` anima os torcedores: o script so declara `$Pessoas` (`Ringue.gd:12`, sem `region_rect` nem troca de
  quadro), entao os 11 recortes valem como medida do quadro estatico.
- Capturas de luta ja existentes (`test/paridade`, `test/smoke`) nao foram lidas para medir o pixel do galo em jogo.
- O print do dono com o "3x": nao existe anexado.
