# 0006 — Paisagem, 320x180 logicos em escala inteira, UI independente do mundo

- **Status:** aceito; parcialmente superado por [0011](0011-resolucao-logica-480x270-e-mundo-em-subviewport.md): as decisoes 2 e 4 (320x180 e alvo de 24 px logicos) e os adendos de HiDPI, 3D e pixel art. Ficam valendo as decisoes 1, 3, 5, 6 e 7.
- **Data:** 2026-12-01
- **Decisores:** itsManeka + Claude

## Contexto

O jogo nasceu na jam (2022, Godot 3) so para teclado e ja roda em 320x180 logicos, em janela 640x360, com
`stretch/mode=canvas_items` e `stretch/aspect=keep` (`project.godot:35-40`). A versao final vai para a web e para o
Android, com controles de toque. Duas perguntas precisam de resposta antes de dimensionar a tela e os controles:

1. **Orientacao:** paisagem ou retrato? No celular em retrato o quadro de 320x180 fica com fator x1 e ocupa ~17,5% da
   tela (57600 de 329160 px CSS, em ~390x844). Em paisagem (~844x390 px CSS) o mesmo quadro chega a x2 e ocupa ~70%.
   Ver [orientacao.png](../design/tela-e-controles/png/orientacao.png).
2. **Resolucao logica:** manter 320x180 ou subir para uma resolucao maior (ex.: 480x270)? O tamanho do alvo de toque
   em pixels logicos depende do fator inteiro entre a resolucao logica e a janela do celular. Ver
   [resolucao.png](../design/tela-e-controles/png/resolucao.png).

A pesquisa de controles de toque, `knowledge-base/game-design/controles-de-toque-em-luta-top-down.md` (na raiz do
workspace), fixa o alvo minimo em 48 dp (Google, 48x48dp; Apple, 44x44 pt), com 8 dp de separacao, e traduz esse valor
para pixels logicos com `alvo em px logicos = alvo em dp / k`, sendo `k` o fator inteiro de escala.

Os mockups de luta, orientacao, resolucao e area segura estao em [../design/tela-e-controles/](../design/tela-e-controles/),
e a lista de telas que consome este ADR esta em
`docs/design/tela-e-controles/entrada-f682-f683.md`.

## Decisao

1. **Orientacao: paisagem.** O retrato fica descartado: no retrato o quadro so ocupa ~17,5% da tela. Retrato fica
   apenas como comparativo nos mockups, sem layout proprio.
2. **Resolucao logica: 320x180 mantida.** Continuam valendo `viewport_width=320` e `viewport_height=180`
   (`project.godot:35-36`), `window/stretch/mode="canvas_items"` (`:39`) e `window/stretch/aspect="keep"` (`:40`).
   O filtro de textura e Nearest (`default_texture_filter=0`, `:79`).
3. **Escala inteira x2 no celular.** A escala e o maior fator inteiro que cabe na altura da janela:
   - Janelas de celular em paisagem com 360-430 px CSS de altura: `360 / 180 = 2` e `430 / 180 = 2,39`, cujo maior
     inteiro e `2`. O quadro fica em x2 e o pixel art sai nitido.
   - Com x2, o alvo minimo de 48 dp (= 48 px CSS, pois 1 px CSS = 1 dp) vira **24x24 px logicos** (48 / 2 = 24), com
     **4 px logicos** de separacao (8 dp / 2).
   - Por que nao 480x270: nessa resolucao o fator cai para x1 nas mesmas janelas (`430 / 270 = 1,59` -> 1; o quadro so
     cabe uma vez na altura), e o alvo minimo sobe para **48x48 px logicos**, o dobro do ocupado por x2, sem ganho de
     espaco para os controles.
   - **Suposicao a medir no aparelho:** a faixa de 360-430 px CSS de altura e estimativa. A barra do navegador reduz a
     altura util no web e pode mudar o fator; a verificacao no aparelho fica para a implementacao.
   - **1 px CSS = 1 dp e aproximacao:** com `devicePixelRatio` fracionario (ex.: 2,75) o px CSS nao cai num numero
     inteiro de pixels fisicos; o tamanho real do alvo tambem se confere no aparelho.
4. **Alvo de toque e controles secundarios:**
   - Alvo minimo de acao: **24x24 px logicos** (48 dp), separacao de **4 px logicos** (8 dp).
   - Todo alvo tocavel, inclusive a pausa e os botoes de canto dos menus, tem area de **24x24 px logicos**; o desenho
     pode ser menor que a area (pausa: icone 16x16 dentro da area 24x24, no topo da tela).
   - Fonte: `knowledge-base/game-design/controles-de-toque-em-luta-top-down.md`, secao Alvo de toque minimo.
5. **Aspecto diferente de 16:9: barras (letterbox/pillarbox) com o quadro em escala inteira como referencia.** Com
   `aspect=keep`, a area que sobra vira barra. A expansao do mundo para preencher a janela fica registrada como
   alternativa; o padrao de referencia para a implementacao e o quadro em escala inteira com barras.
