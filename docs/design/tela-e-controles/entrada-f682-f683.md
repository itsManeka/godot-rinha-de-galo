# Entrada de design: lista de telas e alvo de toque minimo

Este documento e a entrada de dois trabalhos seguintes: o design dos menus tocaveis e a implementacao de resolucao,
escala e area segura. Ele registra as telas do jogo com o que cada uma tem de interativo, o alvo de toque minimo em
pixels logicos e os pontos que a implementacao precisa cumprir. As decisoes de orientacao e resolucao estao no
[ADR 0006](../../adr/0006-orientacao-e-resolucao-logica.md); o esquema de toque da luta esta em
`0007-esquema-de-toque-da-luta.md`.

Os valores de posicao e tamanho vem dos arquivos `.tscn` no HEAD. Quando um valor e de ilustracao (o mockup de area
segura), esta marcado como tal.

## (i) Tabela de telas

| Tela | Cena | O que tem de interativo | Rolagem/lista | Observacao para toque |
| --- | --- | --- | --- | --- |
| Menu inicial | `menus/MenuIniciar.tscn` | Quatro botoes de imagem (Aviario, Loja, Rinha, Rei dos galos) em `GridContainer`; botao `?` (Sobre) no canto superior direito | Nao | Os botoes de imagem tem 64x64 px logicos, acima do minimo. O botao `?` tem 18x19 px logicos, abaixo do minimo. A descricao das opcoes so aparece por `mouse_entered`; no toque nao ha hover, entao o texto precisa aparecer ao toque. |
| Sobre (overlay do menu inicial) | painel `Infos` dentro de `menus/MenuIniciar.tscn`; abre por `_on_Sobre_button_down` em `menus/MenuIniciar.gd` | Botao `X` (`Fechar`, 20x20 px logicos); links no texto (`RichTextLabel`, `meta_clicked`) | Sim: `RichTextLabel` com texto mais alto que a caixa (288x120 px logicos); sem `ScrollContainer`, a rolagem depende do componente | O `X` e 20x20, abaixo do minimo. Os links do texto sao alvos de toque pequenos e nao tem area propria. Sobre nao e cena: e painel do menu inicial. |
| Selecao de galo | `menus/SelecionarGalo.tscn` | Botoes Voltar (37x19) e Batalhar (47x19); lista de galos | Sim: `GridGalos`, `ScrollContainer` de `menus/grids/GridVerticalGalos.tscn`, com `VBoxContainer` dentro | Os dois botoes tem altura 19, abaixo do minimo. Recomendacao: o alvo de cada galo deve ser a linha inteira, nao so o nome; o tamanho do item nao aparece no `.tscn` lido. |
| Aviario | `menus/Aviario.tscn` | Botoes Voltar (37x19) e Melhorar, rotulado "Usar racao" (58x19); lista de galos; painel do galo | Sim: `GridGalos`, `ScrollContainer` de `menus/grids/GridVerticalGalos.tscn` | Os dois botoes tem altura 19, abaixo do minimo. O contador "Quantidade" e so texto. |
| Loja | `menus/Loja.tscn` | Botoes Voltar (37x19) e Ok (21x24) do campo de cheat; tres botoes de item (Galo Aleatorio, Galo Especial Aleatorio, Racao Especial, 90x20 cada); campo de texto `CheatCodes` (72x24) | Nao: lista fixa em `ItemList`/`VBoxContainer`, sem `ScrollContainer` | Os tres botoes de item tem 90x20 e as linhas sao separadas por 4 px logicos, igual ao minimo de separacao; a altura 20 fica abaixo de 24. Voltar (altura 19) e Ok (largura 21) tambem ficam abaixo do minimo. `CheatCodes` e um `LineEdit`, que abre o teclado virtual. |
| Luta concluida | `menus/LutaConcluida.tscn` | Botao Inicio (48x20) | Nao | Altura 20, abaixo do minimo. A raiz da cena se chama `MenuIniciar` no `.tscn`, com script `LutaConcluida.gd`: nome a conferir na implementacao. |
| Rei dos galos | `menus/ReiDosGalos.tscn` | Botao Lutar (37x19); painel do galo | Nao | Altura 19, abaixo do minimo. |
| Painel do galo | `menus/PainelGalo.tscn` | Nenhum botao. Usado como painel dentro de Aviario, SelecionarGalo e ReiDosGalos | Nao: sem `ScrollContainer`; o `RichTextLabel` de descricao pode rolar se o texto passar de 70 px | Sem alvo de toque; so apresentacao. |
| Apostas (HUD da luta) | `menus/Apostas.tscn`, instanciado em `Ringue.tscn` | Nenhum. Rotulos "Apostas", "(R$)", "Seu galo" e "Galo adv" com valores | Nao | Canto superior esquerdo, area 0-72 x 0-56 no `.tscn` (fundo em 4-68 x 7-52). O mockup de area segura marca esse trecho como invadindo a faixa insegura lateral: precisa ser deslocado para dentro. |
| Ringue (HUD da luta e camada de controles de toque) | `Ringue.tscn` | Nenhum botao hoje. Contador de tempo `Tempo` (offset 280-310 x 0-42 no `.tscn`) e rotulo "K.O!" (oculto). A camada de controles de toque ainda nao existe na cena | Nao | Controles de toque ficam fora do ringue (centro ~(165,87), raio ~73) e dentro da area segura. O contador `Tempo` tambem invade a faixa insegura: ver (iii). |

