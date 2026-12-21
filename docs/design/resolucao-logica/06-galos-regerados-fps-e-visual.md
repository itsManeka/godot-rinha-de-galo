# Galos regerados: fps no web e conferencia visual

Medida de 2026-12-21, com os 12 `.glb` regerados (voxel 0,045, import a 1000 fps), contra o commit `cab436b` (malhas
anteriores). Documento de medida: nao decide nada.

## Fps da luta no export web

Pior caso: dois galos pesados. O adversario foi fixado em Indio Gigante (73.276 triangulos) num build alterado so para medir;
no jogo o adversario da rinha e sorteado. Chrome com janela de 960x540, GPU Radeon integrada (ANGLE D3D11), monitor a 144 Hz com
vsync, build de debug com `?fps`, os dois galos animando, maquina sem outra carga de teste. Duas rodadas por linha, 7 a 8 janelas
de 1 s cada, sem as 2 primeiras (carga).

| Raca do jogador | Triangulos | Atual: media (rodada 1 / 2) | Atual: minimo | `cab436b`: media (1 / 2) | `cab436b`: minimo |
|---|---|---|---|---|---|
| galo_3d | 50.050 | 97 / 122 | 73 | 104 / 117 | 66 |
| american_game | 51.348 | 119 / 107 | 80 | 91 / 107 | 63 |
| brahma | 61.920 | 76 / 91 | 50 | 83 / 80 | 56 |
| indio_gigante | 73.276 | 66 / 101 | 47 | 96 / 95 | 51 |

- **Piso do [ADR 0010](../../adr/0010-direcao-visual-toon-pixel-da-esteira.md)** (atual >= 30, minimo >= 20): atendido neste PC.
- **Malha nova x antiga:** sem diferenca consistente. A mesma configuracao varia ate 35 fps entre rodadas, mais que a
  diferenca entre as versoes.
- **Nao medido:** celular (fica para a conferencia do dono em aparelho) e a GPU dedicada.

## Conferencia visual das 11 racas alem do galo_3d

Export web, mesma semente, atual x `cab436b`, prints parado, andando, atacando e na derrota: as 11 racas aparecem inteiras,
com o mesmo porte ao lado da plateia e sem peca torta. As diferencas entre os pares sao do quadro da animacao no instante do print.
