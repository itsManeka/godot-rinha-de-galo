# QA do E2 em celular — 2026-12-15

Registro do teste manual do E2 (mobile, tela e direcao visual) em aparelho real. Os itens M1 a M7 sao o roteiro de QA
do dono, numerado so para referencia neste documento.

## Ambiente

| Item | Valor |
|---|---|
| Aparelho | Samsung Galaxy S23 Ultra (topo de linha, nao e aparelho fraco) |
| Build de jogo | release no itch.io (canal `html5`), build #2723310, commit `974cfc5` |
| Build de FPS | debug do mesmo commit, servido por tunel temporario; so para medir FPS (`?fps`) |
| Navegador | navegador do celular |

O build de release nao tem overlay de FPS nem ponte de estado; por isso o numero de FPS vem do build debug, que roda
mais lento que o release. Um resultado bom no debug e conclusivo; um ruim seria ambiguo.

## Resultados

| Item | Tema | Resultado | Parecer do dono |
|---|---|---|---|
| M1 | Luta completa, com joystick e ataque | ajustar (controles: corrigido e reconferido) | Os botoes ficam perto demais da borda. O jogo funciona, mas a luta da sensacao de truncada ou lenta; a jogabilidade se resume a levar o joystick ate o adversario e martelar o ataque. |
| M2 | Powerup ao vencer | ok | A animacao de vitoria acontece; os galos normais da rinha. |
| M3 | Primeiro ataque ao entrar na luta | incerto (dono) | "Acho que aumentou a aposta no galo atacante. Mas nao tenho certeza." Prova de maquina: teste GUT no `Ringue` real, com 1 ataque logo na entrada, conta no contador de ataques. |
| M4 | Menus e safe area | ok | "A area parece funcionar." |
| M5 | FPS (debug, tunel) | passou | Maior parte do tempo em 60 FPS; minimo 52 FPS. |
| M6 | Racas (Galo 16 Bits e Galo 3D) | ok | Primeira leitura: os galos nao estao disponiveis no inicio e sao dificeis de alcancar no Rei dos Galos. Reteste no build debug, nas duas vistas: "as artes estao boas". |
| M7 | Custo de textura na entrada da 1a luta | ok | Nenhum travamento perceptivel no navegador do celular. |

## Leitura dos resultados

- **FPS (M5):** o piso do ADR 0010 e 30 FPS na luta e 20 FPS no pior caso. A medida ficou em media ~60 e minimo 52,
  acima dos dois pisos, no build debug. **Limite:** foi medido um aparelho de topo. Aparelho fraco nao foi medido; o
  piso para ele segue aberto e so vale depois de medicao nele.
- **Controles de toque (M1):** os botoes de joystick e ataque estavam perto demais da borda da tela. Foram afastados em
  duas rodadas no mesmo dia, cada uma republicada no itch e conferida pelo dono no aparelho: na 1a (12 px logicos da area
  segura), a base ficou boa e a lateral pediu mais folga; na 2a, a lateral passou a 24 px logicos (48 dp) da borda
  fisica, nunca menos de 4 px dentro da area segura. Parecer do dono: "Ficou bom". Regra na nota da ADR 0007.
- **Ritmo da luta (M1):** a sensacao de luta lenta e repetitiva (apontar e martelar o ataque) nao e ajuste de
  controle. Foi levada ao epic de combate (E3), que trata velocidade e resposta dos golpes e profundidade da luta.
- **Primeiro ataque (M3):** o dono nao tem certeza se o toque aumentou a aposta. A confirmacao de maquina fica com o
  teste GUT do `Ringue` real; no aparelho, o item segue incerto e nao bloqueia o E2.
- **Menus e safe area (M4):** Loja, Aviario e Selecao funcionaram por toque, em retrato e paisagem, sem conteudo sob
  o notch ou a barra.
- **Racas (M6):** as artes dos galos da esteira estao aprovadas pelo dono no aparelho. A dificuldade de chegar aos
  galos especiais pelo Rei dos Galos fica registrada como observacao de progressao, sem acao neste E2.
- **Textura (M7):** o custo de carregar as texturas na entrada da 1a luta nao foi percebido.
