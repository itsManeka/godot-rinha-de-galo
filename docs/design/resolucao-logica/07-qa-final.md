# QA final da resolução lógica 480x270 — 2026-12-22

Fecho das conferências do quadro lógico 480x270: o que foi medido, o que foi corrigido, o que ficou com dono e o que
ainda depende do aparelho. Os itens A, V e S são numerados só para referência neste documento. As issues citadas como
`#N` são as do repositório no GitHub.

**A visita ao S23 não aconteceu.** O que aparece como "emulador" foi medido num emulador Android com recorte SIMULADO,
que não é o S23. O que só o aparelho responde está marcado `MANUAL:`.

## Ambiente

| Item | Valor |
|---|---|
| PC | Windows, Godot 4.7.2, Chrome, GPU integrada |
| Emulador | Android 15, Chrome 124, 1080x2316, dpr 3, recorte simulado (furo) |
| Build | export debug. Os releases gerados foram o do ensaio e o publicado no itch; nenhum foi medido |
| Commits | `f20e1f8` (antes das correções) e `06828ab` (com elas) |

Todas as medidas de tela e de desempenho são de export debug ou de Godot nativo em debug.

## Roteiros, bot, testes e itch

Situação: medido; LEIAME e 7 roteiros corrigidos; build publicado no itch; painel `MANUAL:`.

- **Web:** 16 de 16 roteiros passaram em `f20e1f8`, na primeira rodada, e de novo 16 de 16 num export novo de `06828ab`.
- **Bot nativo, ref `4754c25`:** em `f20e1f8` passaram 9 e reprovaram 7. Os 7 são de entrada direta `?tela=`, abrem já
  na tela pedida e não levavam `still: true`. Com o ajuste (em `06828ab`), os 7 passaram no bot e no web. Os outros 9
  não foram repetidos no bot depois do ajuste. O bot pula todo `expect`: passar não prova o estado do jogo.
- **Testes GUT com janela em `06828ab`:** 100 scripts, 957 testes, 956 passando, 29.577 asserts. O único pendente só
  vale para o modo sem janela, onde foi coberto. A verificação final do workspace, com prova de mutação, passou.
- **LEIAME dos roteiros:** as coordenadas do Rei dos Galos e de `tela-menu-inicial` foram corrigidas.

| Roteiro | Web | Bot nativo (lado atual) | Até onde a ref `4754c25` comparou |
|---|---|---|---|
| `aviario` | passou | passou | nada: ficou no menu |
| `loja` | passou | passou | roteiro inteiro |
| `rei-dos-galos` | passou | passou | até o menu |
| `rinha` | passou | passou | menus; a luta não tem baseline |
| `tela-aviario-galos` | passou | passou após `still` | não compara (ref ignora `?tela=`) |
| `tela-hud-ko` | passou | passou após `still` | não compara |
| `tela-menu-inicial` | passou | passou | até o menu |
| `tela-rei-laerte` | passou | passou após `still` | não compara |
| `tela-rei-maneka` | passou | passou após `still` | não compara; 1 vez a ref não gravou print |
| `tela-rei-viniboy` | passou | passou após `still` | não compara |
| `tela-rei-wilk` | passou | passou após `still` | não compara |
| `tela-safe-area-paisagem` | passou | passou | menus; a luta não tem baseline |
| `tela-safe-area-retrato` | passou | passou | até a seleção; `Batalhar` errou na ref |
| `tela-selecao-descricao-longa` | passou | passou | não compara |
| `tela-selecao-galos` | passou | passou após `still` | não compara |
| `toque-luta` | passou | passou | até o menu |

A falta de print da ref em `tela-rei-maneka` aconteceu 1 vez em 3 rodadas, só na ref antiga: sem trabalho.

