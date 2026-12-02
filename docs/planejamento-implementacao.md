# Plano de Implementacao — Rinha de Galo

> **Fonte de verdade** do projeto. Chats limpos (`/feature`, `/epic` em contexto zerado) leem este arquivo antes de
> tocar codigo. Analise de origem: [`analise-inicial.md`](analise-inicial.md). Decisoes com justificativa:
> [`adr/`](adr/README.md). Backlog: issues do GitHub (`gh issue list -R itsManeka/godot-rinha-de-galo`).

## Contexto

Rinha de Galo (nome provisorio, [ADR 0002](adr/0002-nome-provisorio-e-risco-de-loja.md)) e uma luta sumo de galos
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
- **Lacunas:** sem audio; toque so na luta, menus ainda sem toque. Viewport 320x180 paisagem.

### Restricoes que guiam as decisoes

1. **A fase offline decide tudo.** Se a luta nao faz o jogador voltar no dia seguinte, o online nao conserta:
   combate, economia e liga vem antes de conteudo, e um beta no itch mede retorno.
2. **Conteudo e evento sao dados** ([ADR 0005](adr/0005-eventos-por-atualizacao-como-dados.md)): cada atualizacao
   traz um pacote de evento (galos, ringues, itens, tema, regras) sem codigo novo.
3. **Celular junto do desktop.** Toque e controle sao requisito, nao porte tardio.
4. **Tudo verificavel pela CLI**, com gate de 3 camadas ([ADR 0004](adr/0004-oraculo-de-jogo-em-3-camadas.md)).
5. **Multiplayer = versus local + online assincrono**, sem tempo real ([ADR 0003](adr/0003-escopo-do-multiplayer.md)).
6. **Jogo inteiro em 3D low-poly pintado a mao, num estilo so** ([ADR 0008](adr/0008-direcao-visual-3d-low-poly.md)):
   mundo, personagens, menus, HUD, icones e retratos; nada de hibrido com pixel art. Modelos por Blender batch
   ([ADR 0009](adr/0009-rota-de-modelagem-3d-e-licenca.md)); a arte final vem no E8, depois do conteudo.
7. **Som so no E8** (decisao do dono).

## Ambiente

| Item | Onde |
|---|---|
| Godot 4.7.2 (alvo) | `D:/Dev/.tools/godot-4.7.2/Godot_v4.7.2-stable_win64_console.exe` + templates em `%APPDATA%/Godot/export_templates/4.7.2.stable/` |
| Godot 3.6.3 (referencia da jam) | `D:/Dev/.tools/godot-3.6.3/Godot_v3.6.3-stable_win64.exe` |
| Aseprite (fork pessoal) | `dev-workspace/ecossistemas/ferramentas/aseprite/build/bin/aseprite.exe` |
| Android SDK / JDK | `D:/android/Sdk`; conferir a versao de JDK exigida pelo Godot 4.7 no build Android |

No dev-workspace, os caminhos ficam em `workspace-config.json` → `ecosystems.rinha-de-galo.tools`; fora dele, use a
env `GODOT_PATH`.

## Roadmap

