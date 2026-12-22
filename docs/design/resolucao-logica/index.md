# Resolucao logica do Super Galo Fighter Alpha Zero: documento de design

Documento de medida e de comparacao para o dono decidir a resolucao logica, a politica de escala e a politica galo x
plateia. As escolhas estao na secao "Decisoes do dono" e no
[ADR 0011](../../adr/0011-resolucao-logica-480x270-e-mundo-em-subviewport.md). Nenhum `.gd`, `.tscn`, `.tres` ou
`project.godot` foi alterado para produzi-lo.

O problema, nas palavras do dono: falta espaco para componente de UI; o jogo precisa rodar em celular e no
computador/navegador; o prototipo era pixel art e usava tamanhos muito pequenos, enquanto agora o jogo e 3D com uma UI
construida para ele, e a UI esta toda baguncada por isso. Por isso o eixo central de cada opcao e o **orcamento de espaco
da UI em todas as telas**, nao o aparelho. Hoje o quadro e 320x180 (ADR 0006 decisoes 2 e 4).

## Anexos (medidas completas)

| Anexo | Conteudo |
|---|---|
| [01-medidas-resolucoes.md](01-medidas-resolucoes.md) | Seis candidatas x duas politicas de escala x 18 janelas de celular e 15 de computador: fator, quadro, barras, alvo, texto em dp, custo na esteira |
| [02-porte-galo-x-torcedor.md](02-porte-galo-x-torcedor.md) | Altura e largura do galo contra o torcedor, por raca, e o que cada politica (reduzir galo, refazer plateia, ambos) produziria |
| [03-orcamento-ui.md](03-orcamento-ui.md) | Orcamento de espaco da UI nas 11 telas, por opcao, politica e plataforma: cabe, sobra, falta, texto, alvo |
| [04-mundo-ui-separados.md](04-mundo-ui-separados.md) | Viabilidade de P1, P2 e de mundo e UI em resolucoes separadas; o que o Godot 4 documenta; o que so medir responde |
| [05-triagem-refino-visual.md](05-triagem-refino-visual.md) | Triagem da lista herdada do refino visual: uma decisao por item (feito, sem trabalho ou slug dono) e as decisoes do dono |
| [06-galos-regerados-fps-e-visual.md](06-galos-regerados-fps-e-visual.md) | Triangulos da malha leve, fps da luta no web com as racas mais pesadas, conferencia visual das 12 racas e giro do vencedor |
| [07-qa-final.md](07-qa-final.md) | QA final do quadro 480x270: roteiros, medidas no PC e no emulador, o que falta no aparelho, achados com issue e dono |

## 1. Opcoes, politicas e plataformas

- **Resolucoes candidatas (px logicos):** 320x180 (so remanejo), 384x216, 480x270, 640x360, 960x540, 1280x720.
- **P1:** fator inteiro obrigatorio (`scale_mode=integer`, barras de letterbox). Premissa atual do ADR 0006, aqui tratada como
  opcao medida e nao como dado.
- **P2:** escala fracionaria (o quadro ocupa a janela), com UI em fator inteiro ou fonte de tamanho fixo. O pixel logico tem
  razao nao inteira para o pixel fisico; a nitidez com filtro Nearest **nao foi medida** (so olhando no Godot).
- **Mundo e UI separados:** o mundo 3D do ringue em resolucao propria e a UI em outra. O ADR 0006 (clausula 7) ja permite;
  hoje nao existe mundo em `SubViewport` (a luta e cena 2D, so cada galo usa `SubViewport`). Viabilidade e riscos em
  [04-mundo-ui-separados.md](04-mundo-ui-separados.md); custo e nitidez pendentes de medida no Godot.
- **Plataformas:** celular em paisagem (altura de 360 a 430 px CSS, dpr 2 a 3,75) e computador/navegador (mouse, sem
  controles de toque). Export nativo: **nao existe** (so o preset `Web`, `export_presets.cfg:4`): desktop = navegador.

### Dados de janela e seu estado

