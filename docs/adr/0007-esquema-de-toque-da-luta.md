# 0007 — Esquema de toque da luta: stick flutuante ou fixo, ataque a direita, espelho para canhoto

- **Status:** aceito; decisao 9 superada pelo [0012](0012-controles-de-toque-visiveis-desde-a-abertura-da-luta.md)
- **Data:** 2026-12-01
- **Decisores:** itsManeka + Claude

## Contexto

A luta hoje so roda no teclado (`ui_left`/`ui_right`/`ui_up`/`ui_down` para mover, `ataque` para atacar). Levar a
luta ao celular e ao navegador exige um esquema de toque que mantenha o mesmo modelo de entrada: o movimento e
digital (oito direcoes, o vetor e normalizado em `jogador/Jogador.gd:83-84`), e o ataque e um botao proprio.

Restricoes que moldam a decisao:

- O consumidor do movimento e o ataque (`jogador/Jogador.gd:83-98`) le as acoes de input e nao precisa saber de toque.
- A tela e 320x180 logicos em escala inteira x2 no celular, em paisagem ([ADR 0006](0006-orientacao-e-resolucao-logica.md)).
  Os controles precisam caber nas faixas seguras e nao cobrir o ringue.
- O alvo minimo de toque e 48 dp, que vira 24x24 px logicos em x2, com 8 dp (4 px logicos) de separacao.
- Esquiva e golpe carregado sao acoes futuras; o layout precisa reservar espaco para elas sem refazer a tela.
- Canhotos precisam de uma forma de inverter o layout, e o playtest no aparelho decide o padrao de movimento.

A pesquisa de controles de toque em luta top-down (`knowledge-base/game-design/controles-de-toque-em-luta-top-down.md`,
na raiz do workspace) embasa os numeros e as alternativas aqui descritas.

Os mockups de referencia estao em [luta-flutuante.png](../design/tela-e-controles/png/luta-flutuante.png),
[luta-fixo.png](../design/tela-e-controles/png/luta-fixo.png) e [luta-canhoto.png](../design/tela-e-controles/png/luta-canhoto.png).
A lista de telas que consome este esquema esta em [entrada-f682-f683.md](../design/tela-e-controles/entrada-f682-f683.md).

## Decisao

1. **Movimento: dois modos alternaveis nas opcoes.**
   - **Stick flutuante:** surge onde o polegar esquerdo pousa, numa zona a esquerda da tela. Enquanto ninguem toca, a
     base fica visivel em baixa opacidade, para indicar onde o stick aparece.
   - **Stick fixo:** base no canto inferior esquerdo, sempre visivel.
   - O padrao e decidido jogando no aparelho. **Padrao provisorio: flutuante.** Ate o playtest no aparelho, a
     implementacao entrega os dois modos e o flutuante como padrao.
2. **Direcao digital.** O stick nao e analogico para o jogo: ele decide entre **parado** e **um de 8 setores de 45
   graus**. A implementacao usa zona morta radial e histerese na borda dos setores, para que o dedo parado na fronteira
   nao alterne entre duas direcoes.
   - **Zona morta: valor inicial a calibrar no playtest.** Nenhum numero deste ADR e o valor final; ele sai do
     playtest no aparelho e fica registrado no codigo da camada de toque.
3. **Ataque: botao visivel no canto inferior direito**, dentro da area segura do [ADR 0006](0006-orientacao-e-resolucao-logica.md),
   com alvo minimo de **24x24 px logicos (48 dp)**. Golpe carregado (futuro) e **segurar o botao de ataque**, sem slot novo.
4. **Esquiva (futuro): configuravel nas opcoes entre dois formatos:**
   - **slot** de 24x24 px logicos acima e a esquerda do ataque, a 6 px logicos de distancia; ou
   - **gesto**.

   A area do slot fica reservada no layout nos dois casos, para que nenhuma outra UI ocupe esse espaco.

   Nota (2026-12-20): no quadro 480x270 o slot e de 48 dp, deslocado 16 dp para dentro do ataque e 8 dp acima dele; o
   numero de 24x24 px e 6 px deste trecho vale so para 320x180. Enquanto a esquiva nao existe, o slot fica reservado e
   invisivel: um circulo sem funcao na tela vira ruido. Ver o adendo de 2026-12-20 do ADR 0011.
