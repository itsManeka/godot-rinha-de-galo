# Orcamento de espaco da UI por tela, opcao e plataforma

Medida e calculo, sem decisao. Esta e a pergunta central: **por tela, o que cabe, o que falta e o que sobra em cada
resolucao logica candidata, no celular e no computador/navegador.** O problema que a motiva, nas palavras do dono: falta
espaco para componente de UI; o jogo precisa rodar em celular e no computador/navegador; o prototipo era pixel art e usava
tamanhos muito pequenos, enquanto agora o jogo e 3D com uma UI construida para ele, e a UI esta toda baguncada por isso.
O dpr do S23 Ultra do dono entra como duas linhas entre varias (secao 9), nao como eixo.

Janelas, fatores, politicas P1 (fator inteiro) e P2 (fracionario) e formulas de fator vem de
`docs/design/resolucao-logica/01-medidas-resolucoes.md` e nao sao recalculadas de outro jeito aqui. Os ADRs de mundo e UI
separados estao em `04-mundo-ui-separados.md`; o porte do galo, em `02-porte-galo-x-torcedor.md`.

## 1. Metodo

1. **Inventario do HEAD (secao 3).** Para cada uma das 11 telas: o que a cena Godot desenha (`menus/*.tscn`, `Ringue.tscn`,
   `toque/*`), o que a spec da esteira diz (`telas/*.yaml`, raiz do workspace), a caixa envolvente em px logicos (quadro 320x180)
   e o menor alvo interativo.
2. **Fator de ampliacao do layout `r`.** Cada janela, opcao e politica fixa o fator `k` (px fisicos por px logico, formulas de
   `01-medidas-resolucoes.md`) e o `dpr`. O texto precisa de um minimo legivel e o alvo interativo de um minimo fisico; a UI so
   cumpre os dois se o layout de 320x180 for ampliado por `r`:
   - `s` (texto) = `ceil(dpr / k)`, que e o menor multiplo inteiro de 10 px logicos (fonte nativa Ark Pixel 10) em que o texto
     chega a **10 dp** (`10 * s * k / dpr >= 10`). O minimo de 10 dp e premissa herdada de `01` (sem fonte citavel).
   - `ra` (alvo) = `ceil(alvo_logico) / menor_alvo_da_tela`, com `alvo_logico = ceil(48 * dpr / k)` no celular (48 dp) e
     `ceil(24 * dpr / k)` no computador (24 px CSS, premissa de `01`); so conta onde a tela tem alvo interativo.
   - `r = max(1, s, ra)` (arredondado para cima em 0,01).
3. **Cabe** = `(largura da caixa + 2*24) * r <= L` e `(fim da caixa + 12) * r <= A`, ou seja, o layout atual de 320x180
   (margem lateral 24, base 12: `ui.yaml:7-8`) ampliado por `r` cabe no quadro `L x A`, sem reflow. Janela em que P1 da fator < 1 conta como
   "nao cabe". **Sobra** = `1 - (largura*altura ampliadas) / (L*A)`; **falta** = excesso em px logicos no pior caso.
4. **Anel.** O anel da luta tem centro `(160, 88)` e raio 80 em 320x180 (`ControlesToqueConfig.gd:34-35`); nas outras opcoes o
   centro vai a `(L/2, 88*A/180)` e o raio a `80*L/320` (mundo escala com o quadro, premissa). Mede-se a distancia do retangulo mais
   proximo ao centro, como em `ControlesToqueConfig.gd:142-150`. O codigo **ja aplica** esse teste aos controles de toque (tela 11).
   Aplicar o mesmo teste ao HUD (telas 8 e 9) e **criterio deste doc, nao do repo**: `premissa a confirmar` (a spec so pede
   pastilhas nos cantos, `hud.yaml:2`, e o HEAD cumpre isso). Por isso a secao 8 da o resultado com e sem esse criterio.
5. **Descricao completa do galo** (maior falta medida no HEAD, secao 3): teste so por **area** (pedida a mais x sobra do quadro),
   que pressupoe reflow livre dentro da sobra, ao contrario do "cabe" do item 3, que nao pressupoe reflow. Os dois testes tem premissas
   diferentes e as telas 4, 5 e 7 usam os dois.
6. **Recuperada** = a tela cabe, a descricao completa cabe (telas 4, 5, 7), o HUD nao invade o anel (telas 8, 9; so "com anel") e
   os controles de toque nao tocam o anel (tela 11), **em todas as janelas** da plataforma, para a politica considerada.

Os numeros sao de um script descartavel (fora do repo) que aplica essas formulas as janelas de `01`; as entradas por tela estao
na secao 3 e as contas por linha nas tabelas da secao 5.

## 2. Premissas (todas a confirmar)

| Premissa | Valor usado | Fonte ou motivo |
|---|---|---|
| Texto legivel | 10 dp no minimo, tanto no celular quanto no computador | herdada de `01-medidas-resolucoes.md` (premissa sem fonte); **muito sensivel**: com `dpr/k = 1,01` o salto e de `s=1` para `s=2` (secao 11) |
| Fonte so em multiplo de 10 px logicos | 10, 20, 30... | nativo do Ark Pixel 10 (`esteira-sprites/jogos/rinha-de-galo/ui.yaml:17`); o codigo ja usa 12 e 8 (`menus/LutaConcluida.gd:31`, `menus/PainelGalo.gd:7-8`), entao o multiplo inteiro e `premissa a confirmar` |
| Largura media de glifo e altura de linha | 5 px por caractere e 12 px por linha em 10 px | altura de linha vem das specs (`h: 12`, `telas/selecao_galo.yaml:16`); a largura **nao foi medida**: `premissa a confirmar` (medir no Godot com `Font.get_string_size`) |
| Demanda = caixa envolvente do layout atual | sem reflow | pessimista: tela que reorganiza elementos pode caber onde a caixa nao cabe |
| Menor alvo da tela | menor altura entre os elementos interativos da cena | secao 3 (coluna "Menor alvo") |
| Mundo e anel escalam com o quadro | raio do anel = `80 * L / 320`, centro em `(L/2, 88*A/180)` | `ControlesToqueConfig.gd:34-35`; o ringue e re-renderizado na resolucao nova, `premissa a confirmar` |
| HUD nao deve invadir o anel | criterio do doc para as telas 8 e 9 | **sem fonte no repo** (so o codigo dos controles de toque o aplica); `premissa a confirmar`; resultado da secao 8 com e sem ele; resultado sensivel a 2 px no centro do anel (secao 11) |
| HUD ancorado nos cantos | Apostas em `(24r, 4r)`; pausa com borda direita a `38r` da borda do quadro e lado `max(30r, alvo)`; Tempo a `12r` a esquerda da pausa | `telas/hud.yaml:9,16,18` (pastilhas coladas aos cantos; pausa de 30 na spec, 24 no codigo: `Ringue.gd:35-36,250-253`) |
| Controles de toque | margens em dp como no codigo: lateral 48 dp, base 24 dp, home 24 dp, slot a 24 dp / 12 dp do ataque | `ControlesToqueConfig.gd:21-31,37` convertidas por `ceil(dp * dpr / k)` |
| Sem notch nem barra de gestos | insets da area segura = 0 | o ADR 0006 cobre insets; com insets a sobra do celular encolhe |
| Computador sem controles de toque | tela 11 e `n/a` no computador; a pausa e so por toque | `.claude/CLAUDE.md` do repo (controles de toque so com toque real ou flag de debug; pausa so por toque) |
| Pior caso da descricao | 245 caracteres | `dados/galos/plymouth_rock.tres:15` (a maior de 12 galos; a menor tem 41: `dados/galos/galo_3d.tres:14`) |
| Janelas | as 18 de celular e as 15 de computador de `01` | `01-medidas-resolucoes.md:157-381` (duas leituras do S23 e janela maximizada com 125 px CSS de chrome: premissas de `01`) |
| P2 aceita fator menor que 1 | pixel logico menor que o fisico (reducao) | `01-medidas-resolucoes.md:526,554-559` ja tabela P2 com fator 0,74 a 0,99; nitidez nao medida |

## 3. Inventario das 11 telas no HEAD (quadro 320x180)

Quadro logico e area segura: `project.godot:35-38` (320x180) e `ui.yaml:8` (segura x 24-296, y 0-168). Fonte unica do tema:
Ark Pixel 10, `default_font_size = 10` (`tema.tres:3,188-189`); Tempo e K.O. usam 20 (`Ringue.tscn:313-330`).
"Caixa" = largura x altura da caixa envolvente dos elementos desenhados.