| Dado | Valor | Estado |
|---|---|---|
| PC do dono: monitor | 1920x1080 fisicos | **confirmada** (medida no PC por API do Windows) |
| PC do dono: escala do Windows | 125% (dpr 1,25) | **confirmada** |
| PC do dono: tela em px CSS | 1536x864; area util sem barra de tarefas 1536x816 | **confirmada** |
| PC do dono: tela cheia | 1536x864 px CSS = 1920x1080 fisicos | **confirmada** (conta sobre a tela) |
| PC do dono: janela maximizada | altura util de ~726 a 736 px CSS (816 menos ~80 a 90 de abas e endereco) | a confirmar (nao lida dentro do navegador) |
| Embed do itch (tamanho do painel do projeto) | desconhecido | **a confirmar**: a pagina publica devolveu 404 e o valor so aparece no painel de edicao do dono |
| S23 Ultra, leitura A | 384x824, dpr 3,75 | a confirmar (nao medido; premissa de `01`) |
| S23 Ultra, leitura B | 412x915, dpr 3,5 | a confirmar (nao medido; premissa de `01`) |
| Celular generico | altura 360, 390, 412, 430 px CSS x dpr 2, 3, 3,5, 3,75; largura 20:9 | premissa de `01` |

Fator no PC do dono (dpr 1,25; altura util da maximizada tomada como ~731 px CSS = ~914 fisicos), conta de `01`
(`floor(altura fisica / altura logica)`, P1) e fracionaria (P2):

| Opcao | Maximizada P1 | Maximizada P2 | Tela cheia P1 | Tela cheia P2 | Texto de 10 px logicos em dp (tela cheia P1) | Clique 24 px CSS em px logicos (tela cheia P1) |
|---|---|---|---|---|---|---|
| 320x180 | 5 | 5,08 | 6 | 6 | 48 | 5 |
| 384x216 | 4 | 4,23 | 5 | 5 | 40 | 6 |
| 480x270 | 3 | 3,39 | 4 | 4 | 32 | 8 |
| 640x360 | 2 | 2,54 | 3 | 3 | 24 | 10 |
| 960x540 | 1 | 1,69 | 2 | 2 | 16 | 15 |
| 1280x720 | 1 | 1,27 | 1 | 1,5 | 8 | 30 |

Os fatores da maximizada batem com as linhas "janela maximizada 1920x1080 fis, dpr 1,25" de `01` (que usa 739 px CSS de
altura util, estimativa de 125 px de barras). Com 914 px fisicos de altura util, 960x540 e 1280x720 ficam em x1 e o texto
de 10 px logicos vale 8 dp nessas duas: abaixo da premissa de ~10 dp de `03`.

## 2. Argumento do ADR 0006 contra 480x270: resultado do calculo

Detalhe em `01-medidas-resolucoes.md`, secao "Conclusao sobre o argumento do ADR 0006".

- "O fator cai para x1": **nao vale em px fisicos** no celular. 480x270 em P1 da fator 2 a 5 nas 18 janelas de celular. O x1
  aparece so em janela maximizada de computador com escala alta (1280x720 fisicos, dpr 1,5).
- "O alvo sobe para 48 px logicos": vale so com dpr 2 e altura de 360 ou 390 px CSS. Com dpr 3 ou mais o alvo de 480x270 e de
  32 a 36 px logicos.
- "Sem ganho de espaco": o alvo ocupa quase a mesma fracao da altura do quadro em qualquer opcao (48 dp e fracao fixa da tela).
  O que a resolucao maior compra nao e mais controles, e mais pixels logicos por elemento.

## 3. Regra de numeracao e recalculo do alvo de toque

Esta feature so documenta; o codigo nao muda. Hoje (`toque/ControlesToqueConfig.gd`):

- `ALVO_DP = 48` (`:16`), `FATOR_PADRAO = 2.0` (`:14`), `ALVO = ALVO_DP / FATOR_PADRAO = 24` px logicos (`:18`); stick, ataque e
  slot usam a constante (`:41`, `:86-113`).
- `alvo_para_fator(fator)` (`:51-54`) devolve `ALVO_DP / fator`, sem teto e sem `dpr`. O argumento e `k` do ADR (dp por px
  logico, `:15`). Em runtime a funcao nao tem consumidor, so teste (`03`, secao 3); o jogo usa a constante de 24.
- `SEPARACAO = 4` px = 8 dp (`:20`).

Regra proposta (o dono confirma o arredondamento):