5. **Canhoto: opcao salva, liga/desliga.** Quando ligada, espelha o layout: stick a direita, ataque e esquiva a esquerda.
   **A pausa nao espelha**: ela continua no topo, no mesmo lugar, porque na esquerda cairia sobre o HUD de apostas.
6. **Pausa: no topo, a esquerda do contador `Tempo`**, com area tocavel de **24x24 px logicos (48 dp)** a pelo menos
   4 px logicos do contador; o icone fica menor (16x16) dentro da area. Nos mockups (contador na posicao atual, x 280)
   a area fica em x 250-274, y 0-24; quando o contador for recuado para dentro da area segura (ADR 0006, decisao 6), a
   pausa recua junto.
7. **Injecao de entrada.** A camada de toque so pressiona e solta as acoes `ui_left`, `ui_right`, `ui_up`, `ui_down`
   e `ataque`. O consumidor em `jogador/Jogador.gd:83-98` permanece sem mudanca. Uma acao ja pressionada pelo teclado
   ou pelo controle fisico nunca e assumida nem solta pela camada de toque.
8. **Multitoque.**
   - Um dedo por zona: o stick acompanha o id do proprio toque, e o ataque aceita outro dedo ao mesmo tempo.
   - Dedo extra numa zona ja ocupada e ignorado.
   - Pausa, perda de foco e fim da luta soltam todas as acoes.
9. **Visibilidade.** Os controles de toque so aparecem em dispositivo de toque, depois de um toque real, ou com a flag
   de debug ligada. Teclado e controle fisico nao mostram os controles.

## Consequencias

- **Positivas:** o movimento continua no mesmo contrato digital do teclado, sem mudar o consumidor; o layout reserva
  o espaco das acoes futuras; o canhoto e atendido com uma opcao, sem editor de layout; o padrao so muda depois do
  playtest, sem refazer a tela.
- **Negativas / trade-offs:** dois modos de movimento exigem dois layouts testados; o espelho precisa ancorar os
  controles por lado para nao quebrar a pausa; a zona morta so tem valor real depois do playtest.
- **Riscos aceitos:**
  - Os valores de zona morta, histerese e tamanho do stick sao iniciais e saem do playtest no aparelho.
  - A faixa de altura da janela (360-430 px CSS) e uma suposicao herdada do [ADR 0006](0006-orientacao-e-resolucao-logica.md).
  - Sem fonte primaria para o posicionamento de esquiva em luta mobile; a posicao do slot e uma inferencia de layout.
- **Implementacao derivada:** a camada de toque segue este ADR; a escala e a area segura seguem o [ADR 0006](0006-orientacao-e-resolucao-logica.md).
  Os nomes dos modos nas opcoes sao de apresentacao e podem mudar sem alterar a decisao.

## Alternativas consideradas

- **So stick fixo:** descartado como padrao provisorio. O polegar sempre volta ao mesmo lugar, o que e previsivel, mas
  exige acertar o centro sem olhar e nao aproveita a area de toque quando ninguem toca. Continua disponivel como modo
  alternavel.
- **So stick flutuante, sem opcao:** descartado. Com o dono decidindo entre os dois modos, a escolha fica nas opcoes e
  o padrao sai do playtest.
- **Stick analogico (radial escalado):** descartado. O movimento do jogo e digital; a escala analogica nao muda o
  resultado e aumenta o custo de calibracao.
- **Pausa espelhada no canhoto:** descartada. Cairia sobre o HUD de apostas no canto superior esquerdo.
- **Esquiva com botao proprio sempre visivel:** descartada como unico formato. Com a opcao de gesto, o jogador escolhe
  o formato que prefere, e a area do slot fica reservada nos dois casos.
- **Golpe carregado com slot proprio:** descartado. Segurar o botao de ataque ja cobre o caso e nao ocupa espaco novo.

## Adendo (2026-12-02): aparencia 3D

O [ADR 0008](0008-direcao-visual-3d-low-poly.md) levou o jogo inteiro para 3D low-poly pintado a mao. O comportamento
deste ADR (decisoes 1 a 9) continua valendo; so a aparencia muda: stick, botoes e pausa seguem o estilo 3D, em vez de
desenho 2D sobre a luta. Posicao, tamanho e area tocavel ficam como estao. Os controles de toque sao excecao da aparencia: ver o
[ADR 0008](0008-direcao-visual-3d-low-poly.md).