| # | Tela | Arquivos (cena; spec) | Elementos e area em px logicos (HEAD) | Caixa | Menor alvo | Fonte (px) |
|---|---|---|---|---|---|---|
| 1 | Menu inicial | `menus/MenuIniciar.tscn:94-248`; `telas/menu_inicial.yaml:8-31`, `telas/menu_inicial_opcoes.yaml:27-33` | logo 234x38 (`:94-98`); 4 modos 64x64 em x 26-294, y 42-106 (`:103-129`); rotulos 12 de altura (`:167-185`); descricao em placa 236x28 com rolagem (`:187-199`); dinheiro 12 (`:210-223`); Sobre 32x32 (`:225-229`) e Opcoes 32x32 em 264,134, posicao provisoria (`:237-241`, `menu_inicial_opcoes.yaml:32`) | 272x166 | 32 (`:225-229`) | 10 (rotulos, descricao) |
| 2 | Opcoes (toque) | `menus/Opcoes.tscn:41-98` (sem spec de tela na esteira) | placa 272x122 (`:50-56`), titulo (`:57`), Stick e Canhoto 240x32 (`:67`, `:78`), Voltar 72x30 (`:89`) | 272x158 | 30 (`:89-93`) | 10 |
| 3 | Sobre | `menus/MenuIniciar.tscn:250-377`; `telas/sobre.yaml:7-19` | placa 272x156 (`:250-255`); titulo 20 px; 6 linhas de texto de 12 px (`:287-333`); 4 botoes de link 30x30 (`:335-377`); Fechar 30x30 (`:275-285`); texto rolavel desenhado "so nas linhas visiveis" (`sobre.yaml:2`) | 272x156 | 30 | 10 e 20 (titulo) |
| 4 | Selecao e painel do galo | `menus/SelecionarGalo.tscn:15-59`, `menus/PainelGalo.tscn:5-110`; `telas/selecao_galo.yaml:8-29`, `telas/painel_galo.yaml:6-20` | lista 64x116 com linhas de 56x52 (2 visiveis no yaml, 12 galos em `dados/galos/`); painel 206x118 com nome, retrato 96x96, 4 atributos de 12 e descricao em rolagem de 92x24 (`PainelGalo.tscn:95-101`); rodape: Voltar 56x44, dinheiro, Batalhar 72x44 | 272x164 | 44 (`SelecionarGalo.tscn:27-33,49-58`) | 10; nome 20 caindo ate 8 (`PainelGalo.gd:7-8,44-51`) |
| 5 | Aviario | `menus/Aviario.tscn:12-58`; `telas/aviario.yaml:6-24` | mesma estrutura da 4; quantidade (80x12) e "Usar racao" 112x44 com icone (`:46`) | 272x164 | 44 (`:32-38,46-58`) | 10; nome 20 a 8 |
| 6 | Loja | `menus/Loja.tscn:128-341`; `telas/loja.yaml:9-33` | vendedor e balcao (`:134-143`); dinheiro 12 (`:144-163`); balao 112x28 com mensagem em 104x24 (`:164-180`); lista 140x152 com rolagem 124x100 e 3 linhas de 124x30 (conteudo de 110: `:181-296`); cheat codes 80x30 e Ok 36x30 (`:303-323`); Voltar 44x30 (`:325-340`) | 272x166 | 30 (`:303-340`) | 10 |
| 7 | Rei dos galos | `menus/ReiDosGalos.tscn:14-112`; `telas/rei_dos_galos.yaml:10-28` | painel do galo 156x118 (mais estreito que o da selecao: rolagem 77x24, `:92-94`); retrato do campeao 60x160 em x 180-240 (`:22-30`); nome 48x14 (`:31-41`); Voltar e Lutar 56x44 (`:96-111`) | 272x164 | 44 | 10; nome 20 a 8 |
| 8 | Apostas/HUD | `menus/Apostas.tscn:13-70`; `telas/hud.yaml:9-14` | placa 92x46 em 24,4 com 4 linhas de 12 (`:13-18`, `:34-64`); valor "999,99" em 32 px de largura (`:48-56`) | 92x46 | nenhum | 10 |
| 9 | Luta/HUD | `Ringue.tscn:310-345`, `Ringue.gd:35-36,250-253`; `telas/hud.yaml:16-19`, `telas/hud_ko.yaml:5` | Tempo 44x40 em 196,4 com fonte 20 (`:313-324`); pausa 24x24 em 252,0 no codigo (`Ringue.gd:35-36,250-253`) e 30x30 em 252,4 na spec (`hud.yaml:16`); K.O. 72x30 no centro (`:325-339`, `hud_ko.yaml:5`) | 86x40 (Tempo + pausa da spec) | 24 (pausa do codigo, so toque) | 20 |
| 10 | Luta concluida | `menus/LutaConcluida.tscn:5-52`; `telas/luta_concluida.yaml:6-10` | titulo 272x36 em fonte 20 (`:34-45`); placa 192x44 (`:11-15`); ganhos 20 (`:24-33`); Inicio 104x44 (`:46-52`) | 272x148 | 44 | 20; frase longa cai para 12 (`menus/LutaConcluida.gd:29-31`) |
| 11 | Controles de toque | `toque/ControlesToque.tscn:5-22`, `toque/ControlesToqueConfig.gd:9-150`; sem spec propria | stick 24x24 em 24,132; ataque 24x24 em 272,132; slot E3 vazio 24x24 em 260,102 (calculo de `ControlesToqueConfig.gd:73-109` com insets 0); alvo = 24 px logicos = 48 dp em x2 (`:14-18`) | tres alvos de 24 | 24 | n/a |

Caixas: menu 24-296 x 0-166 (`MenuIniciar.tscn:94,210-223`); opcoes 24-296 x 8-166; sobre 24-296 x 8-164; selecao, aviario e rei
24-296 x 4-168; loja 24-296 x 2-168 (`loja.yaml:9`); concluida 24-296 x 16-164. A caixa e a de ocupacao do que a cena desenha;
dentro dela ha vaos (loja, rei), que um reflow poderia usar: a caixa e pessimista.

### O que falta hoje (HEAD, 320x180), com a conta

- **Descricao do galo cortada.** A rolagem tem 92x24 px (`PainelGalo.tscn:95-101`), ou seja, 2 linhas de 12 px; 12 galos, com
  descricoes de 41 a 245 caracteres (`dados/galos/galo_3d.tres:14` a `dados/galos/plymouth_rock.tres:15`). Com a premissa de
  5 px por caractere, 245 caracteres em 92 px dao `245*5/92 = 13,3` linhas, contra 2 visiveis; no Rei dos galos a rolagem tem
  77 px (`ReiDosGalos.tscn:92-94`) e dai `245*5/77 = 15,9` linhas. A area completa pedida e `245*5*12 = 14.700 px2`
  contra `92*24 = 2.208`: faltam **12.492 px2**, 21,7% do quadro de 57.600 px2. A sobra do quadro de 320x180 e de 1% a 2%
  (secao 5): a descricao completa nao cabe sem rolagem.
- **Nome da raca com piso de 8 px.** O codigo encolhe o nome de 20 ate 8 px para caber (`menus/PainelGalo.gd:7-8,44-51`); a
  cena mais estreita (Rei dos galos) tem 132 px de largura para o nome (`ReiDosGalos.tscn:48-52`). Quantas racas chegam ao piso
  nao foi medido (precisa do `Font.get_string_size` do Godot).
- **Frase de fim de campeonato em 12 px.** O titulo de 20 px nao cabe em 2 linhas de 36 px, e o codigo troca para 12 px
  (`menus/LutaConcluida.gd:29-31`), fora do multiplo de 10 do kit.
- **Lista de selecao com 2 galos visiveis de 12.** A lista tem 116 px de altura e linhas de 52 px (`telas/selecao_galo.yaml:8-11`,
  `menus/SelecionarGalo.tscn:15-20`); 12 galos em `dados/galos/` (12 arquivos). O `GridGalos` (`menus/grids/`) nao foi lido:
  se ela rola, e `premissa a confirmar`.
- **Loja: nome e preco empilhados.** O proprio yaml registra que nome mais longo e preco nao cabem lado a lado em 140 px
  (`telas/loja.yaml:5`); a lista rola (conteudo de 110 px em rolagem de 100: `Loja.tscn:186-196`). O vendedor precisa caber em
  x 78-130 por causa da area segura (`loja.yaml:3`).
- **Menu: descricao em placa com rolagem e Opcoes provisoria.** A descricao do modo vai em rolagem de 212x28 (`MenuIniciar.tscn:194-199`);
  a engrenagem de Opcoes esta em posicao provisoria (264,134) e a placa foi encurtada de 272 para 236 (`menu_inicial_opcoes.yaml:27,32`).
- **HUD invade o anel (criterio deste doc, secao 1 item 4).** Apostas (24-116 x 4-50) fica a `hypot(160-116, 88-50) = 58,1` px do centro do anel, com raio 80; Tempo
  (196-240 x 4-44) fica a `hypot(196-160, 88-44) = 56,9` px (`ControlesToqueConfig.gd:34-35`, `hud.yaml:9,18`). Os dois
  invadem o anel em 320x180, em todas as janelas. A propria spec diz que as pastilhas ficam nos cantos e nunca na coluna do meio
  (`hud.yaml:2`), e o anel e a regiao do meio que a luta ocupa.
- **Controles de toque: alvo fixo em 24 px logicos.** Stick, ataque e slot tem 24 px logicos (`ControlesToqueConfig.gd:14-18`),
  que valem 48 dp so quando `k / dpr = 2`; `alvo_para_fator` (`ControlesToqueConfig.gd:51`) so tem consumidor em teste
  (`test/test_controles_toque_config.gd:44-46`), o runtime usa a constante. Nas 18 janelas de celular em P1 o alvo real (`24 * k / dpr`) fica entre 44,8 e 56 dp:
  **1 janela abaixo de 48 dp** (360 de altura, dpr 3,75, `k = 7`: 44,8 dp); em P2 fica entre 48 e 57,3 dp, nenhuma abaixo.
  O alvo e quase o minimo, sem folga para crescer dentro do quadro.

## 4. Contas de apoio (celular e computador)

Fator `k` de cada janela e opcao: `01-medidas-resolucoes.md:162-379` (celular) e `:387-568` (computador). O texto de 10 px
logicos em dp e a coluna do mesmo nome desses arquivos; o minimo de 10 dp implica `s = ceil(dpr / k)`, ou seja, `k >= dpr` mantem
a fonte de 10 px: no celular isso vale em todas as janelas para 320x180, 384x216 e 480x270, so em parte em 640x360 e
em nenhuma em 960x540 e 1280x720 (`01`: texto de 10 px logicos de 10 a 15 dp em 480x270, 8 a 11,4 dp em 640x360, 5 a 8 dp em
960x540, 2,7 a 5,7 dp em 1280x720).
A fonte fisica da tabela e `10 * s * k`.

## 5. Orcamento por tela, opcao e plataforma

Colunas: fonte logica = `10*s`; fonte fisica = `10*s*k` px; fator de ampliacao = `r`; **alvo exigido** = `ceil(48*dpr/k)` px
logicos no celular e `ceil(24*dpr/k)` no computador (so onde a tela tem alvo interativo); **menor alvo da tela x fator** = menor alvo
da secao 3 vezes `r` (por construcao >= alvo exigido); "cabe PN" = janelas em que o layout ampliado cabe no quadro (de 18 no
celular, de 15 no computador; janela em que P1 nao cabe em x1 conta como nao cabe); sobra = % do quadro livre depois de ampliar;
falta = pior excesso de largura / altura em px logicos; a ultima coluna = janelas em que P1 da fator < 1. Faixas "a" = menor a maior
entre as janelas da plataforma. A tela 11 (controles de toque) vem no fim, so no celular.

### 1. Menu inicial: celular

