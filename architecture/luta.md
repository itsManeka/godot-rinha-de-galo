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

## HUD, efeitos e tutorial

A arte vem da esteira (`assets/hud_luta/` e `assets/fx/`, cada pasta com `manifesto.json`); posições, quadros, fps,
laço e âncoras são lidos do manifesto (`luta/ManifestoArte.gd`), não repetidos no código.

- `HudLuta` mostra uma placa por galo (`PlacaLutador`): jogador à esquerda, rival à direita, com retrato, nome, barra
  de tontura com o número e barra de fôlego. A tontura fica verde abaixo de 50, amarela até `tontura_perigo` e vermelha
  daí em diante; a barra enche em 150 (o número segue subindo). Tentar agir sem fôlego faz a barra piscar e tremer
  (`Lutador.faltou_folego`). O nome do rival é o do dono do galo na campanha, o do campeão no Rei dos Galos e a raça na
  rua.
- O relógio fica no centro do topo e a pausa abaixo da placa do rival (`Ringue.layout_hud`, sobre a área visível somada
  aos insets). O pote da torcida (`PoteTorcida`) não aparece na luta: só entra no pagamento.
- A marca "VOCÊ" (`MarcaJogador`) fica sobre o galo do jogador no começo, some depois de alguns segundos e volta quando
  ele se recupera de um golpe ou sai do ringue.
- `EfeitosDaLuta` cria os efeitos (`EfeitoLuta`) a partir do que acontece com os galos: impacto no acerto (forte e com
  penas no carregado), poeira na esquiva e na saída, carga enquanto segura o golpe e estrelas no atordoado ou acima da
  tontura de perigo. Com `Lutador.sem_visual` nada é criado.
- Fim por saída do ringue: faixa de K.O. no lugar da HUD. A tela de resultado usa as faixas de vitória e derrota.
- Tutorial: só a luta com `tutorial` na `LutaDef` e ainda não vencida. `TutorialLuta` (lógica pura) avança um cartão
  por vez (golpe, golpe carregado, esquiva; tontura e fôlego saem sozinhos) e `CartaoTutorial` desenha. A IA fica parada
  até o cartão de esquiva e ataca mais devagar até o fim (`ControladorIA.fator_intervalo`). O relógio da luta continua
  correndo durante o tutorial.

### Borda do ringue

- Só o empurrão de um golpe tira o galo do ringue. Andar, esquivar e o avanço do próprio golpe param a
  `Lutador.FOLGA_DA_BORDA` px da borda (`_segurar_na_borda`); quem já foi empurrado além dela não é puxado de volta, só
  não se afasta mais. A simulação usa o mesmo código (`centro_do_ringue` injetado).
- Medido em 2026-12-22 (nível 3, 1320 lutas): 29,9 s de média, 0,3% de empate, 0,1% de saída sozinho. A regra não
  aumentou os empates por tempo (antes: 29,6 s e 0,5%).

### Leitura da luta

- `luta/LeituraLuta.gd` mostra, em cima dos galos, o efeito de cada ação: barra de carga do golpe forte (pisca quando
  cheia, nos dois galos: é o aviso para esquivar), a tontura que o acerto somou ("+12%", "FORTE! +30%"), "ESQUIVOU!" e
  "SEM FÔLEGO". No teclado, um lembrete dos comandos aparece no começo da luta.
- Os botões de toque seguem o galo do jogador (`ControlesToque.acompanhar`): a esquiva apaga quando não vale (fora do
  estado livre ou sem fôlego), o ataque apaga sem fôlego para a bicada e fica dourado com a carga cheia.

## Torcida e mestre

- Os seis torcedores de `Ringue.tscn` (`Pessoas/*`) são `FiguraTorcida`: trocam o `region_rect` pelo quadro do clipe
  atual da folha (`FolhaAnimada`, lê o JSON ao lado da textura). Parados = `idle` em laço com fase por índice.
- Reação (`Torcida`, funções puras): golpe leve faz metade comemorar (`cheer` uma vez, alternando), pesado faz todos;
  no fim o lado do vencedor comemora em laço e o outro alterna `boo`/`sad`; empate deixa parado.
- O mestre (`Ringue._montar_mestre`) fica em pé no lado direito, do galo rival, com a folha de
  `assets/composicao/<slug>_retrato/` do campeão (Rei dos Galos) ou do adversário da campanha, se houver folha. Comemora
  quando o galo dele acerta e vaia quando apanha.
- Com `Lutador.sem_visual` a figura não anima (sem custo nos testes).

## Integração

- `Ringue` liga os dois lutadores à HUD, aos efeitos, à marca e ao tutorial, e publica `feitos()` em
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