| Epic | Conteudo | Por que nesta posicao | Estado |
|---|---|---|---|
| E1. Migracao e base solida | Baseline jogado no Godot 3.6; migracao para 4.7.2 com mecanica identica (cenas formato 4, fontes, filtro Nearest, `canvas_items`, export `Web`); `.verify.mjs` + GUT; CI; ponte de estado para smoke/bot; `Galo` como `Resource`; save em `user://`; bugs da jam; cheats so em debug | Sem oraculo e ponte nao ha gate para os epics seguintes ([ADR 0001](adr/0001-migrar-para-godot-4.md)) | concluido |
| E2. Mobile, tela, prova do 3D e 1o build web | ADR de orientacao (paisagem recomendada) e resolucao logica com escala inteira; **prova visual de 3D low-poly pintado a mao** (Blender em batch) contra o sprite 2D girado, decidida pelo dono por imagem e em celular real: 3D escolhido ([ADR 0008](adr/0008-direcao-visual-3d-low-poly.md)), luta migrada para 3D, luta 2D por direcoes fora do plano; joystick virtual + botao de ataque; menus tocaveis e safe area; build web privado no itch | Desbloqueia o teste em celular e fixa a dimensao da luta antes do E3 | em andamento |
| E3. Combate e IA | Tontura % que multiplica o empurrao; acerto unico por golpe (hitbox no frame de impacto); esquiva, golpe carregado e folego; papel claro de cada atributo; hitstop, shake, penas; abstracao `Controlador` (humano/IA); IA com preparacao visivel, temperamento por raca e dificuldade em `.tres` | A diversao nasce aqui | planejado |
| E4. Economia, liga e progressao + beta | Aposta com valor escolhido e odds pelos atributos; pote vira bonus por estilo; teto e custo crescente de racao; liga com divisoes (Rei dos Galos no topo); XP e nivel; cansaco e ferimento; compra sem repetir galo; **beta publico no itch** | Fecha o nucleo offline e mede retorno | planejado |
| E5. Conteudo como dados + sistema de eventos | Catalogos `.tres` (racas, ringues/mapas, itens, campeoes, habilidades); `EventoDef` (datas, tema visual, exclusivos, regras, loja, recompensas, luta do evento); ativacao por data com gancho para calendario do servidor; evento piloto ponta a ponta; guia `docs/como-criar-um-evento.md` + GUT de validacao do pacote | Pedido do dono; nasce cedo para todo conteudo seguinte vir no formato | planejado |
| E6. Galo unico, granja e criacao | Galo com ID, nome, genes, cicatrizes, historico e linhagem; granja (alimentar, treinar com minijogos, descanso em tempo real, melhorias); cruzamento com heranca | Apego e ciclo de meses | planejado |
| E7. Modo carreira | Historia pelas divisoes, rivais, dialogos; os 5 campeoes viram chefes com ringue proprio e habilidade unica | Amarra E3 a E6 numa progressao com historia | planejado |
| E8. Arte e audio finais | Arte final na direcao do E2 (3D low-poly pintado a mao para mundo, personagens, menus, HUD e icones; textura do galo refeita sem componentes nao comerciais antes de monetizar, [ADR 0009](adr/0009-rota-de-modelagem-3d-e-licenca.md)), kit de tema de evento, SFX e musica com licenca registrada | Depois do conteudo, para nao redesenhar telas | planejado |
| E9. Publicacao | Nome final (prazo do ADR 0002); itch.io web/desktop; Android (AAB, Play Store); revisao de politicas de loja | Lanca o jogo completo single-player | planejado |
| E10. Online — conta e rotina | Via ChumGames: login, save na nuvem, ranking, desafio diario, calendario de eventos pelo servidor, validacao de economia | Rotina diaria; depende de epic no ChumGames | planejado |
| E11. Online — competicao | PvP assincrono (galo defende pela IA de temperamento), temporadas, apostas sociais na luta do dia | Competicao sem tempo real | planejado |
| E12. Versus local | 2 jogadores no mesmo teclado/controle; tela dividida de toque no celular | Barato depois do `Controlador` do E3; pode subir na ordem | planejado |

**Estado do E1 (fechamento):** entregou a migracao para 4.7.2, o oraculo `final` (GUT, export web, smoke dos roteiros
`rinha`, `rei-dos-galos` e `loja`), o save em `user://` e as correcoes da jam. Fecha no merge do PR do epic: #4, #5, #7,
#8, #9, #10, #11, #12, #13, #14 e #15. Pendentes: #17 (toque, E2); #6 (acerto por frame) e #18 (inimigo sem reacao),
E3; #16 (economia), E4; #19 (export binario perde offset do PainelGalo) e #20 (comparador de paridade), sem epic
definido ainda.

**Pos-lancamento: cadencia de eventos.** Cada evento novo e uma `/feature` so de dados e arte no formato do E5. Evento
que pede codigo novo vira issue do sistema de eventos.

## Ciclos de retencao (alvo)

| Escala | O que acontece |
|---|---|
| Minutos | Sessao de 3 a 5 lutas curtas, treinar e alimentar |
| Dias | Desafio diario, descanso e treino em tempo real, loja rotativa |
| Semanas | Evento/temporada: galo, ringue e campeao novos |
| Meses | Criacao: cruzar galos e montar uma linhagem |

## Regras de trabalho

1. Pipeline sempre a partir da raiz do dev-workspace: `/epic rinha-e<N>-<slug>`; cada feature em sessao limpa.
2. Todo epic com UI tem uma feature de design com o dono; todo epic termina numa feature de QA.
3. Todo problema encontrado vira issue (sintoma, causa, criterio de aceite).
4. Mudar mecanica ou rebalancear e permitido em feature propria, com o valor em `.tres` e teste GUT.
5. Sem `print` de debug esquecido; cheats e atalhos so em build debug.