| Opcao | Fonte logica P1 (px) | Fonte fisica P1 (px) | Fator de ampliacao P1 | Alvo exigido (px logicos) | Menor alvo da tela x fator P1 (px logicos) | Cabe P1 | Sobra P1 (% do quadro) | Falta P1 (px logicos) | Cabe P2 | Fonte fisica P2 (px) | Fator de ampliacao P2 | Sobra P2 (% do quadro) | Falta P2 (px logicos) | Janelas sem x1 em P1 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 320x180 | 10 | 40 a 80 | 1 | 21 a 26 | 32 | 18/18 | 1 a 1 | 0 | 18/18 | 40 a 89,58 | 1 | 1 a 1 | 0 | 0 |
| 384x216 | 10 | 30 a 70 | 1 a 1,07 | 26 a 34 | 32 a 34,24 | 18/18 | 21 a 31 | 0 | 18/18 | 33,33 a 74,65 | 1 | 31 a 31 | 0 | 0 |
| 480x270 | 10 | 20 a 50 | 1 a 1,5 | 32 a 48 | 32 a 48 | 18/18 | 1 a 56 | 0 | 18/18 | 26,67 a 59,72 | 1 a 1,13 | 44 a 56 | 0 | 0 |
| 640x360 | 10 a 20 | 20 a 60 | 1,32 a 2 | 42 a 60 | 42,24 a 64 | 18/18 | 1 a 57 | 0 | 18/18 | 20 a 44,79 | 1,29 a 1,5 | 44 a 59 | 0 | 0 |
| 960x540 | 20 | 20 a 40 | 2,25 a 3 | 72 a 96 | 72 a 96 | 18/18 | 1 a 44 | 0 | 18/18 | 26,67 a 59,72 | 2 a 2,25 | 44 a 56 | 0 | 0 |
| 1280x720 | 20 a 40 | 20 a 40 | 2,63 a 5,63 | 84 a 180 | 84,16 a 180,16 | 11/18 | 44 a 57 | largura 522 / altura 283 | 18/18 | 20 a 44,79 | 2,54 a 3 | 44 a 60 | 0 | 0 |

### 1. Menu inicial: computador/navegador

| Opcao | Fonte logica P1 (px) | Fonte fisica P1 (px) | Fator de ampliacao P1 | Alvo exigido (px logicos) | Menor alvo da tela x fator P1 (px logicos) | Cabe P1 | Sobra P1 (% do quadro) | Falta P1 (px logicos) | Cabe P2 | Fonte fisica P2 (px) | Fator de ampliacao P2 | Sobra P2 (% do quadro) | Falta P2 (px logicos) | Janelas sem x1 em P1 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 320x180 | 10 | 20 a 60 | 1 | 4 a 18 | 32 | 15/15 | 1 a 1 | 0 | 15/15 | 29,58 a 60 | 1 | 1 a 1 | 0 | 0 |
| 384x216 | 10 | 20 a 50 | 1 | 5 a 18 | 32 | 15/15 | 31 a 31 | 0 | 15/15 | 24,65 a 50 | 1 | 31 a 31 | 0 | 0 |
| 480x270 | 10 a 20 | 20 a 40 | 1 a 2 | 6 a 36 | 32 a 64 | 14/15 | 56 a 56 | largura 160 / altura 86 | 15/15 | 19,72 a 40 | 1 | 56 a 56 | 0 | 0 |
| 640x360 | 10 a 20 | 10 a 30 | 1 a 2 | 8 a 36 | 32 a 64 | 15/15 | 1 a 75 | 0 | 15/15 | 15,66 a 30 | 1 a 2 | 1 a 75 | 0 | 0 |
| 960x540 | 10 a 20 | 10 a 20 | 1 a 2 | 12 a 36 | 32 a 64 | 14/15 | 56 a 89 | 0 | 15/15 | 11,02 a 28,44 | 1 a 2 | 56 a 89 | 0 | 1 |
| 1280x720 | 10 a 20 | 10 a 20 | 1 a 2 | 24 a 36 | 32 a 64 | 9/15 | 75 a 94 | 0 | 15/15 | 10,67 a 24,79 | 1 a 3 | 44 a 94 | 0 | 6 |

### 2. Opcoes: celular

| Opcao | Fonte logica P1 (px) | Fonte fisica P1 (px) | Fator de ampliacao P1 | Alvo exigido (px logicos) | Menor alvo da tela x fator P1 (px logicos) | Cabe P1 | Sobra P1 (% do quadro) | Falta P1 (px logicos) | Cabe P2 | Fonte fisica P2 (px) | Fator de ampliacao P2 | Sobra P2 (% do quadro) | Falta P2 (px logicos) | Janelas sem x1 em P1 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 320x180 | 10 | 40 a 80 | 1 | 21 a 26 | 30 | 18/18 | 1 a 1 | 0 | 18/18 | 40 a 89,58 | 1 | 1 a 1 | 0 | 0 |
| 384x216 | 10 | 30 a 70 | 1 a 1,14 | 26 a 34 | 30 a 34,2 | 18/18 | 11 a 31 | 0 | 18/18 | 33,33 a 74,65 | 1 | 31 a 31 | 0 | 0 |
| 480x270 | 10 | 20 a 50 | 1,07 a 1,6 | 32 a 48 | 32,1 a 48 | 16/18 | 14 a 50 | largura 32 / altura 15 | 18/18 | 26,67 a 59,72 | 1,04 a 1,2 | 37 a 52 | 0 | 0 |
| 640x360 | 10 a 20 | 20 a 60 | 1,4 a 2 | 42 a 60 | 42 a 60 | 18/18 | 1 a 52 | 0 | 18/18 | 20 a 44,79 | 1,37 a 1,6 | 37 a 54 | 0 | 0 |
| 960x540 | 20 | 20 a 40 | 2,4 a 3,2 | 72 a 96 | 72 a 96 | 14/18 | 1 a 37 | largura 64 / altura 30 | 18/18 | 26,67 a 59,72 | 2,04 a 2,4 | 37 a 54 | 0 | 0 |
| 1280x720 | 20 a 40 | 20 a 40 | 2,8 a 6 | 84 a 180 | 84 a 180 | 11/18 | 37 a 52 | largura 640 / altura 348 | 18/18 | 20 a 44,79 | 2,7 a 3,2 | 37 a 55 | 0 | 0 |

### 2. Opcoes: computador/navegador

| Opcao | Fonte logica P1 (px) | Fonte fisica P1 (px) | Fator de ampliacao P1 | Alvo exigido (px logicos) | Menor alvo da tela x fator P1 (px logicos) | Cabe P1 | Sobra P1 (% do quadro) | Falta P1 (px logicos) | Cabe P2 | Fonte fisica P2 (px) | Fator de ampliacao P2 | Sobra P2 (% do quadro) | Falta P2 (px logicos) | Janelas sem x1 em P1 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 320x180 | 10 | 20 a 60 | 1 | 4 a 18 | 30 | 15/15 | 1 a 1 | 0 | 15/15 | 29,58 a 60 | 1 | 1 a 1 | 0 | 0 |
| 384x216 | 10 | 20 a 50 | 1 | 5 a 18 | 30 | 15/15 | 31 a 31 | 0 | 15/15 | 24,65 a 50 | 1 | 31 a 31 | 0 | 0 |
| 480x270 | 10 a 20 | 20 a 40 | 1 a 2 | 6 a 36 | 30 a 60 | 14/15 | 56 a 56 | largura 160 / altura 86 | 15/15 | 19,72 a 40 | 1 | 56 a 56 | 0 | 0 |
| 640x360 | 10 a 20 | 10 a 30 | 1 a 2 | 8 a 36 | 30 a 60 | 15/15 | 1 a 75 | 0 | 15/15 | 15,66 a 30 | 1 a 2 | 1 a 75 | 0 | 0 |
| 960x540 | 10 a 20 | 10 a 20 | 1 a 2 | 12 a 36 | 30 a 60 | 14/15 | 56 a 89 | 0 | 15/15 | 11,02 a 28,44 | 1 a 2 | 56 a 89 | 0 | 1 |
| 1280x720 | 10 a 20 | 10 a 20 | 1 a 2 | 24 a 36 | 30 a 60 | 9/15 | 75 a 94 | 0 | 15/15 | 10,67 a 24,79 | 1 a 3 | 44 a 94 | 0 | 6 |

### 3. Sobre: celular

| Opcao | Fonte logica P1 (px) | Fonte fisica P1 (px) | Fator de ampliacao P1 | Alvo exigido (px logicos) | Menor alvo da tela x fator P1 (px logicos) | Cabe P1 | Sobra P1 (% do quadro) | Falta P1 (px logicos) | Cabe P2 | Fonte fisica P2 (px) | Fator de ampliacao P2 | Sobra P2 (% do quadro) | Falta P2 (px logicos) | Janelas sem x1 em P1 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 320x180 | 10 | 40 a 80 | 1 | 21 a 26 | 30 | 18/18 | 2 a 2 | 0 | 18/18 | 40 a 89,58 | 1 | 2 a 2 | 0 | 0 |
| 384x216 | 10 | 30 a 70 | 1 a 1,14 | 26 a 34 | 30 a 34,2 | 18/18 | 12 a 32 | 0 | 18/18 | 33,33 a 74,65 | 1 | 32 a 32 | 0 | 0 |
| 480x270 | 10 | 20 a 50 | 1,07 a 1,6 | 32 a 48 | 32,1 a 48 | 16/18 | 15 a 50 | largura 32 / altura 12 | 18/18 | 26,67 a 59,72 | 1,04 a 1,2 | 37 a 53 | 0 | 0 |
| 640x360 | 10 a 20 | 20 a 60 | 1,4 a 2 | 42 a 60 | 42 a 60 | 18/18 | 2 a 52 | 0 | 18/18 | 20 a 44,79 | 1,37 a 1,6 | 37 a 54 | 0 | 0 |
| 960x540 | 20 | 20 a 40 | 2,4 a 3,2 | 72 a 96 | 72 a 96 | 14/18 | 2 a 37 | largura 64 / altura 24 | 18/18 | 26,67 a 59,72 | 2,04 a 2,4 | 37 a 55 | 0 | 0 |
| 1280x720 | 20 a 40 | 20 a 40 | 2,8 a 6 | 84 a 180 | 84 a 180 | 11/18 | 37 a 52 | largura 640 / altura 336 | 18/18 | 20 a 44,79 | 2,7 a 3,2 | 37 a 55 | 0 | 0 |

### 3. Sobre: computador/navegador

