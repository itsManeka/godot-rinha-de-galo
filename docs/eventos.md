# Eventos

Cada evento é um `.tres` de `EventoDef` (`dados/eventos/`), só dado (ADR 0005). Evento novo = o arquivo e uma linha em
`EventoCatalogo.TODOS`. O exemplo é `circuito_etapa_zero.tres`.

| Campo | O que é |
|---|---|
| `id` | chave do progresso no save (`posjogo.eventos[id]` = lutas vencidas); não muda depois de publicado |
| `titulo`, `subtitulo`, `descricao` | textos da tela do evento |
| `inicio`, `fim` | `AAAA-MM-DD`, inclusive; vazio = sem limite |
| `lutas` | `LutaDef` em ordem (`adversario`, `raca`, `nivel_ia`, `cache`, `dica`, falas) |
| `ringue`, `regra_ringue`, `regra_texto` | arte do ringue, regra já existente em `RegraRingue` e a linha que a explica |
| `fundo` | `assets/campanha/fundo_<id>.png` (tela e falas) |
| `premio_dinheiro` | pago uma vez, ao vencer a última luta |

O evento aparece depois do fim da história (marco no mapa). Regra ou mecânica que peça código novo vira issue do sistema.
