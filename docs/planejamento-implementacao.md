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
| E3. Combate e IA | **Roteiro de 22/12/2026: recebe o M2** (Garra, quatro Cantos, Dom de luta, minuto final, bicada de ouro, regra do ringue, truque do chefe, simulador com Dom). **Regra entregue na revisao de dezembro de 2026** ([`revisao-2026-12.md`](revisao-2026-12.md), [`architecture/luta.md`](../architecture/luta.md)): `Lutador` unico com `Controlador` humano ou IA, acerto unico por golpe, tontura %, golpe carregado, esquiva, folego, hitstop e tremida, temperamento por raca e nivel de IA em `.tres`, simulacao IA contra IA. **Falta:** sensacao jogada pelo dono no celular e ajuste dos numeros; equilibrio entre racas pela simulacao; papel de `tamanho`; arte na esteira (efeitos de luta: impacto, poeira, penas, marca de tontura e de carga; plateia reagindo; HUD de tontura e folego desenhada; botao de esquiva); tutorial da primeira luta; K.O. com destaque; marca de qual galo e o do jogador | A diversao nasce aqui | em andamento |
| E4. Economia e progressao do galo + beta | **Roteiro de 22/12/2026: XP, cansaco global e liga saem; entram Conexao 1 a 5, Treino no terreiro e as Classes do Sindicato.** **Ja entregue na revisao:** cache e gorjeta da torcida por estilo (o jogador nunca aposta, [ADR 0013](adr/0013-campanha-como-espinha-e-granja-como-base.md)), teto e custo crescente de racao, compra sem repetir galo. **Falta:** XP e nivel do galo; cansaco e ferimento (descanso na granja); curva de premios e precos medida contra a campanha; revanche e resumo da luta na tela de resultado; custo da entrada visivel antes da luta de rua; painel "Apostas" da luta virar "Torcida" com explicacao; Rei dos Galos antigo absorvido pelo ultimo bairro da campanha; **beta publico no itch**. A liga com divisoes saiu: a progressao e a campanha por bairros. Arte: tela de resultado, icones de atributo e estado, moeda, trofeu, racoes | Fecha o nucleo offline e mede retorno | planejado |
| E5. Conteudo como dados + sistema de eventos | Catalogos `.tres` (racas, ringues/mapas, itens, campeoes, habilidades), cada entrada apontando para o asset da esteira; `EventoDef` (datas, tema visual, exclusivos, regras, loja, recompensas, luta do evento); ativacao por data com gancho para calendario do servidor; evento piloto ponta a ponta; guia `docs/como-criar-um-evento.md` + GUT de validacao do pacote. Arte: kit de tema de evento (o que um evento pode trocar: paleta do ringue, faixa, galo, item) e a arte do evento piloto | Pedido do dono; nasce cedo para todo conteudo seguinte vir no formato | planejado |
| E6. Granja completa, galo unico e criacao | **Roteiro de 22/12/2026: recebe o M3** (lotes de mato, ciscar, tesouros, reliquias, chocadeira, ovos por familia; galo nao se compra; cruzamento fora do escopo). **Ja entregue na revisao (base):** granja como base do jogador com poleiro, milharal, paiol e banca em `.tres`, producao de milho em tempo real e save ([`architecture/campanha-e-granja.md`](../architecture/campanha-e-granja.md), [`design/granja/design.md`](design/granja/design.md)). **Falta:** terreno desenhado com as estruturas e os galos andando (hoje a tela e uma lista); uso do milho alem de custo de melhoria (alimentar, treinar); estruturas novas (terreiro de treino, enfermaria, chocadeira); galo com ID, nome, genes, cicatrizes, historico e linhagem; treino com minijogos; descanso em tempo real; cruzamento com heranca. Arte: fundo e estruturas da granja por nivel, icones de milho e fama, variacao por individuo como dado, ovo e ninho | Apego e ciclo de meses | planejado |
| E7. Campanha: bairros 2 a 5 | **Roteiro de 22/12/2026: a campanha passa a ter oito fases** (M1: prologo, Sarjeta e Granja da Dona Lenora; M4: Vila Pintinho, Centrao e Estrada Velha; M5: Baixada do Metal, Arena e Torre da Fortuna). O texto a seguir descreve o desenho anterior, de cinco bairros. **Ja entregue na revisao:** sistema da campanha como dados (bairro, luta, chefe, falas, premio), prologo, tela da campanha, dialogo, progresso no save e o bairro 1 (Vila Pintinho) jogavel ([`design/campanha/enredo.md`](design/campanha/enredo.md)). **Falta:** bairros 2 a 5 como dados (Centrao, Estrada Velha, Baixada do Metal, Arena Alpha Zero), cada chefe com ringue proprio e habilidade unica do galo especial; mapa da cidade; rivais recorrentes; final e creditos; abrir o jogo direto na historia na primeira vez (hoje o menu antigo e a cena de abertura porque os roteiros de smoke dependem dele). Arte: retratos de quem fala (Dona Neide, rivais, chefes), fundos de dialogo, mapa, 5 ringues, obstaculos, efeito da habilidade de cada galo especial | Amarra tudo numa progressao com historia | planejado |
| E8. Audio e acabamento final | SFX e musica com licenca registrada; passada final de arte sobre o jogo completo (ressalvas anotadas das racas, movimento de interface, consistencia entre telas); logo com o nome final (ja decidido: "Super Galo Fighter Alpha Zero"), icone do app e capa | O som e do dono para o fim; a arte ja veio com cada epic, aqui so se fecha o que sobrou | planejado |
| E9. Publicacao | Nome final ja decidido: "Super Galo Fighter Alpha Zero" ([ADR 0002](adr/0002-nome-provisorio-e-risco-de-loja.md), adendo); itch.io web/desktop; Android (AAB, Play Store), com FPS e tamanho do pacote medidos em aparelho fraco; revisao de politicas de loja; capturas de loja | Lanca o jogo completo single-player | planejado |
| E10. Online — conta e rotina | Via ChumGames: login, save na nuvem, ranking, desafio diario, calendario de eventos pelo servidor, validacao de economia | Rotina diaria; depende de epic no ChumGames | planejado |
| E11. Online — competicao | PvP assincrono (galo defende pela IA de temperamento), temporadas, apostas sociais na luta do dia | Competicao sem tempo real | planejado |
| E12. Versus local | 2 jogadores no mesmo teclado/controle; tela dividida de toque no celular. Com o `Controlador` pronto, falta so um segundo `ControladorHumano` com acoes proprias e a tela de escolha | Barato depois do `Controlador`; pode subir na ordem | planejado |

