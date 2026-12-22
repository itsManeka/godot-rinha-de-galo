# 0013 — Campanha como espinha do jogo e granja como base

- **Status:** proposto (implementação inicial no repo; as decisões marcadas "dono" abaixo fecham o aceite)
- **Data:** 2026-12-22
- **Decisores:** dono do projeto
- **Muda:** a ordem e o conteúdo dos epics E4, E6 e E7 do plano; não supera nenhum ADR

## Contexto

O jogo herdou do protótipo da jam um menu de quatro modos soltos (Aviário, Loja, Rinha, Rei dos Galos), sem começo,
objetivo nem personagem. O plano tratava a história (E7) e a granja (E6) como camadas tardias sobre uma liga (E4). O
dono definiu em 2026-12-22 que **o modo campanha e a granja são o futuro do jogo** e deu a premissa da história. A
revisão ([`../revisao-2026-12.md`](../revisao-2026-12.md)) mostrou que sem as duas o jogo não tem motivo para ser
jogado, e que a aposta com valor escolhido pelo jogador contradiz a premissa.

## Decisão

1. **A campanha é o modo principal.** O jogo abre nela. A liga com divisões do E4 deixa de existir como sistema
   separado: os bairros da campanha são as divisões e os cinco campeões são os chefes de bairro. O Rei dos Galos é o
   fim da campanha, não um modo do menu.
2. **A granja é a base do jogador e a tela entre lutas.** Depois do prólogo, o jogo volta sempre para a granja. Aviário
   e loja deixam de ser modos: viram o poleiro e a banca da granja. A granja cresce por estruturas com níveis, e os
   galos que não estão lutando trabalham nas estruturas e produzem recursos em tempo real.
3. **Premissa da história** (do dono): alguém perde tudo apostando no tigrinho, acha um ovo, o ovo choca um galo de
   briga, e os dois atravessam a cidade conquistando a granja e a fama até enfrentar os reis dos galos. Enredo e tom
   em [`../design/campanha/enredo.md`](../design/campanha/enredo.md).
4. **O jogador nunca aposta.** Quem aposta é a torcida. O lutador recebe cachê por vitória e gorjeta da torcida por
   estilo. Sai do roadmap "aposta com valor escolhido e odds". O tigrinho existe só na história, como vilão.
5. **Fantasia de esporte.** Os galos são atletas do "galo fighter": ninguém se machuca, quem sai do ringue perde. O
   texto do jogo não usa "rinha" para o que o jogador faz; a luta avulsa se chama "Luta de rua".
6. **Campanha e granja são dados** ([ADR 0005](0005-eventos-por-atualizacao-como-dados.md)): bairros, lutas, chefes,
   falas, estruturas, níveis e custos em `.tres`. Código novo só para sistema novo.
7. **Rinha avulsa e Rei dos Galos antigos continuam acessíveis** enquanto a campanha não cobre os cinco bairros, para
   não quebrar os roteiros de smoke nem tirar conteúdo do build público.

## Consequências

- **Positivas:** o jogador tem começo, objetivo e lugar; o melhor conteúdo (campeões) aparece cedo; a economia ganha
  destino (construir); o risco de loja diminui (sem aposta do jogador, fantasia de esporte).
- **Negativas / trade-offs:** o E4 encolhe e muda de nome; o E6 se divide (base agora, criação e linhagem depois); o
  E7 passa a ser conteúdo dos bairros 2 a 5, não o sistema; a arte da granja e dos personagens da história passa a
  ser pedida antes do que o inventário previa.
- **Riscos aceitos:** a sátira do tigrinho cita aposta online; fica restrita a texto e nunca vira mecânica. Entra na
  revisão de políticas de loja do E9 ([ADR 0002](0002-nome-provisorio-e-risco-de-loja.md)).

## Decisões para o dono

Implementado com a opção recomendada; trocar depois é barato porque tudo é dado.

| # | Decisão | Recomendado (em uso) | Alternativa |
|---|---|---|---|
| 1 | Jogador aposta? | Não: cachê e gorjeta da torcida | Manter aposta com odds do plano antigo |
| 2 | Nome do modo avulso | "Luta de rua" | Manter "Rinha" |
| 3 | Nome do protagonista | O jogador não tem nome nem rosto; quem recebe nome é o galo | Protagonista fixo com retrato |
| 4 | O dono do projeto como chefe (Maneka, 4º bairro) quebra a quarta parede | Sim, assumido no texto | Tratar como personagem comum |
| 5 | Recursos da granja | Dinheiro, milho e fama | Só dinheiro |
| 6 | Produção com o jogo fechado | Sim, com teto de 8 horas | Só com o jogo aberto |
| 7 | Galo especial | Só conquistado do chefe do bairro | Também à venda |

## Alternativas consideradas

- **Manter o plano (liga no E4, granja no E6, história no E7):** três epics até o jogo ter motivo; o beta do E4 mediria
  retorno de um jogo sem objetivo.
- **Campanha linear sem base:** resolve o motivo e não resolve o destino do dinheiro nem o ciclo de dias.
- **Granja sem campanha:** vira jogo de gestão sem a luta no centro.
