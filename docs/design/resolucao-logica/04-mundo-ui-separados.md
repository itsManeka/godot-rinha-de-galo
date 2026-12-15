# Mundo e UI em resolucoes separadas, e escala fracionaria: viabilidade

Documento de medicao por leitura. **Nao decide.** Apresenta o que o codigo e os ADRs obrigam, o que a documentacao
oficial do Godot 4 garante, e o custo e o risco de cada variante. Afirmacao sem fonte (`arquivo:linha` ou URL) entra
rotulada `premissa a confirmar`; o que so se resolve medindo no Godot entra em "Nao sei / medir".

Nomes das variantes usados aqui:

- **P1** = escala inteira (o que o projeto faz hoje): `scale_mode=integer`, mundo e UI na mesma resolucao logica.
- **P2** = escala fracionaria / stretch: o quadro logico preenche a janela com fator nao inteiro (`scale_mode=fractional`).
- **Mundo/UI separados** = o mundo do jogo renderizado numa resolucao propria (num `SubViewport`), a UI em outra.

## 1. O que o ADR 0006 obriga ao fator inteiro

| Afirmacao | Fonte |
|---|---|
| O projeto declara 320x180, janela 640x360, `stretch/mode=canvas_items`, `aspect=keep`, `scale_mode=integer`. | `project.godot:35-41` (viewport e janela em `:35-38`, stretch em `:39-41`; os numeros de linha que o ADR 0006 cita, `:35-40`, estao defasados) |
| Filtro padrao de textura Nearest. | `project.godot:104` (`default_texture_filter=0`) |
| A escala e o maior fator inteiro que cabe na altura da janela; 320x180 em janela de 360-430 px CSS de altura da x2. | `docs/adr/0006-orientacao-e-resolucao-logica.md:35-39` |
| O alvo de 48 dp vira 24x24 px logicos porque `k = 2`: `alvo em px logicos = alvo em dp / k`, com `k` **inteiro**. | `docs/adr/0006-orientacao-e-resolucao-logica.md:22`, `:38-39` |
| 480x270 foi descartado porque o fator cai para x1 nas mesmas janelas e o alvo sobe para 48 px logicos. | `docs/adr/0006-orientacao-e-resolucao-logica.md:40-42`, `:85-86` |
| A escala fracionaria foi descartada com **um** motivo escrito: "o pixel art fica com pixels de tamanhos desiguais". | `docs/adr/0006-orientacao-e-resolucao-logica.md:87` |
| Com HiDPI ligado (padrao), o fator inteiro e contado em px **fisicos** (px CSS x `devicePixelRatio`), nao em px CSS. | `docs/adr/0006-orientacao-e-resolucao-logica.md:112-121` |
| Clausula 7: a escala da UI e independente da escala do mundo; o mundo pode ir num `SubViewport` com resolucao propria; nenhuma implementacao pode amarrar controle de toque ou HUD a resolucao do render do mundo. | `docs/adr/0006-orientacao-e-resolucao-logica.md:64-67` |
| O fator inteiro tambem esta **no codigo**, independente do setting: `floorf(min(janela.x / logico.x, janela.y / logico.y))`, minimo 1. Consumido pela ponte de estado (`tela.escala`) e pela conta dos insets logicos da area segura. | `SafeAreaFonte.gd:75-79`, `GameState.gd:131-133`, `SafeArea.gd:22-23` |
| O quadro logico fixo 320x180 esta em constante no codigo dos controles de toque (`LOGICO`). | `toque/ControlesToqueConfig.gd:12` |

**Leitura (i).** O que obriga o inteiro no ADR 0006 nao e o `SubViewport`: e o par "Nearest + pixel art". A razao
escrita (`:87`) e pixel desigual com filtro Nearest; o segundo vinculo e o numero do alvo de toque (`k` inteiro,
`:22`, `:38`), que e aritmetica de projeto, nao limite do motor.

**A premissa vale com o mundo em `SubViewport`?** Depende do filtro com que a textura do `SubViewport` e ampliada
para a tela:

- O proprio ADR 0006 ja tratou o caso: o adendo de 2026-12-02 (mundo 3D em `SubViewport` de 640x360 com filtro linear
  e mipmap, `docs/adr/0006-orientacao-e-resolucao-logica.md:98-99`) aceitava mundo nao Nearest. Esse adendo ficou sem
  efeito quando o ADR 0010 voltou ao pixel art (`docs/adr/0006-orientacao-e-resolucao-logica.md:108-110`,
  `docs/adr/0010-direcao-visual-toon-pixel-da-esteira.md:94`). Ou seja, a premissa do inteiro e da direcao visual
  pixel art + Nearest, nao do `SubViewport` em si.
