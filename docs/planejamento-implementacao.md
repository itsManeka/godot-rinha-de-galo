# Plano de Implementacao — Super Galo Fighter Alpha Zero

> **Fonte de verdade** do projeto. Chats limpos (`/feature`, `/epic` em contexto zerado) leem este arquivo antes de
> tocar codigo. Analise de origem: [`analise-inicial.md`](analise-inicial.md). Decisoes com justificativa:
> [`adr/`](adr/README.md). Backlog: issues do GitHub (`gh issue list -R itsManeka/godot-rinha-de-galo`).

## Contexto

Super Galo Fighter Alpha Zero (antes Rinha de Galo; nome final, [ADR 0002](adr/0002-nome-provisorio-e-risco-de-loja.md)) e uma luta sumo de galos
vista de cima: quem sai do ringue perde. Nasceu na #JamSecreto (2022) em Godot 3 (~970 linhas de GDScript, 1 commit).
Objetivo: **jogo completo de longa retencao para web (itch.io) e Android**, com eventos frequentes por atualizacao e
online assincrono.

### O que existe hoje

- **Luta:** mover, atacar e empurrar (`forca - resistencia`); ring-out perde; rinha tem 60 s e empate. IA e uma
  maquina de estados aleatoria igual para todas as racas. Teclado e, na luta, controles de toque (E2).
- **Apostas:** decorativas. A plateia enche um pote sozinha e aposta no favorito (quem apanhou menos ate o momento:
  2/3 nele, 1/3 na zebra; placar empatado, 50/50); o jogador leva 25% (vitoria), 10% (empate) ou nada. Entrada de
  R$ 20. O sorteio da plateia usa um RNG proprio no `Global`, que continua entre as lutas e e reproduzivel com a seed
  de debug.
- **Rei dos Galos:** 5 campeoes em sequencia (Wendel, Viniboy, Wilk, Maneka, Laerte) com os galos especiais; R$ 5000.
- **Aviario e Loja:** racao (+10% composto em tudo, sem teto); galo normal R$ 200, especial R$ 500; cheat codes so em build debug
  (em release o campo e o botao de cheat nem aparecem).
- **Conteudo:** 12 racas (7 normais, 5 especiais) como `.tres` em `dados/galos/`, carregados pelo autoload `GaloManager`.
- **Lacunas:** sem audio; toque so na luta, menus ainda sem toque. Viewport 480x270 paisagem (quadro da UI; mundo em `SubViewport`, ADR 0011).

### Restricoes que guiam as decisoes

1. **A fase offline decide tudo.** Se a luta nao faz o jogador voltar no dia seguinte, o online nao conserta:
   combate, economia e liga vem antes de conteudo, e um beta no itch mede retorno.
2. **Conteudo e evento sao dados** ([ADR 0005](adr/0005-eventos-por-atualizacao-como-dados.md)): cada atualizacao
   traz um pacote de evento (galos, ringues, itens, tema, regras) sem codigo novo.
3. **Celular junto do desktop.** Toque e controle sao requisito, nao porte tardio.
4. **Tudo verificavel pela CLI**, com gate de 3 camadas ([ADR 0004](adr/0004-oraculo-de-jogo-em-3-camadas.md)).
5. **Multiplayer = versus local + online assincrono**, sem tempo real ([ADR 0003](adr/0003-escopo-do-multiplayer.md)).
6. **Jogo inteiro em pixel art de traco limpo, num estilo so** ([ADR 0010](adr/0010-direcao-visual-toon-pixel-da-esteira.md)):
   luta, menus, HUD, icones e retratos. Os galos da luta sao o modelo 3D da esteira de sprites desenhado como sprite.
   Toda arte nasce de spec na esteira e **entra junto com o epic que precisa dela** (secao "Arte"), nao num epic no fim.
7. **Som so no E8** (decisao do dono).

## Arte (esteira de sprites)

A arte do jogo e produzida fora deste repo, na esteira de sprites do dev-workspace (`esteira-sprites/`), e chega aqui
pronta. Tres arquivos em `esteira-sprites/jogos/rinha-de-galo/` mandam:

| Arquivo | O que e |
|---|---|
| `PADRAO.md` | Padrao visual do jogo: medidas, camera, cor, traco, o que nao usar |
| `INVENTARIO.md` | Tudo o que o jogo precisa de arte, por familia, com o epic que consome e o estado; e o que a arte pede ao codigo |
| `RACAS.md` | Ficha das 12 racas (7 reais, 5 especiais), fonte da identidade de cada galo |

Cada epic tem dois tipos de trabalho, que nao se misturam:

1. **Rodada de arte** (feature de arte do epic, pela `/feature`, ou a skill `/sprite` avulsa; sempre no dev-workspace): produz uma familia do inventario (racas, ringue, kit de
   interface, efeitos...), passa pelo revisor e termina num portao do dono por imagem. Saida: sprite (PNG + JSON) ou
   modelo (`.glb` + `.materiais.json`) exportado. Vale como a "feature de design" do epic para o que e visual.