| Opcao | Fonte logica P1 (px) | Fonte fisica P1 (px) | Fator de ampliacao P1 | Alvo exigido (px logicos) | Menor alvo da tela x fator P1 (px logicos) | Cabe P1 | Sobra P1 (% do quadro) | Falta P1 (px logicos) | Cabe P2 | Fonte fisica P2 (px) | Fator de ampliacao P2 | Sobra P2 (% do quadro) | Falta P2 (px logicos) | Janelas sem x1 em P1 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 320x180 | 10 | 20 a 60 | 1 | 4 a 18 | 30 | 15/15 | 2 a 2 | 0 | 15/15 | 29,58 a 60 | 1 | 2 a 2 | 0 | 0 |
| 384x216 | 10 | 20 a 50 | 1 | 5 a 18 | 30 | 15/15 | 32 a 32 | 0 | 15/15 | 24,65 a 50 | 1 | 32 a 32 | 0 | 0 |
| 480x270 | 10 a 20 | 20 a 40 | 1 a 2 | 6 a 36 | 30 a 60 | 14/15 | 57 a 57 | largura 160 / altura 82 | 15/15 | 19,72 a 40 | 1 | 57 a 57 | 0 | 0 |
| 640x360 | 10 a 20 | 10 a 30 | 1 a 2 | 8 a 36 | 30 a 60 | 15/15 | 2 a 76 | 0 | 15/15 | 15,66 a 30 | 1 a 2 | 2 a 76 | 0 | 0 |
| 960x540 | 10 a 20 | 10 a 20 | 1 a 2 | 12 a 36 | 30 a 60 | 14/15 | 57 a 89 | 0 | 15/15 | 11,02 a 28,44 | 1 a 2 | 57 a 89 | 0 | 1 |
| 1280x720 | 10 a 20 | 10 a 20 | 1 a 2 | 24 a 36 | 30 a 60 | 9/15 | 76 a 94 | 0 | 15/15 | 10,67 a 24,79 | 1 a 3 | 45 a 94 | 0 | 6 |

### 4. Selecao/painel do galo: celular

| Opcao | Fonte logica P1 (px) | Fonte fisica P1 (px) | Fator de ampliacao P1 | Alvo exigido (px logicos) | Menor alvo da tela x fator P1 (px logicos) | Cabe P1 | Sobra P1 (% do quadro) | Falta P1 (px logicos) | Cabe P2 | Fonte fisica P2 (px) | Fator de ampliacao P2 | Sobra P2 (% do quadro) | Falta P2 (px logicos) | Janelas sem x1 em P1 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 320x180 | 10 | 40 a 80 | 1 | 21 a 26 | 44 | 18/18 | 0 a 0 | 0 | 18/18 | 40 a 89,58 | 1 | 0 a 0 | 0 | 0 |
| 384x216 | 10 | 30 a 70 | 1 | 26 a 34 | 44 | 18/18 | 31 a 31 | 0 | 18/18 | 33,33 a 74,65 | 1 | 31 a 31 | 0 | 0 |
| 480x270 | 10 | 20 a 50 | 1 a 1,1 | 32 a 48 | 44 a 48,4 | 18/18 | 46 a 56 | 0 | 18/18 | 26,67 a 59,72 | 1 | 56 a 56 | 0 | 0 |
| 640x360 | 10 a 20 | 20 a 60 | 1 a 2 | 42 a 60 | 44 a 88 | 18/18 | 0 a 75 | 0 | 18/18 | 20 a 44,79 | 1 a 1,1 | 70 a 75 | 0 | 0 |
| 960x540 | 20 | 20 a 40 | 2 a 2,19 | 72 a 96 | 88 a 96,36 | 18/18 | 47 a 56 | 0 | 18/18 | 26,67 a 59,72 | 2 | 56 a 56 | 0 | 0 |
| 1280x720 | 20 a 40 | 20 a 40 | 2 a 4,1 | 84 a 180 | 88 a 180,4 | 17/18 | 0 a 75 | largura 32 / altura 18 | 18/18 | 20 a 44,79 | 2 a 2,19 | 70 a 75 | 0 | 0 |

Ressalva (linha 384x216, "Cabe P1/P2" 18/18): so por area; a montagem contradiz (ver `index.md` sec. 6).

### 4. Selecao/painel do galo: computador/navegador

| Opcao | Fonte logica P1 (px) | Fonte fisica P1 (px) | Fator de ampliacao P1 | Alvo exigido (px logicos) | Menor alvo da tela x fator P1 (px logicos) | Cabe P1 | Sobra P1 (% do quadro) | Falta P1 (px logicos) | Cabe P2 | Fonte fisica P2 (px) | Fator de ampliacao P2 | Sobra P2 (% do quadro) | Falta P2 (px logicos) | Janelas sem x1 em P1 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 320x180 | 10 | 20 a 60 | 1 | 4 a 18 | 44 | 15/15 | 0 a 0 | 0 | 15/15 | 29,58 a 60 | 1 | 0 a 0 | 0 | 0 |
| 384x216 | 10 | 20 a 50 | 1 | 5 a 18 | 44 | 15/15 | 31 a 31 | 0 | 15/15 | 24,65 a 50 | 1 | 31 a 31 | 0 | 0 |
| 480x270 | 10 a 20 | 20 a 40 | 1 a 2 | 6 a 36 | 44 a 88 | 14/15 | 56 a 56 | largura 160 / altura 90 | 15/15 | 19,72 a 40 | 1 | 56 a 56 | 0 | 0 |
| 640x360 | 10 a 20 | 10 a 30 | 1 a 2 | 8 a 36 | 44 a 88 | 15/15 | 0 a 75 | 0 | 15/15 | 15,66 a 30 | 1 a 2 | 0 a 75 | 0 | 0 |
| 960x540 | 10 a 20 | 10 a 20 | 1 a 2 | 12 a 36 | 44 a 88 | 14/15 | 56 a 89 | 0 | 15/15 | 11,02 a 28,44 | 1 a 2 | 56 a 89 | 0 | 1 |
| 1280x720 | 10 a 20 | 10 a 20 | 1 a 2 | 24 a 36 | 44 a 88 | 9/15 | 75 a 94 | 0 | 15/15 | 10,67 a 24,79 | 1 a 3 | 44 a 94 | 0 | 6 |

Ressalva (linha 384x216, "Cabe P1/P2" 15/15): so por area; a montagem contradiz (ver `index.md` sec. 6).

### 5. Aviario: celular

| Opcao | Fonte logica P1 (px) | Fonte fisica P1 (px) | Fator de ampliacao P1 | Alvo exigido (px logicos) | Menor alvo da tela x fator P1 (px logicos) | Cabe P1 | Sobra P1 (% do quadro) | Falta P1 (px logicos) | Cabe P2 | Fonte fisica P2 (px) | Fator de ampliacao P2 | Sobra P2 (% do quadro) | Falta P2 (px logicos) | Janelas sem x1 em P1 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 320x180 | 10 | 40 a 80 | 1 | 21 a 26 | 44 | 18/18 | 0 a 0 | 0 | 18/18 | 40 a 89,58 | 1 | 0 a 0 | 0 | 0 |
| 384x216 | 10 | 30 a 70 | 1 | 26 a 34 | 44 | 18/18 | 31 a 31 | 0 | 18/18 | 33,33 a 74,65 | 1 | 31 a 31 | 0 | 0 |
| 480x270 | 10 | 20 a 50 | 1 a 1,1 | 32 a 48 | 44 a 48,4 | 18/18 | 46 a 56 | 0 | 18/18 | 26,67 a 59,72 | 1 | 56 a 56 | 0 | 0 |
| 640x360 | 10 a 20 | 20 a 60 | 1 a 2 | 42 a 60 | 44 a 88 | 18/18 | 0 a 75 | 0 | 18/18 | 20 a 44,79 | 1 a 1,1 | 70 a 75 | 0 | 0 |
| 960x540 | 20 | 20 a 40 | 2 a 2,19 | 72 a 96 | 88 a 96,36 | 18/18 | 47 a 56 | 0 | 18/18 | 26,67 a 59,72 | 2 | 56 a 56 | 0 | 0 |
| 1280x720 | 20 a 40 | 20 a 40 | 2 a 4,1 | 84 a 180 | 88 a 180,4 | 17/18 | 0 a 75 | largura 32 / altura 18 | 18/18 | 20 a 44,79 | 2 a 2,19 | 70 a 75 | 0 | 0 |

Ressalva (linha 384x216, "Cabe P1/P2" 18/18): so por area; a montagem contradiz (ver `index.md` sec. 6).

### 5. Aviario: computador/navegador

| Opcao | Fonte logica P1 (px) | Fonte fisica P1 (px) | Fator de ampliacao P1 | Alvo exigido (px logicos) | Menor alvo da tela x fator P1 (px logicos) | Cabe P1 | Sobra P1 (% do quadro) | Falta P1 (px logicos) | Cabe P2 | Fonte fisica P2 (px) | Fator de ampliacao P2 | Sobra P2 (% do quadro) | Falta P2 (px logicos) | Janelas sem x1 em P1 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 320x180 | 10 | 20 a 60 | 1 | 4 a 18 | 44 | 15/15 | 0 a 0 | 0 | 15/15 | 29,58 a 60 | 1 | 0 a 0 | 0 | 0 |
| 384x216 | 10 | 20 a 50 | 1 | 5 a 18 | 44 | 15/15 | 31 a 31 | 0 | 15/15 | 24,65 a 50 | 1 | 31 a 31 | 0 | 0 |
| 480x270 | 10 a 20 | 20 a 40 | 1 a 2 | 6 a 36 | 44 a 88 | 14/15 | 56 a 56 | largura 160 / altura 90 | 15/15 | 19,72 a 40 | 1 | 56 a 56 | 0 | 0 |
| 640x360 | 10 a 20 | 10 a 30 | 1 a 2 | 8 a 36 | 44 a 88 | 15/15 | 0 a 75 | 0 | 15/15 | 15,66 a 30 | 1 a 2 | 0 a 75 | 0 | 0 |
| 960x540 | 10 a 20 | 10 a 20 | 1 a 2 | 12 a 36 | 44 a 88 | 14/15 | 56 a 89 | 0 | 15/15 | 11,02 a 28,44 | 1 a 2 | 56 a 89 | 0 | 1 |
| 1280x720 | 10 a 20 | 10 a 20 | 1 a 2 | 24 a 36 | 44 a 88 | 9/15 | 75 a 94 | 0 | 15/15 | 10,67 a 24,79 | 1 a 3 | 44 a 94 | 0 | 6 |