- Com mundo em `SubViewport` **e** ampliacao Nearest para a tela, a premissa continua valendo: a doc oficial diz que,
  em fator fracionario, "displays can only display whole pixels, this will lead to uneven pixel scaling which results
  in incorrect appearance of pixel art" (Stretch Scale Mode, URL na secao 6). O texto da doc trata do stretch da
  janela; que o mesmo valha para a textura de um `SubViewport` ampliada por `SubViewportContainer` e `premissa a
  confirmar` (a doc de `SubViewport` nao descreve o filtro de ampliacao).

## 2. Como o Godot 4 escala a UI em `canvas_items`: `integer` x fracionario

Fonte unica, salvo indicacao: [Multiple resolutions](https://docs.godotengine.org/en/stable/tutorials/rendering/multiple_resolutions.html)
(secoes Stretch Mode, Stretch Aspect, Stretch Scale, Stretch Scale Mode) e
[Window](https://docs.godotengine.org/en/stable/classes/class_window.html) (`content_scale_*`).

- **`canvas_items`:** o tamanho base e esticado para cobrir a tela (respeitando o aspecto) e "tudo e renderizado
  diretamente na resolucao alvo"; "3D is unaffected"; em 2D deixa de haver correspondencia 1:1 entre pixel do sprite
  e da tela, "which may result in scaling artifacts". Contraste: `viewport` renderiza a cena num viewport do tamanho
  base e depois amplia essa textura.
- **`scale_mode`** (desde o Godot 4.2): `fractional` (padrao) aceita qualquer fator, inclusive 2,5; `integer`
  arredonda **para baixo** (2,5 vira 2). Vale com qualquer stretch mode.
- **Exemplo da propria doc** (base 640x360, janela 1366x768): `fractional` usa a janela toda, fator ~2,133, "uneven
  pixel scaling"; `integer` mostra 1280x720 (fator 2), com barras pretas nos quatro lados, cada pixel logico em 2x2
  fisicos.
- **Custo do `integer` na janela que nao e multipla:** sobra de espaco vira barra. A doc registra o efeito no 3D: com
  `canvas_items` ou `viewport` + `integer`, "the visible area in the 3D viewport" diminui; o modo `disabled` + `integer`
  existe justamente para um jogo 3D com UI pixel art nao perder area (mesma secao, Stretch Scale Mode).
- **Ajuste fino:** `content_scale_factor` (Window; "Stretch Scale" no setting) multiplica a escala automatica no
  `canvas_items`; a doc sugere expor o ajuste ao jogador para acessibilidade. Em `viewport`, divide a resolucao do viewport.
- **Aspecto:** `keep` mantem o tamanho do viewport e poe barras; `keep_width`, `keep_height` e `expand` ganham area
  visivel extra em um eixo. Hoje o jogo usa `keep` (`project.godot:40`).
- **Nearest em fator fracionario (o que acontece):** a doc mostra (imagens "checkerboard" e "line widths") que com
  `fractional` o xadrez "doesn't look even" e a largura de linhas "varies wildly"; com `integer`, "looks perfectly
  even". O mecanismo e o da frase acima (so ha pixel fisico inteiro). O quanto isso incomoda no **este** pixel art
  (320x180, contorno de 1 px, tons em degraus, `docs/adr/0010-direcao-visual-toon-pixel-da-esteira.md:44-45`) e
  `premissa a confirmar` ate medir (secao 5).
- **Texto:** a fonte da UI e dimensionada em px logicos e ampliada pelo stretch (`FpsOverlay.gd:13`); em fator
  fracionario o texto herda o mesmo risco de pixel desigual. `premissa a confirmar` para o `tema.tres` do jogo (nao lido
  por esta medicao).

## 3. O galo e o "mundo 3D": o que o codigo faz hoje

Fato que muda a pergunta: **hoje nao existe um mundo em `SubViewport`.** A luta e cena 2D no viewport raiz.

| Afirmacao | Fonte |
|---|---|
| A luta continua cena 2D; cada galo e `Sprite2D` cujo conteudo o kit renderiza do modelo; ordem de desenho pelo y. | `docs/adr/0010-direcao-visual-toon-pixel-da-esteira.md:58-61` |
| `GaloVisual` e `Node2D`; o quadro e um `QuadroLinhas` mostrado como `Sprite2D` com `TEXTURE_FILTER_NEAREST`. | `scripts/GaloVisual.gd:2`, `:84-85`, `:103` |
| Porte da raca = resolucao do quadro (96 x tamanho), nunca `scale` do no. | `scripts/GaloVisual.gd:5-6`, `:11`, `:39-40`; `docs/adr/0010-direcao-visual-toon-pixel-da-esteira.md:62-63` |
| Cada galo cria **tres** `SubViewport` do tamanho do quadro (cor, ids, final), com o final `transparent_bg` e textura entregue ao `Sprite2D`. | `addons/esteira3d/QuadroLinhas.gd:4`, `:36-45`, `:110-117` |
| Os `SubViewport` do galo ficam parados e so renderizam sob pedido (`UPDATE_ONCE`); no web sem GPU custavam ~140 ms por quadro com os dois galos. | `scripts/GaloVisual.gd:183-184`, `:206-207`, `:229` |
| A cor final do kit vem de tabela de paleta, nao depende do renderer; ADR 0010 fixa Compatibility. | `addons/esteira3d/LEIAME.md` (secao "Como funciona"), `docs/adr/0010-direcao-visual-toon-pixel-da-esteira.md:69-71`, `project.godot:102-103` |
| Posicao do galo: ponto do plano projetado e **arredondado ao pixel** do espaco do pai. | `scripts/GaloVisual.gd:240-245` |
| Camera do chao: angulo 50 graus em constante. | `scripts/ProjecaoChao.gd:8` |

**Leitura.** Os `SubViewport` do kit tem escala propria e ja sao independentes da resolucao da UI: o galo e uma
textura de `96 x tamanho` px que o `Sprite2D` amplia pelo stretch do viewport raiz. O "mundo em `SubViewport`" de
que a clausula 7 fala seria outra coisa: **o ringue, a plateia e os galos inteiros** dentro de um `SubViewport` unico
(mais um `SubViewportContainer`), com os controles de toque, HUD e menus fora dele, no viewport raiz.

## 4. (iii) A UI em resolucao diferente da do mundo: precisa mudar ADR ou codigo?

**ADR:** nao. O ADR 0006 clausula 7 ja permite e o adendo do 0006 diz que, se a resolucao da UI mudar, o alvo vira
`48 dp / k` (`docs/adr/0006-orientacao-e-resolucao-logica.md:100-101`). O ADR 0010 mantem o alvo de 24 px logicos
"porque a UI volta a ser montada em 320x180" (`docs/adr/0010-direcao-visual-toon-pixel-da-esteira.md:97`): esse
vinculo se desfaz se a UI sair de 320x180, e entao e o numero (24) que muda, nao a regra de 48 dp.

**Codigo que assume 320x180 + fator inteiro** (leitura direta; o que cada um exigiria e da feature de infraestrutura):

- `toque/ControlesToqueConfig.gd:12` (`LOGICO = 320x180`) e a conta de bordas (`:21`, `:78`: 24 px da borda fisica,
  fim em `320 - 24`).
- `SafeAreaFonte.gd:75-79` (`fator_escala` com `floorf`), `SafeAreaFonte.gd:89-95` (`tamanho_logico` le o setting),
  `GameState.gd:131-133`. Em fator fracionario o `floorf` deixa de bater com o que o motor desenha:
  `premissa a confirmar` de quem consome `tela.escala` alem da ponte de estado.
- A fisica fica no plano do chao e o desenho projeta (`docs/adr/0010-direcao-visual-toon-pixel-da-esteira.md:59-61`,
  `scripts/ProjecaoChao.gd`); se o mundo muda de resolucao, as coordenadas em px do plano mudam de escala
  (`premissa a confirmar`: valores 320x180 espalhados em `Ringue.tscn` e nos `.tres` nao foram inventariados aqui).

**Do motor (doc oficial):**

- Todo `SubViewport` tem `size` em px; o tutorial [Using Viewports](https://docs.godotengine.org/en/stable/tutorials/rendering/viewports.html)
  (secao "Scale & stretching") trata das propriedades de escala; `size_2d_override` e `size_2d_override_stretch` dao um
  tamanho 2D virtual diferente do tamanho em px ([SubViewport](https://docs.godotengine.org/en/stable/classes/class_subviewport.html)).
- "SubViewport must have a non-zero size and be either put inside a SubViewportContainer or assigned to a
  ViewportTexture" (SubViewport, descricao). Entrada de toque/mouse so chega ao conteudo do `SubViewport` por um
  `SubViewportContainer` pai. Os controles de toque ficariam **fora** do mundo (clausula 7), entao este ponto pesa so se
  o mundo receber clique; `premissa a confirmar` sobre quais cenas do mundo consomem entrada (o ADR 0007 injeta entrada
  de acoes pelos controles).
- Cada `SubViewport` do galo ja usa `own_world_3d = true` (`addons/esteira3d/QuadroLinhas.gd:113`); aninhar esses
  `SubViewport` dentro de um mundo-`SubViewport` e `premissa a confirmar` (a doc nao proibe nem descreve o aninhamento).

## 5. Variantes, custo e risco

Todos os valores de nitidez abaixo sao **do motor** (doc) ou **`premissa a confirmar`** onde marcado. Custo de
horas nao e estimado: nao ha base no repo; e dado a pedir na feature de infraestrutura.

| Variante | O que muda | Custo (o que mexe) | Nitidez | Tela cheia / janela livre | Web (itch, navegador de celular) |
|---|---|---|---|---|---|
| **P1: inteiro, UI e mundo juntos** (estado atual) | nada | zero | Maxima (pixel 2x2, 3x3...; `scale_mode=integer`) | Barras quando a janela nao e multipla; sobra de espaco e a "doc: visible area reduces" | Fator contado em px fisicos (HiDPI, `docs/adr/0006-orientacao-e-resolucao-logica.md:112-121`); altura util do navegador reduz o fator (`:43-44`) |
| **P2: fracionario, UI e mundo juntos** | `scale_mode=fractional`; `fator_escala` e a conta de insets/toque revistos | Setting + `SafeAreaFonte.gd:75-79`, `GameState.gd:131-133`, `toque/ControlesToqueConfig.gd` | Pixel desigual com Nearest (doc: "uneven pixel scaling"); intensidade neste pixel art: `premissa a confirmar` | Ocupa a janela toda (doc, exemplo 1366x768); sem barras no eixo limitante | Alvo de toque deixa de ser inteiro em px logicos: o arredondamento e decisao de projeto (ADR 0006 `:22`); em dpr fracionario o px CSS tambem nao e inteiro (`:45-46`) |
| **P2b: fracionario so no mundo** (UI inteira, mundo preenche) | Mundo em `SubViewport` ampliado de forma fracionaria; UI continua em inteiro | Mundo-`SubViewport` + `SubViewportContainer`; mover ringue/plateia/galos para dentro; HUD e toque ficam fora | UI nitida; mundo com pixel desigual (mesma doc), ou filtro linear no mundo (nao pixel art; contradiz ADR 0010 `:44-45`) | Mundo preenche; UI em barras ou ancorada nas bordas | Mesmo de P2 para o mundo; UI como em P1 |
| **Mundo/UI separados, ambos inteiros** | Mundo em resolucao propria (ex.: maior) e UI em 320x180, cada um com seu fator inteiro | Mundo-`SubViewport`; **fatores independentes**: o escolhido para o mundo precisa dar sobreposicao coerente com a UI | Nitida nos dois (so fatores inteiros) | Barras em cada camada; o par de fatores pode divergir (ex.: mundo x3, UI x2) e deixar sobra | O limite e o fator do mundo e o da UI contados em px fisicos; dado de itch e celular a medir |

Riscos que valem para toda variante com mundo em `SubViewport` (fontes na secao 4): entrada so via
`SubViewportContainer`; o galo ja custa 3 `SubViewport` por render e `UPDATE_ONCE` (`scripts/GaloVisual.gd:206-207`);
um mundo-`SubViewport` soma uma textura intermediaria, `premissa a confirmar` o custo em celular (o piso do dono e
atual >= 30 FPS e minimo >= 20, `docs/adr/0010-direcao-visual-toon-pixel-da-esteira.md:80`; celular nao medido,
`:80`).

## 6. Nao sei / medir (vira medida da feature de infraestrutura)

1. **Pixel desigual neste pixel art:** montar 320x180 com o galo da esteira em fator fracionario (ex.: 2,25; 2,5;
   3,4) com Nearest e ver contorno de 1 px, texto da UI e o sprite do torcedor. So olhar no Godot responde.
2. **Textura de `SubViewport` ampliada por `SubViewportContainer` em fator fracionario:** qual filtro aplica (o do
   container ou o padrao `default_texture_filter=0`) e se o resultado e o mesmo do stretch da janela.
3. **`SubViewportContainer` com `stretch`:** como ele combina com `canvas_items` + `integer` do viewport raiz
   (dupla escala) e se sobra barra preta ou area extra.
4. **Aninhar os `SubViewport` do kit (`QuadroLinhas.gd:110-117`)** dentro de um mundo-`SubViewport` com
   `own_world_3d`: sobe e rende igual?
5. **Custo em FPS no celular** de um mundo-`SubViewport` mais a UI por cima (nenhum aparelho medido:
   `docs/adr/0010-direcao-visual-toon-pixel-da-esteira.md:80-83`).
6. **Texto da UI (`tema.tres`)** em fator fracionario: legibilidade do menor tamanho (fonte de 8 px,
   `FpsOverlay.gd:13-14` e teste de fonte minima).
7. **Consumidores de `tela.escala`** fora da ponte de estado e dos insets: levantar antes de mudar `fator_escala`.
8. **Embed do itch e janela do navegador do PC:** tamanho configurado do projeto e altura util nao estao no repo;
   `premissa a confirmar` ate o dono medir.

## 7. Medido no prototipo (Godot 4.7.2, `MundoSubViewport.gd`, chave `?mundo=A|B|off` / `-- --mundo=`)

Respostas as incognitas da secao 6 (itens 2 a 4); o custo em celular (item 5) fica com a medida de FPS.

- **Filtro (item 2):** o `SubViewport` nasce com `canvas_item_default_texture_filter` = Linear (nao herda o Nearest do
  projeto) e o `SubViewportContainer` nasce com `texture_filter` = herdar. O prototipo grava Nearest nos dois e o teste
  le o valor de volta; `default_texture_filter` do projeto segue 0.
- **Dupla escala (item 3):** com a janela maior que o quadro, `get_visible_rect()` do raiz continua 480x270
  (janela 1280x720: escala 2, origem (160, 90)); as barras ficam fora do raiz. A variante B (container na escala 1 do
  raiz) cai no fator inteiro do raiz. Um container ampliado alem disso e cortado pelo raiz, entao **preencher a janela em
  fator fracionario exige mudar o raiz**: sob a flag `mundo=A` o codigo troca em runtime o `content_scale_stretch` do
  raiz para fracionario (decisao do dono; `project.godot` intacto) e restaura ao sair. Com a troca, a escala real do raiz
  e janela / quadro (janela 1280x533: 1,974, mundo preenchendo a altura) e a UI tambem escala fracionario nessa variante.
- **Aninhamento (item 4):** os 3 `SubViewport` de cada galo montam e renderizam dentro do `SubViewport` do mundo
  (A, B e sem container: 3 por galo, textura do porte do galo com pixels opacos). Fisica, ring-out e IA iguais nas tres
  configuracoes (o `Ringue` inteiro entra no `SubViewport`; as areas, os galos e a camera dividem o mesmo mundo).
- **Entrada:** toque e mouse pelo container chegam ao mundo na posicao dividida pela escala do container;
  `mouse_filter = IGNORE` no container corta a entrada. Controles de toque e overlay de pausa ficam fora do mundo.

## Fontes externas (Godot 4, versao `stable` da doc)

- Multiple resolutions: https://docs.godotengine.org/en/stable/tutorials/rendering/multiple_resolutions.html
- Using Viewports: https://docs.godotengine.org/en/stable/tutorials/rendering/viewports.html
- SubViewport: https://docs.godotengine.org/en/stable/classes/class_subviewport.html
- Window (`content_scale_size`, `content_scale_factor`, `content_scale_mode`): https://docs.godotengine.org/en/stable/classes/class_window.html

Doc `stable` acompanha a versao mais nova; o projeto usa o Godot 4.7.2 (`.claude/CLAUDE.md`, secao Stack). Que o
comportamento citado vale identico na 4.7.2 e `premissa a confirmar` (as paginas foram lidas em 2026-12-15).