| Grandeza | Formula | Arredondamento |
|---|---|---|
| `k` (dp por px logico) | `fator fisico / dpr` | nenhum |
| Alvo de toque em px logicos | `alvo_logico = ceil(48 dp * dpr / fator)` = `ceil(48 / k)` | teto: nunca abaixo de 48 dp |
| Alvo real em dp | `alvo_logico * fator / dpr` | 1 casa; sempre >= 48 |
| Separacao minima entre alvos | `ceil(8 dp * dpr / fator)` px logicos | teto |
| Alvo de clique (mouse, computador) | `ceil(24 * dpr / fator)` px logicos (24 px CSS, WCAG 2.2 SC 2.5.8; premissa a confirmar) | teto |
| Margem lateral e de base (48 dp e 24 dp) | `ceil(dp * dpr / fator)` px logicos | teto |

Evolucao de `alvo_para_fator`: receber `k = fator / dpr` (ja e o argumento hoje) e devolver `ceil(ALVO_DP / k)`; e passar a ser
usada em runtime no lugar de `ALVO`, junto com a leitura de `fator` e `dpr` da ponte de estado (`tela.escala`). Em P2
(`fator` fracionario) o alvo logico tambem vira inteiro por teto.

Exemplo numerico por opcao, S23 leitura B (412x915, dpr 3,5; premissa a confirmar), conta de `01`:

| Opcao | P1: fator | P1: alvo logico | P1: alvo real em dp | P1: separacao 8 dp | P2: fator | P2: alvo logico | P2: alvo real em dp |
|---|---|---|---|---|---|---|---|
| 320x180 | 8 | `ceil(168/8)` = 21 | 48 | `ceil(28/8)` = 4 | 8,01 | 21 | 48,1 |
| 384x216 | 6 | `ceil(168/6)` = 28 | 48 | `ceil(28/6)` = 5 | 6,68 | 26 | 49,6 |
| 480x270 | 5 | `ceil(168/5)` = 34 | 48,6 | `ceil(28/5)` = 6 | 5,34 | 32 | 48,8 |
| 640x360 | 4 | `ceil(168/4)` = 42 | 48 | `ceil(28/4)` = 7 | 4,01 | 42 | 48,1 |
| 960x540 | 2 | `ceil(168/2)` = 84 | 48 | `ceil(28/2)` = 14 | 2,67 | 63 | 48,1 |
| 1280x720 | 2 | 84 | 48 | 14 | 2 | 84 | 48,1 |

Exemplo no PC do dono (tela cheia, dpr 1,25), clique de 24 px CSS: 320x180 = `ceil(30/6)` = 5; 384x216 = `ceil(30/5)` = 6;
480x270 = `ceil(30/4)` = 8; 640x360 = `ceil(30/3)` = 10; 960x540 = `ceil(30/2)` = 15; 1280x720 = `ceil(30/1)` = 30 px logicos.

O alvo fixo de 24 px logicos do codigo vale 48 dp so quando `k = 2`; na leitura B em P1 ele vira 54,9, 41,1, 34,3, 27,4, 13,7 e
13,7 dp nas seis opcoes (24 x k, com `k` = 2,29, 1,71, 1,43, 1,14, 0,57 e 0,57): abaixo de 48 dp de 384x216 para cima.

## 4. Tabela por elemento (celular, S23 leitura B, P1)

Janela de referencia: 412 px CSS de altura, dpr 3,5 (premissa a confirmar). Fatores P1: 8, 6, 5, 4, 2 e 2. `k` (dp por px
logico) = 2,29, 1,71, 1,43, 1,14, 0,57 e 0,57. Cada celula: **px logicos / dp reais** (`px * k`). A linha "alvo exigido" e a
referencia de 48 dp da regra da secao 3. Valores do HEAD mantidos em px logicos (sem reflow): comparar com "exigido".

