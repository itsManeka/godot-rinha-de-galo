# Galos regerados: fps no web e conferencia visual

Medida de 2026-12-21, com os 12 `.glb` da malha leve (variante de `paint` que repete so os triangulos que mudam de cor, voxel
0,045, import a 1000 fps e sem LOD), contra o commit `570ac0f` (malhas anteriores, ate 73 mil triangulos). Documento de medida:
nao decide nada.

Fontes: voxel, fps de import, LOD e limite de triangulos conferidos por `test/test_modelos_voxel.gd`, `test/test_modelos_fps.gd` e
`test/test_modelos_malha_leve.gd`; triangulos contados nos indices de cada `assets/modelos/<raca>/<raca>.glb`.

## Triangulos por raca

| Raca | Antes (`570ac0f`) | Agora |
|---|---|---|
| galo_3d | 50.050 | 29.072 |
| american_game | 51.348 | 31.785 |
| asil | — | 32.756 |
| brahma | 61.920 | 47.124 |
| e_galo | — | 27.151 |
| galo_16_bits | — | 17.488 |
| galo_sem_cabeca | — | 25.756 |
| hell_galo | — | 36.796 |
| indio_gigante | 73.276 | 49.202 |
| plymouth_rock | — | 20.352 |
| rhode_island_red | — | 19.940 |
| shamo | — | 32.374 |

Todas abaixo de 50 mil. "—" = raca que ja estava abaixo de 50 mil antes e nao foi contada. O pacote do export web caiu de
21,8 MB para 16,3 MB (cenas importadas dos modelos: 17 MB para 12 MB).

## Fps da luta no export web

Pior caso: dois galos pesados. O adversario foi fixado em Indio Gigante num build alterado so para medir; no jogo o adversario
da rinha e sorteado. Chrome com janela de 960x540, GPU Radeon integrada (ANGLE D3D11), vsync, build de debug com `?fps`, os dois
galos animando, maquina sem outra carga de teste e uma medida por vez. Cada rodada: 8 a 9 janelas de 1 s, sem as 2 primeiras
(carga). Duas rodadas por linha; brahma, seis.

| Raca do jogador | Agora: media por rodada | Agora: minimo | `570ac0f`: media por rodada | `570ac0f`: minimo |
|---|---|---|---|---|
| galo_3d | 119 / 134 | 96 | 127 / 120 | 80 |
| american_game | 113 / 119 | 64 | 105 / 104 | 64 |
| brahma | 8 (ver abaixo) / 101 / 110 / 119 / 78 | 38 | 91 / 101 / 108 / 102 / 76 | 51 |
| indio_gigante | 109 / 127 | 54 | 93 / 100 | 58 |

- **Piso do [ADR 0010](../../adr/0010-direcao-visual-toon-pixel-da-esteira.md)** (atual >= 30, minimo >= 20): atendido neste PC
  em todas as rodadas menos uma.
- **A rodada fora da curva:** na 1a rodada do brahma (agora), a luta ficou parada cerca de 6 s logo depois de abrir (relogio em
  60, contador `FPS --`) e depois rodou a 13 fps. Nao se repetiu nas 5 rodadas seguintes da mesma build nem em nenhuma rodada de
  `570ac0f`. Causa nao identificada.
- **Malha leve x antiga:** sem diferenca consistente de fps. A mesma configuracao varia ate 40 fps entre rodadas, mais que a
  diferenca entre as versoes.
- **Nao medido:** celular e GPU dedicada.

## Conferencia visual das 12 racas

Luta (cena do ringue, janela 960x540, GPU), pose identica nas duas versoes: os 5 clipes da luta, cada quadro, em duas direcoes
(90 e -45 graus), 960 quadros por versao, comparados pixel a pixel.

- **Malha leve x antiga, as duas sem LOD:** 951 de 960 quadros identicos; nos outros 9, ate 2 pixels logicos (borda de
  hell_galo, indio_gigante e shamo). O corte da malha em `__comum`/`__pvN` nao criou linha interna.
- **Com LOD (como estava) x sem LOD (agora):** muda a borda e parte das linhas internas em todas as racas (o LOD simplificava a
  malha por peca e mudava a silhueta). Sem LOD, o jogo desenha a mesma malha que a esteira compara com o sprite aprovado.

## Vitoria

O vencedor vira para a camera enquanto canta (clipe `powerup`), como no sprite aprovado, e volta a direcao da luta no ultimo
quadro. Giro por quadro, em graus, na direcao de quem olha para a camera: 43; 57,3; 63; 65,9; 65,9; 57,3; 45,8; 0. O giro para na
frente da camera sem passar dela; quem venceu de costas so chega a ficar de lado. Vale para o jogador e para o adversario.