**Itch:** ensaio do envio em `06828ab` com saída 0 (53,55 MiB, 9 arquivos), sem publicar. Com o OK do dono, o release de `db8461e` foi
publicado no canal `html5` em 2026-12-22 (build #2819094, no lugar do #2725621). A página pública respondia 404 sem
login antes do envio. Em clone novo o `itch-push.mjs` falha sem a pasta `export/web`
(#35, `rinha-e9-publicacao`).

- `MANUAL:` painel do itch, "Viewport dimensions".
- `MANUAL:` painel do itch, "Fullscreen button".

## Itens conferidos no PC

| Item | Tema | Situação | Resultado |
|---|---|---|---|
| A1 | Botão apertado | corrigido; linhas da Loja com `rinha-e8-arte-e-audio` | No `Ok` da Loja o estado apertado aparecia (7918 de 12160 pixels), mas o rótulo não descia; agora os dois estilos descem 3 px lógicos. Em jogo só o `Ok` (que só existe em debug) mostra isso: o `Voltar` troca de tela já no toque (#39). As linhas de compra não mudam ao apertar (0 pixels; #26) |
| A2 | Janela nativa menor que 480x270 | medido | 400x225 e 400x200, variantes B e off, menu e luta: quadro inteiro, sem recorte, barras só em 400x200. Abaixo da escala 1 o texto pequeno perde pixels (B e off só existem em debug) |
| A3 | Contraste, toques e `Voltar` | medido; reprovações com `rinha-e8-arte-e-audio` e `rinha-e9-publicacao` | Ver abaixo |
| A4 | Chão contínuo | medido | Contínuo até as quatro bordas em 780x360, 932x430, 2560x1080, 800x600 e 360x640 |
| A5 | Menu com área segura inferior acima de 15 px | medido no emulador, sem correção; `rinha-e9-publicacao` | Mesmo defeito do S2 |

### Contraste, toques e botões (A3)

| Par | Cores | Razão (piso 4,5) |
|---|---|---|
| Texto escuro sobre a placa, descrições de 1 linha | `#26100c` sobre `#f4e4c0` | 14,38:1 |
| Texto claro sobre o fundo marrom | `#ffffff` sobre `#3c2214` | 14,67:1 |
| Verde do saldo no menu | `#77f339` sobre `#3c2214` | 10,25:1 |
| Verde do saldo na seleção | `#4dd526` sobre `#3c2214` | 7,59:1 |
| Descrição da Rinha (2 linhas), onde toca a borda da placa | `#26100c` sobre `#a8703e` | 4,35:1 (reprova) |
| Rótulo do modo selecionado | branco sobre `#f2b632` | 1,82:1 (reprova) |

- A descrição da Rinha só aparece com mouse ou teclado; no toque o modo já troca de tela. É problema de altura da placa,
  não de paleta (#31, `rinha-e9-publicacao`).
- O rótulo branco sobre amarelo, e o "Início" do resultado, ficam com `rinha-e8-arte-e-audio` (#25). Nenhuma cor foi
  trocada.
- Do menu até `Batalhar`: 2 toques.
- `Voltar` da seleção e de Opções têm o mesmo retângulo (72x44 lógicos). Os botões do menu ficam como estão.

### Pré-voo em 696x278 (dpr 3)

Menu, Sobre, Opções, seleção, aviário, loja, Rei, luta, pausa e resultado foram impressos no Chrome do PC. Os defeitos
vistos estão na tabela de achados. A rota `?tela=selecao_1&racas=<raça>&fps` -> `Voltar` -> `Rinha` -> `Batalhar` abre a
rinha com o galo pedido (`brahma`, `indio_gigante` e `galo_3d`).

## Visita ao aparelho

Nenhum item abaixo foi medido no S23. A coluna "Emulador" não substitui o aparelho.

| Item | Tema | Emulador | Falta no S23 | Dono |
|---|---|---|---|---|
| V1a | Janela e área segura | emulador: deitado 729x252 com barra e 772x360 em tela cheia; em pé 360x649 e 360x772; dpr 3; contexto seguro | `MANUAL:` | `rinha-e9-publicacao` |
| V1b | Embed no itch | emulador: não medido. Página pública 404 sem login | `MANUAL:` | `rinha-e9-publicacao` |
| V2 | Tamanho e leitura do texto | emulador: glifo e HUD não convertidos em dp | `MANUAL:` | `rinha-e8-arte-e-audio` |
| V3 | Recorte, margens, botões | emulador: ver abaixo | `MANUAL:` | `rinha-e9-publicacao` |
| V4 | Faixa em volta do jogo e menu | emulador: cor da faixa não medida; grade sem tocar o logo | `MANUAL:` | `rinha-e9-publicacao` |
| V5 | Nitidez dos controles | emulador: não medido | `MANUAL:` | `rinha-e8-arte-e-audio` |
| V6 | Olho em X e fluidez do Galo 3D | emulador: olho em X não legível | `MANUAL:` (olho em X e fluidez) | `rinha-e8-arte-e-audio` |
| V7 | FPS das raças pesadas | emulador: não medido (usa a GPU do PC) | `MANUAL:` | `rinha-e9-publicacao` |

**V3, no emulador, em tela cheia**, nas 4 combinações (deitado e em pé, destro e canhoto):

- nada ficou sob o recorte simulado;
- o stick anda o galo nos dois lados;
- `Retomar` volta à luta e `Sair` volta ao menu (conferido no destro, deitado e em pé);
- altura de pausa, `Retomar` e `Sair`: todos com 48 dp ou mais (menor valor 48,0; medidos também com a barra, deitado);
- em pé, os controles ficam no meio da tela, sobre a plateia, com área vazia embaixo (#29).

A altura em dp dos botões dos menus não foi medida no toque. Pela escala do quadro, o alvo mínimo de 34 px lógicos dá
cerca de 32 dp em 729x252 (a janela com barra do emulador), 35 dp em 696x278 e 45 dp em 772x360 (tela cheia). Os três
ficam abaixo do piso de 48 dp (#36, `rinha-e9-publicacao`).

**V6:** o modelo do Galo 3D tem o olho em X, mas ele não é legível na resolução do jogo (#27). A resposta veio de print
e gravação do emulador; no S23 ela segue `MANUAL:`.

O que falta no aparelho, um por um:

- `MANUAL:` FPS na luta com `brahma` e `indio_gigante` (atual e mínimo);
- `MANUAL:` tempo de tela parada ao abrir a luta (#23);
- `MANUAL:` conforto de leitura na seleção e no HUD;
- `MANUAL:` nitidez dos controles;
- `MANUAL:` olho em X do Galo 3D derrotado, legível ou não;
- `MANUAL:` fluidez da animação;
- `MANUAL:` toque com o dedo e posição dos controles;
- `MANUAL:` recorte e cantos reais, em retrato e paisagem, destro e canhoto;
- `MANUAL:` `safe.base` real;
- `MANUAL:` `innerWidth`, `innerHeight`, `devicePixelRatio`, `screen` e os quatro `env(safe-area-inset-*)`, com barra e em
  tela cheia. Nenhuma das premissas (384x824 com dpr 3,75 e 412x915 com dpr 3,5) foi confirmada nem refutada;
- `MANUAL:` margem do HUD, pausa em relação ao canto e base do stick no canhoto;
- `MANUAL:` grade e caixa do logo no print do menu, com barra e em tela cheia;
- `MANUAL:` cor e largura da faixa do `body` atrás do canvas.

### Como conferir no aparelho

1. Gere o export debug (`--export-debug "Web"`) fora de `export/web` e sirva a pasta na rede local, em `http://<ip>:<porta>`.
2. No Chrome do celular, abra `chrome://flags/#unsafely-treat-insecure-origin-as-secure`, cole a origem, ative e reinicie.
3. Leia `innerWidth`, `innerHeight`, `devicePixelRatio`, `screen` e os `env(safe-area-inset-*)`, deitado e em pé, com barra
   e em tela cheia.
4. Abra `/index.html`: print do menu com barra e em tela cheia. Depois `Rinha` -> `Batalhar`: print da seleção e da luta,
   deitado e em pé, destro e canhoto (em Opções), e um com a pausa aberta; use `Retomar` e `Sair`.
5. Galo 3D: `?tela=selecao_1&racas=galo_3d&fps` -> `Voltar` -> `Rinha` -> `Batalhar`. Olhe andar e atacar, perca a luta e
   veja se o olho em X se lê.
6. FPS: o mesmo caminho com `racas=brahma` e `racas=indio_gigante`, 3 lutas de cada, recarregando a página a cada luta.
   Cronometre a tela parada depois de `Batalhar` e leia o FPS atual e o mínimo perto do fim (pisos 30 e 20, ADR 0010).
7. No fim, desative a flag no celular e derrube o servidor.

## Sintomas

### S1 — travamento na abertura da luta

Situação: medido no PC; segue com `rinha-e9-publicacao` (#24 e #23). São dois sintomas diferentes.

**Travamento de ~6 s seguido de 13 fps (#24): não reproduzido em 20 rodadas nesta condição.** Condição: export debug de
`06828ab` com o adversário fixado em Indio Gigante, jogador brahma, Chrome com janela em 960x540, vsync, GPU integrada,
navegador novo a cada rodada. Parada entre a fase de luta e o primeiro FPS: 778 a 885 ms. Menor FPS: 30. Parte das 20
rodadas teve carga alheia na máquina, sem registro de quais, então a condição original (máquina sem outra carga) só foi
cumprida em parte. A referência anterior está em
[galos regerados, fps e visual](06-galos-regerados-fps-e-visual.md).

**Congelamento antes da luta (#23): presente em 20 de 20 rodadas.** Entre o toque em `Lutar` e a fase de luta a tela
ficou sem quadros por 5,1 a 10,6 s (mediana 7,9 s). É outro sintoma: acontece antes da fase de luta. A causa não foi
investigada. É medida de export debug, com carga alheia em parte das rodadas, e o tempo acompanhou o uso de CPU
(correlação 0,90, que não mostra quem causa o quê): nas 4 rodadas mais leves, de 5,1 a 6,0 s.

**Rota das duas medidas:** `?seed=42&tela=selecao_1&racas=brahma&fps&semderrota=1` -> `Batalhar` -> tela do Rei dos Galos
-> `Lutar`. Ela só existe em debug: `?tela=` abre a seleção sem tipo de luta e o `Batalhar` cai no Rei. O caminho do
jogador (menu -> `Rinha` -> `Batalhar`) não foi cronometrado.

Não medidos: export release, segunda luta na mesma sessão, celular e GPU dedicada. No aparelho: `MANUAL:`.

### S2 — menu com área segura inferior de 30

Situação: medido no emulador, sem correção; `rinha-e9-publicacao` (#30).

- Com área segura 30, a grade de modos cobre "ALPHA ZERO".
- No emulador, com recorte simulado, `safe.base` foi 0 e sobraram 12 px lógicos entre a grade e a caixa do logo.
- Variando `?safe=`: a grade encosta na caixa do logo em 18 e a cobre acima disso; encosta na tinta do logo em 25 e a
  cobre de 26 em diante. O anel de foco encostaria em 15 (calculado).

O menu não foi corrigido porque não houve invasão medida no emulador, e não porque o aparelho tenha provado que não há.
`MANUAL:` `safe.base` real do S23.

## Achados e destinos

| Achado | Issue | Dono |
|---|---|---|
| Tela congela de 5 a 10 s ao abrir a luta (web) | #23 | `rinha-e9-publicacao` |
| Travamento único seguido de 13 fps, não reproduzido | #24 | `rinha-e9-publicacao` |
| Rótulo branco sobre amarelo com leitura fraca, inclusive "Início" | #25 | `rinha-e8-arte-e-audio` |
| Linhas de compra da Loja sem estado apertado visível | #26 | `rinha-e8-arte-e-audio` |
| Olho em X do Galo 3D derrotado não é legível | #27 | `rinha-e8-arte-e-audio` |
| Número do cronômetro ~4,5 px lógicos acima do centro da placa; causa provável na fonte, não provada | #28 | `rinha-e9-publicacao` |
| Controles longe da borda em janela larga e sobre a plateia em retrato | #29 | `rinha-e9-publicacao` |
| Menu: grade cobre o logo com área segura inferior grande | #30 | `rinha-e9-publicacao` |
| Descrição da Rinha passa da borda da placa | #31 | `rinha-e9-publicacao` |
| Em 780x360 e 932x430, pés de dois torcedores encostam na borda | #32 | `rinha-e9-publicacao` |
| Descrição do Galo-sem-cabeça quebra linha diferente no web e no nativo; causa não verificada | #33 | `rinha-e9-publicacao` |
| "folclore tipico" sem acento na mesma descrição | #34 | `rinha-e5-conteudo-e-eventos` |
| `itch-push.mjs` falha em clone novo sem `export/web` | #35 | `rinha-e9-publicacao` |
| Alvo mínimo dos menus abaixo de 48 dp, com a barra do Chrome e em tela cheia (calculado) | #36 | `rinha-e9-publicacao` |
| Erros WebGL `bindBuffer` e `bufferSubData` no console da seleção, só na renderização por software; zero em 20 rodadas na GPU real | #37 | `rinha-e9-publicacao` |
| No emulador, a tela cheia reaberta após navegar não usou a área do recorte; não investigado | #38 | `rinha-e9-publicacao` |
| Botões trocam de tela já no toque e o estado apertado não aparece | #39 | `rinha-e9-publicacao` |

A luta do Rei sem plateia e sem HUD de aposta não é defeito: o ringue os esconde de propósito e há teste para isso.

## Issues anteriores

| Issue | Situação | Razão |
|---|---|---|
| #1 Gime ideias or gime labor | não afetada | O corpo é um pedido aberto de ideias para o jogo, sem critério de aceite |
| #6 Golpe acerta a cada frame | não afetada | É mecânica de ataque do jogador, que este fecho não alterou; fica com o epic E3 |
| #16 Economia | não afetada | Pede redesenho de aposta, ração e compra; fica com o epic E4 |
| #18 Inimigo sem chance de reação | não afetada | É a IA do inimigo, não alterada; fica com o epic E3 |
| #19 Export binário perde o offset do `PainelGalo` | não afetada | O contorno continua ligado. Com ele, o painel ficou no lugar no export (seleção e aviário iguais ao nativo). O mecanismo e a volta ao export binário seguem em aberto |
| #20 Comparador com expectativas da 3.6 | não afetada | A causa citada é de lógica (sinais e sorteio), não de resolução; o comparador não foi rodado nem alterado |

Para o registro do E2 em celular, anterior a este quadro, ver [QA do E2](../../qa-e2-celular.md).