Ressalva (linha 384x216, "Cabe P1/P2" 15/15): so por area; a montagem contradiz (ver `index.md` sec. 6).

### 6. Loja: celular

| Opcao | Fonte logica P1 (px) | Fonte fisica P1 (px) | Fator de ampliacao P1 | Alvo exigido (px logicos) | Menor alvo da tela x fator P1 (px logicos) | Cabe P1 | Sobra P1 (% do quadro) | Falta P1 (px logicos) | Cabe P2 | Fonte fisica P2 (px) | Fator de ampliacao P2 | Sobra P2 (% do quadro) | Falta P2 (px logicos) | Janelas sem x1 em P1 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 320x180 | 10 | 40 a 80 | 1 | 21 a 26 | 30 | 18/18 | 0 a 0 | 0 | 18/18 | 40 a 89,58 | 1 | 0 a 0 | 0 | 0 |
| 384x216 | 10 | 30 a 70 | 1 a 1,14 | 26 a 34 | 30 a 34,2 | 18/18 | 10 a 31 | 0 | 18/18 | 33,33 a 74,65 | 1 | 31 a 31 | 0 | 0 |
| 480x270 | 10 | 20 a 50 | 1,07 a 1,6 | 32 a 48 | 32,1 a 48 | 16/18 | 13 a 49 | largura 32 / altura 18 | 18/18 | 26,67 a 59,72 | 1,04 a 1,2 | 36 a 52 | 0 | 0 |
| 640x360 | 10 a 20 | 20 a 60 | 1,4 a 2 | 42 a 60 | 42 a 60 | 18/18 | 0 a 51 | 0 | 18/18 | 20 a 44,79 | 1,37 a 1,6 | 36 a 53 | 0 | 0 |
| 960x540 | 20 | 20 a 40 | 2,4 a 3,2 | 72 a 96 | 72 a 96 | 14/18 | 0 a 36 | largura 64 / altura 36 | 18/18 | 26,67 a 59,72 | 2,04 a 2,4 | 36 a 54 | 0 | 0 |
| 1280x720 | 20 a 40 | 20 a 40 | 2,8 a 6 | 84 a 180 | 84 a 180 | 11/18 | 36 a 51 | largura 640 / altura 360 | 18/18 | 20 a 44,79 | 2,7 a 3,2 | 36 a 54 | 0 | 0 |

### 6. Loja: computador/navegador

| Opcao | Fonte logica P1 (px) | Fonte fisica P1 (px) | Fator de ampliacao P1 | Alvo exigido (px logicos) | Menor alvo da tela x fator P1 (px logicos) | Cabe P1 | Sobra P1 (% do quadro) | Falta P1 (px logicos) | Cabe P2 | Fonte fisica P2 (px) | Fator de ampliacao P2 | Sobra P2 (% do quadro) | Falta P2 (px logicos) | Janelas sem x1 em P1 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 320x180 | 10 | 20 a 60 | 1 | 4 a 18 | 30 | 15/15 | 0 a 0 | 0 | 15/15 | 29,58 a 60 | 1 | 0 a 0 | 0 | 0 |
| 384x216 | 10 | 20 a 50 | 1 | 5 a 18 | 30 | 15/15 | 31 a 31 | 0 | 15/15 | 24,65 a 50 | 1 | 31 a 31 | 0 | 0 |
| 480x270 | 10 a 20 | 20 a 40 | 1 a 2 | 6 a 36 | 30 a 60 | 14/15 | 56 a 56 | largura 160 / altura 90 | 15/15 | 19,72 a 40 | 1 | 56 a 56 | 0 | 0 |
| 640x360 | 10 a 20 | 10 a 30 | 1 a 2 | 8 a 36 | 30 a 60 | 15/15 | 0 a 75 | 0 | 15/15 | 15,66 a 30 | 1 a 2 | 0 a 75 | 0 | 0 |
| 960x540 | 10 a 20 | 10 a 20 | 1 a 2 | 12 a 36 | 30 a 60 | 14/15 | 56 a 89 | 0 | 15/15 | 11,02 a 28,44 | 1 a 2 | 56 a 89 | 0 | 1 |
| 1280x720 | 10 a 20 | 10 a 20 | 1 a 2 | 24 a 36 | 30 a 60 | 9/15 | 75 a 94 | 0 | 15/15 | 10,67 a 24,79 | 1 a 3 | 44 a 94 | 0 | 6 |

### 7. Rei dos galos: celular

| Opcao | Fonte logica P1 (px) | Fonte fisica P1 (px) | Fator de ampliacao P1 | Alvo exigido (px logicos) | Menor alvo da tela x fator P1 (px logicos) | Cabe P1 | Sobra P1 (% do quadro) | Falta P1 (px logicos) | Cabe P2 | Fonte fisica P2 (px) | Fator de ampliacao P2 | Sobra P2 (% do quadro) | Falta P2 (px logicos) | Janelas sem x1 em P1 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 320x180 | 10 | 40 a 80 | 1 | 21 a 26 | 44 | 18/18 | 0 a 0 | 0 | 18/18 | 40 a 89,58 | 1 | 0 a 0 | 0 | 0 |
| 384x216 | 10 | 30 a 70 | 1 | 26 a 34 | 44 | 18/18 | 31 a 31 | 0 | 18/18 | 33,33 a 74,65 | 1 | 31 a 31 | 0 | 0 |
| 480x270 | 10 | 20 a 50 | 1 a 1,1 | 32 a 48 | 44 a 48,4 | 18/18 | 46 a 56 | 0 | 18/18 | 26,67 a 59,72 | 1 | 56 a 56 | 0 | 0 |
| 640x360 | 10 a 20 | 20 a 60 | 1 a 2 | 42 a 60 | 44 a 88 | 18/18 | 0 a 75 | 0 | 18/18 | 20 a 44,79 | 1 a 1,1 | 70 a 75 | 0 | 0 |
| 960x540 | 20 | 20 a 40 | 2 a 2,19 | 72 a 96 | 88 a 96,36 | 18/18 | 47 a 56 | 0 | 18/18 | 26,67 a 59,72 | 2 | 56 a 56 | 0 | 0 |
| 1280x720 | 20 a 40 | 20 a 40 | 2 a 4,1 | 84 a 180 | 88 a 180,4 | 17/18 | 0 a 75 | largura 32 / altura 18 | 18/18 | 20 a 44,79 | 2 a 2,19 | 70 a 75 | 0 | 0 |

Ressalva (linha 384x216, "Cabe P1/P2" 18/18): so por area; a montagem contradiz (ver `index.md` sec. 6).

### 7. Rei dos galos: computador/navegador

| Opcao | Fonte logica P1 (px) | Fonte fisica P1 (px) | Fator de ampliacao P1 | Alvo exigido (px logicos) | Menor alvo da tela x fator P1 (px logicos) | Cabe P1 | Sobra P1 (% do quadro) | Falta P1 (px logicos) | Cabe P2 | Fonte fisica P2 (px) | Fator de ampliacao P2 | Sobra P2 (% do quadro) | Falta P2 (px logicos) | Janelas sem x1 em P1 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 320x180 | 10 | 20 a 60 | 1 | 4 a 18 | 44 | 15/15 | 0 a 0 | 0 | 15/15 | 29,58 a 60 | 1 | 0 a 0 | 0 | 0 |
| 384x216 | 10 | 20 a 50 | 1 | 5 a 18 | 44 | 15/15 | 31 a 31 | 0 | 15/15 | 24,65 a 50 | 1 | 31 a 31 | 0 | 0 |
| 480x270 | 10 a 20 | 20 a 40 | 1 a 2 | 6 a 36 | 44 a 88 | 14/15 | 56 a 56 | largura 160 / altura 90 | 15/15 | 19,72 a 40 | 1 | 56 a 56 | 0 | 0 |
| 640x360 | 10 a 20 | 10 a 30 | 1 a 2 | 8 a 36 | 44 a 88 | 15/15 | 0 a 75 | 0 | 15/15 | 15,66 a 30 | 1 a 2 | 0 a 75 | 0 | 0 |
| 960x540 | 10 a 20 | 10 a 20 | 1 a 2 | 12 a 36 | 44 a 88 | 14/15 | 56 a 89 | 0 | 15/15 | 11,02 a 28,44 | 1 a 2 | 56 a 89 | 0 | 1 |
| 1280x720 | 10 a 20 | 10 a 20 | 1 a 2 | 24 a 36 | 44 a 88 | 9/15 | 75 a 94 | 0 | 15/15 | 10,67 a 24,79 | 1 a 3 | 44 a 94 | 0 | 6 |

Ressalva (linha 384x216, "Cabe P1/P2" 15/15): so por area; a montagem contradiz (ver `index.md` sec. 6).

### 8. Apostas/HUD: celular

| Opcao | Fonte logica P1 (px) | Fonte fisica P1 (px) | Fator de ampliacao P1 | Alvo exigido (px logicos) | Menor alvo da tela x fator P1 (px logicos) | Cabe P1 | Sobra P1 (% do quadro) | Falta P1 (px logicos) | Cabe P2 | Fonte fisica P2 (px) | Fator de ampliacao P2 | Sobra P2 (% do quadro) | Falta P2 (px logicos) | Janelas sem x1 em P1 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 320x180 | 10 | 40 a 80 | 1 | sem alvo | - | 18/18 | 88 a 88 | 0 | 18/18 | 40 a 89,58 | 1 | 88 a 88 | 0 | 0 |
| 384x216 | 10 | 30 a 70 | 1 | sem alvo | - | 18/18 | 92 a 92 | 0 | 18/18 | 33,33 a 74,65 | 1 | 92 a 92 | 0 | 0 |
| 480x270 | 10 | 20 a 50 | 1 | sem alvo | - | 18/18 | 95 a 95 | 0 | 18/18 | 26,67 a 59,72 | 1 | 95 a 95 | 0 | 0 |
| 640x360 | 10 a 20 | 20 a 60 | 1 a 2 | sem alvo | - | 18/18 | 88 a 97 | 0 | 18/18 | 20 a 44,79 | 1 | 97 a 97 | 0 | 0 |
| 960x540 | 20 | 20 a 40 | 2 | sem alvo | - | 18/18 | 95 a 95 | 0 | 18/18 | 26,67 a 59,72 | 2 | 95 a 95 | 0 | 0 |
| 1280x720 | 20 a 40 | 20 a 40 | 2 a 4 | sem alvo | - | 18/18 | 88 a 97 | 0 | 18/18 | 20 a 44,79 | 2 | 97 a 97 | 0 | 0 |