| Elemento (fonte no HEAD) | 320x180 | 384x216 | 480x270 | 640x360 | 960x540 | 1280x720 |
|---|---|---|---|---|---|---|
| Alvo exigido de 48 dp (regra, secao 3) | 21 / 48 | 28 / 48 | 34 / 48,6 | 42 / 48 | 84 / 48 | 84 / 48 |
| Logo 234 px nativos, escala inteira (`MenuIniciar.tscn:94-98`; montagem): largura em x1 | 234 = 73% da largura / 535 | 234 = 61% / 401 | 234 = 49% / 334 | 234 = 37% / 267 | 234 = 24% / 134 | 234 = 18% / 134 |
| Logo em x2 (468 px) | nao cabe (146%) | nao cabe (122%) | 97,5% da largura: sem espaco para `?` e `Opcoes` | 73% | 49% | 37% |
| Logo em x3 (702 px) | nao cabe | nao cabe | nao cabe | nao cabe (110%) | 73% | 55% |
| `Opcoes` e `?` (botoes 32x32, `MenuIniciar.tscn:225-229,237-241`) | 32 / 73,1 | 32 / 54,9 | 32 / 45,7 (menor que 48) | 32 / 36,6 (menor que 48) | 32 / 18,3 | 32 / 18,3 |
| Engrenagem definitiva (hoje provisoria em 264,134: `menu_inicial_opcoes.yaml:32`; no topo ao lado do `?` nas montagens) | 264,134 / 603,306 | topo, ao lado do `?` | topo, ao lado do `?` | topo, ao lado do `?` | a montar | a montar |
| Vao placa x engrenagem (2 a 4 px; hoje 4: placa encurtada de 272 para 236, `menu_inicial_opcoes.yaml:27`) | 2 a 4 / 4,6 a 9,1 | 2 a 4 / 3,4 a 6,9 | 2 a 4 / 2,9 a 5,7 | 2 a 4 / 2,3 a 4,6 | 2 a 4 / 1,1 a 2,3 | 2 a 4 / 1,1 a 2,3 |
| Vao de 8 dp (regra da separacao) | 4 | 5 | 6 | 7 | 14 | 14 |
| Stick `JOYSTICK_SIZE` = 24 (`ControlesToqueConfig.gd:41`, de `ALVO` `:18`) | 24 / 54,9 | 24 / 41,1 | 24 / 34,3 | 24 / 27,4 | 24 / 13,7 | 24 / 13,7 |
| Ponta e zona do stick (`TIP_SIZE`, `CLAMPZONE_SIZE` = 12: `:42-43`) | 12 / 27,4 | 12 / 20,6 | 12 / 17,1 | 12 / 13,7 | 12 / 6,9 | 12 / 6,9 |
| Botao de ataque 24 (`:86-92`) | 24 / 54,9 | 24 / 41,1 | 24 / 34,3 | 24 / 27,4 | 24 / 13,7 | 24 / 13,7 |
| Slot E3: 24, 6 px acima (`DISTANCIA_SLOT_ATAQUE`, `:29`) | 6 / 13,7 | 6 / 10,3 | 6 / 8,6 | 6 / 6,9 | 6 / 3,4 | 6 / 3,4 |
| Slot E3: 12 px a esquerda do ataque (`DESLOCAMENTO_SLOT_X`, `:31`; layout `:96-103`) | 12 / 27,4 | 12 / 20,6 | 12 / 17,1 | 12 / 13,7 | 12 / 6,9 | 12 / 6,9 |
| Pausa, area do codigo 24x24 (`Ringue.gd:35-36,250-253`, lido em `03`) | 24 / 54,9 | 24 / 41,1 | 24 / 34,3 | 24 / 27,4 | 24 / 13,7 | 24 / 13,7 |
| Pausa, area da spec 30x30 (`telas/hud.yaml:16`, lido em `03`) | 30 / 68,6 | 30 / 51,4 | 30 / 42,9 | 30 / 34,3 | 30 / 17,1 | 30 / 17,1 |
| Icone da pausa 16x16 (`assets/ui/icone-pausa.png`, PNG 16x16 no HEAD) | 16 / 36,6 | 16 / 27,4 | 16 / 22,9 | 16 / 18,3 | 16 / 9,1 | 16 / 9,1 |
| Margem lateral 24 (`MARGEM_BORDA_LATERAL`, `:24`); exigida para 48 dp | 24 / 54,9; exigida 21 | 24 / 41,1; exigida 28 | 24 / 34,3; exigida 34 | 24 / 27,4; exigida 42 | 24 / 13,7; exigida 84 | 24 / 13,7; exigida 84 |
| Margem de base 12 (`MARGEM_BORDA_BASE`, `:27`); exigida para 24 dp | 12 / 27,4; exigida 11 | 12 / 20,6; exigida 14 | 12 / 17,1; exigida 17 | 12 / 13,7; exigida 21 | 12 / 6,9; exigida 42 | 12 / 6,9; exigida 42 |
| Faixa do indicador de Home (`LIMITE_HOME_Y` = 168 de 180, `:37`; escala com o quadro, premissa de `03`) | y 168 / 384 | y 202 | y 252 | y 336 | y 504 | y 672 |
| Anel: centro (`ANEL_CENTRO` 160,88, `:34`; centro `(L/2, 88*A/180)`, premissa de `03`) | 160,88 | 192,106 | 240,132 | 320,176 | 480,264 | 640,352 |
| Anel: raio (`ANEL_RAIO` = 80, `:35`; `80*L/320`) em px logicos / dp | 80 / 183 | 96 / 165 | 120 / 171 | 160 / 183 | 240 / 137 | 320 / 183 |
| HUD no anel: janelas de celular em que Apostas invade (`03`, secao 6) | 18/18 | 18/18 | 0/18 | 3/18 | 0/18 | 3/18 |
| Texto de 10 px logicos (fonte do kit, `ui.yaml:17`) em dp | 22,9 | 17,1 | 14,3 | 11,4 | 5,7 | 5,7 |
| Galo x plateia: torcedor mediano (`02`, secao 6) em px logicos / dp | 43 / 98 | 52 / 89 | 65 / 92 | 86 / 98 | 129 / 74 | 172 / 98 |
| Galo x plateia: `hell_galo` altura mediana (porte 1,6) em px logicos / dp | 83 / 190 | 100 / 171 | 125 / 178 | 166 / 190 | 250 / 143 | 333 / 190 |
| Galo x plateia: quadro de render do `hell_galo` (px) e area relativa a 320x180 | 154; 1x | 185; 1,44x | 231; 2,25x | 307; 4x | 461; 9x | 614; 16x |