2. **Feature de integracao** (`/feature`, neste repo): leva a saida aprovada para o jogo e escreve o codigo que a usa.
   Nunca desenha, nunca edita PNG e nunca altera o kit `addons/esteira3d/` (copia inteira da esteira).

Uma feature so comeca quando a rodada de arte de que depende esta aprovada. Arte nova que um epic descobrir entra
primeiro no `INVENTARIO.md`; os epics E10 a E12 (telas de conta, ranking, PvP e selecao 2P) sao inventariados ao serem
planejados.

## Ambiente

| Item | Onde |
|---|---|
| Godot 4.7.2 (alvo) | `D:/Dev/.tools/godot-4.7.2/Godot_v4.7.2-stable_win64_console.exe` + templates em `%APPDATA%/Godot/export_templates/4.7.2.stable/` |
| Godot 3.6.3 (referencia da jam) | `D:/Dev/.tools/godot-3.6.3/Godot_v3.6.3-stable_win64.exe` |
| Esteira de sprites | `dev-workspace/esteira-sprites/` (runbook em `README.md`, estado em `ESTADO.md`) |
| Android SDK / JDK | `D:/android/Sdk`; conferir a versao de JDK exigida pelo Godot 4.7 no build Android |

No dev-workspace, os caminhos ficam em `workspace-config.json` → `ecosystems.rinha-de-galo.tools`; fora dele, use a
env `GODOT_PATH`.

## Roadmap

| Epic | Conteudo | Por que nesta posicao | Estado |
|---|---|---|---|
| E1. Migracao e base solida | Baseline jogado no Godot 3.6; migracao para 4.7.2 com mecanica identica (cenas formato 4, fontes, filtro Nearest, `canvas_items`, export `Web`); `.verify.mjs` + GUT; CI; ponte de estado para smoke/bot; `Galo` como `Resource`; save em `user://`; bugs da jam; cheats so em debug | Sem oraculo e ponte nao ha gate para os epics seguintes ([ADR 0001](adr/0001-migrar-para-godot-4.md)) | concluido |
| E2. Mobile, tela, direcao visual e 1o build web | ADR de orientacao e resolucao logica com escala inteira; controles de toque na luta; safe area; **direcao visual decidida** ([ADR 0010](adr/0010-direcao-visual-toon-pixel-da-esteira.md), depois de uma prova de 3D low-poly descartada); **luta com os galos da esteira** (12 racas, ringue padrao, mecanica identica a do E1, FPS medido em celular); **menus e HUD atuais tocaveis e ja em pixel** com o kit de interface da esteira; build web privado no itch. Arte: as 8 racas que faltam, retratos, ringue e plateia, kit de interface, icones e telas atuais | Desbloqueia o teste em celular e fixa o visual antes do E3; o primeiro build ja sai num estilo so | concluido |
| E3. Combate e IA | Tontura % que multiplica o empurrao; acerto unico por golpe (hitbox no instante de impacto); esquiva, golpe carregado e folego; papel claro de cada atributo; hitstop, shake, penas; abstracao `Controlador` (humano/IA); IA com preparacao visivel, temperamento por raca e dificuldade em `.tres`. Arte: clipes `charge`, `heavy`, `dodge`, `dizzy` e `hurt` ligados no jogo (a lista de clipes e confirmada no design), efeitos de luta, HUD de tontura e folego, plateia reagindo, tutorial da primeira luta | A diversao nasce aqui | planejado |
| E4. Economia, liga e progressao + beta | Aposta com valor escolhido e odds pelos atributos; pote vira bonus por estilo; teto e custo crescente de racao; liga com divisoes (Rei dos Galos no topo); XP e nivel; cansaco e ferimento; compra sem repetir galo; **beta publico no itch**. Arte: telas de aposta, liga e plantel, icones de atributo e estado, moeda, trofeu, medalhas, racoes | Fecha o nucleo offline e mede retorno | planejado |
| E5. Conteudo como dados + sistema de eventos | Catalogos `.tres` (racas, ringues/mapas, itens, campeoes, habilidades), cada entrada apontando para o asset da esteira; `EventoDef` (datas, tema visual, exclusivos, regras, loja, recompensas, luta do evento); ativacao por data com gancho para calendario do servidor; evento piloto ponta a ponta; guia `docs/como-criar-um-evento.md` + GUT de validacao do pacote. Arte: kit de tema de evento (o que um evento pode trocar: paleta do ringue, faixa, galo, item) e a arte do evento piloto | Pedido do dono; nasce cedo para todo conteudo seguinte vir no formato | planejado |
| E6. Galo unico, granja e criacao | Galo com ID, nome, genes, cicatrizes, historico e linhagem; granja (alimentar, treinar com minijogos, descanso em tempo real, melhorias); cruzamento com heranca. Arte: variacao por individuo como dado (cor de pena por gene, cicatriz, acessorio sobre a mesma spec da raca), fundo e itens da granja, ovo e ninho | Apego e ciclo de meses | planejado |
| E7. Modo carreira | Historia pelas divisoes, rivais, dialogos; os 5 campeoes viram chefes com ringue proprio e habilidade unica. Arte: retratos dos campeoes e rivais, 5 ringues, obstaculos, efeito da habilidade de cada galo especial | Amarra E3 a E6 numa progressao com historia | planejado |
| E8. Audio e acabamento final | SFX e musica com licenca registrada; passada final de arte sobre o jogo completo (ressalvas anotadas das racas, movimento de interface, consistencia entre telas); logo com o nome final (ja decidido: "Super Galo Fighter Alpha Zero"), icone do app e capa | O som e do dono para o fim; a arte ja veio com cada epic, aqui so se fecha o que sobrou | planejado |
| E9. Publicacao | Nome final ja decidido: "Super Galo Fighter Alpha Zero" ([ADR 0002](adr/0002-nome-provisorio-e-risco-de-loja.md), adendo); itch.io web/desktop; Android (AAB, Play Store), com FPS e tamanho do pacote medidos em aparelho fraco; revisao de politicas de loja; capturas de loja | Lanca o jogo completo single-player | planejado |
| E10. Online — conta e rotina | Via ChumGames: login, save na nuvem, ranking, desafio diario, calendario de eventos pelo servidor, validacao de economia | Rotina diaria; depende de epic no ChumGames | planejado |
| E11. Online — competicao | PvP assincrono (galo defende pela IA de temperamento), temporadas, apostas sociais na luta do dia | Competicao sem tempo real | planejado |
| E12. Versus local | 2 jogadores no mesmo teclado/controle; tela dividida de toque no celular | Barato depois do `Controlador` do E3; pode subir na ordem | planejado |

