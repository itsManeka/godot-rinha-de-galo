# 0011 — Resolucao logica 480x270, mundo 3D em SubViewport e UI em fator inteiro

- **Status:** aceito
- **Data:** 2026-12-15
- **Decisores:** dono do projeto
- **Supera em parte:** [ADR 0006](0006-orientacao-e-resolucao-logica.md) (decisoes 2 e 4 e os adendos de HiDPI, 3D e pixel art)

## Contexto

O quadro de 320x180 deixou a UI sem espaco: o jogo precisa rodar no celular e no navegador do computador, e as telas
herdaram tamanhos de prototipo. O dono pediu medidas antes de decidir. Todas as medidas (6 resolucoes candidatas, duas
politicas de escala, 18 janelas de celular e 15 de computador, orcamento de espaco de 11 telas, porte galo x torcedor)
estao em [docs/design/resolucao-logica/index.md](../design/resolucao-logica/index.md) e nos anexos dessa pasta. Este ADR
registra o que o dono escolheu em 2026-12-15, com as alternativas descartadas e a feature do epic que aplica cada item.

Dado novo do dono: o nome final do jogo e **"Super Galo Fighter Alpha Zero"**. Aqui ele entra so como dado do logo novo;
a troca de nome no projeto (configuracao, README, docs, [ADR 0002](0002-nome-provisorio-e-risco-de-loja.md)) e de uma
feature propria do epic.

## Decisao

### 1. Plataformas-alvo e prioridade

Celular primeiro, navegador do PC junto. Layout e alvos sao dimensionados para o celular em paisagem (caso mais
restrito: 360 a 430 px CSS de altura, dpr 2 a 3,75, alvo de 48 dp). O navegador do PC usa o mesmo quadro e precisa so
caber e ser legivel. Sem export nativo: desktop = navegador (so o preset Web).

- **Dona:** quadro novo e infraestrutura de layout (aplica o quadro); controles de toque na resolucao nova (alvos).

### 2. Politica de escala: mundo e UI separados

O mundo 3D (ringue, plateia, galos) vive num `SubViewport` proprio; a UI usa fator inteiro.

- **Dona:** quadro novo e infraestrutura de layout (cria o mundo em `SubViewport` e mede FPS e filtro); luta, ringue,
  plateia, galos e HUD na resolucao nova (move ringue, plateia e galos para dentro do mundo).

### 3. Variante do mundo e plano B

- **Variante:** decidida no prototipo. A infraestrutura monta o mundo fracionario preenchendo a janela e o mundo em fator
  inteiro com barras; o dono escolhe por imagem. Criterio: nitidez do pixel e uso da tela, sem filtro linear (contradiz o
  [ADR 0010](0010-direcao-visual-toon-pixel-da-esteira.md)).
- **Plano B:** se o mundo em `SubViewport` reprovar (FPS no celular abaixo do piso do ADR 0010, atual >= 30 e minimo
  >= 20, ou filtro ou entrada quebrados), volta o mundo e a UI juntos, na resolucao da UI do item 4, sem nova rodada de
  decisao.
- **Dona:** quadro novo e infraestrutura de layout (prototipo das duas variantes, medida de FPS e filtro, imagem ao dono).

### 4. Resolucao logica da UI e do mundo

- **UI: 480x270**, fator inteiro (`scale_mode=integer`). No celular, 8 de 11 telas cabem em todas as 18 janelas (Opcoes,
  Sobre e Loja ficam de fora so pelo alvo de 48 dp, que a recomposicao resolve); a descricao do galo cabe inteira em 5
  linhas; o texto de 10 px logicos vale 10 a 15 dp. No PC, o "0 de 10" vem de uma unica janela (maximizada 1280x720, dpr
  1,5). Razao de 1,5 ao quadro atual: refaz as 15 telas, as 21 arenas e as 25 specs do kit de UI.
- **Mundo: igual a UI (480x270) por ora.** Sem medida nem montagem, a decisao de um mundo maior fica para depois da
  medida de FPS, com imagem ao dono.
- **Dona:** quadro novo e infraestrutura de layout (viewport 480x270, mundo em `SubViewport`); cada feature de tela
  recompoe a sua.

### 5. Plateia: refazer, com limite de razao

Refazer a plateia (torcedor maior, re-render na esteira junto com as arenas de 480x270). Galos, `tamanho` e colisao
ficam intactos. **Limite: razao galo/torcedor mediano <= 3,0 em largura de lado**, cobrado por teste de dado para as 12
racas. Pela medida do anexo de porte, a plateia precisa de fator ~1,31, ditado pelo `hell_galo` (3,93 hoje).