Notas da tabela:

- Margens, stick, ataque, slot e pausa em px logicos sao os do HEAD (que valem so em 320x180). "Mantidos em px logicos" mostra o
  que cada opcao faria sem recalcular; so a coluna 320x180 reproduz o jogo atual, e so la o `24 x k` e 54,9 dp porque `k` = 2,29
  na janela escolhida (o codigo assume `k` = 2).
- A razao galo/torcedor **nao muda com a resolucao** (`02`, secao 6): a maior e 1,93 em altura mediana, 2,74 no pico e 3,93 em
  largura de lado (`hell_galo`). So muda o tamanho absoluto e o custo do render.
- Engrenagem: "provisoria" porque a posicao de hoje foi escolhida a olho (`03`, secao 3); a posicao definitiva e a decisao
  (d) da secao 7. O vao placa x engrenagem de 4 px do HEAD e conta sobre `03` (placa 24 a 260, engrenagem em 264) e deve ser
  conferido no yaml na hora de aplicar.
- O HUD do HEAD (placa de apostas 92x46 em 24,4; Tempo 44x40 em 196,4: `03`, secao 3) difere do valor citado no requisito
  (apostas 0-72x0-56, contador Tempo 280-310x0-42): este ultimo nao foi achado no HEAD. A safe area em si (x 24-296, y 0-168 de
  `ui.yaml:8`) e o ADR 0006 clausula 6 ficam como estao ate a decisao (i).
- O pior caso de descricao do galo (245 caracteres, `dados/galos/plymouth_rock.tres:15`) e o que decide as telas 4, 5 e 7.

## 5. Tabela por elemento (computador/navegador, PC do dono, tela cheia 1920x1080, dpr 1,25)

No computador o alvo e de **clique (mouse)** e nao ha controles de toque: stick, ataque, slot E3, pausa por toque, margens de
toque e Home ficam `n/a`. Fatores P1 de tela cheia: 6, 5, 4, 3, 2 e 1. `k` (px CSS por px logico) = 4,8, 4, 3,2, 2,4, 1,6 e 0,8.
Cada celula: **px logicos / px CSS** (`px * k`).