### 8. Apostas/HUD: computador/navegador

| Opcao | Fonte logica P1 (px) | Fonte fisica P1 (px) | Fator de ampliacao P1 | Alvo exigido (px logicos) | Menor alvo da tela x fator P1 (px logicos) | Cabe P1 | Sobra P1 (% do quadro) | Falta P1 (px logicos) | Cabe P2 | Fonte fisica P2 (px) | Fator de ampliacao P2 | Sobra P2 (% do quadro) | Falta P2 (px logicos) | Janelas sem x1 em P1 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 320x180 | 10 | 20 a 60 | 1 | sem alvo | - | 15/15 | 88 a 88 | 0 | 15/15 | 29,58 a 60 | 1 | 88 a 88 | 0 | 0 |
| 384x216 | 10 | 20 a 50 | 1 | sem alvo | - | 15/15 | 92 a 92 | 0 | 15/15 | 24,65 a 50 | 1 | 92 a 92 | 0 | 0 |
| 480x270 | 10 a 20 | 20 a 40 | 1 a 2 | sem alvo | - | 15/15 | 78 a 95 | 0 | 15/15 | 19,72 a 40 | 1 | 95 a 95 | 0 | 0 |
| 640x360 | 10 a 20 | 10 a 30 | 1 a 2 | sem alvo | - | 15/15 | 88 a 97 | 0 | 15/15 | 15,66 a 30 | 1 a 2 | 88 a 97 | 0 | 0 |
| 960x540 | 10 a 20 | 10 a 20 | 1 a 2 | sem alvo | - | 14/15 | 95 a 99 | 0 | 15/15 | 11,02 a 28,44 | 1 a 2 | 95 a 99 | 0 | 1 |
| 1280x720 | 10 a 20 | 10 a 20 | 1 a 2 | sem alvo | - | 9/15 | 97 a 99 | 0 | 15/15 | 10,67 a 24,79 | 1 a 3 | 93 a 99 | 0 | 6 |

### 9. Luta/HUD: celular

| Opcao | Fonte logica P1 (px) | Fonte fisica P1 (px) | Fator de ampliacao P1 | Alvo exigido (px logicos) | Menor alvo da tela x fator P1 (px logicos) | Cabe P1 | Sobra P1 (% do quadro) | Falta P1 (px logicos) | Cabe P2 | Fonte fisica P2 (px) | Fator de ampliacao P2 | Sobra P2 (% do quadro) | Falta P2 (px logicos) | Janelas sem x1 em P1 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 320x180 | 10 | 40 a 80 | 1 a 1,09 | 21 a 26 | 24 a 26,16 | 18/18 | 88 a 90 | 0 | 18/18 | 40 a 89,58 | 1 | 90 a 90 | 0 | 0 |
| 384x216 | 10 | 30 a 70 | 1,09 a 1,42 | 26 a 34 | 26,16 a 34,08 | 18/18 | 86 a 92 | 0 | 18/18 | 33,33 a 74,65 | 1,05 a 1,21 | 90 a 92 | 0 | 0 |
| 480x270 | 10 | 20 a 50 | 1,34 a 2 | 32 a 48 | 32,16 a 48 | 18/18 | 82 a 92 | 0 | 18/18 | 26,67 a 59,72 | 1,3 a 1,5 | 90 a 92 | 0 | 0 |
| 640x360 | 10 a 20 | 20 a 60 | 1,75 a 2,5 | 42 a 60 | 42 a 60 | 18/18 | 84 a 92 | 0 | 18/18 | 20 a 44,79 | 1,71 a 2 | 90 a 93 | 0 | 0 |
| 960x540 | 20 | 20 a 40 | 3 a 4 | 72 a 96 | 72 a 96 | 18/18 | 82 a 90 | 0 | 18/18 | 26,67 a 59,72 | 2,55 a 3 | 90 a 93 | 0 | 0 |
| 1280x720 | 20 a 40 | 20 a 40 | 3,5 a 7,5 | 84 a 180 | 84 a 180 | 18/18 | 64 a 92 | 0 | 18/18 | 20 a 44,79 | 3,38 a 4 | 90 a 93 | 0 | 0 |

### 9. Luta/HUD: computador/navegador

| Opcao | Fonte logica P1 (px) | Fonte fisica P1 (px) | Fator de ampliacao P1 | Alvo exigido (px logicos) | Menor alvo da tela x fator P1 (px logicos) | Cabe P1 | Sobra P1 (% do quadro) | Falta P1 (px logicos) | Cabe P2 | Fonte fisica P2 (px) | Fator de ampliacao P2 | Sobra P2 (% do quadro) | Falta P2 (px logicos) | Janelas sem x1 em P1 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 320x180 | 10 | 20 a 60 | 1 | sem alvo | - | 15/15 | 90 a 90 | 0 | 15/15 | 29,58 a 60 | 1 | 90 a 90 | 0 | 0 |
| 384x216 | 10 | 20 a 50 | 1 | sem alvo | - | 15/15 | 93 a 93 | 0 | 15/15 | 24,65 a 50 | 1 | 93 a 93 | 0 | 0 |
| 480x270 | 10 a 20 | 20 a 40 | 1 a 2 | sem alvo | - | 15/15 | 82 a 95 | 0 | 15/15 | 19,72 a 40 | 1 | 95 a 95 | 0 | 0 |
| 640x360 | 10 a 20 | 10 a 30 | 1 a 2 | sem alvo | - | 15/15 | 90 a 97 | 0 | 15/15 | 15,66 a 30 | 1 a 2 | 90 a 97 | 0 | 0 |
| 960x540 | 10 a 20 | 10 a 20 | 1 a 2 | sem alvo | - | 14/15 | 95 a 99 | 0 | 15/15 | 11,02 a 28,44 | 1 a 2 | 95 a 99 | 0 | 1 |
| 1280x720 | 10 a 20 | 10 a 20 | 1 a 2 | sem alvo | - | 9/15 | 97 a 99 | 0 | 15/15 | 10,67 a 24,79 | 1 a 3 | 94 a 99 | 0 | 6 |

### 10. Luta concluida: celular

| Opcao | Fonte logica P1 (px) | Fonte fisica P1 (px) | Fator de ampliacao P1 | Alvo exigido (px logicos) | Menor alvo da tela x fator P1 (px logicos) | Cabe P1 | Sobra P1 (% do quadro) | Falta P1 (px logicos) | Cabe P2 | Fonte fisica P2 (px) | Fator de ampliacao P2 | Sobra P2 (% do quadro) | Falta P2 (px logicos) | Janelas sem x1 em P1 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 320x180 | 10 | 40 a 80 | 1 | 21 a 26 | 44 | 18/18 | 2 a 2 | 0 | 18/18 | 40 a 89,58 | 1 | 2 a 2 | 0 | 0 |
| 384x216 | 10 | 30 a 70 | 1 | 26 a 34 | 44 | 18/18 | 32 a 32 | 0 | 18/18 | 33,33 a 74,65 | 1 | 32 a 32 | 0 | 0 |
| 480x270 | 10 | 20 a 50 | 1 a 1,1 | 32 a 48 | 44 a 48,4 | 18/18 | 47 a 57 | 0 | 18/18 | 26,67 a 59,72 | 1 | 57 a 57 | 0 | 0 |
| 640x360 | 10 a 20 | 20 a 60 | 1 a 2 | 42 a 60 | 44 a 88 | 18/18 | 2 a 76 | 0 | 18/18 | 20 a 44,79 | 1 a 1,1 | 70 a 76 | 0 | 0 |
| 960x540 | 20 | 20 a 40 | 2 a 2,19 | 72 a 96 | 88 a 96,36 | 18/18 | 48 a 57 | 0 | 18/18 | 26,67 a 59,72 | 2 | 57 a 57 | 0 | 0 |
| 1280x720 | 20 a 40 | 20 a 40 | 2 a 4,1 | 84 a 180 | 88 a 180,4 | 17/18 | 2 a 76 | largura 32 / altura 2 | 18/18 | 20 a 44,79 | 2 a 2,19 | 71 a 76 | 0 | 0 |

### 10. Luta concluida: computador/navegador

| Opcao | Fonte logica P1 (px) | Fonte fisica P1 (px) | Fator de ampliacao P1 | Alvo exigido (px logicos) | Menor alvo da tela x fator P1 (px logicos) | Cabe P1 | Sobra P1 (% do quadro) | Falta P1 (px logicos) | Cabe P2 | Fonte fisica P2 (px) | Fator de ampliacao P2 | Sobra P2 (% do quadro) | Falta P2 (px logicos) | Janelas sem x1 em P1 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 320x180 | 10 | 20 a 60 | 1 | 4 a 18 | 44 | 15/15 | 2 a 2 | 0 | 15/15 | 29,58 a 60 | 1 | 2 a 2 | 0 | 0 |
| 384x216 | 10 | 20 a 50 | 1 | 5 a 18 | 44 | 15/15 | 32 a 32 | 0 | 15/15 | 24,65 a 50 | 1 | 32 a 32 | 0 | 0 |
| 480x270 | 10 a 20 | 20 a 40 | 1 a 2 | 6 a 36 | 44 a 88 | 14/15 | 57 a 57 | largura 160 / altura 82 | 15/15 | 19,72 a 40 | 1 | 57 a 57 | 0 | 0 |
| 640x360 | 10 a 20 | 10 a 30 | 1 a 2 | 8 a 36 | 44 a 88 | 15/15 | 2 a 76 | 0 | 15/15 | 15,66 a 30 | 1 a 2 | 2 a 76 | 0 | 0 |
| 960x540 | 10 a 20 | 10 a 20 | 1 a 2 | 12 a 36 | 44 a 88 | 14/15 | 57 a 89 | 0 | 15/15 | 11,02 a 28,44 | 1 a 2 | 57 a 89 | 0 | 1 |
| 1280x720 | 10 a 20 | 10 a 20 | 1 a 2 | 24 a 36 | 44 a 88 | 9/15 | 76 a 94 | 0 | 15/15 | 10,67 a 24,79 | 1 a 3 | 45 a 94 | 0 | 6 |

### 11. Controles de toque: celular