- **Dona:** luta, ringue, plateia, galos e HUD na resolucao nova (plateia nova e teste de razao).

### 6. Logo e Opcoes

Logo novo na esteira, com o nome "Super Galo Fighter Alpha Zero", empilhado em 2 a 3 linhas, escala inteira x1, ocupando
~50 a 60% da largura de 480x270. `Opcoes` fica ao lado do `?` no topo, sem cobrir o titulo.

- **Dona:** menu inicial, opcoes e sobre na resolucao nova (posicao); feature propria do epic para a troca de nome e o
  logo novo.

### 7. Engrenagem

Definitiva no topo, ao lado do `?` (grupo de botoes utilitarios). O vao entre placa e engrenagem deixa de existir.

- **Dona:** menu inicial, opcoes e sobre na resolucao nova.

### 8. Separacao entre botoes vizinhos

Regra de separacao de 8 dp: `ceil(8 dp * dpr / fator)` px logicos, calculada em runtime (6 a 8 px logicos em 480x270 no
celular). Vale para engrenagem x `?` e para qualquer par de botoes tocaveis. O dono escolheu a regra, nao um valor de 2 a
4 px: os 2 a 4 px medidos ficam abaixo de 8 dp (2,9 a 5,7 dp no S23).

- **Dona:** menu inicial, opcoes e sobre na resolucao nova; controles de toque na resolucao nova (separacao no codigo).

### 9. Stick

Stick partindo de ~80 dp (~1,5x o atual em dp; o atual, ~55 dp no S23, ja foi achado pequeno), afastado da borda pela
margem do item 10. O valor final e ajustado pelo dono no playtest. O alvo minimo de 48 dp continua valendo para os demais
botoes.

- **Dona:** controles de toque na resolucao nova.

### 10. Margens e safe area

Margem lateral de 48 dp e de base de 24 dp, convertidas por `ceil(dp * dpr / fator)` em runtime e somadas aos recortes
reais da safe area do sistema (`SafeAreaFonte`).

- **Dona:** quadro novo e infraestrutura de layout (fator e dpr na ponte); controles de toque na resolucao nova
  (aplicacao).

### 11. Arredondamento do alvo

Teto em runtime: `ceil(48 dp * dpr / fator)` com fator e dpr reais, nunca abaixo de 48 dp. O mesmo teto vale para
separacao, margens e alvo de clique (24 px CSS). `alvo_para_fator` passa a ser usada em runtime no lugar da constante.

- **Dona:** controles de toque na resolucao nova.

### 12. Refino visual geral

So no fim do epic, numa feature de refino visual geral com o dono, antes do QA final. Cada feature de tela recompoe so a
sua.

- **Dona:** refino visual geral com o dono.

### 13. Descricao do galo cortada

Regra: usar o espaco novo antes de rolagem. Medido: em 480x270, a descricao do pior caso (245 caracteres) cabe inteira em
5 linhas no painel.

- **Dona:** selecao, aviario e painel do galo na resolucao nova.

## Consequencias

- **Positivas:** espaco para a UI no celular e no navegador; alvo de 48 dp garantido por teto em runtime, sem constante
  de pior caso; mundo e UI evoluem em resolucoes independentes (clausula 7 do ADR 0006); plano B sem nova decisao.
- **Negativas / trade-offs:** refazer 15 telas, 21 arenas, 25 specs do kit e a plateia na esteira; o mundo em
  `SubViewport` e uma peca nova de infraestrutura; a entrada passa a atravessar o `SubViewportContainer`.
- **Riscos aceitos / nao medido:**
  - FPS do mundo em `SubViewport` no celular: nao medido; abaixo do piso do ADR 0010 aciona o plano B.
  - Filtro do container em fator fracionario: nao medido (nitidez com Nearest so olhando no Godot).
  - Entrada so via `SubViewportContainer`: nao exercitada no jogo.
  - Os ~80 dp do stick nao tem medida: sao ponto de partida para o playtest.
  - O teste de razao <= 3,0 em largura depende de racas com largura estimada pelo `.glb` (`indio_gigante` em 3,01 e
    `asil` sao premissa do anexo de porte).
  - Janela do S23 (duas leituras) e embed do itch nao medidos; altura util da janela maximizada do PC dentro do
    navegador nao lida. A leitura no S23 fica como conferencia manual do dono no QA final do epic.
  - Minimo de 10 dp para texto e premissa sem fonte.