6. **Area segura (notch, indicador de Home).** Controles e HUD ficam dentro da area segura. O mockup
   [safe-area.png](../design/tela-e-controles/png/safe-area.png) ilustra o caso com faixa insegura de 24 px logicos nas
   laterais e 12 px embaixo (valores de ilustracao, nao medidos):
   - Stick, ataque, slot de esquiva e pausa ficam dentro da moldura da area segura, nada sob o notch e nada no
     indicador de Home (y > 168).
   - **Achado do mockup:** o HUD de apostas (0-72 x 0-56, `menus/Apostas.tscn`) e o contador `Tempo` (280-310 x 0-42,
     `Ringue.tscn`) invadem a faixa insegura lateral. Precisam ser deslocados para dentro da area segura na
     implementacao. Os valores sao os dos `.tscn` no HEAD; a zona do stick flutuante comeca em y 58, abaixo do HUD.
   - O ringue (centro ~(165,87), raio ~73) fica livre de controles.
7. **Escala da UI independente da escala do mundo.** A escala da UI (controles, HUD, menus) e independente da escala do
   mundo. O mundo pode vir a ser renderizado com outra resolucao, por exemplo num `SubViewport` com resolucao propria,
   sem que a UI mude de escala junto. Nenhuma implementacao deve amarrar o tamanho dos controles de toque ou do HUD a
   resolucao do render do mundo.

## Consequencias

- **Positivas:** o pixel art fica nitido em x2 no celular; o alvo minimo de 24x24 px logicos fica dimensionado; o
  retrato deixa de ser caso a tratar.
- **Negativas / trade-offs:** a tela em paisagem fica com barras quando a janela nao tem a proporcao 16:9; o HUD
  precisa ser recuado para dentro da area segura, o que reduz a area util da tela.
- **Riscos aceitos:** a faixa de 360-430 px CSS de altura e suposicao; a barra do navegador no web pode mudar o fator
  de escala. Medir no aparelho na implementacao.
- **Implementacao derivada:** a implementacao de escala inteira, barras e area segura segue este ADR. O
  dimensionamento dos controles de toque usa o alvo minimo acima.
- **Consumidores:** a lista de telas em `docs/design/tela-e-controles/entrada-f682-f683.md` e os
  mockups de menus dependem deste ADR para escala e alvo de toque.

## Alternativas consideradas

- **Retrato:** descartado; o quadro ocupa ~17,5% da tela.
- **480x270 logicos:** descartado; o fator cai para x1 nas janelas de celular e o alvo minimo sobe para 48x48 px
  logicos sem ganhar espaco para os controles.
- **Escala fracionaria:** descartada; o pixel art fica com pixels de tamanhos desiguais.
- **Expandir o mundo para preencher a janela (em vez de barras):** registrada como alternativa; nao e o padrao de
  referencia deste ADR.

## Adendo (2026-12-02): direcao visual 3D

O [ADR 0008](0008-direcao-visual-3d-low-poly.md) escolheu 3D low-poly pintado a mao para o jogo inteiro (nao 3D
pixelado). Efeito sobre este ADR:

- **Mantidas:** paisagem, escala inteira, barras e area segura (decisoes 1, 3, 5 e 6) e a clausula 7 (UI independente
  do mundo).
- **Emendada a decisao 2:** o mundo 3D e renderizado num `SubViewport` com resolucao propria (a prova usa 640x360,
  material com filtro linear e mipmap), nao em 320x180 Nearest.
- **Alvo de toque:** o invariante de 48 dp com 8 dp de separacao fica. Os 24 px logicos da decisao 4 valem enquanto a UI
  for montada sobre 320x180 em x2; se a resolucao da UI mudar, o alvo e recalculado por `48 dp / k`.
- **Em aberto:** a resolucao em que a UI e desenhada e o `default_texture_filter` (hoje Nearest) ficam para a
  implementacao da luta 3D, sem pixel art.

## Adendo (2026-12-03): direcao visual em pixel art

O [ADR 0010](0010-direcao-visual-toon-pixel-da-esteira.md) substituiu o 0008: o jogo inteiro e pixel art e a luta
continua cena 2D. O adendo de 2026-12-02 acima fica sem efeito: a **decisao 2 volta a valer como escrita** (mundo em
320x180 com Nearest), a UI e montada sobre 320x180 e o alvo de toque e de 24 px logicos. Nao ha mais nada em aberto
sobre resolucao ou filtro da UI.

## Adendo (2026-12-02): fator contado em px fisicos (HiDPI)

Com `display/window/dpi/allow_hidpi` no padrao (true), o canvas no web e em px fisicos (px CSS x `devicePixelRatio`).
Por isso o fator inteiro da clausula 3 e contado em px fisicos: 390 px CSS de altura x dpr 3 = 1170 px -> fator 6,
que ocupa os mesmos 360 px CSS do x2 da clausula 3.

- **Alvo de 24 px logicos em px CSS:** `24 x fator / dpr`. Vale 48 px CSS quando o fator e `2 x dpr` (ex.: dpr 2 com
  altura CSS de 360 a 449; dpr 3 com altura de 360 a 419).
- **Decisao:** `allow_hidpi` fica true, para o pixel sair nitido. Se o aparelho mostrar alvo menor que 48 dp,
  reavaliar limitar o fator por `devicePixelRatio` ou `allow_hidpi=false`.