| Elemento | 320x180 | 384x216 | 480x270 | 640x360 | 960x540 | 1280x720 |
|---|---|---|---|---|---|---|
| Alvo de clique exigido (24 px CSS) | 5 / 24 | 6 / 24 | 8 / 25,6 | 10 / 24 | 15 / 24 | 30 / 24 |
| Logo 234 px em x1: fracao da largura | 73% | 61% | 49% | 37% | 24% | 18% |
| `Opcoes` e `?` (32x32) | 32 / 154 | 32 / 128 | 32 / 102 | 32 / 77 | 32 / 51 | 32 / 26 |
| Vao placa x engrenagem (2 a 4 px) | 2 a 4 / 9,6 a 19,2 | 2 a 4 / 8 a 16 | 2 a 4 / 6,4 a 12,8 | 2 a 4 / 4,8 a 9,6 | 2 a 4 / 3,2 a 6,4 | 2 a 4 / 1,6 a 3,2 |
| Texto de 10 px logicos em dp (css) | 48 | 40 | 32 | 24 | 16 | 8 |
| Anel (raio em px logicos / px CSS) | 80 / 384 | 96 / 384 | 120 / 384 | 160 / 384 | 240 / 384 | 320 / 256 |
| HUD no anel: janelas de computador em que Apostas invade (`03`, secao 6, 15 janelas) | 15/15 | 15/15 | 1/15 | 4/15 | 0/14 | 0/9 |
| Galo x plateia: torcedor mediano | 43 / 206 | 52 / 206 | 65 / 206 | 86 / 206 | 129 / 206 | 172 / 138 |

Margens, stick, ataque, slot, pausa e faixa de Home: `n/a` no computador (so toque). Janela maximizada do PC do dono: fatores
da tabela da secao 1; o texto de 10 px logicos cai a 8 dp em 960x540 e 1280x720 (x1).

## 6. Orcamento de espaco da UI por tela (resumo)

Tabelas por tela, opcao, politica e plataforma em [03-orcamento-ui.md](03-orcamento-ui.md). "Recupera N de M" = telas
recuperadas em **todas** as janelas da plataforma; M = 11 no celular, 10 no computador (os controles de toque nao existem
la). "Com anel" aplica o criterio (premissa de `03`) de que o HUD nao invade o anel da luta.

| Opcao | Celular P1 (com anel) | Celular P2 (com anel) | Computador P1 (com anel) | Computador P2 (com anel) |
|---|---|---|---|---|
| 320x180 | 6 de 11 | 6 de 11 | 5 de 10 | 5 de 10 |
| 384x216 (corrigido pela montagem, ver abaixo) | 6 de 11 | 6 de 11 | 5 de 10 | 5 de 10 |
| 480x270 | 8 de 11 | 11 de 11 | 0 de 10 | 10 de 10 |
| 640x360 | 6 de 11 | 11 de 11 | 5 de 10 | 5 de 10 |
| 960x540 | 8 de 11 | 11 de 11 | 0 de 10 | 10 de 10 |
| 1280x720 | 0 de 11 | 11 de 11 | 0 de 10 | 10 de 10 |

Fora das opcoes em P1 de 480x270 e 960x540 no celular: telas 2, 3 e 6 (alvo de 48 dp com menor alvo da tela de 30 px). Os numeros
de P2 vem de `03`, que ampliou o layout atual por um fator `r` para cumprir texto de 10 dp e alvo de 48 dp; a nitidez de P2 com
filtro Nearest nao foi medida.

### Correcao do que `03` concluiu para 384x216

`03` (secao 7) concluiu que, em 384x216, a descricao completa do galo cabe em 18 de 18 janelas, so por area (pede cerca de
12.500 px2 e a sobra e de 25.344 px2), supondo reflow livre. A montagem com o layout real contradiz isso: em 384x216 o painel e a
selecao do galo **nao comportam** a descricao do pior caso. Com a lista de 56 px e o retrato de 96 px, a coluna util da descricao
e de 156x36 px e mostra 3 das 9 linhas; sobram cerca de 9,6 mil px2 contra cerca de 16 mil pedidos, e a descricao termina em reticencias,
como em 320x180 (que mostra 1 linha). Conclusao corrigida: **384x216 nao recupera as telas 4, 5 e 7** (a tela 5, Aviario, usa o mesmo
painel; a 7, Rei dos galos, tem painel mais estreito e fica pior: inferencia, nao montada). A conta por area so vale para uma
tela remontada com reflow completo, que a montagem nao fez. Com isso 384x216 deixa de ser melhor que 320x180 no criterio da
descricao: ambos ficam fora de 4, 5 e 7 (e, com o anel, de 8 e 9), o que da 6 de 11 no celular e 5 de 10 no computador.

Na montagem, 480x270 mostra a descricao inteira em 5 linhas e 640x360 em 3 linhas, com o kit de UI em 1x.

## 7. Montagens comparativas (celular e computador)

Cada imagem traz 320x180 (referencia) e as candidatas 384x216, 480x270 e 640x360, com a mesma composicao logica, logo de 234 px
nativos em x1, e a nota de fator, alvo e texto em dp nas duas plataformas.