## Adendo (2026-12-03): aparencia em pixel art

O [ADR 0010](0010-direcao-visual-toon-pixel-da-esteira.md) substituiu o 0008. O adendo de aparencia 3D acima fica sem
efeito. Os controles de toque continuam como formas planas semitransparentes desenhadas por codigo (adendo dos
controles do 0008, mantido pelo 0010); o comportamento (decisoes 1 a 9) nao muda.

## Adendo (2026-12-02): forma de implementacao do toque

Os nos nativos do Godot (`VirtualJoystick` e `TouchScreenButton`) cuidam do rastreio do dedo, do multitoque e do modo do
stick, mas escrevem so em acoes privadas do toque, nunca nas `ui_*` nem em `ataque`. Uma camada fina ao redor deles
quantiza o vetor em 8 setores com histerese (decisao 2) e so pressiona ou solta `ui_*` e `ataque` quando o teclado ou o
controle fisico nao as seguram (decisao 7). Motivo: o no nativo nao tem histerese por setor e solta acao segurada pelo
teclado.

A visibilidade segue a decisao 9 por regra propria: toque real (o emulado pelo mouse nao conta) ou flag de debug. O modo
de visibilidade so-toque do no nao e usado, pois o motor o mostra com mouse emulado.

Modo do stick, canhoto e opacidade existem so como mecanismo; a opcao salva e o botao de pausa ainda nao existem (a
regiao da pausa segue reservada). A luta da Rinha e a do Rei dos Galos usam os mesmos controles.

## Adendo (2026-12-15): quadro de 480x270

O [ADR 0011](0011-resolucao-logica-480x270-e-mundo-em-subviewport.md) muda o quadro para 480x270. O comportamento (decisoes
1 a 9) nao muda; mudam as medidas: alvo de toque por teto em runtime (`ceil(48 dp * dpr / fator)`), stick partindo de ~80
dp (ajuste no playtest), margens de 48 dp (lateral) e 24 dp (base) somadas a safe area do sistema, e separacao de 8 dp
entre botoes vizinhos. Os valores em px logicos deste ADR e da nota abaixo valem para 320x180.

## Nota (2026-12-15): margem da borda

Decisao do dono no QA do E2 no celular, em duas conferencias. Na 1a, a distancia entre stick e ataque e a borda da area
segura passou de 4 px logicos (8 dp) para 12 px logicos (24 dp). Na 2a (ajuste apos essa conferencia), a distancia
inferior ficou boa e a lateral pediu mais folga. Decisao final (2026-12-15):

- **Lateral: 24 px logicos (48 dp) da borda fisica da tela.** Se o inset da safe area obriga mais, o alvo fica no
  minimo 4 px logicos dentro da area segura (sem entalhe: 24 px; inset de 24 px: 28 px da borda e 4 px da area segura).
- **Inferior: 12 px logicos (24 dp) da area segura**, respeitando o limite do indicador de Home.

Vale em retrato, paisagem e canhoto (o canhoto troca o lado de stick e ataque, cada um pela regra do seu lado). A separacao
minima entre alvos segue 4 px logicos (decisao 3 e 4 acima); a regiao da pausa nao muda (decisao 6). O slot do E3 segue
a 6 px do ataque, relativo a ele.

## Adendo (2026-12-22): o slot reservado virou o botao de esquiva

A esquiva existe (ver [luta.md](../../architecture/luta.md)) e ocupa o slot reservado: botao visivel, desenhado por
codigo como os demais, no mesmo retangulo (48 dp, acima do ataque, espelhado no canhoto). Vale o formato "slot" da
decisao 4; o gesto nao foi feito. A camada de toque passa a pressionar tambem a acao `esquiva`, com a mesma regra da
decisao 7 e a mesma trava para toque mais curto que um tick. O golpe carregado segue a decisao 3: segurar o botao de
ataque mantem `ataque` pressionada.

## Adendo (2026-12-22): glifo da esteira nos botoes e lugar da pausa

Ataque e esquiva passam a usar o glifo da esteira (`assets/hud_luta/`, com o estado apertado), quase opacos; o stick
continua desenhado por codigo e semitransparente. Posicao e area tocavel nao mudam. A pausa sai do lado do relogio
(decisao 6) e fica logo abaixo da placa do rival, no canto superior direito: as placas dos lutadores ocupam o topo e o
relogio vai para o centro.