**Estado do E1 (fechamento):** entregou a migracao para 4.7.2, o oraculo `final` (GUT, export web, smoke dos roteiros
`rinha`, `rei-dos-galos` e `loja`), o save em `user://` e as correcoes da jam. Fecha no merge do PR do epic: #4, #5, #7,
#8, #9, #10, #11, #12, #13, #14 e #15. Pendentes: #17 (toque, E2); #6 (acerto por frame) e #18 (inimigo sem reacao),
E3; #16 (economia), E4; #19 (export binario perde offset do PainelGalo) e #20 (comparador de paridade), sem epic
definido ainda.

**Estado do E2 (2026-12-07):** entregues o ADR de orientacao e resolucao (0006), o esquema de toque (0007), a
resolucao com escala inteira e safe area, os controles de toque da luta, a decisao visual (0010), a luta com os
galos 3D da esteira (ringue e plateia novos; `prova/` e `tools/blender/` da prova low-poly descartada, ADR 0008/0009,
sairam do repo) e os menus e a HUD em pixel na composicao das telas da esteira (menu, Sobre, selecao, aviario, loja,
Rei dos Galos e variantes, HUD, K.O. e fim de luta). Faltam, nesta ordem: build web privado, QA em celular (inclui o
FPS da luta em aparelho fraco). A engrenagem de Opcoes no menu tem posicao provisoria ate a resolucao logica maior.
Rodadas de arte que o E2 espera: (1) as 8 racas que faltam, com retrato e icone das 12; (2) ringue padrao e plateia;
(3) kit de interface, HUD, icones e as telas atuais. A luta depende de (1) e (2); os menus, de (1) e (3).
A rodada (3) inclui a racao da loja e o movimento basico de interface (botao pressionado, entrada de tela).

**E2 concluido (2026-12-15):** QA em celular (Samsung S23 Ultra) feito pelo dono: menus e safe area ok, galos da esteira
aprovados, FPS medio ~60 e minimo 52 no build debug (piso do ADR 0010 atendido; aparelho fraco ainda sem medicao). Os
controles de toque foram afastados da borda (lateral 24 px logicos da borda fisica, base 12 px da area segura; ADR 0007)
e reconferidos pelo dono no celular. Fica aberto o ritmo da luta, levado ao E3. Detalhes em
[`qa-e2-celular.md`](qa-e2-celular.md).