| Tela | Imagem | O que mostra |
|---|---|---|
| Menu inicial | [png/menu_inicial.png](png/menu_inicial.png) | Logo a 73%, 61%, 49% e 37% da largura; `Opcoes` ao lado do `?` no topo; 480x270 e 640x360 com botoes e texto pequenos e muito espaco vazio |
| Painel do galo | [png/painel_galo.png](png/painel_galo.png) | Descricao cortada em 320x180 (1 linha) e em 384x216 (3 de 9 linhas); inteira em 480x270 (5 linhas) e 640x360 (3 linhas) |
| Selecao do galo | [png/selecao_galo.png](png/selecao_galo.png) | Mesmo corte da descricao; a lista mostra 2 galos em 320x180 e 384x216, 3 em 480x270 e 4 em 640x360 |
| HUD de luta com controles | [png/hud.png](png/hud.png) | Retangulos de alvo (26, 34, 48 e 60 px logicos); Apostas e Tempo dentro do anel em 320x180 e 384x216; fora em 480x270; em 640x360 com texto de 8 a 11 dp |

Achados da montagem:

- Com o kit de UI em 1x, **480x270 e 640x360 deixam elementos pequenos e texto abaixo de 10 dp** em parte das janelas (celular 8 a
  11,4 dp em 640x360; computador 6,7 dp). Subir a resolucao exige kit e fonte em 2x.
- **960x540 e 1280x720 ficaram fora da montagem** por esse motivo (custo do kit e da fonte, nao decisao do dono).
- A politica de escala (P1 inteira x P2 fracionaria) e o que mais separa as opcoes (`03`, secao 10): a mesma resolucao muda de
  6 para 11 telas recuperadas conforme a politica.

### Custo por opcao (esteira)

Contagens do HEAD (`01`, secao "Custo por opcao"): 15 telas reais, 21 arenas no HEAD (22 no disco), 25 specs do kit de UI. Kit
e fonte em 2x (fonte Ark Pixel 10 nativa, so em multiplos de 10 px logicos: `esteira-sprites/jogos/rinha-de-galo/ui.yaml:17`)
ainda **nao foram estimados em horas**: sem base no repo.

| Opcao | Razao ao quadro atual | Telas, arenas e kit a refazer | Kit e fonte em 2x |
|---|---|---|---|
| 320x180 | 1 | so remanejo de posicao | nao |
| 384x216 | 1,2 | 15 telas, 21 arenas, 25 specs (razao nao inteira) | nao se aplica (razao nao inteira) |
| 480x270 | 1,5 | idem (razao nao inteira) | o kit em 1x deixa texto abaixo de 10 dp; 2x: a medir |
| 640x360 | 2 | 15 telas, 21 arenas, 25 specs (razao inteira: parte da duplicacao 2x) | texto de 8 a 11 dp em 1x; 2x: a medir |
| 960x540 | 3 | idem (razao 3) | exigido (texto de 5 a 8 dp em 1x) |
| 1280x720 | 4 | idem (razao 4) | exigido (texto de 2,7 a 5,7 dp em 1x) |

Render e FPS: area em px logicos relativa a 320x180 = 1; 1,44; 2,25; 4; 9; 16 (**estimado**, sem medida de FPS). O quadro do
galo (`SubViewport`) tem tamanho proprio e custo que nao muda com a resolucao logica (`scripts/GaloVisual.gd:11,40,184-229`).

## 8. Politica galo x plateia (resumo do anexo 02)

Medida no HEAD, 12 racas (nao 10: `asil` e `galo_3d` sem `tamanho` usam 1,0):

- Maior razao em altura: `hell_galo`, 1,93 pela mediana e 2,74 no pico (104 px de galo contra 38 de torcedor careca).
- O "3x ou mais" do dono reproduz-se em **largura de lado**: `hell_galo` 3,93, `galo_sem_cabeca` 3,30 e `indio_gigante` 3,01
  (esta com premissa), contra o torcedor mediano de 24 px de largura.