- **Calculo derivado (nao e escolha do dono):** tela de posicao fixa da esteira, sem runtime, aplica a regra do item 8
  no pior caso: 8 px logicos de separacao (dpr 2, altura de 360 px CSS).
- **Mantido do ADR 0006:** paisagem (decisao 1); fator inteiro como regra da UI (decisao 3, com o fator recalculado para
  480x270); barras quando o aspecto difere de 16:9 (decisao 5); controles e HUD dentro da area segura (decisao 6, com as
  margens do item 10); escala da UI independente do mundo (decisao 7, que este ADR aplica).
- **Consumidores a atualizar:** o `.claude/CLAUDE.md` do repo (linha "Viewport: 320x180"), o planejamento, os LEIAME de
  teste e os ADRs que citam 320x180 mudam so na feature de quadro novo e infraestrutura de layout, quando o
  `project.godot` muda; ate la descrevem o estado atual do jogo.

## Alternativas consideradas

- **Plataformas:** ambos com o mesmo peso; PC primeiro; celular primeiro com export nativo de desktop.
- **Escala:** mundo e UI juntos em fator inteiro, como hoje; escala fracionaria com prova de nitidez (recomendada na
  analise); adiar ate medir.
- **Variante do mundo:** fixar fracionario; fixar inteiro. Filtro linear fora (contradiz o ADR 0010). Plano B: voltar a
  escala fracionaria com mundo e UI juntos; abrir nova decisao.
- **Resolucao:** 640x360 (6 de 11 telas; texto abaixo de 10 dp com o kit em 1x); 384x216 (sem ganho sobre 320x180 na
  montagem); 320x180 so com remanejo; 960x540 e 1280x720 ficaram fora da montagem (kit e fonte em 2x). Mundo maior,
  definido apos medir.
- **Plateia:** reduzir o porte dos galos (mexe em colisao e empurrao); ambos; porte visual separado da colisao; limite de
  2,0 em largura (fator ~1,97); limite de 1,5 em altura (ignora a largura, onde esta o 3x); decidir por imagem.
- **Logo:** manter o logo atual em x1; uma linha com fonte menor; x2 sem botoes no topo; decidir por imagem.
- **Engrenagem:** ao lado da placa (posicao provisoria de hoje); decidir na feature do menu.
- **Separacao:** 4 px fixos (valor de hoje); 2 px fixos.
- **Stick:** escolher so no playtest entre 64, 80 e 96 dp; manter o minimo de 48 dp.
- **Margens:** escalar 24/12 por 1,5 (36/18 fixos); manter 24/12 px logicos.
- **Arredondamento:** constante do pior caso por resolucao; arredondar ao mais proximo.
- **Refino visual:** refinar em cada tela.

## Adendo de 2026-12-16: variante A sem barras, quadro como area segura

Decisao do dono em 2026-12-16, depois das medidas de FPS no celular (S23) e no PC (plano B nao acionado: atual ~60 e
minimo 48 a 52 no celular; PC com GPU acima do piso do ADR 0010). Supera "barras quando o aspecto difere de 16:9" (decisao 5
do ADR 0006, mantida acima) e a premissa de que o raiz so desenha o quadro.

- **Variante escolhida: A** (mundo em fator fracionario), padrao da chave unica `mundo` (`MundoSubViewport.PADRAO`). B e
  `off` seguem por flag de debug (`?mundo=B`, `-- --mundo=off`), com teste, ate o refino decidir apagar.
- **Sem barras pretas:** a tela inteira mostra cenario. Em runtime, so sob a variante A, o raiz passa a `stretch` fracionario e
  `aspect=expand` (o `project.godot` nao muda: `integer` + `keep`; B e `off` o mantem). O motor estende a area visivel a partir
  de (0,0), com o eixo limitante exatamente no do quadro e o outro maior (3202x1442 -> 599x270; 1440x1080 -> 480x360).
- **Area segura:** o quadro 480x270 vira o retangulo seguro, centrado na area visivel (`Quadro.retangulo_seguro()`; em janela
  16:9 e `Rect2(0, 0, 480, 270)`). Nenhum item-chave (controles de toque, pausa, HUD, ringue, galos, botoes de menu) sai dele;
  `LayoutLegado.deslocamento()` parte da origem do retangulo seguro, e `ControlesToqueConfig` mede margens a partir dele (o
  inset da safe area do aparelho e absorvido pela folga entre a area visivel e o retangulo seguro).