## (ii) Alvo minimo

- **Alvo de toque:** 24x24 px logicos (48 dp), com separacao de 4 px logicos (8 dp) entre alvos.
- **Sem excecao para controle secundario:** pausa e botoes de canto dos menus (`?`, `X`) tambem tem area tocavel de
  24x24 px logicos; o desenho pode ser menor (a pausa usa icone 16x16 dentro da area).
- **Valido para:** 320x180 em escala inteira x2, janela de celular em paisagem com 360 a 430 px CSS de altura
  (ADR 0006).
- **Fonte:** pesquisa de controles de toque em luta top-down, no workspace
  (`knowledge-base/game-design/controles-de-toque-em-luta-top-down.md`). Ela cita o Google (48x48 dp, separados por
  8 dp) e a Apple (44x44 pt para controles frequentes; 28x28 pt para controles menos usados). Conversao: alvo em
  px logicos = alvo em dp / k, com k = 2.

Consequencia para o design: quase todos os botoes atuais das telas (altura 19 a 20 px logicos) ficam abaixo de 24 px.
O desenho pode ficar menor que o alvo, desde que a area tocavel chegue a 24x24 px logicos.

## (iii) Pontos que a implementacao de resolucao, escala e area segura deve cumprir

1. **Escala inteira.** Usar o maior fator inteiro que cabe na altura da janela (x2 em celular de paisagem). Sem
   escala fracionaria.
2. **Barras.** Com `aspect=keep` e proporcao diferente de 16:9, a area que sobra vira barra (letterbox ou pillarbox),
   com o quadro em escala inteira como referencia (ADR 0006, decisao 5).
3. **Area segura.** Controles e HUD ficam dentro da area segura: nada sob o notch nem no indicador de Home (y > 168,
   ADR 0006, decisao 6). Os valores de faixa insegura do mockup (24 px logicos nas laterais, 12 px embaixo) sao
   ilustrativos, nao medidos.
4. **HUD de apostas e contador deslocados para dentro da area segura.** Achado do mockup. A fonte dos valores e o
   `.tscn`: HUD de apostas 0-72 x 0-56 (`menus/Apostas.tscn`) e contador `Tempo` 280-310 x 0-42 (`Ringue.tscn`). Os
   dois invadem a faixa insegura lateral.
5. **Escala da UI independente da escala do mundo** (ADR 0006, decisao 7). O mundo pode ser renderizado com outra
   resolucao, por exemplo num `SubViewport` com resolucao propria, sem que a UI mude de escala. Nenhuma
   implementacao amarra o tamanho dos controles de toque ou do HUD a resolucao do render do mundo.

## (iv) Consumidores

- **Design dos menus tocaveis:** usa a tabela de (i) para desenhar as telas com alvos de 24x24 px logicos, separacao
  de 4 px logicos e rolagem onde a tabela marca "Sim".
- **Implementacao de resolucao, escala e area segura:** usa os pontos de (iii) e os valores de (ii).
- **Esquema de toque da luta:** `0007-esquema-de-toque-da-luta.md` usa o alvo minimo de (ii) para dimensionar stick
  e ataque, e a regra de area segura de (iii) para posicionar os controles.
