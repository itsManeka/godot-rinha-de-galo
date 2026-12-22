# Medidas por resolucao logica candidata (celular e navegador/desktop, duas politicas de escala)

Medida e calculo, sem decisao. O problema que motiva a medida: o prototipo era pixel art e usava tamanhos muito
pequenos; agora o jogo e 3D toon-pixel com uma UI construida para ele, e falta espaco para os componentes de UI, em
celulares e no computador/navegador. O dpr do aparelho do dono e uma linha de dado entre varias, nao o eixo.

## Opcoes e politicas

Candidatas (px logicos): 320x180 (so remanejo), 384x216, 480x270, 640x360, 960x540, 1280x720.

- **P1:** fator inteiro obrigatorio (`scale_mode=integer`, barras = letterbox/pillarbox).
- **P2:** escala fracionaria (stretch com `aspect=keep`, barras residuais), com UI em fator inteiro ou fonte de tamanho
  fixo. O pixel logico passa a ter `f` px fisicos; quando `f` nao e inteiro, parte dos pixels logicos sai com `floor(f)`
  e parte com `ceil(f)` px fisicos (pixel desigual), o que o ADR 0006 chama de escala fracionaria descartada
  (`docs/adr/0006-orientacao-e-resolucao-logica.md:87`).

## Fontes lidas no HEAD

| Dado | Fonte |
|---|---|
| Quadro 320x180, janela 640x360 | `project.godot:35-38` |
| `stretch/mode=canvas_items`, `aspect=keep`, `scale_mode=integer` | `project.godot:39-41` |
| Filtro de textura Nearest (`default_texture_filter=0`) | `project.godot:104` (o ADR 0006 cita `:79`; o arquivo mudou de linha) |
| `allow_hidpi` | ausente em `project.godot` (grep sem resultado): vale o padrao verdadeiro, como o ADR 0006 assume (`docs/adr/0006-orientacao-e-resolucao-logica.md:114-115`) |
| Alvo de toque 48 dp, 24 px logicos em x2, separacao 4 px | `toque/ControlesToqueConfig.gd:14-20`; `docs/adr/0006-orientacao-e-resolucao-logica.md:36-39,47-50` |
| Joystick = alvo (24 px), margens 24 lateral / 12 base, slot E3 6 px / 12 px | `toque/ControlesToqueConfig.gd:24,27,29,31,41` |
| Argumento contra 480x270 e contra escala fracionaria | `docs/adr/0006-orientacao-e-resolucao-logica.md:40-42,85-87` |
| Export: so o preset `Web` (sem export nativo), `canvas_resize_policy=2` | `export_presets.cfg:1,4,27` (uma unica secao `[preset.0]`) |
| Quadro logico da esteira 320x180 (`largura: 320`, `alturas: [180]`) | `esteira-sprites/jogos/rinha-de-galo/tela.yaml:30-31` (raiz do workspace) |
| Limites da UI da esteira: alvo 24, espaco 4, margem 24, segura x 24-296 / y 0-168, respiro 4 | `esteira-sprites/jogos/rinha-de-galo/ui.yaml:5-9` |
| Fonte do kit: Ark Pixel 10, nativo 10 px | `esteira-sprites/jogos/rinha-de-galo/ui.yaml:17` |
| Quadro do galo no `SubViewport`: `96 * porte`, `20 * porte` px por unidade | `scripts/GaloVisual.gd:5,11,12,40` |
| `SubViewport` do galo so renderiza sob pedido (`UPDATE_DISABLED`/`UPDATE_ONCE`) | `scripts/GaloVisual.gd:184-229` |

## Formulas e arredondamento

Entradas: `h` e `w` = altura e largura da janela em px CSS; `dpr` = `devicePixelRatio`; `L x A` = quadro logico.
Px fisicos: `Hf = h * dpr`, `Wf = w * dpr`.

| Grandeza | Formula | Arredondamento |
|---|---|---|
| Fator P1 | `floor(min(Hf / A, Wf / L))` | piso. Resultado 0 = o quadro nao cabe em x1: linha marcada "nao cabe em x1" (o que o Godot faz nesse caso nao foi lido nem medido: a confirmar na doc oficial ou no jogo) |
| Fator P2 | `min(Wf / L, Hf / A)` | sem arredondamento; mostrado com 2 casas. Sufixo `i` = fator inteiro (pixel uniforme), `f` = fracionario (pixel logico com razao nao inteira para o pixel fisico) |
| Quadro em px CSS | `L * fator / dpr` x `A * fator / dpr` | inteiro mais proximo |
| Barras | pilar por lado = `(w - L*fator/dpr) / 2`; letter por lado = `(h - A*fator/dpr) / 2` | inteiro mais proximo; formato "pilar / letter" |
| Alvo de toque em px logicos | `ceil(48 dp * dpr / fator)`, com 1 dp = 1 px CSS | teto: o alvo nunca fica menor que 48 dp |
| Alvo real em dp | `alvo_logico * fator / dpr` | 1 casa; sempre >= 48 |
| Alvo de clique (mouse) em px logicos | `ceil(24 * dpr / fator)` | teto |
| Texto de 10 px logicos em dp | `10 * fator / dpr` | 1 casa |

O alvo de 48 dp so vale para toque (celular). No desktop a coluna "Clique" usa 24 px CSS, minimo do criterio de tamanho de
alvo do WCAG 2.2 (SC 2.5.8, Target Size Minimum): **premissa a confirmar** (valor citado de memoria, pagina do W3C nao
aberta nesta sessao). A coluna "Alvo 48 dp" nas linhas de desktop e so a conta de referencia: no desktop nao ha controles
de toque.

## Premissas (todas a confirmar)

| Premissa | Valor usado | Motivo |
|---|---|---|
| dpr do celular | 2, 3, 3,5, 3,75 | faixa pedida; nenhum aparelho especifico e fato |
| Largura CSS do celular | `altura * 20 / 9` (360 -> 800, 390 -> 867, 412 -> 916, 430 -> 956) | proporcao 20:9 dos celulares atuais; so afeta as barras laterais, nunca o fator (a altura limita sempre) |
| Altura CSS do celular | a de `window.innerHeight` ja sem barras | barra do navegador pode reduzir a altura util (o ADR 0006 ja registra isso, `:43-45`) |
| Duas leituras do S23 Ultra | A: 384x824 dpr 3,75; B: 412x915 dpr 3,5 (paisagem: altura x largura) | fontes divergem; premissa a confirmar no aparelho |
| Janela maximizada no desktop | altura util = `altura da tela / dpr - 125` px CSS; largura = `largura da tela / dpr` | 125 px CSS = barra de tarefas + abas + endereco do navegador: valor estimado, a confirmar |
| Tela cheia no desktop | a tela inteira | modo de tela cheia do navegador |
| Windows com escala | dpr 1, 1,25 e 1,5 sobre a mesma tela fisica | escala do sistema |
| Embed do itch (tamanho configurado no painel do projeto) | **a confirmar no painel do itch**; nao achei documentacao oficial citavel nesta sessao (sem acesso a web) | por isso so entram as janelas acima |
| Export nativo | **nao existe**: so o preset `Web` (`export_presets.cfg:4`) | desktop = navegador |
| Texto legivel | ~10 dp ou mais para texto pequeno (premissa, sem fonte) | usado so para ler a coluna "Texto de 10 px logicos em dp" |

## Resumo por opcao (lido das tabelas abaixo; nao decide)

Celular (altura 360-430 CSS, dpr 2-3,75, mais as duas leituras do S23):

| Opcao | P1: fator | P1: alvo 48 dp em px logicos | P1: altura CSS ocupada | P2: fator | P2: alvo | Texto de 10 px logicos em dp (P1 / P2) |
|---|---|---|---|---|---|---|
| 320x180 | 4 a 8 | 21 a 26 | 84% a 100% | 4 a 8,96 | 21 a 24 | 18,7 a 23,3 / 20 a 23,9 |
| 384x216 | 3 a 7 | 26 a 34 | 75% a 100% | 3,33 a 7,47 | 25 a 29 | 14,3 a 18,7 / 16,7 a 19,9 |
| 480x270 | 2 a 5 | 32 a 48 | 69% a 99% | 2,67 a 5,97 | 31 a 36 | 10 a 15 / 13,3 a 15,9 |
| 640x360 | 2 a 4 | 42 a 60 | 79% a 100% | 2 a 4,48 | 41 a 48 | 8 a 11,4 / 10 a 11,9 |
| 960x540 | 1 a 2 | 72 a 96 | 63% a 100% | 1,33 a 2,99 | 61 a 72 | 5 a 6,7 / 6,7 a 8 |
| 1280x720 | 1 a 2 | 84 a 180 | 53% a 100% | 1,08 a 2,24 | 81 a 96 | 2,7 a 5,7 / 5 a 6 |

Computador/navegador (maximizada e tela cheia, 1280x720 a 1920x1080, dpr 1 a 1,5):

| Opcao | P1: fator | P1: texto de 10 px logicos em dp | P1: clique 24 px CSS em px logicos | P2: fator | Onde nao cabe |
|---|---|---|---|---|---|
| 320x180 | 2 a 6 | 13,3 a 60 | 4 a 18 | 2,96 a 6 | em lugar nenhum |
| 384x216 | 2 a 5 | 13,3 a 50 | 5 a 18 | 2,47 a 5 | em lugar nenhum |
| 480x270 | 1 a 4 | 6,7 a 40 | 6 a 36 | 1,97 a 4 | x1 so em 1280x720 maximizada com dpr 1,5 |
| 640x360 | 1 a 3 | 6,7 a 30 | 8 a 36 | 1,48 a 3 | em lugar nenhum (x1 em 1280x720 e 1366x768 maximizadas) |
| 960x540 | 1 a 2 | 6,7 a 20 | 12 a 36 | 0,99 a 2 | P1 em 1280x720 maximizada com dpr 1,5 (cabe 0,99) |
| 1280x720 | 1 | 6,7 a 10 | 24 a 36 | 0,74 a 1,5 | P1 nas seis janelas maximizadas de 1280x720 e 1366x768 |

Leitura: com o texto de 10 px logicos do kit (`ui.yaml:17`), o texto fica grande demais em 320x180 no desktop
(ate 60 dp em tela cheia 1080p) e pequeno a partir de 960x540 no celular (5 a 8 dp, abaixo da premissa de ~10 dp). No
celular, o texto de 10 px logicos fica entre 10 e 24 dp de 320x180 ate 480x270 (e entre 8 e 12 dp em 640x360); no
desktop, so de 480x270 para cima chega a 6,7 dp em alguma janela. Em qualquer opcao fora dessa faixa a fonte ou a escala
do texto precisa mudar junto com a resolucao.

## Conclusao sobre o argumento do ADR 0006 contra 480x270

O ADR diz que em 480x270 "o fator cai para x1" nas janelas de 360-430 px CSS de altura e que o alvo "sobe para 48x48
px logicos, sem ganho de espaco" (`docs/adr/0006-orientacao-e-resolucao-logica.md:40-42`). Pelo calculo:

- **"Fator cai para x1": nao vale em px fisicos.** A conta `430 / 270 = 1,59 -> 1` so vale com dpr 1. Com `allow_hidpi`
  verdadeiro e dpr 2 a 3,75, 480x270 em P1 dá fator 2 a 5 em todas as 18 janelas de celular (menor valor: x2 em 360 e
  390 CSS com dpr 2). O x1 aparece so no desktop, em 1280x720 maximizada com dpr 1,5 (355 CSS de altura util).
- **"Alvo de 48 px logicos": vale so em dpr 2 com 360 ou 390 CSS de altura** (alvo 48 a x2). Com dpr 3 ou mais, o alvo
  de 480x270 e de 32 a 36 px logicos. O alvo pesa quase o mesmo em proporcao da altura do quadro em qualquer opcao:
  na leitura B do S23 (P1), 11,7% em 320x180 (21/180), 13% em 384x216 (28/216), 12,6% em 480x270 (34/270), 11,7% em
  640x360 (42/360), 15,6% em 960x540 (84/540) e 11,7% em 1280x720 (84/720), porque 48 dp sao uma fracao fixa da tela.
- **"Sem ganho de espaco":** a quantidade de alvos de toque que cabe na altura do quadro (altura / alvo) fica em 6,4 a
  8,6 em todas as opcoes na leitura B do S23 (320x180: 8,6; 384x216: 7,7; 480x270: 7,9; 640x360: 8,6; 960x540: 6,4;
  1280x720: 8,6). O que a resolucao maior compra nao e mais controles, e mais pixels logicos por elemento (detalhe de
  UI e texto menor em px logicos para o mesmo tamanho fisico).
- A ocupacao da altura em P1 em 480x270 cai para 69% (390 CSS, dpr 2, x2), contra 92% de 320x180 na mesma janela (x4):
  o argumento "o quadro cabe uma vez so" vale para a perda de preenchimento, nao para o fator.

Sobre a escala fracionaria (P2): em 320x180 o fator e inteiro em 4 das 18 janelas de celular (360 CSS com dpr 2, 3 e
3,5 e a leitura A do S23); nas outras 14 o pixel logico tem razao nao inteira para o pixel fisico (colunas `i`/`f`
abaixo). O ganho de P2 e ocupar 100% da altura em todas as janelas de celular (letter 0); o custo e essa razao nao
inteira. Quanto a nitidez visual dessa razao nao inteira com filtro Nearest: **nao medida**, fica para medir no jogo.

## Custo por opcao

Contagens do HEAD da esteira (raiz do workspace, `esteira-sprites/jogos/rinha-de-galo/`):

| Contagem | Comando | Resultado |
|---|---|---|
| Telas com `largura: 320` | `grep -lE "largura: *320" telas/*.yaml` | 0: as telas herdam o quadro de `tela.yaml:30-31` (uma unica fonte do quadro) |
| Telas da esteira | `git ls-files .../telas \| grep -c yaml` | 16, das quais 15 reais e `_prova.yaml` (prova de ferramenta) |
| Arenas | `git ls-files .../arenas \| grep -c yaml` | 21 no HEAD (22 no disco: `_teste_pessoas.yaml` nao e rastreado); todas as 22 declaram `tamanho: [320, 180]` (`grep -lE "^tamanho: *\[320, *180\]" arenas/*.yaml`) |
| Kit de UI | `git ls-files .../specs/ui \| grep -c yaml` | 25 specs em 25 pastas de `specs/ui/` |

"A refazer" e **estimativa** (nenhuma tela foi remontada nesta medida). Razao do quadro novo para o de 320x180:

| Opcao | Razao linear | Area em px logicos (rel. a 320x180) | Telas / arenas / kit a refazer (estimado) | FPS / render web (estimado) |
|---|---|---|---|---|
| 320x180 | 1 | 1,00 | so remanejo de posicao: 0 specs novas; as 15 telas sao remontadas no espaco liberado por remanejo | referencia |
| 384x216 | 1,2 | 1,44 | 15 telas, 21 arenas e 25 specs: razao nao inteira, sem reaproveitamento por duplicacao de pixel | 1,44x a area do quadro 2D |
| 480x270 | 1,5 | 2,25 | idem: razao nao inteira | 2,25x |
| 640x360 | 2 | 4,00 | 15 telas, 21 arenas, 25 specs: razao inteira permite partir da duplicacao 2x e refinar | 4x |
| 960x540 | 3 | 9,00 | idem, razao 3x | 9x |
| 1280x720 | 4 | 16,00 | idem, razao 4x | 16x |

Notas de custo de render (estimado, nao medido):

- A area em px logicos mede o quadro 2D que o jogo desenha. No modo `canvas_items` o Godot pode rasterizar o 2D na
  resolucao da janela, e nao na logica; se for assim, a area logica superestima o custo do 2D (o fill passa a depender da
  janela fisica, igual entre as opcoes). **A confirmar na documentacao do Godot ou por medida no jogo.**
- O `SubViewport` do galo tem tamanho proprio (`96 * porte`, `scripts/GaloVisual.gd:11,40`) e so renderiza sob pedido
  (`:184-229`): seu custo nao muda com a resolucao logica. O comentario em `scripts/GaloVisual.gd:184` cita cerca de
  140 ms por quadro de jogo com os dois galos no web sem GPU; e o dado do codigo, nao medida desta tarefa.
- FPS real nao foi medido: nenhum numero de FPS sai desta tabela.

## Tabela de medidas: celular

Janela = altura CSS x dpr; largura CSS (premissa 20:9). `i` = fator inteiro, `f` = fracionario. Barras em px CSS, por
lado. Alvo em px logicos e o teto de `48 * dpr / fator`.