Alvo exigido = `ceil(48 * dpr / k)` px logicos; alvo real do HEAD = 24 px logicos fixos (`24 * k / dpr` dp). "Tocam o anel" = algum dos tres alvos (stick, ataque, slot E3) a menos de `80 * L / 320` do centro `(L/2, 88*A/180)`.

| Opcao | Alvo exigido (px logicos) | Alvo do HEAD fixo em 24: dp real P1 | Alvo do HEAD fixo em 24: dp real P2 | Janelas P1 em que o alvo fixo fica < 48 dp | Tocam o anel P1 | Tocam o anel P2 | Janelas sem x1 em P1 |
|---|---|---|---|---|---|---|---|
| 320x180 | 21 a 26 | 44,8 a 56 | 48 a 57,3 | 1/18 | 0/18 | 0/18 | 0 |
| 384x216 | 26 a 34 | 34,3 a 44,8 | 40 a 47,8 | 18/18 | 0/18 | 0/18 | 0 |
| 480x270 | 32 a 48 | 24 a 36 | 32 a 38,2 | 18/18 | 0/18 | 0/18 | 0 |
| 640x360 | 42 a 60 | 19,2 a 27,4 | 24 a 28,7 | 18/18 | 0/18 | 0/18 | 0 |
| 960x540 | 72 a 96 | 12 a 16 | 16 a 19,1 | 18/18 | 0/18 | 0/18 | 0 |
| 1280x720 | 84 a 180 | 6,4 a 13,7 | 12 a 14,3 | 18/18 | 7/18 | 0/18 | 0 |

No computador/navegador a tela 11 e `n/a`: nao ha controles de toque.


## 6. Invasao do anel pelo HUD (celular e computador)

| Opcao | Plataforma | Apostas invade o anel P1 | Tempo ou pausa invade o anel P1 | Apostas invade o anel P2 | Tempo ou pausa invade o anel P2 |
|---|---|---|---|---|---|
| 320x180 | celular | 18/18 | 18/18 | 18/18 | 18/18 |
| 384x216 | celular | 18/18 | 18/18 | 18/18 | 18/18 |
| 480x270 | celular | 0/18 | 0/18 | 0/18 | 0/18 |
| 640x360 | celular | 3/18 | 3/18 | 0/18 | 0/18 |
| 960x540 | celular | 0/18 | 0/18 | 0/18 | 0/18 |
| 1280x720 | celular | 3/18 | 7/18 | 0/18 | 0/18 |
| 320x180 | computador/navegador | 15/15 | 15/15 | 15/15 | 15/15 |
| 384x216 | computador/navegador | 15/15 | 15/15 | 15/15 | 15/15 |
| 480x270 | computador/navegador | 1/15 | 1/15 | 0/15 | 0/15 |
| 640x360 | computador/navegador | 4/15 | 4/15 | 1/15 | 1/15 |
| 960x540 | computador/navegador | 0/14 | 0/14 | 0/15 | 0/15 |
| 1280x720 | computador/navegador | 0/9 | 0/9 | 0/15 | 0/15 |

Denominador = janelas em que a politica da fator >= 1 (P1) ou qualquer fator (P2).


## 7. Descricao completa do galo (pior caso, 245 caracteres)

Teste so por area: pede `245*5*12*s2` px2 menos a rolagem atual ampliada (`92*24*r2`) e compara com a sobra do quadro depois de ampliar o layout inteiro; supoe reflow livre dentro da sobra. **Correcao pela montagem com o layout real:** em 384x216 a descricao do pior caso NAO cabe (painel e selecao mostram 3 de 9 linhas; coluna util de 156x36 px); a linha "384x216 cabe 18/18" abaixo vale so por area e nao vale no layout real (ver `index.md`).

| Opcao | Plataforma | Cabe P1 | Cabe P2 | Area pedida a mais P1 (px2) | Sobra do quadro P1 (px2; negativa = falta) |
|---|---|---|---|---|---|
| 320x180 | celular | 0/18 | 0/18 | 12492 a 12492 | 0 a 0 |
| 384x216 | celular | 18/18 | 18/18 | 12492 a 12492 | 25344 a 25344 |
| 480x270 | celular | 18/18 | 18/18 | 12028 a 12492 | 59904 a 72000 |
| 640x360 | celular | 15/18 | 18/18 | 12028 a 49968 | 0 a 172800 |
| 960x540 | celular | 18/18 | 18/18 | 48210 a 49968 | 242145 a 288000 |
| 1280x720 | celular | 15/18 | 18/18 | 48210 a 199872 | -46656 a 691200 |
| 320x180 | computador/navegador | 0/15 | 0/15 | 12492 a 12492 | 0 a 0 |
| 384x216 | computador/navegador | 15/15 | 15/15 | 12492 a 12492 | 25344 a 25344 |
| 480x270 | computador/navegador | 14/15 | 15/15 | 12492 a 49968 | -100800 a 72000 |
| 640x360 | computador/navegador | 11/15 | 14/15 | 12492 a 49968 | 0 a 172800 |
| 960x540 | computador/navegador | 14/15 | 15/15 | 12492 a 49968 | 288000 a 460800 |
| 1280x720 | computador/navegador | 9/15 | 15/15 | 12492 a 49968 | 691200 a 864000 |

Ressalva (secao 7, linhas 384x216 celular e computador/navegador, "Cabe P1/P2" 18/18 e 15/15): so por area; a montagem contradiz (ver `index.md` sec. 6).

## 8. Telas recuperadas, por opcao e politica

Nota: para 384x216, as linhas desta secao (9 de 11, 11 de 11, 8 de 10, 10 de 10 e as colunas "Fora") valem so por area; a montagem contradiz. O valor do layout real e o do `index.md` sec. 6: 384x216 nao recupera as telas 4, 5 e 7 (6 de 11 no celular, 5 de 10 no computador).

"Com anel" aplica o criterio de que o HUD nao invade o anel (premissa a confirmar, secao 2); "sem anel" so aplica cabe e descricao. O anel dos controles de toque (tela 11) vale nos dois: o codigo ja o aplica. Em todas as janelas da plataforma.

| Opcao | Plataforma | Politica | Recupera com anel | Fora (com anel) | Recupera sem anel no HUD | Fora (sem anel) | Janelas com todas as telas recuperadas (com anel) |
|---|---|---|---|---|---|---|---|
| 320x180 | celular | P1 | 6 de 11 | 4, 5, 7, 8, 9 | 8 de 11 | 4, 5, 7 | 0/18 |
| 320x180 | celular | P2 | 6 de 11 | 4, 5, 7, 8, 9 | 8 de 11 | 4, 5, 7 | 0/18 |
| 384x216 | celular | P1 | 9 de 11 | 8, 9 | 11 de 11 | - | 0/18 |
| 384x216 | celular | P2 | 9 de 11 | 8, 9 | 11 de 11 | - | 0/18 |
| 480x270 | celular | P1 | 8 de 11 | 2, 3, 6 | 8 de 11 | 2, 3, 6 | 16/18 |
| 480x270 | celular | P2 | 11 de 11 | - | 11 de 11 | - | 18/18 |
| 640x360 | celular | P1 | 6 de 11 | 4, 5, 7, 8, 9 | 8 de 11 | 4, 5, 7 | 15/18 |
| 640x360 | celular | P2 | 11 de 11 | - | 11 de 11 | - | 18/18 |
| 960x540 | celular | P1 | 8 de 11 | 2, 3, 6 | 8 de 11 | 2, 3, 6 | 14/18 |
| 960x540 | celular | P2 | 11 de 11 | - | 11 de 11 | - | 18/18 |
| 1280x720 | celular | P1 | 0 de 11 | 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11 | 2 de 11 | 1, 2, 3, 4, 5, 6, 7, 10, 11 | 11/18 |
| 1280x720 | celular | P2 | 11 de 11 | - | 11 de 11 | - | 18/18 |
| 320x180 | computador/navegador | P1 | 5 de 10 | 4, 5, 7, 8, 9 | 7 de 10 | 4, 5, 7 | 0/15 |
| 320x180 | computador/navegador | P2 | 5 de 10 | 4, 5, 7, 8, 9 | 7 de 10 | 4, 5, 7 | 0/15 |
| 384x216 | computador/navegador | P1 | 8 de 10 | 8, 9 | 10 de 10 | - | 0/15 |
| 384x216 | computador/navegador | P2 | 8 de 10 | 8, 9 | 10 de 10 | - | 0/15 |
| 480x270 | computador/navegador | P1 | 0 de 10 | 1, 2, 3, 4, 5, 6, 7, 8, 9, 10 | 2 de 10 | 1, 2, 3, 4, 5, 6, 7, 10 | 14/15 |
| 480x270 | computador/navegador | P2 | 10 de 10 | - | 10 de 10 | - | 15/15 |
| 640x360 | computador/navegador | P1 | 5 de 10 | 4, 5, 7, 8, 9 | 7 de 10 | 4, 5, 7 | 11/15 |
| 640x360 | computador/navegador | P2 | 5 de 10 | 4, 5, 7, 8, 9 | 7 de 10 | 4, 5, 7 | 14/15 |
| 960x540 | computador/navegador | P1 | 0 de 10 | 1, 2, 3, 4, 5, 6, 7, 8, 9, 10 | 0 de 10 | 1, 2, 3, 4, 5, 6, 7, 8, 9, 10 | 14/15 |
| 960x540 | computador/navegador | P2 | 10 de 10 | - | 10 de 10 | - | 15/15 |
| 1280x720 | computador/navegador | P1 | 0 de 10 | 1, 2, 3, 4, 5, 6, 7, 8, 9, 10 | 0 de 10 | 1, 2, 3, 4, 5, 6, 7, 8, 9, 10 | 9/15 |
| 1280x720 | computador/navegador | P2 | 10 de 10 | - | 10 de 10 | - | 15/15 |

Ressalva (linhas 384x216, celular e computador/navegador, P1 e P2, e as colunas "Fora"): so por area; a montagem contradiz (ver `index.md` sec. 6).

## 9. Linhas do S23 Ultra (duas leituras; cada uma e so uma janela entre as 18)

Nota: para 384x216, o "9 de 11" das leituras A e B vale so por area; o valor do layout real e o do `index.md` sec. 6 (6 de 11 no celular).