### Roteiro e game design de 22/12/2026

O dono entregou um rascunho de universo e roteiro; o planejamento completo está em
[`design/roteiro/`](design/roteiro/README.md) (universo, game design, história em oito fases, 42 raças, produção). Ele
muda o conteúdo dos epics abaixo, não a ordem deles:

| Marco do roteiro | O que entrega | Epic |
|---|---|---|
| M1 — Do Zero | Prólogo novo, tutorial, fases 1 (Sarjeta) e 2 (Granja da Dona Lenora), mapa com Cidade e Granja, menu de dois botões | E7 |
| M2 — Conexão | Conexão 1 a 5, Garra, quatro Cantos, Dom de luta, minuto final, simulador com Dom | E3 e E4 |
| M3 — A granja viva | Lotes de mato, ciscar, tesouros, chocadeira, ovos por família | E6 |
| M4 — A Liga | Fases 3 a 5, regra do ringue, treino, Classes do Sindicato | E7 (com E4) |
| M5 — A Casa Cai | Fases 6 a 8, epílogo e créditos | E7 |
| M6 — Pós-jogo | Defesa do cinturão, ninhal, Circuito Galáctico (eventos) | E5 |

Mudanças de desenho que este documento propõe (passam a valer com o merge dele): galo não se compra, choca-se (o chefe entrega ovo); XP e cansaço global saem,
entram Conexão e Treino; cruzamento sai do escopo; o menu inicial fica só com Novo jogo/Continuar e Configurações.