| Opcao | Pol. | Janela (altura css x dpr; largura css) | Fator (nitidez) | Quadro css px | Pilar / letter por lado (css px) | Alvo 48 dp em px logicos | Alvo real em dp | Clique 24 px css em px logicos | Texto de 10 px logicos em dp |
|---|---|---|---|---|---|---|---|---|---|
| 320x180 | P1 | 360 x 2; 800 | 4 i | 640x360 | 80 / 0 | 24 | 48 | 12 | 20 |
| 320x180 | P1 | 360 x 3; 800 | 6 i | 640x360 | 80 / 0 | 24 | 48 | 12 | 20 |
| 320x180 | P1 | 360 x 3,5; 800 | 7 i | 640x360 | 80 / 0 | 24 | 48 | 12 | 20 |
| 320x180 | P1 | 360 x 3,75; 800 | 7 i | 597x336 | 101 / 12 | 26 | 48,5 | 13 | 18,7 |
| 320x180 | P1 | 390 x 2; 867 | 4 i | 640x360 | 114 / 15 | 24 | 48 | 12 | 20 |
| 320x180 | P1 | 390 x 3; 867 | 6 i | 640x360 | 114 / 15 | 24 | 48 | 12 | 20 |
| 320x180 | P1 | 390 x 3,5; 867 | 7 i | 640x360 | 114 / 15 | 24 | 48 | 12 | 20 |
| 320x180 | P1 | 390 x 3,75; 867 | 8 i | 683x384 | 92 / 3 | 23 | 49,1 | 12 | 21,3 |
| 320x180 | P1 | 412 x 2; 916 | 4 i | 640x360 | 138 / 26 | 24 | 48 | 12 | 20 |
| 320x180 | P1 | 412 x 3; 916 | 6 i | 640x360 | 138 / 26 | 24 | 48 | 12 | 20 |
| 320x180 | P1 | 412 x 3,5; 916 | 8 i | 731x411 | 92 / 0 | 21 | 48 | 11 | 22,9 |
| 320x180 | P1 | 412 x 3,75; 916 | 8 i | 683x384 | 117 / 14 | 23 | 49,1 | 12 | 21,3 |
| 320x180 | P1 | 430 x 2; 956 | 4 i | 640x360 | 158 / 35 | 24 | 48 | 12 | 20 |
| 320x180 | P1 | 430 x 3; 956 | 7 i | 747x420 | 105 / 5 | 21 | 49 | 11 | 23,3 |
| 320x180 | P1 | 430 x 3,5; 956 | 8 i | 731x411 | 112 / 9 | 21 | 48 | 11 | 22,9 |
| 320x180 | P1 | 430 x 3,75; 956 | 8 i | 683x384 | 137 / 23 | 23 | 49,1 | 12 | 21,3 |
| 320x180 | P1 | S23 leitura A: 384 x 3,75; 824 | 8 i | 683x384 | 71 / 0 | 23 | 49,1 | 12 | 21,3 |
| 320x180 | P1 | S23 leitura B: 412 x 3,5; 915 | 8 i | 731x411 | 92 / 0 | 21 | 48 | 11 | 22,9 |
| 320x180 | P2 | 360 x 2; 800 | 4 i | 640x360 | 80 / 0 | 24 | 48 | 12 | 20 |
| 320x180 | P2 | 360 x 3; 800 | 6 i | 640x360 | 80 / 0 | 24 | 48 | 12 | 20 |
| 320x180 | P2 | 360 x 3,5; 800 | 7 i | 640x360 | 80 / 0 | 24 | 48 | 12 | 20 |
| 320x180 | P2 | 360 x 3,75; 800 | 7,5 f | 640x360 | 80 / 0 | 24 | 48 | 12 | 20 |
| 320x180 | P2 | 390 x 2; 867 | 4,33 f | 693x390 | 87 / 0 | 23 | 49,8 | 12 | 21,7 |
| 320x180 | P2 | 390 x 3; 867 | 6,5 f | 693x390 | 87 / 0 | 23 | 49,8 | 12 | 21,7 |
| 320x180 | P2 | 390 x 3,5; 867 | 7,58 f | 693x390 | 87 / 0 | 23 | 49,8 | 12 | 21,7 |
| 320x180 | P2 | 390 x 3,75; 867 | 8,13 f | 693x390 | 87 / 0 | 23 | 49,8 | 12 | 21,7 |
| 320x180 | P2 | 412 x 2; 916 | 4,58 f | 732x412 | 92 / 0 | 21 | 48,1 | 11 | 22,9 |
| 320x180 | P2 | 412 x 3; 916 | 6,87 f | 732x412 | 92 / 0 | 21 | 48,1 | 11 | 22,9 |
| 320x180 | P2 | 412 x 3,5; 916 | 8,01 f | 732x412 | 92 / 0 | 21 | 48,1 | 11 | 22,9 |
| 320x180 | P2 | 412 x 3,75; 916 | 8,58 f | 732x412 | 92 / 0 | 21 | 48,1 | 11 | 22,9 |
| 320x180 | P2 | 430 x 2; 956 | 4,78 f | 764x430 | 96 / 0 | 21 | 50,2 | 11 | 23,9 |
| 320x180 | P2 | 430 x 3; 956 | 7,17 f | 764x430 | 96 / 0 | 21 | 50,2 | 11 | 23,9 |
| 320x180 | P2 | 430 x 3,5; 956 | 8,36 f | 764x430 | 96 / 0 | 21 | 50,2 | 11 | 23,9 |
| 320x180 | P2 | 430 x 3,75; 956 | 8,96 f | 764x430 | 96 / 0 | 21 | 50,2 | 11 | 23,9 |
| 320x180 | P2 | S23 leitura A: 384 x 3,75; 824 | 8 i | 683x384 | 71 / 0 | 23 | 49,1 | 12 | 21,3 |
| 320x180 | P2 | S23 leitura B: 412 x 3,5; 915 | 8,01 f | 732x412 | 91 / 0 | 21 | 48,1 | 11 | 22,9 |
| 384x216 | P1 | 360 x 2; 800 | 3 i | 576x324 | 112 / 18 | 32 | 48 | 16 | 15 |
| 384x216 | P1 | 360 x 3; 800 | 5 i | 640x360 | 80 / 0 | 29 | 48,3 | 15 | 16,7 |
| 384x216 | P1 | 360 x 3,5; 800 | 5 i | 549x309 | 126 / 26 | 34 | 48,6 | 17 | 14,3 |
| 384x216 | P1 | 360 x 3,75; 800 | 6 i | 614x346 | 93 / 7 | 30 | 48 | 15 | 16 |
| 384x216 | P1 | 390 x 2; 867 | 3 i | 576x324 | 146 / 33 | 32 | 48 | 16 | 15 |
| 384x216 | P1 | 390 x 3; 867 | 5 i | 640x360 | 114 / 15 | 29 | 48,3 | 15 | 16,7 |
| 384x216 | P1 | 390 x 3,5; 867 | 6 i | 658x370 | 104 / 10 | 28 | 48 | 14 | 17,1 |
| 384x216 | P1 | 390 x 3,75; 867 | 6 i | 614x346 | 126 / 22 | 30 | 48 | 15 | 16 |
| 384x216 | P1 | 412 x 2; 916 | 3 i | 576x324 | 170 / 44 | 32 | 48 | 16 | 15 |
| 384x216 | P1 | 412 x 3; 916 | 5 i | 640x360 | 138 / 26 | 29 | 48,3 | 15 | 16,7 |
| 384x216 | P1 | 412 x 3,5; 916 | 6 i | 658x370 | 129 / 21 | 28 | 48 | 14 | 17,1 |
| 384x216 | P1 | 412 x 3,75; 916 | 7 i | 717x403 | 100 / 4 | 26 | 48,5 | 13 | 18,7 |
| 384x216 | P1 | 430 x 2; 956 | 3 i | 576x324 | 190 / 53 | 32 | 48 | 16 | 15 |
| 384x216 | P1 | 430 x 3; 956 | 5 i | 640x360 | 158 / 35 | 29 | 48,3 | 15 | 16,7 |
| 384x216 | P1 | 430 x 3,5; 956 | 6 i | 658x370 | 149 / 30 | 28 | 48 | 14 | 17,1 |
| 384x216 | P1 | 430 x 3,75; 956 | 7 i | 717x403 | 120 / 13 | 26 | 48,5 | 13 | 18,7 |
| 384x216 | P1 | S23 leitura A: 384 x 3,75; 824 | 6 i | 614x346 | 105 / 19 | 30 | 48 | 15 | 16 |
| 384x216 | P1 | S23 leitura B: 412 x 3,5; 915 | 6 i | 658x370 | 128 / 21 | 28 | 48 | 14 | 17,1 |
| 384x216 | P2 | 360 x 2; 800 | 3,33 f | 640x360 | 80 / 0 | 29 | 48,3 | 15 | 16,7 |
| 384x216 | P2 | 360 x 3; 800 | 5 i | 640x360 | 80 / 0 | 29 | 48,3 | 15 | 16,7 |
| 384x216 | P2 | 360 x 3,5; 800 | 5,83 f | 640x360 | 80 / 0 | 29 | 48,3 | 15 | 16,7 |
| 384x216 | P2 | 360 x 3,75; 800 | 6,25 f | 640x360 | 80 / 0 | 29 | 48,3 | 15 | 16,7 |
| 384x216 | P2 | 390 x 2; 867 | 3,61 f | 693x390 | 87 / 0 | 27 | 48,8 | 14 | 18,1 |
| 384x216 | P2 | 390 x 3; 867 | 5,42 f | 693x390 | 87 / 0 | 27 | 48,8 | 14 | 18,1 |
| 384x216 | P2 | 390 x 3,5; 867 | 6,32 f | 693x390 | 87 / 0 | 27 | 48,8 | 14 | 18,1 |
| 384x216 | P2 | 390 x 3,75; 867 | 6,77 f | 693x390 | 87 / 0 | 27 | 48,8 | 14 | 18,1 |
| 384x216 | P2 | 412 x 2; 916 | 3,81 f | 732x412 | 92 / 0 | 26 | 49,6 | 13 | 19,1 |
| 384x216 | P2 | 412 x 3; 916 | 5,72 f | 732x412 | 92 / 0 | 26 | 49,6 | 13 | 19,1 |
| 384x216 | P2 | 412 x 3,5; 916 | 6,68 f | 732x412 | 92 / 0 | 26 | 49,6 | 13 | 19,1 |
| 384x216 | P2 | 412 x 3,75; 916 | 7,15 f | 732x412 | 92 / 0 | 26 | 49,6 | 13 | 19,1 |
| 384x216 | P2 | 430 x 2; 956 | 3,98 f | 764x430 | 96 / 0 | 25 | 49,8 | 13 | 19,9 |
| 384x216 | P2 | 430 x 3; 956 | 5,97 f | 764x430 | 96 / 0 | 25 | 49,8 | 13 | 19,9 |
| 384x216 | P2 | 430 x 3,5; 956 | 6,97 f | 764x430 | 96 / 0 | 25 | 49,8 | 13 | 19,9 |
| 384x216 | P2 | 430 x 3,75; 956 | 7,47 f | 764x430 | 96 / 0 | 25 | 49,8 | 13 | 19,9 |
| 384x216 | P2 | S23 leitura A: 384 x 3,75; 824 | 6,67 f | 683x384 | 71 / 0 | 27 | 48 | 14 | 17,8 |
| 384x216 | P2 | S23 leitura B: 412 x 3,5; 915 | 6,68 f | 732x412 | 91 / 0 | 26 | 49,6 | 13 | 19,1 |
| 480x270 | P1 | 360 x 2; 800 | 2 i | 480x270 | 160 / 45 | 48 | 48 | 24 | 10 |
| 480x270 | P1 | 360 x 3; 800 | 4 i | 640x360 | 80 / 0 | 36 | 48 | 18 | 13,3 |
| 480x270 | P1 | 360 x 3,5; 800 | 4 i | 549x309 | 126 / 26 | 42 | 48 | 21 | 11,4 |
| 480x270 | P1 | 360 x 3,75; 800 | 5 i | 640x360 | 80 / 0 | 36 | 48 | 18 | 13,3 |
| 480x270 | P1 | 390 x 2; 867 | 2 i | 480x270 | 194 / 60 | 48 | 48 | 24 | 10 |
| 480x270 | P1 | 390 x 3; 867 | 4 i | 640x360 | 114 / 15 | 36 | 48 | 18 | 13,3 |
| 480x270 | P1 | 390 x 3,5; 867 | 5 i | 686x386 | 91 / 2 | 34 | 48,6 | 17 | 14,3 |
| 480x270 | P1 | 390 x 3,75; 867 | 5 i | 640x360 | 114 / 15 | 36 | 48 | 18 | 13,3 |
| 480x270 | P1 | 412 x 2; 916 | 3 i | 720x405 | 98 / 4 | 32 | 48 | 16 | 15 |
| 480x270 | P1 | 412 x 3; 916 | 4 i | 640x360 | 138 / 26 | 36 | 48 | 18 | 13,3 |
| 480x270 | P1 | 412 x 3,5; 916 | 5 i | 686x386 | 115 / 13 | 34 | 48,6 | 17 | 14,3 |
| 480x270 | P1 | 412 x 3,75; 916 | 5 i | 640x360 | 138 / 26 | 36 | 48 | 18 | 13,3 |
| 480x270 | P1 | 430 x 2; 956 | 3 i | 720x405 | 118 / 13 | 32 | 48 | 16 | 15 |
| 480x270 | P1 | 430 x 3; 956 | 4 i | 640x360 | 158 / 35 | 36 | 48 | 18 | 13,3 |
| 480x270 | P1 | 430 x 3,5; 956 | 5 i | 686x386 | 135 / 22 | 34 | 48,6 | 17 | 14,3 |
| 480x270 | P1 | 430 x 3,75; 956 | 5 i | 640x360 | 158 / 35 | 36 | 48 | 18 | 13,3 |
| 480x270 | P1 | S23 leitura A: 384 x 3,75; 824 | 5 i | 640x360 | 92 / 12 | 36 | 48 | 18 | 13,3 |
| 480x270 | P1 | S23 leitura B: 412 x 3,5; 915 | 5 i | 686x386 | 115 / 13 | 34 | 48,6 | 17 | 14,3 |
| 480x270 | P2 | 360 x 2; 800 | 2,67 f | 640x360 | 80 / 0 | 36 | 48 | 18 | 13,3 |
| 480x270 | P2 | 360 x 3; 800 | 4 i | 640x360 | 80 / 0 | 36 | 48 | 18 | 13,3 |
| 480x270 | P2 | 360 x 3,5; 800 | 4,67 f | 640x360 | 80 / 0 | 36 | 48 | 18 | 13,3 |
| 480x270 | P2 | 360 x 3,75; 800 | 5 i | 640x360 | 80 / 0 | 36 | 48 | 18 | 13,3 |
| 480x270 | P2 | 390 x 2; 867 | 2,89 f | 693x390 | 87 / 0 | 34 | 49,1 | 17 | 14,4 |
| 480x270 | P2 | 390 x 3; 867 | 4,33 f | 693x390 | 87 / 0 | 34 | 49,1 | 17 | 14,4 |
| 480x270 | P2 | 390 x 3,5; 867 | 5,06 f | 693x390 | 87 / 0 | 34 | 49,1 | 17 | 14,4 |
| 480x270 | P2 | 390 x 3,75; 867 | 5,42 f | 693x390 | 87 / 0 | 34 | 49,1 | 17 | 14,4 |
| 480x270 | P2 | 412 x 2; 916 | 3,05 f | 732x412 | 92 / 0 | 32 | 48,8 | 16 | 15,3 |
| 480x270 | P2 | 412 x 3; 916 | 4,58 f | 732x412 | 92 / 0 | 32 | 48,8 | 16 | 15,3 |
| 480x270 | P2 | 412 x 3,5; 916 | 5,34 f | 732x412 | 92 / 0 | 32 | 48,8 | 16 | 15,3 |
| 480x270 | P2 | 412 x 3,75; 916 | 5,72 f | 732x412 | 92 / 0 | 32 | 48,8 | 16 | 15,3 |
| 480x270 | P2 | 430 x 2; 956 | 3,19 f | 764x430 | 96 / 0 | 31 | 49,4 | 16 | 15,9 |
| 480x270 | P2 | 430 x 3; 956 | 4,78 f | 764x430 | 96 / 0 | 31 | 49,4 | 16 | 15,9 |
| 480x270 | P2 | 430 x 3,5; 956 | 5,57 f | 764x430 | 96 / 0 | 31 | 49,4 | 16 | 15,9 |
| 480x270 | P2 | 430 x 3,75; 956 | 5,97 f | 764x430 | 96 / 0 | 31 | 49,4 | 16 | 15,9 |
| 480x270 | P2 | S23 leitura A: 384 x 3,75; 824 | 5,33 f | 683x384 | 71 / 0 | 34 | 48,4 | 17 | 14,2 |
| 480x270 | P2 | S23 leitura B: 412 x 3,5; 915 | 5,34 f | 732x412 | 91 / 0 | 32 | 48,8 | 16 | 15,3 |
| 640x360 | P1 | 360 x 2; 800 | 2 i | 640x360 | 80 / 0 | 48 | 48 | 24 | 10 |
| 640x360 | P1 | 360 x 3; 800 | 3 i | 640x360 | 80 / 0 | 48 | 48 | 24 | 10 |
| 640x360 | P1 | 360 x 3,5; 800 | 3 i | 549x309 | 126 / 26 | 56 | 48 | 28 | 8,6 |
| 640x360 | P1 | 360 x 3,75; 800 | 3 i | 512x288 | 144 / 36 | 60 | 48 | 30 | 8 |
| 640x360 | P1 | 390 x 2; 867 | 2 i | 640x360 | 114 / 15 | 48 | 48 | 24 | 10 |
| 640x360 | P1 | 390 x 3; 867 | 3 i | 640x360 | 114 / 15 | 48 | 48 | 24 | 10 |
| 640x360 | P1 | 390 x 3,5; 867 | 3 i | 549x309 | 159 / 41 | 56 | 48 | 28 | 8,6 |
| 640x360 | P1 | 390 x 3,75; 867 | 4 i | 683x384 | 92 / 3 | 45 | 48 | 23 | 10,7 |
| 640x360 | P1 | 412 x 2; 916 | 2 i | 640x360 | 138 / 26 | 48 | 48 | 24 | 10 |
| 640x360 | P1 | 412 x 3; 916 | 3 i | 640x360 | 138 / 26 | 48 | 48 | 24 | 10 |
| 640x360 | P1 | 412 x 3,5; 916 | 4 i | 731x411 | 92 / 0 | 42 | 48 | 21 | 11,4 |
| 640x360 | P1 | 412 x 3,75; 916 | 4 i | 683x384 | 117 / 14 | 45 | 48 | 23 | 10,7 |
| 640x360 | P1 | 430 x 2; 956 | 2 i | 640x360 | 158 / 35 | 48 | 48 | 24 | 10 |
| 640x360 | P1 | 430 x 3; 956 | 3 i | 640x360 | 158 / 35 | 48 | 48 | 24 | 10 |
| 640x360 | P1 | 430 x 3,5; 956 | 4 i | 731x411 | 112 / 9 | 42 | 48 | 21 | 11,4 |
| 640x360 | P1 | 430 x 3,75; 956 | 4 i | 683x384 | 137 / 23 | 45 | 48 | 23 | 10,7 |
| 640x360 | P1 | S23 leitura A: 384 x 3,75; 824 | 4 i | 683x384 | 71 / 0 | 45 | 48 | 23 | 10,7 |
| 640x360 | P1 | S23 leitura B: 412 x 3,5; 915 | 4 i | 731x411 | 92 / 0 | 42 | 48 | 21 | 11,4 |
| 640x360 | P2 | 360 x 2; 800 | 2 i | 640x360 | 80 / 0 | 48 | 48 | 24 | 10 |
| 640x360 | P2 | 360 x 3; 800 | 3 i | 640x360 | 80 / 0 | 48 | 48 | 24 | 10 |
| 640x360 | P2 | 360 x 3,5; 800 | 3,5 f | 640x360 | 80 / 0 | 48 | 48 | 24 | 10 |
| 640x360 | P2 | 360 x 3,75; 800 | 3,75 f | 640x360 | 80 / 0 | 48 | 48 | 24 | 10 |
| 640x360 | P2 | 390 x 2; 867 | 2,17 f | 693x390 | 87 / 0 | 45 | 48,8 | 23 | 10,8 |
| 640x360 | P2 | 390 x 3; 867 | 3,25 f | 693x390 | 87 / 0 | 45 | 48,8 | 23 | 10,8 |
| 640x360 | P2 | 390 x 3,5; 867 | 3,79 f | 693x390 | 87 / 0 | 45 | 48,8 | 23 | 10,8 |
| 640x360 | P2 | 390 x 3,75; 867 | 4,06 f | 693x390 | 87 / 0 | 45 | 48,8 | 23 | 10,8 |
| 640x360 | P2 | 412 x 2; 916 | 2,29 f | 732x412 | 92 / 0 | 42 | 48,1 | 21 | 11,4 |
| 640x360 | P2 | 412 x 3; 916 | 3,43 f | 732x412 | 92 / 0 | 42 | 48,1 | 21 | 11,4 |
| 640x360 | P2 | 412 x 3,5; 916 | 4,01 f | 732x412 | 92 / 0 | 42 | 48,1 | 21 | 11,4 |
| 640x360 | P2 | 412 x 3,75; 916 | 4,29 f | 732x412 | 92 / 0 | 42 | 48,1 | 21 | 11,4 |
| 640x360 | P2 | 430 x 2; 956 | 2,39 f | 764x430 | 96 / 0 | 41 | 49 | 21 | 11,9 |
| 640x360 | P2 | 430 x 3; 956 | 3,58 f | 764x430 | 96 / 0 | 41 | 49 | 21 | 11,9 |
| 640x360 | P2 | 430 x 3,5; 956 | 4,18 f | 764x430 | 96 / 0 | 41 | 49 | 21 | 11,9 |
| 640x360 | P2 | 430 x 3,75; 956 | 4,48 f | 764x430 | 96 / 0 | 41 | 49 | 21 | 11,9 |
| 640x360 | P2 | S23 leitura A: 384 x 3,75; 824 | 4 i | 683x384 | 71 / 0 | 45 | 48 | 23 | 10,7 |
| 640x360 | P2 | S23 leitura B: 412 x 3,5; 915 | 4,01 f | 732x412 | 91 / 0 | 42 | 48,1 | 21 | 11,4 |
| 960x540 | P1 | 360 x 2; 800 | 1 i | 480x270 | 160 / 45 | 96 | 48 | 48 | 5 |
| 960x540 | P1 | 360 x 3; 800 | 2 i | 640x360 | 80 / 0 | 72 | 48 | 36 | 6,7 |
| 960x540 | P1 | 360 x 3,5; 800 | 2 i | 549x309 | 126 / 26 | 84 | 48 | 42 | 5,7 |
| 960x540 | P1 | 360 x 3,75; 800 | 2 i | 512x288 | 144 / 36 | 90 | 48 | 45 | 5,3 |
| 960x540 | P1 | 390 x 2; 867 | 1 i | 480x270 | 194 / 60 | 96 | 48 | 48 | 5 |
| 960x540 | P1 | 390 x 3; 867 | 2 i | 640x360 | 114 / 15 | 72 | 48 | 36 | 6,7 |
| 960x540 | P1 | 390 x 3,5; 867 | 2 i | 549x309 | 159 / 41 | 84 | 48 | 42 | 5,7 |
| 960x540 | P1 | 390 x 3,75; 867 | 2 i | 512x288 | 178 / 51 | 90 | 48 | 45 | 5,3 |
| 960x540 | P1 | 412 x 2; 916 | 1 i | 480x270 | 218 / 71 | 96 | 48 | 48 | 5 |
| 960x540 | P1 | 412 x 3; 916 | 2 i | 640x360 | 138 / 26 | 72 | 48 | 36 | 6,7 |
| 960x540 | P1 | 412 x 3,5; 916 | 2 i | 549x309 | 184 / 52 | 84 | 48 | 42 | 5,7 |
| 960x540 | P1 | 412 x 3,75; 916 | 2 i | 512x288 | 202 / 62 | 90 | 48 | 45 | 5,3 |
| 960x540 | P1 | 430 x 2; 956 | 1 i | 480x270 | 238 / 80 | 96 | 48 | 48 | 5 |
| 960x540 | P1 | 430 x 3; 956 | 2 i | 640x360 | 158 / 35 | 72 | 48 | 36 | 6,7 |
| 960x540 | P1 | 430 x 3,5; 956 | 2 i | 549x309 | 204 / 61 | 84 | 48 | 42 | 5,7 |
| 960x540 | P1 | 430 x 3,75; 956 | 2 i | 512x288 | 222 / 71 | 90 | 48 | 45 | 5,3 |
| 960x540 | P1 | S23 leitura A: 384 x 3,75; 824 | 2 i | 512x288 | 156 / 48 | 90 | 48 | 45 | 5,3 |
| 960x540 | P1 | S23 leitura B: 412 x 3,5; 915 | 2 i | 549x309 | 183 / 52 | 84 | 48 | 42 | 5,7 |
| 960x540 | P2 | 360 x 2; 800 | 1,33 f | 640x360 | 80 / 0 | 72 | 48 | 36 | 6,7 |
| 960x540 | P2 | 360 x 3; 800 | 2 i | 640x360 | 80 / 0 | 72 | 48 | 36 | 6,7 |
| 960x540 | P2 | 360 x 3,5; 800 | 2,33 f | 640x360 | 80 / 0 | 72 | 48 | 36 | 6,7 |
| 960x540 | P2 | 360 x 3,75; 800 | 2,5 f | 640x360 | 80 / 0 | 72 | 48 | 36 | 6,7 |
| 960x540 | P2 | 390 x 2; 867 | 1,44 f | 693x390 | 87 / 0 | 67 | 48,4 | 34 | 7,2 |
| 960x540 | P2 | 390 x 3; 867 | 2,17 f | 693x390 | 87 / 0 | 67 | 48,4 | 34 | 7,2 |
| 960x540 | P2 | 390 x 3,5; 867 | 2,53 f | 693x390 | 87 / 0 | 67 | 48,4 | 34 | 7,2 |
| 960x540 | P2 | 390 x 3,75; 867 | 2,71 f | 693x390 | 87 / 0 | 67 | 48,4 | 34 | 7,2 |
| 960x540 | P2 | 412 x 2; 916 | 1,53 f | 732x412 | 92 / 0 | 63 | 48,1 | 32 | 7,6 |
| 960x540 | P2 | 412 x 3; 916 | 2,29 f | 732x412 | 92 / 0 | 63 | 48,1 | 32 | 7,6 |
| 960x540 | P2 | 412 x 3,5; 916 | 2,67 f | 732x412 | 92 / 0 | 63 | 48,1 | 32 | 7,6 |
| 960x540 | P2 | 412 x 3,75; 916 | 2,86 f | 732x412 | 92 / 0 | 63 | 48,1 | 32 | 7,6 |
| 960x540 | P2 | 430 x 2; 956 | 1,59 f | 764x430 | 96 / 0 | 61 | 48,6 | 31 | 8 |
| 960x540 | P2 | 430 x 3; 956 | 2,39 f | 764x430 | 96 / 0 | 61 | 48,6 | 31 | 8 |
| 960x540 | P2 | 430 x 3,5; 956 | 2,79 f | 764x430 | 96 / 0 | 61 | 48,6 | 31 | 8 |
| 960x540 | P2 | 430 x 3,75; 956 | 2,99 f | 764x430 | 96 / 0 | 61 | 48,6 | 31 | 8 |
| 960x540 | P2 | S23 leitura A: 384 x 3,75; 824 | 2,67 f | 683x384 | 71 / 0 | 68 | 48,4 | 34 | 7,1 |
| 960x540 | P2 | S23 leitura B: 412 x 3,5; 915 | 2,67 f | 732x412 | 91 / 0 | 63 | 48,1 | 32 | 7,6 |
| 1280x720 | P1 | 360 x 2; 800 | 1 i | 640x360 | 80 / 0 | 96 | 48 | 48 | 5 |
| 1280x720 | P1 | 360 x 3; 800 | 1 i | 427x240 | 187 / 60 | 144 | 48 | 72 | 3,3 |
| 1280x720 | P1 | 360 x 3,5; 800 | 1 i | 366x206 | 217 / 77 | 168 | 48 | 84 | 2,9 |
| 1280x720 | P1 | 360 x 3,75; 800 | 1 i | 341x192 | 229 / 84 | 180 | 48 | 90 | 2,7 |
| 1280x720 | P1 | 390 x 2; 867 | 1 i | 640x360 | 114 / 15 | 96 | 48 | 48 | 5 |
| 1280x720 | P1 | 390 x 3; 867 | 1 i | 427x240 | 220 / 75 | 144 | 48 | 72 | 3,3 |
| 1280x720 | P1 | 390 x 3,5; 867 | 1 i | 366x206 | 251 / 92 | 168 | 48 | 84 | 2,9 |
| 1280x720 | P1 | 390 x 3,75; 867 | 2 i | 683x384 | 92 / 3 | 90 | 48 | 45 | 5,3 |
| 1280x720 | P1 | 412 x 2; 916 | 1 i | 640x360 | 138 / 26 | 96 | 48 | 48 | 5 |
| 1280x720 | P1 | 412 x 3; 916 | 1 i | 427x240 | 245 / 86 | 144 | 48 | 72 | 3,3 |
| 1280x720 | P1 | 412 x 3,5; 916 | 2 i | 731x411 | 92 / 0 | 84 | 48 | 42 | 5,7 |
| 1280x720 | P1 | 412 x 3,75; 916 | 2 i | 683x384 | 117 / 14 | 90 | 48 | 45 | 5,3 |
| 1280x720 | P1 | 430 x 2; 956 | 1 i | 640x360 | 158 / 35 | 96 | 48 | 48 | 5 |
| 1280x720 | P1 | 430 x 3; 956 | 1 i | 427x240 | 265 / 95 | 144 | 48 | 72 | 3,3 |
| 1280x720 | P1 | 430 x 3,5; 956 | 2 i | 731x411 | 112 / 9 | 84 | 48 | 42 | 5,7 |
| 1280x720 | P1 | 430 x 3,75; 956 | 2 i | 683x384 | 137 / 23 | 90 | 48 | 45 | 5,3 |
| 1280x720 | P1 | S23 leitura A: 384 x 3,75; 824 | 2 i | 683x384 | 71 / 0 | 90 | 48 | 45 | 5,3 |
| 1280x720 | P1 | S23 leitura B: 412 x 3,5; 915 | 2 i | 731x411 | 92 / 0 | 84 | 48 | 42 | 5,7 |
| 1280x720 | P2 | 360 x 2; 800 | 1 i | 640x360 | 80 / 0 | 96 | 48 | 48 | 5 |
| 1280x720 | P2 | 360 x 3; 800 | 1,5 f | 640x360 | 80 / 0 | 96 | 48 | 48 | 5 |
| 1280x720 | P2 | 360 x 3,5; 800 | 1,75 f | 640x360 | 80 / 0 | 96 | 48 | 48 | 5 |
| 1280x720 | P2 | 360 x 3,75; 800 | 1,88 f | 640x360 | 80 / 0 | 96 | 48 | 48 | 5 |
| 1280x720 | P2 | 390 x 2; 867 | 1,08 f | 693x390 | 87 / 0 | 89 | 48,2 | 45 | 5,4 |
| 1280x720 | P2 | 390 x 3; 867 | 1,63 f | 693x390 | 87 / 0 | 89 | 48,2 | 45 | 5,4 |
| 1280x720 | P2 | 390 x 3,5; 867 | 1,9 f | 693x390 | 87 / 0 | 89 | 48,2 | 45 | 5,4 |
| 1280x720 | P2 | 390 x 3,75; 867 | 2,03 f | 693x390 | 87 / 0 | 89 | 48,2 | 45 | 5,4 |
| 1280x720 | P2 | 412 x 2; 916 | 1,14 f | 732x412 | 92 / 0 | 84 | 48,1 | 42 | 5,7 |
| 1280x720 | P2 | 412 x 3; 916 | 1,72 f | 732x412 | 92 / 0 | 84 | 48,1 | 42 | 5,7 |
| 1280x720 | P2 | 412 x 3,5; 916 | 2 f | 732x412 | 92 / 0 | 84 | 48,1 | 42 | 5,7 |
| 1280x720 | P2 | 412 x 3,75; 916 | 2,15 f | 732x412 | 92 / 0 | 84 | 48,1 | 42 | 5,7 |
| 1280x720 | P2 | 430 x 2; 956 | 1,19 f | 764x430 | 96 / 0 | 81 | 48,4 | 41 | 6 |
| 1280x720 | P2 | 430 x 3; 956 | 1,79 f | 764x430 | 96 / 0 | 81 | 48,4 | 41 | 6 |
| 1280x720 | P2 | 430 x 3,5; 956 | 2,09 f | 764x430 | 96 / 0 | 81 | 48,4 | 41 | 6 |
| 1280x720 | P2 | 430 x 3,75; 956 | 2,24 f | 764x430 | 96 / 0 | 81 | 48,4 | 41 | 6 |
| 1280x720 | P2 | S23 leitura A: 384 x 3,75; 824 | 2 i | 683x384 | 71 / 0 | 90 | 48 | 45 | 5,3 |
| 1280x720 | P2 | S23 leitura B: 412 x 3,5; 915 | 2 f | 732x412 | 91 / 0 | 84 | 48,1 | 42 | 5,7 |