| Opcao | Leitura | Politica | Fator | Texto de 10 px logicos em dp | Alvo 48 dp em px logicos | Fonte logica minima para 10 dp | Telas recuperadas (das 11, com anel) |
|---|---|---|---|---|---|---|---|
| 320x180 | S23 leitura A | P1 | 8 | 21,33 | 23 | 10 | 6 de 11 |
| 320x180 | S23 leitura A | P2 | 8 | 21,33 | 23 | 10 | 6 de 11 |
| 384x216 | S23 leitura A | P1 | 6 | 16 | 30 | 10 | 9 de 11 |
| 384x216 | S23 leitura A | P2 | 6,67 | 17,78 | 27 | 10 | 9 de 11 |
| 480x270 | S23 leitura A | P1 | 5 | 13,33 | 36 | 10 | 11 de 11 |
| 480x270 | S23 leitura A | P2 | 5,33 | 14,22 | 34 | 10 | 11 de 11 |
| 640x360 | S23 leitura A | P1 | 4 | 10,67 | 45 | 10 | 11 de 11 |
| 640x360 | S23 leitura A | P2 | 4 | 10,67 | 45 | 10 | 11 de 11 |
| 960x540 | S23 leitura A | P1 | 2 | 5,33 | 90 | 20 | 11 de 11 |
| 960x540 | S23 leitura A | P2 | 2,67 | 7,11 | 68 | 20 | 11 de 11 |
| 1280x720 | S23 leitura A | P1 | 2 | 5,33 | 90 | 20 | 11 de 11 |
| 1280x720 | S23 leitura A | P2 | 2 | 5,33 | 90 | 20 | 11 de 11 |
| 320x180 | S23 leitura B | P1 | 8 | 22,86 | 21 | 10 | 6 de 11 |
| 320x180 | S23 leitura B | P2 | 8,01 | 22,89 | 21 | 10 | 6 de 11 |
| 384x216 | S23 leitura B | P1 | 6 | 17,14 | 28 | 10 | 9 de 11 |
| 384x216 | S23 leitura B | P2 | 6,68 | 19,07 | 26 | 10 | 9 de 11 |
| 480x270 | S23 leitura B | P1 | 5 | 14,29 | 34 | 10 | 11 de 11 |
| 480x270 | S23 leitura B | P2 | 5,34 | 15,26 | 32 | 10 | 11 de 11 |
| 640x360 | S23 leitura B | P1 | 4 | 11,43 | 42 | 10 | 11 de 11 |
| 640x360 | S23 leitura B | P2 | 4,01 | 11,44 | 42 | 10 | 11 de 11 |
| 960x540 | S23 leitura B | P1 | 2 | 5,71 | 84 | 20 | 11 de 11 |
| 960x540 | S23 leitura B | P2 | 2,67 | 7,63 | 63 | 20 | 11 de 11 |
| 1280x720 | S23 leitura B | P1 | 2 | 5,71 | 84 | 20 | 11 de 11 |
| 1280x720 | S23 leitura B | P2 | 2 | 5,72 | 84 | 20 | 11 de 11 |

Leitura das linhas do S23: a ordem das opcoes e a mesma nas duas leituras (A: 384 de altura, dpr 3,75; B: 412, dpr 3,5); o S23 e
uma janela entre as 18 do celular e nao decide nada sozinho.

## 10. Conclusao por opcao, em uma linha

"Recupera N de M" = telas recuperadas em **todas** as janelas da plataforma (criterio da secao 1, item 6). M = 11 no celular
(inclui os controles de toque) e 10 no computador (a tela 11 nao existe la). Cada linha traz o resultado **com** o criterio de anel
do HUD e **sem** ele (premissa do doc), e entre parenteses as janelas em que todas as telas ficam recuperadas ao mesmo tempo (com anel).

Celular (18 janelas):

- **320x180:** P1 e P2 recuperam 6 de 11 com anel (fora 4, 5, 7, 8, 9) e 8 de 11 sem (fora 4, 5, 7: descricao completa); 0/18; sobra de 0% a 2% do quadro.
- **384x216:** P1 e P2 recuperam 9 de 11 com anel (fora 8 e 9) e 11 de 11 sem; 0/18 (o anel do HUD derruba todas as janelas). Ressalva: so por area; a montagem contradiz (ver `index.md` sec. 6: 6 de 11, fora 4, 5, 7, 8, 9).
- **480x270:** P1 recupera 8 de 11 (fora 2, 3, 6: alvo de 48 dp com menor alvo de 30; igual sem anel; 16/18); P2 recupera 11 de 11 (18/18).
- **640x360:** P1 recupera 6 de 11 com anel (fora 4, 5, 7, 8, 9) e 8 sem (fora 4, 5, 7; 15/18); P2 recupera 11 de 11 (18/18).
- **960x540:** P1 recupera 8 de 11 (fora 2, 3, 6; igual sem anel; 14/18); P2 recupera 11 de 11 (18/18).
- **1280x720:** P1 recupera 0 de 11 com anel e 2 de 11 sem (11/18); P2 recupera 11 de 11 (18/18).

Computador/navegador (15 janelas):

- **320x180:** P1 e P2 recuperam 5 de 10 com anel (fora 4, 5, 7, 8, 9) e 7 de 10 sem (fora 4, 5, 7); 0/15.
- **384x216:** P1 e P2 recuperam 8 de 10 com anel (fora 8 e 9) e 10 de 10 sem; 0/15. Ressalva: so por area; a montagem contradiz (ver `index.md` sec. 6: 5 de 10, fora 4, 5, 7, 8, 9).
- **480x270:** P1 recupera 0 de 10 com anel e 2 sem, porque a janela maximizada de 1280x720 com dpr 1,5 cai em `k = 1` e `r = 2` (14/15 janelas recuperam as 10); P2 recupera 10 de 10 (15/15).
- **640x360:** P1 recupera 5 de 10 com anel e 7 sem (fora 4, 5, 7 sem anel; 11/15); P2 recupera 5 e 7 (14/15; o "5" vem de **uma** janela, a de 1280x720 maximizada com dpr 1,5, onde `dpr/k = 1,0135` e o `ceil` dobra o layout: ver secao 11, item 1).
- **960x540:** P1 recupera 0 de 10 (a mesma janela cai em `k < 1`; 14/15); P2 recupera 10 de 10 (15/15).
- **1280x720:** P1 recupera 0 de 10 (6 das 15 janelas nao cabem em x1; 9/15); P2 recupera 10 de 10 (15/15, com `k` de 0,74 a 1,5).

Leitura (sem decidir): o que mais separa as opcoes e a **politica de escala**, nao so a resolucao. Com P1 a mesma opcao perde telas em
janelas de `k` baixo (480x270 e acima no celular: o alvo de 48 dp em px logicos, dividido pelo menor alvo da tela, de 30 a 44 px,
pede ampliar o layout acima do que o quadro comporta, e `s` passa de 1 para 2 quando `k < dpr`; 1280x720 no computador: nao cabe em
x1); P2 usa o fator cheio e recupera as telas, ao custo do pixel desigual (nitidez nao medida). As duas opcoes menores (320x180 e
384x216) deixam de fora as telas de **espaco**: em 320x180 a descricao completa pede 12.492 px2 e a sobra e de 0 px2; em 384x216 a
sobra de 25.344 px2 comportaria a descricao so por area (reflow livre); no layout real da montagem ela nao cabe (3 de 9 linhas), entao as telas 4, 5 e 7 ficam fora tambem em 384x216 (correcao registrada em `index.md`), alem do HUD no anel (criterio do doc).

## 11. Nao sei / medir

1. **Minimo de 10 dp para texto.** E a premissa mais sensivel do doc: com `dpr / k = 1,0135` (640x360 em P2, `k = 1,48`, na janela
   maximizada de 1280x720 com dpr 1,5), `ceil` salta de `s = 1` para `s = 2` e dobra o layout; com um minimo de 9 dp o resultado
   muda (`s = ceil(0,9 * dpr / k)`). Fonte do minimo: pedir ao dono (ler texto no S23) ou citar guia de legibilidade.
2. **Largura media de glifo (5 px) e quebra de linha.** A descricao completa depende dela. Medir no Godot com
   `Font.get_string_size` no Ark Pixel 10 e com as 12 descricoes reais.
3. **Fonte so em multiplo de 10.** O codigo ja usa 12 e 8 (`LutaConcluida.gd:31`, `PainelGalo.gd:7-8`); medir se a fonte nao
   multipla de 10 fica legivel (o Ark Pixel e uma fonte bitmap vetorizada).
4. **Reflow.** A caixa envolvente e pessimista; uma tela remontada pode caber onde a caixa nao cabe. A montagem de telas por
   opcao (imagens) responde isso.
5. **HUD e controles de toque no anel.** Dependem de como o mundo escala (premissa: raio `80 * L / 320`, centro `88 * A / 180`) e de
   onde o HUD ancora nas opcoes maiores; as contagens da secao 6 mudaram de uma rodada de calculo para outra ao mover o centro do anel
   em 2 px e ao tirar o fator da pausa do Tempo, ou seja, sao **sensiveis** a essas premissas: ler "invade" so onde a sobra e larga
   (320x180 e 384x216 invadem em todas as janelas; 480x270 em diante e borderline).
6. **`GridGalos` (`menus/grids/`).** Nao lida: dizer se a lista rola e quantos galos cabem por vez depende dela.
7. **Insets da area segura** (notch, barra de gestos) e **embed do itch:** nao entram; o primeiro encolhe a sobra do celular, o
   segundo muda a lista de janelas do computador (`01-medidas-resolucoes.md`, premissa do embed do itch).
8. **Nitidez de P2** com Nearest em `k` fracionario (inclusive `k < 1` no computador): medir no jogo (`04-mundo-ui-separados.md`, secao 6).
9. **Valores maximos dos campos de dinheiro:** `999,99` e a largura de 32 px do HUD; saldo maior nao foi medido (precisa dos limites
   de `Dados`).
10. **Opcoes no computador:** a unica tela de Opcoes existente e a de toque (`menus/Opcoes.tscn:57`); se ela aparece no computador
    sem toque nao foi lido.
11. **Pausa:** o codigo tem 24x24 em 252,0 (`Ringue.gd:35-36,250-253`) e a spec 30x30 em 252,4 (`hud.yaml:16`); o doc mede o menor
    alvo da tela 9 com 24 e o HUD no anel com 30; qual vale e decisao de design.
