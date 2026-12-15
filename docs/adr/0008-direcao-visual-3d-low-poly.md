# 0008 — Direcao visual: jogo inteiro em 3D low-poly pintado a mao, num estilo so

- **Status:** superado por [0010](0010-direcao-visual-toon-pixel-da-esteira.md) (ficam: um estilo so, piso de FPS, adendo dos controles de toque)
- **Data:** 2026-12-02
- **Decisores:** itsManeka + Claude

## Contexto

O jogo nasceu em pixel art 2D (sprites de 320x180 logicos, filtro Nearest, [ADR 0006](0006-orientacao-e-resolucao-logica.md)).
Uma prova de rota trocou o galo por um modelo 3D low-poly pintado a mao, gerado em Blender batch a partir de uma malha
image-to-3D (rota e licenca no [ADR 0009](0009-rota-de-modelagem-3d-e-licenca.md)). A referencia visual aprovada e o
galo de `tools/blender/galo_trellis.py` no commit `6e63f56`, com rotacao, andar, golpe, variantes de raca e um diorama
de loja; a cena e o modo de rodar estao em [prova/LEIAME.md](../../prova/LEIAME.md).

Faltava saber se o 3D roda e le bem na tela de um celular. A prova (`prova/Prova.tscn`) foi exportada em debug para a
web e aberta no aparelho por um tunel temporario. Ela renderiza o mundo num `SubViewport` de 640x360 com MSAA e mostra
um overlay de FPS fora desse mundo; cada toque troca o modo (camera do jogo ou close 3/4, parado, andando ou golpeando).

Restricao do dono para qualquer escolha: **um estilo so no jogo inteiro** (mundo, personagens, menus, HUD, icones,
retratos). Hibrido de pixel art 2D com 3D esta vetado.

Piso de FPS fixado pelo dono antes da medida: atual >= 30 e minimo >= 20 em todo modo; abaixo disso, o 3D reprova.

## Decisao

### Decidido pelo dono

1. **O jogo inteiro e 3D low-poly pintado a mao**, no estilo do galo aprovado. Nao ha camada em pixel art.
2. **Menus e HUD sao cenas 3D** (no espirito do diorama da prova), nao `Control` 2D com arte desenhada a parte. Icones e
   retratos saem do proprio modelo.
3. **A luta 3D e a proxima etapa do plano**; a luta 2D por direcoes sai do plano.

### Medido

- Aparelho: Samsung Galaxy S23 Ultra, Android 17 (topo de linha), navegador, export debug da prova.
- FPS: atual entre 57 e 60 nos 5 modos; minimo de 47 so na inicializacao (o `minimo` conta desde o boot, carregamento incluido; nao e
  o regime estavel). Atende o piso de 30/20.
- Leitura do dono no aparelho: "3D, le bem".
- O `fps` do smoke em navegador headless (WebGL2 por software) nao conta como medida; so prova que a cena sobe.

### Derivado, nao medido

- **Aparelho fraco nao foi medido.** So havia o S23 Ultra. A remedicao em aparelho fraco (mesma prova, mesmos 5 modos)
  e obrigatoria na implementacao da luta 3D, antes de publicar. Atual abaixo de 30 ou minimo abaixo de 20 em algum modo
  **reabre este ADR**.
- **A UI em cena 3D nao rodou no aparelho:** o overlay da prova e 2D. O custo de menus e HUD em 3D se mede quando eles existirem.
- **Resolucao da UI e filtro de textura nao foram decididos pelo dono.** Ficam para a implementacao da luta 3D, com os
  limites abaixo.

### Destino das decisoes anteriores