## Tabela de medidas: computador/navegador

Janela maximizada e tela cheia sobre a tela fisica de 1280x720, 1366x768 e 1920x1080 (tela cheia so em 1920x1080 e
1366x768), dpr 1, 1,25 e 1,5. Sem controles de toque: a coluna "Alvo 48 dp" e so a conta de referencia; o alvo do mouse
e a coluna "Clique". "nao cabe em x1 (cabe N)" = P1 com fator 0 (o quadro cheio exigiria N < 1).

| Opcao | Pol. | Janela (altura css x dpr; largura css) | Fator (nitidez) | Quadro css px | Pilar / letter por lado (css px) | Alvo 48 dp em px logicos | Alvo real em dp | Clique 24 px css em px logicos | Texto de 10 px logicos em dp |
|---|---|---|---|---|---|---|---|---|---|
| 320x180 | P1 | janela maximizada 1280x720 fis, dpr 1; 1280x595 css | 3 i | 960x540 | 160 / 28 | 16 | 48 | 8 | 30 |
| 320x180 | P1 | janela maximizada 1280x720 fis, dpr 1,25; 1024x451 css | 3 i | 768x432 | 128 / 10 | 20 | 48 | 10 | 24 |
| 320x180 | P1 | janela maximizada 1280x720 fis, dpr 1,5; 853x355 css | 2 i | 427x240 | 213 / 58 | 36 | 48 | 18 | 13,3 |
| 320x180 | P1 | janela maximizada 1366x768 fis, dpr 1; 1366x643 css | 3 i | 960x540 | 203 / 52 | 16 | 48 | 8 | 30 |
| 320x180 | P1 | janela maximizada 1366x768 fis, dpr 1,25; 1093x489 css | 3 i | 768x432 | 162 / 29 | 20 | 48 | 10 | 24 |
| 320x180 | P1 | janela maximizada 1366x768 fis, dpr 1,5; 911x387 css | 3 i | 640x360 | 135 / 14 | 24 | 48 | 12 | 20 |
| 320x180 | P1 | janela maximizada 1920x1080 fis, dpr 1; 1920x955 css | 5 i | 1600x900 | 160 / 28 | 10 | 50 | 5 | 50 |
| 320x180 | P1 | janela maximizada 1920x1080 fis, dpr 1,25; 1536x739 css | 5 i | 1280x720 | 128 / 10 | 12 | 48 | 6 | 40 |
| 320x180 | P1 | janela maximizada 1920x1080 fis, dpr 1,5; 1280x595 css | 4 i | 853x480 | 213 / 58 | 18 | 48 | 9 | 26,7 |
| 320x180 | P1 | tela cheia 1920x1080 fis, dpr 1; 1920x1080 css | 6 i | 1920x1080 | 0 / 0 | 8 | 48 | 4 | 60 |
| 320x180 | P1 | tela cheia 1920x1080 fis, dpr 1,25; 1536x864 css | 6 i | 1536x864 | 0 / 0 | 10 | 48 | 5 | 48 |
| 320x180 | P1 | tela cheia 1920x1080 fis, dpr 1,5; 1280x720 css | 6 i | 1280x720 | 0 / 0 | 12 | 48 | 6 | 40 |
| 320x180 | P1 | tela cheia 1366x768 fis, dpr 1; 1366x768 css | 4 i | 1280x720 | 43 / 24 | 12 | 48 | 6 | 40 |
| 320x180 | P1 | tela cheia 1366x768 fis, dpr 1,25; 1093x614 css | 4 i | 1024x576 | 34 / 19 | 15 | 48 | 8 | 32 |
| 320x180 | P1 | tela cheia 1366x768 fis, dpr 1,5; 911x512 css | 4 i | 853x480 | 29 / 16 | 18 | 48 | 9 | 26,7 |
| 320x180 | P2 | janela maximizada 1280x720 fis, dpr 1; 1280x595 css | 3,31 f | 1058x595 | 111 / 0 | 15 | 49,6 | 8 | 33,1 |
| 320x180 | P2 | janela maximizada 1280x720 fis, dpr 1,25; 1024x451 css | 3,13 f | 802x451 | 111 / 0 | 20 | 50,1 | 10 | 25,1 |
| 320x180 | P2 | janela maximizada 1280x720 fis, dpr 1,5; 853x355 css | 2,96 f | 631x355 | 111 / 0 | 25 | 49,3 | 13 | 19,7 |
| 320x180 | P2 | janela maximizada 1366x768 fis, dpr 1; 1366x643 css | 3,57 f | 1143x643 | 111 / 0 | 14 | 50 | 7 | 35,7 |
| 320x180 | P2 | janela maximizada 1366x768 fis, dpr 1,25; 1093x489 css | 3,4 f | 870x489 | 111 / 0 | 18 | 48,9 | 9 | 27,2 |
| 320x180 | P2 | janela maximizada 1366x768 fis, dpr 1,5; 911x387 css | 3,23 f | 688x387 | 111 / 0 | 23 | 49,4 | 12 | 21,5 |
| 320x180 | P2 | janela maximizada 1920x1080 fis, dpr 1; 1920x955 css | 5,31 f | 1698x955 | 111 / 0 | 10 | 53,1 | 5 | 53,1 |
| 320x180 | P2 | janela maximizada 1920x1080 fis, dpr 1,25; 1536x739 css | 5,13 f | 1314x739 | 111 / 0 | 12 | 49,3 | 6 | 41,1 |
| 320x180 | P2 | janela maximizada 1920x1080 fis, dpr 1,5; 1280x595 css | 4,96 f | 1058x595 | 111 / 0 | 15 | 49,6 | 8 | 33,1 |
| 320x180 | P2 | tela cheia 1920x1080 fis, dpr 1; 1920x1080 css | 6 i | 1920x1080 | 0 / 0 | 8 | 48 | 4 | 60 |
| 320x180 | P2 | tela cheia 1920x1080 fis, dpr 1,25; 1536x864 css | 6 i | 1536x864 | 0 / 0 | 10 | 48 | 5 | 48 |
| 320x180 | P2 | tela cheia 1920x1080 fis, dpr 1,5; 1280x720 css | 6 i | 1280x720 | 0 / 0 | 12 | 48 | 6 | 40 |
| 320x180 | P2 | tela cheia 1366x768 fis, dpr 1; 1366x768 css | 4,27 f | 1365x768 | 0 / 0 | 12 | 51,2 | 6 | 42,7 |
| 320x180 | P2 | tela cheia 1366x768 fis, dpr 1,25; 1093x614 css | 4,27 f | 1092x614 | 0 / 0 | 15 | 51,2 | 8 | 34,1 |
| 320x180 | P2 | tela cheia 1366x768 fis, dpr 1,5; 911x512 css | 4,27 f | 910x512 | 0 / 0 | 17 | 48,4 | 9 | 28,4 |
| 384x216 | P1 | janela maximizada 1280x720 fis, dpr 1; 1280x595 css | 2 i | 768x432 | 256 / 82 | 24 | 48 | 12 | 20 |
| 384x216 | P1 | janela maximizada 1280x720 fis, dpr 1,25; 1024x451 css | 2 i | 614x346 | 205 / 53 | 30 | 48 | 15 | 16 |
| 384x216 | P1 | janela maximizada 1280x720 fis, dpr 1,5; 853x355 css | 2 i | 512x288 | 171 / 34 | 36 | 48 | 18 | 13,3 |
| 384x216 | P1 | janela maximizada 1366x768 fis, dpr 1; 1366x643 css | 2 i | 768x432 | 299 / 106 | 24 | 48 | 12 | 20 |
| 384x216 | P1 | janela maximizada 1366x768 fis, dpr 1,25; 1093x489 css | 2 i | 614x346 | 239 / 72 | 30 | 48 | 15 | 16 |
| 384x216 | P1 | janela maximizada 1366x768 fis, dpr 1,5; 911x387 css | 2 i | 512x288 | 199 / 50 | 36 | 48 | 18 | 13,3 |
| 384x216 | P1 | janela maximizada 1920x1080 fis, dpr 1; 1920x955 css | 4 i | 1536x864 | 192 / 46 | 12 | 48 | 6 | 40 |
| 384x216 | P1 | janela maximizada 1920x1080 fis, dpr 1,25; 1536x739 css | 4 i | 1229x691 | 154 / 24 | 15 | 48 | 8 | 32 |
| 384x216 | P1 | janela maximizada 1920x1080 fis, dpr 1,5; 1280x595 css | 4 i | 1024x576 | 128 / 10 | 18 | 48 | 9 | 26,7 |
| 384x216 | P1 | tela cheia 1920x1080 fis, dpr 1; 1920x1080 css | 5 i | 1920x1080 | 0 / 0 | 10 | 50 | 5 | 50 |
| 384x216 | P1 | tela cheia 1920x1080 fis, dpr 1,25; 1536x864 css | 5 i | 1536x864 | 0 / 0 | 12 | 48 | 6 | 40 |
| 384x216 | P1 | tela cheia 1920x1080 fis, dpr 1,5; 1280x720 css | 5 i | 1280x720 | 0 / 0 | 15 | 50 | 8 | 33,3 |
| 384x216 | P1 | tela cheia 1366x768 fis, dpr 1; 1366x768 css | 3 i | 1152x648 | 107 / 60 | 16 | 48 | 8 | 30 |
| 384x216 | P1 | tela cheia 1366x768 fis, dpr 1,25; 1093x614 css | 3 i | 922x518 | 86 / 48 | 20 | 48 | 10 | 24 |
| 384x216 | P1 | tela cheia 1366x768 fis, dpr 1,5; 911x512 css | 3 i | 768x432 | 71 / 40 | 24 | 48 | 12 | 20 |
| 384x216 | P2 | janela maximizada 1280x720 fis, dpr 1; 1280x595 css | 2,75 f | 1058x595 | 111 / 0 | 18 | 49,6 | 9 | 27,5 |
| 384x216 | P2 | janela maximizada 1280x720 fis, dpr 1,25; 1024x451 css | 2,61 f | 802x451 | 111 / 0 | 23 | 48 | 12 | 20,9 |
| 384x216 | P2 | janela maximizada 1280x720 fis, dpr 1,5; 853x355 css | 2,47 f | 631x355 | 111 / 0 | 30 | 49,3 | 15 | 16,4 |
| 384x216 | P2 | janela maximizada 1366x768 fis, dpr 1; 1366x643 css | 2,98 f | 1143x643 | 111 / 0 | 17 | 50,6 | 9 | 29,8 |
| 384x216 | P2 | janela maximizada 1366x768 fis, dpr 1,25; 1093x489 css | 2,83 f | 870x489 | 111 / 0 | 22 | 49,8 | 11 | 22,7 |
| 384x216 | P2 | janela maximizada 1366x768 fis, dpr 1,5; 911x387 css | 2,69 f | 688x387 | 111 / 0 | 27 | 48,4 | 14 | 17,9 |
| 384x216 | P2 | janela maximizada 1920x1080 fis, dpr 1; 1920x955 css | 4,42 f | 1698x955 | 111 / 0 | 11 | 48,6 | 6 | 44,2 |
| 384x216 | P2 | janela maximizada 1920x1080 fis, dpr 1,25; 1536x739 css | 4,28 f | 1314x739 | 111 / 0 | 15 | 51,3 | 8 | 34,2 |
| 384x216 | P2 | janela maximizada 1920x1080 fis, dpr 1,5; 1280x595 css | 4,13 f | 1058x595 | 111 / 0 | 18 | 49,6 | 9 | 27,5 |
| 384x216 | P2 | tela cheia 1920x1080 fis, dpr 1; 1920x1080 css | 5 i | 1920x1080 | 0 / 0 | 10 | 50 | 5 | 50 |
| 384x216 | P2 | tela cheia 1920x1080 fis, dpr 1,25; 1536x864 css | 5 i | 1536x864 | 0 / 0 | 12 | 48 | 6 | 40 |
| 384x216 | P2 | tela cheia 1920x1080 fis, dpr 1,5; 1280x720 css | 5 i | 1280x720 | 0 / 0 | 15 | 50 | 8 | 33,3 |
| 384x216 | P2 | tela cheia 1366x768 fis, dpr 1; 1366x768 css | 3,56 f | 1365x768 | 0 / 0 | 14 | 49,8 | 7 | 35,6 |
| 384x216 | P2 | tela cheia 1366x768 fis, dpr 1,25; 1093x614 css | 3,56 f | 1092x614 | 0 / 0 | 17 | 48,4 | 9 | 28,4 |
| 384x216 | P2 | tela cheia 1366x768 fis, dpr 1,5; 911x512 css | 3,56 f | 910x512 | 0 / 0 | 21 | 49,8 | 11 | 23,7 |
| 480x270 | P1 | janela maximizada 1280x720 fis, dpr 1; 1280x595 css | 2 i | 960x540 | 160 / 28 | 24 | 48 | 12 | 20 |
| 480x270 | P1 | janela maximizada 1280x720 fis, dpr 1,25; 1024x451 css | 2 i | 768x432 | 128 / 10 | 30 | 48 | 15 | 16 |
| 480x270 | P1 | janela maximizada 1280x720 fis, dpr 1,5; 853x355 css | 1 i | 320x180 | 267 / 88 | 72 | 48 | 36 | 6,7 |
| 480x270 | P1 | janela maximizada 1366x768 fis, dpr 1; 1366x643 css | 2 i | 960x540 | 203 / 52 | 24 | 48 | 12 | 20 |
| 480x270 | P1 | janela maximizada 1366x768 fis, dpr 1,25; 1093x489 css | 2 i | 768x432 | 162 / 29 | 30 | 48 | 15 | 16 |
| 480x270 | P1 | janela maximizada 1366x768 fis, dpr 1,5; 911x387 css | 2 i | 640x360 | 135 / 14 | 36 | 48 | 18 | 13,3 |
| 480x270 | P1 | janela maximizada 1920x1080 fis, dpr 1; 1920x955 css | 3 i | 1440x810 | 240 / 73 | 16 | 48 | 8 | 30 |
| 480x270 | P1 | janela maximizada 1920x1080 fis, dpr 1,25; 1536x739 css | 3 i | 1152x648 | 192 / 46 | 20 | 48 | 10 | 24 |
| 480x270 | P1 | janela maximizada 1920x1080 fis, dpr 1,5; 1280x595 css | 3 i | 960x540 | 160 / 28 | 24 | 48 | 12 | 20 |
| 480x270 | P1 | tela cheia 1920x1080 fis, dpr 1; 1920x1080 css | 4 i | 1920x1080 | 0 / 0 | 12 | 48 | 6 | 40 |
| 480x270 | P1 | tela cheia 1920x1080 fis, dpr 1,25; 1536x864 css | 4 i | 1536x864 | 0 / 0 | 15 | 48 | 8 | 32 |
| 480x270 | P1 | tela cheia 1920x1080 fis, dpr 1,5; 1280x720 css | 4 i | 1280x720 | 0 / 0 | 18 | 48 | 9 | 26,7 |
| 480x270 | P1 | tela cheia 1366x768 fis, dpr 1; 1366x768 css | 2 i | 960x540 | 203 / 114 | 24 | 48 | 12 | 20 |
| 480x270 | P1 | tela cheia 1366x768 fis, dpr 1,25; 1093x614 css | 2 i | 768x432 | 162 / 91 | 30 | 48 | 15 | 16 |
| 480x270 | P1 | tela cheia 1366x768 fis, dpr 1,5; 911x512 css | 2 i | 640x360 | 135 / 76 | 36 | 48 | 18 | 13,3 |
| 480x270 | P2 | janela maximizada 1280x720 fis, dpr 1; 1280x595 css | 2,2 f | 1058x595 | 111 / 0 | 22 | 48,5 | 11 | 22 |
| 480x270 | P2 | janela maximizada 1280x720 fis, dpr 1,25; 1024x451 css | 2,09 f | 802x451 | 111 / 0 | 29 | 48,4 | 15 | 16,7 |
| 480x270 | P2 | janela maximizada 1280x720 fis, dpr 1,5; 853x355 css | 1,97 f | 631x355 | 111 / 0 | 37 | 48,6 | 19 | 13,1 |
| 480x270 | P2 | janela maximizada 1366x768 fis, dpr 1; 1366x643 css | 2,38 f | 1143x643 | 111 / 0 | 21 | 50 | 11 | 23,8 |
| 480x270 | P2 | janela maximizada 1366x768 fis, dpr 1,25; 1093x489 css | 2,27 f | 870x489 | 111 / 0 | 27 | 48,9 | 14 | 18,1 |
| 480x270 | P2 | janela maximizada 1366x768 fis, dpr 1,5; 911x387 css | 2,15 f | 688x387 | 111 / 0 | 34 | 48,7 | 17 | 14,3 |
| 480x270 | P2 | janela maximizada 1920x1080 fis, dpr 1; 1920x955 css | 3,54 f | 1698x955 | 111 / 0 | 14 | 49,5 | 7 | 35,4 |
| 480x270 | P2 | janela maximizada 1920x1080 fis, dpr 1,25; 1536x739 css | 3,42 f | 1314x739 | 111 / 0 | 18 | 49,3 | 9 | 27,4 |
| 480x270 | P2 | janela maximizada 1920x1080 fis, dpr 1,5; 1280x595 css | 3,31 f | 1058x595 | 111 / 0 | 22 | 48,5 | 11 | 22 |
| 480x270 | P2 | tela cheia 1920x1080 fis, dpr 1; 1920x1080 css | 4 i | 1920x1080 | 0 / 0 | 12 | 48 | 6 | 40 |
| 480x270 | P2 | tela cheia 1920x1080 fis, dpr 1,25; 1536x864 css | 4 i | 1536x864 | 0 / 0 | 15 | 48 | 8 | 32 |
| 480x270 | P2 | tela cheia 1920x1080 fis, dpr 1,5; 1280x720 css | 4 i | 1280x720 | 0 / 0 | 18 | 48 | 9 | 26,7 |
| 480x270 | P2 | tela cheia 1366x768 fis, dpr 1; 1366x768 css | 2,84 f | 1365x768 | 0 / 0 | 17 | 48,4 | 9 | 28,4 |
| 480x270 | P2 | tela cheia 1366x768 fis, dpr 1,25; 1093x614 css | 2,84 f | 1092x614 | 0 / 0 | 22 | 50,1 | 11 | 22,8 |
| 480x270 | P2 | tela cheia 1366x768 fis, dpr 1,5; 911x512 css | 2,84 f | 910x512 | 0 / 0 | 26 | 49,3 | 13 | 19 |
| 640x360 | P1 | janela maximizada 1280x720 fis, dpr 1; 1280x595 css | 1 i | 640x360 | 320 / 118 | 48 | 48 | 24 | 10 |
| 640x360 | P1 | janela maximizada 1280x720 fis, dpr 1,25; 1024x451 css | 1 i | 512x288 | 256 / 82 | 60 | 48 | 30 | 8 |
| 640x360 | P1 | janela maximizada 1280x720 fis, dpr 1,5; 853x355 css | 1 i | 427x240 | 213 / 58 | 72 | 48 | 36 | 6,7 |
| 640x360 | P1 | janela maximizada 1366x768 fis, dpr 1; 1366x643 css | 1 i | 640x360 | 363 / 142 | 48 | 48 | 24 | 10 |
| 640x360 | P1 | janela maximizada 1366x768 fis, dpr 1,25; 1093x489 css | 1 i | 512x288 | 290 / 101 | 60 | 48 | 30 | 8 |
| 640x360 | P1 | janela maximizada 1366x768 fis, dpr 1,5; 911x387 css | 1 i | 427x240 | 242 / 74 | 72 | 48 | 36 | 6,7 |
| 640x360 | P1 | janela maximizada 1920x1080 fis, dpr 1; 1920x955 css | 2 i | 1280x720 | 320 / 118 | 24 | 48 | 12 | 20 |
| 640x360 | P1 | janela maximizada 1920x1080 fis, dpr 1,25; 1536x739 css | 2 i | 1024x576 | 256 / 82 | 30 | 48 | 15 | 16 |
| 640x360 | P1 | janela maximizada 1920x1080 fis, dpr 1,5; 1280x595 css | 2 i | 853x480 | 213 / 58 | 36 | 48 | 18 | 13,3 |
| 640x360 | P1 | tela cheia 1920x1080 fis, dpr 1; 1920x1080 css | 3 i | 1920x1080 | 0 / 0 | 16 | 48 | 8 | 30 |
| 640x360 | P1 | tela cheia 1920x1080 fis, dpr 1,25; 1536x864 css | 3 i | 1536x864 | 0 / 0 | 20 | 48 | 10 | 24 |
| 640x360 | P1 | tela cheia 1920x1080 fis, dpr 1,5; 1280x720 css | 3 i | 1280x720 | 0 / 0 | 24 | 48 | 12 | 20 |
| 640x360 | P1 | tela cheia 1366x768 fis, dpr 1; 1366x768 css | 2 i | 1280x720 | 43 / 24 | 24 | 48 | 12 | 20 |
| 640x360 | P1 | tela cheia 1366x768 fis, dpr 1,25; 1093x614 css | 2 i | 1024x576 | 34 / 19 | 30 | 48 | 15 | 16 |
| 640x360 | P1 | tela cheia 1366x768 fis, dpr 1,5; 911x512 css | 2 i | 853x480 | 29 / 16 | 36 | 48 | 18 | 13,3 |
| 640x360 | P2 | janela maximizada 1280x720 fis, dpr 1; 1280x595 css | 1,65 f | 1058x595 | 111 / 0 | 30 | 49,6 | 15 | 16,5 |
| 640x360 | P2 | janela maximizada 1280x720 fis, dpr 1,25; 1024x451 css | 1,57 f | 802x451 | 111 / 0 | 39 | 48,9 | 20 | 12,5 |
| 640x360 | P2 | janela maximizada 1280x720 fis, dpr 1,5; 853x355 css | 1,48 f | 631x355 | 111 / 0 | 49 | 48,3 | 25 | 9,9 |
| 640x360 | P2 | janela maximizada 1366x768 fis, dpr 1; 1366x643 css | 1,79 f | 1143x643 | 111 / 0 | 27 | 48,2 | 14 | 17,9 |
| 640x360 | P2 | janela maximizada 1366x768 fis, dpr 1,25; 1093x489 css | 1,7 f | 870x489 | 111 / 0 | 36 | 48,9 | 18 | 13,6 |
| 640x360 | P2 | janela maximizada 1366x768 fis, dpr 1,5; 911x387 css | 1,61 f | 688x387 | 111 / 0 | 45 | 48,4 | 23 | 10,8 |
| 640x360 | P2 | janela maximizada 1920x1080 fis, dpr 1; 1920x955 css | 2,65 f | 1698x955 | 111 / 0 | 19 | 50,4 | 10 | 26,5 |
| 640x360 | P2 | janela maximizada 1920x1080 fis, dpr 1,25; 1536x739 css | 2,57 f | 1314x739 | 111 / 0 | 24 | 49,3 | 12 | 20,5 |
| 640x360 | P2 | janela maximizada 1920x1080 fis, dpr 1,5; 1280x595 css | 2,48 f | 1058x595 | 111 / 0 | 30 | 49,6 | 15 | 16,5 |
| 640x360 | P2 | tela cheia 1920x1080 fis, dpr 1; 1920x1080 css | 3 i | 1920x1080 | 0 / 0 | 16 | 48 | 8 | 30 |
| 640x360 | P2 | tela cheia 1920x1080 fis, dpr 1,25; 1536x864 css | 3 i | 1536x864 | 0 / 0 | 20 | 48 | 10 | 24 |
| 640x360 | P2 | tela cheia 1920x1080 fis, dpr 1,5; 1280x720 css | 3 i | 1280x720 | 0 / 0 | 24 | 48 | 12 | 20 |
| 640x360 | P2 | tela cheia 1366x768 fis, dpr 1; 1366x768 css | 2,13 f | 1365x768 | 0 / 0 | 23 | 49,1 | 12 | 21,3 |
| 640x360 | P2 | tela cheia 1366x768 fis, dpr 1,25; 1093x614 css | 2,13 f | 1092x614 | 0 / 0 | 29 | 49,5 | 15 | 17,1 |
| 640x360 | P2 | tela cheia 1366x768 fis, dpr 1,5; 911x512 css | 2,13 f | 910x512 | 0 / 0 | 34 | 48,4 | 17 | 14,2 |
| 960x540 | P1 | janela maximizada 1280x720 fis, dpr 1; 1280x595 css | 1 i | 960x540 | 160 / 28 | 48 | 48 | 24 | 10 |
| 960x540 | P1 | janela maximizada 1280x720 fis, dpr 1,25; 1024x451 css | 1 i | 768x432 | 128 / 10 | 60 | 48 | 30 | 8 |
| 960x540 | P1 | janela maximizada 1280x720 fis, dpr 1,5; 853x355 css | nao cabe em x1 (cabe 0,99) | - | - | - | - | - | - |
| 960x540 | P1 | janela maximizada 1366x768 fis, dpr 1; 1366x643 css | 1 i | 960x540 | 203 / 52 | 48 | 48 | 24 | 10 |
| 960x540 | P1 | janela maximizada 1366x768 fis, dpr 1,25; 1093x489 css | 1 i | 768x432 | 162 / 29 | 60 | 48 | 30 | 8 |
| 960x540 | P1 | janela maximizada 1366x768 fis, dpr 1,5; 911x387 css | 1 i | 640x360 | 135 / 14 | 72 | 48 | 36 | 6,7 |
| 960x540 | P1 | janela maximizada 1920x1080 fis, dpr 1; 1920x955 css | 1 i | 960x540 | 480 / 208 | 48 | 48 | 24 | 10 |
| 960x540 | P1 | janela maximizada 1920x1080 fis, dpr 1,25; 1536x739 css | 1 i | 768x432 | 384 / 154 | 60 | 48 | 30 | 8 |
| 960x540 | P1 | janela maximizada 1920x1080 fis, dpr 1,5; 1280x595 css | 1 i | 640x360 | 320 / 118 | 72 | 48 | 36 | 6,7 |
| 960x540 | P1 | tela cheia 1920x1080 fis, dpr 1; 1920x1080 css | 2 i | 1920x1080 | 0 / 0 | 24 | 48 | 12 | 20 |
| 960x540 | P1 | tela cheia 1920x1080 fis, dpr 1,25; 1536x864 css | 2 i | 1536x864 | 0 / 0 | 30 | 48 | 15 | 16 |
| 960x540 | P1 | tela cheia 1920x1080 fis, dpr 1,5; 1280x720 css | 2 i | 1280x720 | 0 / 0 | 36 | 48 | 18 | 13,3 |
| 960x540 | P1 | tela cheia 1366x768 fis, dpr 1; 1366x768 css | 1 i | 960x540 | 203 / 114 | 48 | 48 | 24 | 10 |
| 960x540 | P1 | tela cheia 1366x768 fis, dpr 1,25; 1093x614 css | 1 i | 768x432 | 162 / 91 | 60 | 48 | 30 | 8 |
| 960x540 | P1 | tela cheia 1366x768 fis, dpr 1,5; 911x512 css | 1 i | 640x360 | 135 / 76 | 72 | 48 | 36 | 6,7 |
| 960x540 | P2 | janela maximizada 1280x720 fis, dpr 1; 1280x595 css | 1,1 f | 1058x595 | 111 / 0 | 44 | 48,5 | 22 | 11 |
| 960x540 | P2 | janela maximizada 1280x720 fis, dpr 1,25; 1024x451 css | 1,04 f | 802x451 | 111 / 0 | 58 | 48,4 | 29 | 8,4 |
| 960x540 | P2 | janela maximizada 1280x720 fis, dpr 1,5; 853x355 css | 0,99 f | 631x355 | 111 / 0 | 74 | 48,6 | 37 | 6,6 |
| 960x540 | P2 | janela maximizada 1366x768 fis, dpr 1; 1366x643 css | 1,19 f | 1143x643 | 111 / 0 | 41 | 48,8 | 21 | 11,9 |
| 960x540 | P2 | janela maximizada 1366x768 fis, dpr 1,25; 1093x489 css | 1,13 f | 870x489 | 111 / 0 | 53 | 48 | 27 | 9,1 |
| 960x540 | P2 | janela maximizada 1366x768 fis, dpr 1,5; 911x387 css | 1,07 f | 688x387 | 111 / 0 | 67 | 48 | 34 | 7,2 |
| 960x540 | P2 | janela maximizada 1920x1080 fis, dpr 1; 1920x955 css | 1,77 f | 1698x955 | 111 / 0 | 28 | 49,5 | 14 | 17,7 |
| 960x540 | P2 | janela maximizada 1920x1080 fis, dpr 1,25; 1536x739 css | 1,71 f | 1314x739 | 111 / 0 | 36 | 49,3 | 18 | 13,7 |
| 960x540 | P2 | janela maximizada 1920x1080 fis, dpr 1,5; 1280x595 css | 1,65 f | 1058x595 | 111 / 0 | 44 | 48,5 | 22 | 11 |
| 960x540 | P2 | tela cheia 1920x1080 fis, dpr 1; 1920x1080 css | 2 i | 1920x1080 | 0 / 0 | 24 | 48 | 12 | 20 |
| 960x540 | P2 | tela cheia 1920x1080 fis, dpr 1,25; 1536x864 css | 2 i | 1536x864 | 0 / 0 | 30 | 48 | 15 | 16 |
| 960x540 | P2 | tela cheia 1920x1080 fis, dpr 1,5; 1280x720 css | 2 i | 1280x720 | 0 / 0 | 36 | 48 | 18 | 13,3 |
| 960x540 | P2 | tela cheia 1366x768 fis, dpr 1; 1366x768 css | 1,42 f | 1365x768 | 0 / 0 | 34 | 48,4 | 17 | 14,2 |
| 960x540 | P2 | tela cheia 1366x768 fis, dpr 1,25; 1093x614 css | 1,42 f | 1092x614 | 0 / 0 | 43 | 48,9 | 22 | 11,4 |
| 960x540 | P2 | tela cheia 1366x768 fis, dpr 1,5; 911x512 css | 1,42 f | 910x512 | 0 / 0 | 51 | 48,4 | 26 | 9,5 |
| 1280x720 | P1 | janela maximizada 1280x720 fis, dpr 1; 1280x595 css | nao cabe em x1 (cabe 0,83) | - | - | - | - | - | - |
| 1280x720 | P1 | janela maximizada 1280x720 fis, dpr 1,25; 1024x451 css | nao cabe em x1 (cabe 0,78) | - | - | - | - | - | - |
| 1280x720 | P1 | janela maximizada 1280x720 fis, dpr 1,5; 853x355 css | nao cabe em x1 (cabe 0,74) | - | - | - | - | - | - |
| 1280x720 | P1 | janela maximizada 1366x768 fis, dpr 1; 1366x643 css | nao cabe em x1 (cabe 0,89) | - | - | - | - | - | - |
| 1280x720 | P1 | janela maximizada 1366x768 fis, dpr 1,25; 1093x489 css | nao cabe em x1 (cabe 0,85) | - | - | - | - | - | - |
| 1280x720 | P1 | janela maximizada 1366x768 fis, dpr 1,5; 911x387 css | nao cabe em x1 (cabe 0,81) | - | - | - | - | - | - |
| 1280x720 | P1 | janela maximizada 1920x1080 fis, dpr 1; 1920x955 css | 1 i | 1280x720 | 320 / 118 | 48 | 48 | 24 | 10 |
| 1280x720 | P1 | janela maximizada 1920x1080 fis, dpr 1,25; 1536x739 css | 1 i | 1024x576 | 256 / 82 | 60 | 48 | 30 | 8 |
| 1280x720 | P1 | janela maximizada 1920x1080 fis, dpr 1,5; 1280x595 css | 1 i | 853x480 | 213 / 58 | 72 | 48 | 36 | 6,7 |
| 1280x720 | P1 | tela cheia 1920x1080 fis, dpr 1; 1920x1080 css | 1 i | 1280x720 | 320 / 180 | 48 | 48 | 24 | 10 |
| 1280x720 | P1 | tela cheia 1920x1080 fis, dpr 1,25; 1536x864 css | 1 i | 1024x576 | 256 / 144 | 60 | 48 | 30 | 8 |
| 1280x720 | P1 | tela cheia 1920x1080 fis, dpr 1,5; 1280x720 css | 1 i | 853x480 | 213 / 120 | 72 | 48 | 36 | 6,7 |
| 1280x720 | P1 | tela cheia 1366x768 fis, dpr 1; 1366x768 css | 1 i | 1280x720 | 43 / 24 | 48 | 48 | 24 | 10 |
| 1280x720 | P1 | tela cheia 1366x768 fis, dpr 1,25; 1093x614 css | 1 i | 1024x576 | 34 / 19 | 60 | 48 | 30 | 8 |
| 1280x720 | P1 | tela cheia 1366x768 fis, dpr 1,5; 911x512 css | 1 i | 853x480 | 29 / 16 | 72 | 48 | 36 | 6,7 |
| 1280x720 | P2 | janela maximizada 1280x720 fis, dpr 1; 1280x595 css | 0,83 f | 1058x595 | 111 / 0 | 59 | 48,8 | 30 | 8,3 |
| 1280x720 | P2 | janela maximizada 1280x720 fis, dpr 1,25; 1024x451 css | 0,78 f | 802x451 | 111 / 0 | 77 | 48,2 | 39 | 6,3 |
| 1280x720 | P2 | janela maximizada 1280x720 fis, dpr 1,5; 853x355 css | 0,74 f | 631x355 | 111 / 0 | 98 | 48,3 | 49 | 4,9 |
| 1280x720 | P2 | janela maximizada 1366x768 fis, dpr 1; 1366x643 css | 0,89 f | 1143x643 | 111 / 0 | 54 | 48,2 | 27 | 8,9 |
| 1280x720 | P2 | janela maximizada 1366x768 fis, dpr 1,25; 1093x489 css | 0,85 f | 870x489 | 111 / 0 | 71 | 48,3 | 36 | 6,8 |
| 1280x720 | P2 | janela maximizada 1366x768 fis, dpr 1,5; 911x387 css | 0,81 f | 688x387 | 111 / 0 | 90 | 48,4 | 45 | 5,4 |
| 1280x720 | P2 | janela maximizada 1920x1080 fis, dpr 1; 1920x955 css | 1,33 f | 1698x955 | 111 / 0 | 37 | 49,1 | 19 | 13,3 |
| 1280x720 | P2 | janela maximizada 1920x1080 fis, dpr 1,25; 1536x739 css | 1,28 f | 1314x739 | 111 / 0 | 47 | 48,2 | 24 | 10,3 |
| 1280x720 | P2 | janela maximizada 1920x1080 fis, dpr 1,5; 1280x595 css | 1,24 f | 1058x595 | 111 / 0 | 59 | 48,8 | 30 | 8,3 |
| 1280x720 | P2 | tela cheia 1920x1080 fis, dpr 1; 1920x1080 css | 1,5 f | 1920x1080 | 0 / 0 | 32 | 48 | 16 | 15 |
| 1280x720 | P2 | tela cheia 1920x1080 fis, dpr 1,25; 1536x864 css | 1,5 f | 1536x864 | 0 / 0 | 40 | 48 | 20 | 12 |
| 1280x720 | P2 | tela cheia 1920x1080 fis, dpr 1,5; 1280x720 css | 1,5 f | 1280x720 | 0 / 0 | 48 | 48 | 24 | 10 |
| 1280x720 | P2 | tela cheia 1366x768 fis, dpr 1; 1366x768 css | 1,07 f | 1365x768 | 0 / 0 | 45 | 48 | 23 | 10,7 |
| 1280x720 | P2 | tela cheia 1366x768 fis, dpr 1,25; 1093x614 css | 1,07 f | 1092x614 | 0 / 0 | 57 | 48,6 | 29 | 8,5 |
| 1280x720 | P2 | tela cheia 1366x768 fis, dpr 1,5; 911x512 css | 1,07 f | 910x512 | 0 / 0 | 68 | 48,4 | 34 | 7,1 |