- **Cenario:** os fundos lisos das cenas (`Fundo` dos menus e da luta) cobrem a area visivel inteira; a arte da faixa extra e
  de outra feature. O `SubViewport` do mundo cobre a area visivel e o container nasce na origem dela.
- **Plano B:** gatilho objetivo em `MundoSubViewport.plano_b_acionado` (atual < 30, minimo < 20, filtro != Nearest ou falha de
  entrada); nao acionado. Acionar = trocar `PADRAO` para `OFF`.

## Adendo de 2026-12-16: HUD de luta nas bordas da area visivel (excecao)

Decisao do dono no portao do HUD da luta (2026-12-16). Excecao a "nenhum item-chave sai do retangulo seguro" do adendo acima,
so para o HUD de luta:

- **Posicao:** Apostas no canto superior esquerdo da area visivel; a regiao da pausa no canto superior direito; o `Tempo` a
  esquerda dela. Pausa e `Tempo` medem 46x46, a 4 px do topo e da borda, com vao de 4 px entre eles (no quadro 480: pausa em
  x 430..476, `Tempo` em x 380..426, y 4..50). Em janela larga os tres acompanham a borda da area visivel, nao o retangulo seguro.
- **Insets:** a safe area do aparelho soma sobre a borda da area visivel, com o inset MEDIDO dessa borda (px logicos pelo
  fator efetivo, `SafeAreaFonte.insets_hud_atuais()`), nao da borda do quadro: em janela larga a faixa extra nao engole o
  recorte. Os controles de toque seguem com o inset do quadro (`insets_atuais()`); sob B/`off` e com override de debug os
  dois coincidem. A conta e `Ringue.layout_hud`, funcao pura.
- **Fora da excecao:** controles de toque, `Retomar`/`Inicio`, ringue e galos continuam dentro do retangulo seguro. Arte e
  margem de toque da pausa seguem em outra feature.

## Adendo de 2026-12-20: controles de toque na resolucao nova

Medidas dos controles de toque no quadro 480x270. Os tamanhos e margens saem em dp e viram px logicos em runtime por
`ceil(dp * dpr / fator)`, sempre com teto (nunca abaixo do dp convertido). A fonte das constantes e
`toque/ControlesToqueConfig.gd`. Onde este adendo diz outra coisa, ele vale sobre o item 9, o item 10 e as medidas em px
logicos do ADR 0007.

- **Stick e ataque:** stick de 80 dp (40 px logicos na metrica de referencia) e ataque de 64 dp (32 px), aprovados pelo
  dono em aparelho real.
- **Slot reservado:** 48 dp, deslocado 16 dp para dentro do ataque e 8 dp acima dele (destro: para a esquerda; canhoto:
  espelhado). A separacao entre stick, ataque e slot e 8 dp. O slot nao e desenhado ate a esquiva existir: o rect segue
  no layout (nenhuma outra UI ocupa o lugar), mas nada aparece na tela.
- **Margens:** lateral de 48 dp e de base de 24 dp, acima da faixa de 12 px do indicador de Home. A margem lateral conta a
  partir da area segura, que ja desconta a folga entre a area visivel e o retangulo seguro: so o inset que passa dessa
  folga empurra o controle para dentro.
- **DPR:** o layout le o dpr real na web, em debug e em release (`SafeAreaFonte.dpr_atual`); so a ponte de estado e
  restrita ao debug. No nativo ele vale 1,0; ler o dpr real na exportacao Android e pendencia.
- **Pausa:** o botao de pausa e uma pastilha opaca do kit com o glifo de pausa. Stick e ataque seguem como forma plana a
  0,45. A regiao de toque da pausa e o maior entre 46 px logicos e o alvo de 48 dp.
- **Limite aceito:** altura menor que 340 px css com recorte lateral grande pode encostar o slot no anel. A matriz de
  teste nao inclui essas janelas.
- **Celular com barra do Chrome:** 696x278 css, dpr 3, area visivel de 674 a 676 x 270 px logicos, sem recorte: os
  controles encaixam, coberto por teste proprio.
- **Stick flutuante:** a base nasce centrada no dedo. So no canhoto com recorte direito grande ela pode cobrir um pedaco do
  anel, enquanto o dedo esta ali (medido com o toque pressionado, nao pela conta geometrica da zona).
- **Chao da luta:** o ladrilho do chao (`GramadoRingue`) repete pela area visivel inteira, na rinha e no Rei dos Galos. O
  fundo da luta e o `body` da pagina em `#6e6038` (os menus usam `#3c2214`). Este trecho supera "a arte da faixa extra e de
  outra feature" do adendo da variante A.