| Item | Destino |
|---|---|
| [ADR 0007](0007-esquema-de-toque-da-luta.md), comportamento (decisoes 1-9: modos do stick, direcao digital, ataque, esquiva, canhoto, pausa, injecao de entrada, multitoque, visibilidade) | **mantido** |
| [ADR 0007](0007-esquema-de-toque-da-luta.md), aparencia (controles desenhados em 2D sobre a luta) | **emendado:** stick, botoes e pausa seguem o estilo 3D (desenhados como cena 3D ou renderizados do modelo); posicao, tamanho e area tocavel nao mudam |
| [ADR 0006](0006-orientacao-e-resolucao-logica.md), paisagem, escala inteira, barras e area segura (decisoes 1, 3, 5, 6) | **mantido** |
| [ADR 0006](0006-orientacao-e-resolucao-logica.md), mundo em 320x180 com Nearest (decisao 2) | **emendado:** o mundo 3D e renderizado num `SubViewport` com resolucao propria (a prova usa 640x360 com filtro linear e mipmap no material do galo), como a clausula 7 e o "Adendo previsto" do 0006 ja previam |
| Alvo de toque de 24 px logicos (decisao 4 do 0006, decisoes 3 e 6 do 0007) | **mantido** o invariante de 48 dp com 8 dp de separacao. O alvo de 24 px logicos vale enquanto a UI for montada sobre a base de 320x180 em x2; se a resolucao da UI mudar, o alvo em px logicos e recalculado por `alvo = 48 dp / k` (k = fator inteiro), sem numero novo neste ADR |
| Resolucao em que a UI e desenhada e `default_texture_filter` (hoje Nearest) | **em aberto:** a implementacao da luta 3D escolhe, sem amarrar a UI a resolucao do mundo (clausula 7 do 0006) e sem pixel art |
| Mockups de menus em pixel art (`docs/design/menus-tocaveis/`) | **descartados como aparencia**; a lista de telas e o fluxo entre elas continuam valendo como entrada |
| Lista de telas (`docs/design/tela-e-controles/entrada-f682-f683.md`) | **mantida** como lista do que existe; a aparencia de cada tela segue este ADR |

## Consequencias

- **Positivas:** o galo aprovado vira o padrao do jogo; um estilo so para mundo e UI evita duas pipelines de arte; o
  3D folgou o piso no aparelho medido; o comportamento de toque ja decidido nao muda.
- **Negativas / trade-offs:** sprites, mockups de menus em pixel art e a pipeline 2D de UI deixam de ser aproveitados;
  menus e HUD em 3D custam mais de produzir e de renderizar que `Control` 2D; a UI precisa de outra resolucao ou filtro
  para nao sair serrilhada.
- **Riscos aceitos:**
  - So um aparelho topo de linha medido; um aparelho fraco pode ficar abaixo do piso. Mitigacao: remedicao antes de
    publicar, com reabertura deste ADR se falhar.
  - Custo da UI 3D no celular nao medido.
  - Textura do galo com risco de licenca para uso comercial ([ADR 0009](0009-rota-de-modelagem-3d-e-licenca.md)).

## Alternativas consideradas

- **Luta 2D por direcoes (sprites renderizados em N direcoes):** descartada. O dono aprovou o 3D na comparacao por
  imagem e no aparelho; sprites por direcao multiplicam a arte por direcao e por raca sem ganho de leitura.
- **Hibrido (mundo 3D, UI em pixel art 2D):** vetado pelo dono (um estilo so).
- **Menus e HUD como `Control` 2D com arte renderizada do modelo:** mais barato de produzir e de dimensionar; o dono
  escolheu cena 3D para manter o mesmo estilo tambem na UI.
- **3D pixelado (render 3D em baixa resolucao com Nearest):** rejeitado pelo dono antes da prova, junto com o estilo PSX.

## Adendo (2026-12-02): excecao dos controles de toque

Decisao do dono (decisor: dono): os controles de toque da luta (stick, botao de ataque e slot reservado) **nao** seguem
a decisao 1 nem a decisao 2 deste ADR. O dono reprovou o visual 3D deles e pediu controles discretos e transparentes,
so para o jogador ver onde ficam. Para os controles de toque, a aparencia e de formas planas semitransparentes
desenhadas por codigo, com opacidade padrao de 0,45 (com 0 ficam invisiveis e o toque segue funcionando). Posicao,
tamanho e area tocavel seguem o [ADR 0007](0007-esquema-de-toque-da-luta.md). O resto do jogo (mundo, personagens,
menus, HUD e icones) segue este ADR.
