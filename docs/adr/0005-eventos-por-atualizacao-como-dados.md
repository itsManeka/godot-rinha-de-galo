# 0005 — Eventos por atualizacao como pacotes de dados

- **Status:** aceito
- **Data:** 2026-11-29
- **Decisores:** itsManeka + Claude

## Contexto

O dono quer manter o jogo ativo de forma constante com eventos trazidos por atualizacao (ex.: um especial tematico
com galos novos, mapas, especiais). A analise inicial aponta o risco: jogo vivo depende de temporada nova, e se cada
uma exigir codigo a manutencao consome o desenvolvedor.

## Decisao

1. **Conteudo e dado.** Racas, ringues/mapas, itens, campeoes e habilidades vivem em catalogos de `Resource` (`.tres`).
2. **Evento = pacote de dados** (`EventoDef`): janela de datas, tema visual (paleta, fundo, decoracao do ringue e da
   UI), galos/ringues/itens exclusivos, regras especiais de luta (modificadores parametrizados), loja do evento,
   recompensas e a "luta do evento".
3. **Ativacao pela data** no cliente, com gancho para o calendario vir do servidor no epic online (ligar evento sem
   nova build).
4. **Cada atualizacao traz um pacote**; criar evento depois do lancamento e uma `/feature` so de dados e arte, guiada
   por `docs/como-criar-um-evento.md` (escrito no epic do sistema) e validada por teste GUT do pacote.
5. **Evento que pede codigo novo** e sinal de capacidade faltando: vira issue do sistema de eventos, nao codigo
   especifico do evento.

## Consequencias

- **Positivas:** cadencia de eventos barata; conteudo de carreira e granja nasce no mesmo formato.
- **Negativas:** o sistema precisa nascer cedo (antes de granja, carreira e arte final) e com regras flexiveis o
  bastante para eventos variados.
- **Riscos aceitos:** eventos cujo apelo pede mecanica realmente nova esperam a evolucao do sistema.

## Alternativas consideradas

- **Evento como codigo por atualizacao:** flexivel, mas cada evento vira feature cara e regressao em potencial.