- O recorte `64x50` citado pelo relato e o ladrilho do chao; o torcedor e `96x96` com cerca de 43 px de figura util.
- Politicas: reduzir porte (novo `tamanho`, mexe tambem na colisao: `jogador/Jogador.gd:63-66`), refazer plateia (novo render
  na esteira, `k` fracionario) ou ambos. Com limite `R` de 1,5 em altura mediana, `galo_sem_cabeca` e `hell_galo` mudam; com `R` de 2,0 em altura
  nada muda; com `R` de 2,0 em largura mudam 5 racas. O limite numerico e do dono.
- A razao nao depende da resolucao candidata: so os px absolutos e o custo do render crescem.

## 9. Nao medido ou a confirmar

- Embed do itch (painel do projeto) e altura util da janela maximizada do PC do dono dentro do navegador.
- S23 Ultra: as duas leituras (384x824 dpr 3,75 e 412x915 dpr 3,5) seguem premissa.
- Nitidez de P2 e do filtro de um mundo em `SubViewport` ampliado de forma fracionaria; custo de FPS em celular de um mundo em
  `SubViewport` (`04`, secao 6).
- Minimo de 10 dp para texto (premissa sem fonte, muito sensivel: `03`, secao 11), largura media de glifo, fonte fora de
  multiplo de 10 px (o codigo ja usa 12 e 8).
- Pixel final do galo no jogo rodando; altura e largura das 6 racas sem export proprio (usado `galo_base` e a estimativa pelo `.glb`).
- `GridGalos` (`menus/grids/`) nao lido: se a lista de selecao rola.
- Opcoes de toque no computador: `menus/Opcoes.gd` e `Opcoes.tscn` descrevem so a tela de toque (modo do stick, canhoto, voltar;
  `Opcoes.gd:10-15`); se ela aparece sem toque nao foi lido.

## Decisoes do dono

Registro completo, com alternativas descartadas, no [ADR 0011](../../adr/0011-resolucao-logica-480x270-e-mundo-em-subviewport.md).

| Item | Escolha | Feature dona |
|---|---|---|
| Plataformas-alvo | Celular primeiro, navegador do PC junto; sem export nativo | Quadro novo e infraestrutura de layout; controles de toque na resolucao nova |
| Politica de escala | Mundo 3D em `SubViewport` proprio; UI em fator inteiro | Quadro novo e infraestrutura de layout; luta, ringue, plateia, galos e HUD na resolucao nova |
| Variante do mundo e plano B | Fracionario x inteiro decidido no prototipo; se reprovar, mundo e UI juntos na resolucao da UI | Quadro novo e infraestrutura de layout |
| Resolucao | UI 480x270 em fator inteiro; mundo igual a UI por ora | Quadro novo e infraestrutura de layout; cada tela recompoe a sua |
| Galo x plateia | Refazer a plateia; limite 3,0 em largura de lado, com teste de dado | Luta, ringue, plateia, galos e HUD na resolucao nova |
| Logo | Novo ("Super Galo Fighter Alpha Zero"), empilhado em x1, ~50 a 60% da largura | Menu inicial, opcoes e sobre na resolucao nova; feature de troca de nome |
| Engrenagem | No topo, ao lado do `?` | Menu inicial, opcoes e sobre na resolucao nova |
| Separacao entre botoes | `ceil(8 dp * dpr / fator)` px logicos em runtime | Menu inicial, opcoes e sobre na resolucao nova; controles de toque na resolucao nova |
| Stick | Partindo de ~80 dp, ajuste no playtest | Controles de toque na resolucao nova |
| Margens | 48 dp lateral e 24 dp base, mais safe area do sistema | Quadro novo e infraestrutura de layout; controles de toque na resolucao nova |
| Arredondamento do alvo | Teto em runtime: `ceil(48 dp * dpr / fator)` | Controles de toque na resolucao nova |
| Refino visual | So no fim do epic, com o dono | Refino visual geral |
| Descricao do galo | Usar o espaco novo antes de rolagem | Selecao, aviario e painel do galo na resolucao nova |

### Nota de decisao de 2026-12-16 (variante do mundo)

Medidas de FPS (celular S23 e PC) acima do piso: plano B nao acionado. Variante do mundo = **A** (fracionario), sem as barras
do `aspect=keep`: a tela inteira mostra cenario e o quadro 480x270 vira a **area segura**, centrada, onde ficam os itens-chave.
Nesta feature o cenario da faixa extra e so o fundo liso de cada cena; a arte dela e de outra feature. Detalhe e adendo no
[ADR 0011](../../adr/0011-resolucao-logica-480x270-e-mundo-em-subviewport.md).