**Estado do E1 (fechamento):** entregou a migracao para 4.7.2, o oraculo `final` (GUT, export web, smoke dos roteiros
`rinha`, `rei-dos-galos` e `loja`), o save em `user://` e as correcoes da jam. Fecha no merge do PR do epic: #4, #5, #7,
#8, #9, #10, #11, #12, #13, #14 e #15. Pendentes: #17 (toque, E2); #6 (acerto por frame) e #18 (inimigo sem reacao),
E3; #16 (economia), E4 (os tres resolvidos na revisao de dezembro de 2026); #19 (export binario perde offset do PainelGalo) e #20 (comparador de paridade), sem epic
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

**Revisao de dezembro de 2026 (entre o E2 e o E3):** revisao da analise inicial, da jogabilidade, do design, da HUD e
da personalidade, com implementacao no mesmo passo. Documento: [`revisao-2026-12.md`](revisao-2026-12.md). Decisao de
rumo: a campanha e o modo principal e a granja e a base ([ADR 0013](adr/0013-campanha-como-espinha-e-granja-como-base.md),
status proposto, com a tabela "Decisoes para o dono"). Entregou a regra nova da luta, a economia sem aposta do jogador, o
sistema da campanha com o bairro 1 e a base da granja; o roadmap acima ja reflete o que sobrou em cada epic. Ordem
sugerida daqui: fechar o E3 (sensacao e arte da luta), depois E7 (bairros 2 a 5) e E6 (granja desenhada) intercalados com
o E4; o E5 continua antes de qualquer conteudo de evento. Fecham no merge: #6, #18 e #16. Nao verificado nesta revisao:
a sensacao da luta nova no celular (so o dono joga) e o FPS com os efeitos de impacto.

**Pos-lancamento: cadencia de eventos.** Cada evento novo e uma rodada de arte na esteira mais uma `/feature` so de
dados, no formato do E5. Evento que pede codigo novo vira issue do sistema de eventos.

## Conteudo da campanha (roteiro)

A historia e o conteudo da campanha (fases, falas, chefes, raças, ovos) vem do roteiro em `docs/design/roteiro/`
(indice em `00-LEIAME.md`, game design em `02-game-design.md`, historia em `03-roteiro.md`, producao em `05-producao.md`).
Ele substitui [`design/campanha/enredo.md`](design/campanha/enredo.md) como fonte do enredo. O roteiro vai por marcos,
cada um jogavel e publicavel; o epic E7 (bairros 2 a 5) passa a ser entregue pelos marcos M1, M4 e M5.

| Marco | Entrega | Estado |
|---|---|---|
| M1 — Do Zero | Prologo novo, tutorial, fases 1 e 2, granja entregue pela Dona Lenora, mapa com Cidade e granja, menu de dois botoes, chocadeira e ovo, notificacao que se recusa, truque dos dois primeiros chefes | implementado nesta branch (PR #58) |
| M2 — Conexao | Conexao 1 a 5, gosto por temperamento, Garra, os quatro Cantos, Dom de luta, minuto final e trena do Fiscal, simulador com Dom e Canto | implementado nesta branch (PR #58) |
| M3 — A granja viva | Mato alto, ciscar, tesouros, ovos na banca | jogavel: familias e Dons, lotes, achados, banca, reliquias, telas e tutorial dos lotes |
| M4 — A Liga | Fases 3, 4 e 5; regras de ringue (torcida, escuro); Conexao rachada; terreiro e treino; Classes | completo: fases 3, 4 e 5 jogaveis, racas novas, truques continue, lag e sem cabeca, regras torcida e escuro, Conexao rachada e reparada, terreiro, Classes e ninhal; bustos do elenco entregues |
| M5 — A Casa Cai | Fases 6, 7 e 8, epilogo e creditos; torneio com cansaco; melhor de tres; Despertar | fases 6, 7 e 8 jogaveis, com Despertar, epilogo, creditos e marcos do pos-jogo; falta a arquibancada |
| M6 — Pos-jogo | Defesa do cinturao, ninhal, luta secreta, primeiro evento do Circuito Galactico | Defesa, coroas, ninhal completo (com as sete racas exclusivas), album de racas, luta secreta e evento "Etapa Zero" jogaveis; dificuldade medida so em simulacao |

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
