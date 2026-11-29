# 0003 — Escopo do multiplayer

- **Status:** aceito
- **Data:** 2026-11-29
- **Decisores:** itsManeka + Claude

## Contexto

Multiplayer e o objetivo mais caro da lista. Um jogo de empurrao fisico exige netcode dificil em tempo real, e fila
vazia mata jogo indie. O workspace ja tem um backend compartilhado de jogos (ecossistema `chumgames`: ranking + addon
Godot).

## Decisao

- **Versus local:** 2 jogadores no mesmo teclado/controle; no celular, tela dividida em duas metades de toque.
  Depende da abstracao `Controlador` (humano ou IA) do epic de combate.
- **Online assincrono, em fases:** (1) conta, save na nuvem, ranking e desafio diario; (2) PvP assincrono, em que o
  galo de outro jogador luta controlado pela IA de "temperamento", temporadas e apostas sociais na "luta do dia".
  Backend via ChumGames; o que ele nao cobre (guardar galos/builds, calendario de eventos, validacao de economia)
  vira epic dependente no ChumGames.
- **Fora:** PvP online em tempo real.

## Consequencias

- **Positivas:** online sem servidor de tempo real; a IA vira parte do conteudo (temperamento treinavel).
- **Negativas:** dinheiro e resultado passam a ser validados no servidor quando o online entrar; cheats e ganhos
  sem teto saem do jogo.
- **Riscos aceitos:** trapaca na economia online (validacao no servidor e o custo escondido).

## Alternativas consideradas

- **Tempo real com relay/servidor dedicado:** caro, dificil de acertar com fisica de empurrao, depende de populacao.
- **So versus local:** barato, mas sem rotina diaria nem competicao.