**Resolucao logica maior (2026-12-22, entre o E2 e o E3):** quadro logico de 320x180 para 480x270, com a luta num
`SubViewport` proprio e cenario continuando alem do quadro ([ADR 0011](adr/0011-resolucao-logica-480x270-e-mundo-em-subviewport.md));
menus, HUD, ringue e plateia recompostos na esteira; controles de toque em dp, visiveis desde a abertura da luta
([ADR 0012](adr/0012-controles-de-toque-visiveis-desde-a-abertura-da-luta.md)); nome final e logo novo; malha 3D mais leve
nos galos. Engrenagem de Opcoes na posicao definitiva, no topo ao lado do `?`. A mecanica da luta nao mudou. A conferencia
no S23 nao aconteceu e segue pendente; os achados do QA foram para o E5 (#34), o E8 (#25 a #27) e o E9 (#23, #24, #28 a #33
e #35 a #39). Detalhes em [`design/resolucao-logica/07-qa-final.md`](design/resolucao-logica/07-qa-final.md).

**Pos-lancamento: cadencia de eventos.** Cada evento novo e uma rodada de arte na esteira mais uma `/feature` so de
dados, no formato do E5. Evento que pede codigo novo vira issue do sistema de eventos.

## Ciclos de retencao (alvo)

| Escala | O que acontece |
|---|---|
| Minutos | Sessao de 3 a 5 lutas curtas, treinar e alimentar |
| Dias | Desafio diario, descanso e treino em tempo real, loja rotativa |
| Semanas | Evento/temporada: galo, ringue e campeao novos |
| Meses | Criacao: cruzar galos e montar uma linhagem |

## Regras de trabalho

1. Pipeline sempre a partir da raiz do dev-workspace: `/epic rinha-e<N>-<slug>`; cada feature em sessao limpa.
2. Todo epic com UI tem design aprovado pelo dono antes do codigo: o que e visual, por rodada de arte na esteira com
   portao por imagem; o que e fluxo ou regra, por feature de design. Todo epic termina numa feature de QA.
3. Todo problema encontrado vira issue (sintoma, causa, criterio de aceite).
4. Mudar mecanica ou rebalancear e permitido em feature propria, com o valor em `.tres` e teste GUT.
5. Sem `print` de debug esquecido; cheats e atalhos so em build debug.
6. Arte so pela esteira (secao "Arte"): nada desenhado ou editado neste repo; sprite antigo de `assets/` nao e
   medida nem estilo.

## Fator de escala sob as variantes B e off (nota do C511)

- Razao = menor `janela / quadro` entre os eixos. Razao >= 1: B e off usam o fator inteiro (`floor`), como no C511.
- Razao < 1 (janela menor que o quadro em algum eixo): o fator efetivo (`MundoSubViewport.fator`, `tela.fator`, base dos
  insets e de `tamanho_na_tela`) e a propria razao fracionaria, sem o piso 1 (C2257); a inset fisica da safe area escala com
  ele (50 px a 0,8333 = 60 px logicos). O raiz vai a `fractional` + `keep` em runtime (barras, sem recorte) e o container fica
  na escala 1.
- `SafeAreaFonte.fator_escala` (inteiro, piso 1, publicado em `tela.escala`) nao muda. A variante A (padrao) nao muda.

## Regra de texto por papel (alinhamento vertical)

O alinhamento vertical do texto sobre a tela da esteira vem de uma `FontVariation` (`spacing_top`) por **papel**, nunca por
tela nem por conta. Todas usam a mesma fonte base (`assets/ui/ArkPixel10-Latin.ttf`) e ficam em `menus/fontes/`. O no de
texto aplica a variation em `theme_override_fonts/font`; o `font_size` continua no no (o `spacing_top` e em px e nao muda
com o tamanho, nem quando o codigo troca o `font_size`).

| Papel | Variation | `spacing_top` | Onde |
|---|---|---|---|
| Titulo de placa / numero grande de placa (`font_size` 20) | `FonteTituloPlaca.tres` | -5 | nome da raca, ganhos, titulo do resultado, `K.O!` |
| Texto de placa e texto sobre o fundo (10 px) | `FonteTextoPlaca.tres` | -2 | rotulos e valores, linhas de compra, apostas, dinheiro, mensagem |
| Rotulo de botao (normal e `Cta`) | `FonteRotuloBotao.tres` | -6 | todo `Button` com texto |
| Numero do tempo do HUD (`font_size` 30, rotulo em caixa de 46 px) | `FonteNumeroHud.tres` | -18 | `Tempo` do Ringue |

- O valor e **medido**: render do Godot com janela (sem `--headless`) contra o PNG da tela da esteira, comparando a linha
  do topo da tinta do texto (cor do texto, no retangulo do no); a meta e delta de no maximo 1 px logico. Nao derive o valor
  por conta (metrica da fonte serve so de conferencia).
- Papel novo (outro tamanho ou caixa): crie a `FonteXxx.tres` com o valor medido e acrescente a linha na tabela; nao
  ajuste o `spacing_top` de uma variation existente para uma tela so (as telas dos menus iniciais usam as tres primeiras).
- O teste `test_texto_papel_f862.gd` trava o papel de cada no citado e o valor literal de cada variation.
