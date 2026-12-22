# Luta

## Contexto

A luta é um sumô visto de cima: quem sai do ringue perde. Jogador e adversário são o mesmo `Lutador` (`luta/Lutador.gd`),
dirigido por um `Controlador` (`luta/Controlador.gd`): `ControladorHumano` (teclado, controle, toque) ou `ControladorIA`.
`jogador/Jogador.gd` e `inimigo/Inimigo.gd` só dizem de onde vem o galo e quem dirige. Todo número mora em
`dados/balanceamento.tres`; todo cálculo, em `luta/RegrasLuta.gd` (funções puras).

## Regras

### Golpe

| Estado | Golpe leve | Golpe carregado |
|---|---|---|
| `PREPARANDO` | `golpe_preparo` (visível; direção travada) | `pesado_preparo`, depois de soltar a carga |
| `CARREGANDO` | — | enquanto o botão segura; anda devagar (`carga_movimento`); solta sozinho em 1,5 × `carga_max` |
| `ATIVO` | `golpe_ativo`: passo à frente, acerta no máximo uma vez | `pesado_ativo` |
| `RECUPERANDO` | `golpe_recuperacao` (aberto) | `pesado_recuperacao` |

- Apertar o ataque começa o golpe leve. Ainda segurando no fim do preparo, vira carga; soltar dispara o carregado. A
  carga define o multiplicador do empurrão e a tontura (`pesado_mult_min..max`, `tontura_pesado_min..max`).
- O golpe acerta se, na janela ativa, o alvo está no alcance (`RegrasLuta.alcance`: contato dos corpos + `golpe_alcance`
  × tamanho do atacante) e dentro do cone (`golpe_cone_graus`) da direção travada no início. Andar de lado ou esquivar
  faz errar.
- Aperto fora de hora fica guardado por `buffer_ataque`.
- Levar golpe em qualquer estado (menos na esquiva) cancela o que o galo fazia: `ATORDOADO` até parar de deslizar.

### Tontura, empurrão e fôlego

- Tontura: sobe a cada golpe recebido (`ganho = base × ref / (ref + resistência)`), nunca desce na luta.
- Empurrão (px/s) = `(empurrao_base + empurrao_por_ponto × (força − resistência do alvo)) × mult do golpe × (1 + tontura/100
  × tontura_fator_empurrao)`. A distância cresce com o quadrado: a luta sempre caminha para um fim.
- Fôlego: golpe leve, carregado e esquiva gastam (`custo_*`); recupera depois de `folego_pausa` sem gastar, mais rápido
  para galo veloz. Sem fôlego o comando é ignorado.
- Esquiva: deslocamento curto na direção do comando (sem direção: para trás), invulnerável por `esquiva_invulneravel`.
- Papel dos atributos: força = empurrão; resistência = absorve empurrão e segura a tontura; velocidade = movimento e
  recuperação de fôlego; tamanho = alcance e alvo.

### IA

- `Temperamento` (`dados/temperamentos/*.tres`, ligado à raça por `Galo.temperamento`): agressivo, contra-atacador,
  veloz, pesado. Só preferências (distância, agressividade, carregado, esquiva, punição, centro).
- `NivelIA` (`dados/ia/nivel_1..5.tres`, escolhido pela luta em `Global.nivel_ia`): tempo de reação, esquiva, intervalo
  entre golpes, hesitação. O nível não muda atributo de galo.
- Sorteios só nas decisões (a cada `tempo_reacao`), nunca por frame. O `rng` é injetável.
- Flag de debug `iaparada`: a IA não inicia nada.

### Sensação e pagamento

- No acerto, os galos param por `hitstop_*` (o `Lutador` consulta `Ringue.em_pausa_de_impacto`) e a câmera treme
  (`tremida_*`).
- O jogador nunca aposta (ADR 0013). Vitória na luta de rua paga `cache_vitoria` mais a gorjeta: fração do pote da
  plateia por feito de estilo (`RegrasLuta.fracao_gorjeta`: vitória rápida, virada, golpes carregados, esquivas).

## Integração

- `Ringue` liga os dois lutadores, o `HudLuta` (tontura % dos dois, fôlego do jogador) e publica `feitos()` em
  `Global.feitos_luta` para a tela de resultado.
- Clipes do modelo: `attack`, `charge`, `heavy`, `dodge`, `hurt`, `dizzy` (parado com tontura acima de
  `tontura_perigo`), `idle`, `walk`. Os de um tiro só são encaixados na janela do estado (`Lutador.janela_do_clipe`).
- Medição: `luta/SimuladorLuta.gd` roda a luta sem cena; `test/simulacao/simular_lutas.gd` mede todas as raças contra
  todas (`test/simulacao/LEIAME.md`).

## Gotchas

- `Lutador.passo(cmd, delta)` é público para a simulação e os testes; no jogo quem chama é o `_physics_process`.
- A simulação não usa a física do motor: a colisão entre os corpos e a saída do ringue são aproximadas. Serve para
  comparar valores, não para provar um número exato do jogo.
- Mudar tempo de golpe muda o encaixe do clipe; mudar `freio_ao_ser_atacado` muda a distância de todo empurrão.
