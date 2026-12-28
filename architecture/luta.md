# Luta

## Contexto

A luta é um sumô visto de cima: quem sai do ringue perde. Jogador e adversário são o mesmo `Lutador` (`luta/Lutador.gd`),
dirigido por um `Controlador` (`luta/Controlador.gd`): `ControladorHumano` (teclado, controle, toque) ou `ControladorIA`.
`jogador/Jogador.gd` e `inimigo/Inimigo.gd` só dizem de onde vem o galo e quem dirige, e ligam a Conexão de cada lado.
Todo número mora em `dados/balanceamento.tres`; todo cálculo, em `luta/RegrasLuta.gd` (funções puras).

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

### Gosto por temperamento

Cada temperamento gosta de um jeito de lutar (`luta/Gosto.gd`). Fazer o que o Galo gosta conta feitos: sobem a Conexão
([`campanha-e-granja.md`](campanha-e-granja.md)) e a Garra.

| Temperamento | Feito do gosto |
|---|---|
| `veloz` | esquiva limpa: o golpe do rival passa no vazio |
| `pesado` | golpe carregado que acerta |
| `agressivo` | três bicadas seguidas sem apanhar |
| `contra_atacador` (padrão, também quando vazio) | revide: acertar até 1 s depois de uma esquiva boa |

- O `Lutador` conta os feitos do gosto do Galo (`feitos_do_gosto`); o resultado leva a contagem para a tela de luta
  concluída ("Ele gostou: 3 esquivas limpas (+6)").

### Garra e os quatro Cantos

- Garra: barra de 0 a 100 (`Canto.GARRA_MAXIMA`). Só existe com Conexão 3 ou mais (`garra_ativa`); o rival só a tem se a
  `LutaDef` liga `rival_com_canto`. Sem ela, fica em 0.
- Ganha 25 por feito do gosto, 5 por acerto e 8 por apanhar (quem perde chega ao Canto antes). A Garra não é gravada: zera
  a cada luta.
- Canto (`Canto.do_temperamento`): um por temperamento. Estado `CANTANDO`. Custo: a Garra inteira; uma vez por luta
  (`canto_usado`). Só dá para cantar parado e livre, com a Garra cheia.

| Temperamento | Canto | Efeito |
|---|---|---|
| `veloz` | Rasante | cruza o ringue em linha reta; quem está no caminho é empurrado; intocável durante |
| `pesado` | Pisão | onda em volta do Galo, empurra quem está perto, depois de um preparo curto |
| `agressivo` | Rajada | cinco bicadas em sequência que somam tontura; a última empurra |
| `contra_atacador` | Espelho | postura de 1,5 s; se for atingido, devolve o golpe com mais empurrão |

- Congelamento: ao começar, a luta para por `Canto.CONGELA` (0,5 s) enquanto o cartão do grito aparece. O grito vem de uma
  lista por Canto (`Canto.grito`): com o Tião Marmita no canto do ringue, uma fala de comida ("RASANTE DO PASTEL DE VENTO!");
  sem ele, a Dona Lenora grita um remédio caseiro.
- Risco: se o Canto não acerta ninguém (ou o espelho não é atingido), o Galo fica exposto por `Canto.EXPOSTO` (1 s) sem
  poder agir. Levar golpe no meio do Canto o cancela e deixa o Galo atordoado.
- Conexão 4 (`Canto.REFORCO`): o Canto bate 15% mais forte em empurrão e tontura.
- A IA rival reage ao Canto (`ControladorIA`, `REACAO_AO_CANTO`): uma decisão por Canto, com o reflexo de esquiva do
  temperamento e do nível; contra o espelho, ela se afasta em vez de bater.
- Calibragem (dezembro de 2026): o Canto vira a luta, não a encerra. Empurrões: rasante 1,2, pisão 1,9 (raio 52), rajada 1,2 na
  última bicada, espelho 1,6. Medição em `test/ferramentas/mede_campanha.gd` (Conexão 1/3/4 em cada luta da campanha,
  na rua e no Rei; jogador Índio Combatente, IA nível 3, 100 lutas) e `mede_racas.gd` (raça contra raça, nível 3, 200
  lutas por par). Taxas medidas de vitória:
  - campanha, lutas comuns (sem o tutorial e os chefes): 58% a 77% na Conexão 1, 68% a 90% na 3 e 68% a 96% na 4;
    tutorial 86%/92%/97%;
  - chefes (Conexão 1/3/4): Sarjeta 49/64/73%, Lenora 20/42/40%, Wendel 45/67/68%;
  - rua: 37% a 78% na Conexão 1, 59% a 90% na 3, 57% a 96% na 4;
  - Rei dos Galos (1/3/4): Wendel 45/67/68%, Viniboy 47/61/77%, Wilk 0/1/3%, Maneka 43/54/64%, Laerte 1/2/3%;
  - raça contra raça (100 lutas por par, depois do último ajuste): 40,3% a 59,6% sem Conexão e 39,6% a 58,3% na
    Conexão 4 (as mais baixas na Conexão 4: Índio Combatente 39,6 e American Game 39,8).
- A IA usa o Canto quando tem a Garra cheia e o rival está no alcance do Canto do temperamento
  (`Canto.alcance_da_ia`); o espelho só vale contra golpe.
- Efeitos visuais (`EfeitosDaLuta`) usam `fx_canto_<id>` quando o arquivo existe; sem arquivo, não quebra.

### Dom por raça

Vale a partir da Conexão 2 para o Galo do jogador; o rival só tem Dom se a `LutaDef` liga `rival_com_dom`. Reforçado
(Conexão 4) troca os números. A fonte é `dados/Dom.gd` (`TABELA`); a tabela abaixo é o resumo, e raça fora dela não tem Dom.

| Raça | Dom | Efeito (Conexão 2) |
|---|---|---|
| Índio Combatente | Raça | cada derrota seguida para o mesmo adversário dá mais força na revanche (até três) |
| Canela-Preta | Sol do Sertão | recupera fôlego mais rápido na segunda metade da luta |
| Rhode Island Red | Não cansa | a bicada custa menos fôlego |
| Plymouth Rock | Listras | o rival vê o aviso do seu golpe mais tarde |
| Leghorn | Linha de produção | bicadas em sequência saem mais rápido |
| Brahma | Rei das aves | é empurrado menos |
| Índio Gigante | Vale ouro | corpo maior: ocupa mais ringue e alcança mais longe |
| Shamo | Postura | parado, o primeiro golpe não o empurra |
| Asil | Canto cortado | acertar o rival que prepara ou carrega deixa mais tonto |
| American Game | Chão de academia | recupera fôlego mais rápido |
| Polonesa | Franja | o rival perde a mira quando ela esquiva |
| Silkie | Pelúcia | o primeiro golpe recebido quase não soma tontura |
| Frizzle | Arrepio | quem a acerta também é empurrado um pouco |
| Peloco | Orgulho | apanhar enche mais a Garra |
| Modern Game | Passarela | a esquiva custa menos fôlego |
| Serama | Peito estufado | alvo pequeno: o golpe do rival alcança menos |
| Cochin | Pastel de vento | empurra mais forte e também é empurrado mais |
| Sultan | Edição limitada | o rival a até 60 px recupera fôlego mais devagar |
| Sussex | Festa cancelada | empurra mais forte enquanto está mais tonto que o rival |
| Old English Game | Fidalgo | o primeiro golpe que acerta empurra bem mais |
| Sweater | Suéter da sorte | anda mais rápido perto da borda (além de 0,55 do raio) |
| Hatch | Peso no peito | o golpe carregado empurra mais |
| Kelso | Leitura de jogo | depois de 20 s, golpe que pega o rival no meio do próprio golpe empurra mais |
| Albany | Árvore confusa | a cada luta, um atributo sorteado melhora (no simulador, pela semente) |
| Roundhead | Cabeça dura | fica atordoado por menos tempo |
| Malaio | Come na mesa | a bicada alcança mais longe |
| Caneludo do Catolé | Passada | corre mais enquanto carrega o golpe |
| Cornish | Vocação errada | parado no centro do ringue, é empurrado bem menos |
| Bankiva | Avô de todos | luta com o Dom do rival |
| Phoenix | Fênix | uma vez por luta, para na borda em vez de cair (e fica tonto) |
| Sebright | Citado por Darwin | cada esquiva boa encurta a recarga da próxima (até quatro) |
| Araucana | Ovo azul | a cada luta, uma surpresa anunciada: empurrão, velocidade ou fôlego |
| Ameraucana | Remasterizado | o mesmo Ovo azul, com números próprios |

### Truques de chefe

`LutaDef.truque` liga uma regra só do galo do chefe (`luta/TruqueChefe.gd`), com aviso na tela.

- `fantasia` (Rei dos Mendigos): a carga do jogador passando de 75% avisa "A FANTASIA BALANÇA!" (com tremor do sprite
  do chefe) antes do golpe carregado que acerta e arranca a fantasia (aviso "A FANTASIA CAIU!"). Sem ela, o
  Galo fica mais rápido e perde resistência, então voa mais longe com o mesmo golpe. O modelo troca para a versão sem
  fantasia (pasta com o sufixo `_sem`).
- `fantasma` (Dona Lenora): o Galo é sólido só do preparo até a recuperação do golpe, enquanto carrega, e por 0,9 s
  depois de cada golpe (o cansaço). Fora disso o golpe atravessa e o Galo aparece transparente (opacidade 0,4).
  Atordoado segue sólido até parar, para o empurrão de um acerto ainda levar à saída.
- `continue` (Wendel): o Galo repete um padrão fixo, sem sorteio (avança, bica, bica, recua, carrega;
  `ControladorPadrao`). Na primeira saída o tempo para, a faixa "CONTINUE?" conta 3, 2, 1 e o Galo volta ao centro mais
  tonto; a segunda saída encerra. O Galo do chefe entra mais rápido e mais forte que o da raça (`preparar`). O
  simulador aplica o reforço, o controlador e a ficha.
- `sem_cabeca` (Wilk): a tontura do chefe nunca aparece (barra "??", sem estrelas nem cara de tonto) e
  `ControladorSemCabeca` troca de temperamento a cada poucos segundos.
- `notas` (Maneka): aos 8 s e depois a cada 10 s uma faixa de "notas de atualização" (`NotaDeVersao`) anuncia uma
  mudança que liga 1 s depois e vale 5 s para os dois. As três primeiras são fixas (empurrão dobrado, fôlego infinito,
  volta ao normal); as demais saem em ordem pela semente.
- `manjado` (Tião, fase 7): depois de 3 golpes, a IA esquiva em dobro do tipo que o jogador mais usa.
- `mascarado` (fase 7): o `fantasma` com janela de acerto de 0,75 s (a do Prata é 0,9 s).
- `turbo` (Ruan, fase 7): porte e força maiores, nenhum golpe o empurra ("NEM SE MEXEU!"); aos 20 s ele anda para
  fora sozinho (`ControladorTurbo`, `Lutador.sem_borda`). Vence quem aguentar.
- `quina` (Laerte): melhor de três (`MelhorDeTres`; o `Ringue` e o simulador fecham o round na saída ou no tempo).
  A cada round o temperamento troca: veloz, pesado, contra-atacador. Entre rounds os dois voltam inteiros.
- Torre (fase 8), uma trapaça por andar (`TruqueChefe.Trapaca`, anunciada na faixa e no selo sob o relógio):
  `relogio` (45 s), `cupom` (fôlego em dobro), `bonus` (jogador 30% tonto), `clausula` (encolhe em dobro),
  `previsao` (esquiva o golpe mais usado). O Galo de aluguel chega reforçado (`reforco_forca`/`reforco_resistencia`).
- `tigrinho` (chefe final): reveza as cinco a cada 9 s e segura a saída (CASHBACK); aos 45 s vem a PRORROGAÇÃO: a
  cena (`LutaDef.falas_prorrogacao`, `Dialogo` sobre a luta pausada) e o Despertar (`Lutador.despertar`, Conexão 5,
  `AuraDespertar`), com o modelo `tigrinho_sorte_erro`.
- A faixa de aviso mais larga que `LeituraLuta.FAIXA_LARGURA_MAXIMA` quebra em duas linhas (não passa por baixo dos
  botões de toque).
- Defesa do cinturão (pós-jogo): o truque original mais um. `cerco` (fantasia + ringue da `torre` em dobro),
  `fantasma_duas_vidas` (volta uma vez), `ficha_cronometrada` (continue + 45 s), `lag_previsao` (lag + golpe repetido
  lido), `notas_diarias` (nota a cada 6 s); Wilk é `sem_cabeca` na regra `breu` e Laerte é `quina` nos
  `amplificadores`. A faixa do truque novo sai aos 4,4 s. O Prata secreto é `fantasma_auge` (janela sólida de 0,65 s e
  uma volta).

### Regras de ringue

`BairroDef.regra_ringue` muda o problema da luta e vale para os dois lados (`luta/RegraRingue.gd`).

- `mato` (Granja da Dona Lenora): a faixa de 16 px da borda é mato alto. Quem entra nela some: a opacidade cai até
  0,18 nos últimos 8 px. A regra é sempre visível no chão.
- `torcida` (Centrão): medidor de -3 a +3 (`ApoioDaTorcida`); golpe carregado que acerta e esquiva limpa puxam um
  pedaço para quem fez. O lado apoiado recupera fôlego 25% mais rápido. HUD: `MedidorTorcida` à esquerda do relógio,
  com o aviso "A TORCIDA VIROU!". `SimuladorLuta` aplica com `opcoes["regra"]`.
- `escuro` (Estrada Velha): luz no meio (0,6 do raio; `EscuridaoRingue` desenha a noite em volta). Fora dela não se lê
  a tontura do rival (barra, número, estrelas, "+N%"); a do próprio galo sempre aparece. A IA vê o golpe de quem está
  no escuro 0,06 s mais tarde (é o efeito mecânico no simulador).
- `amplificadores` (Baixada do Metal): aos 6 s e a cada 9 s o som empurra os dois para fora a partir do centro
  (cerca de 24 px; resistência alta, menos). Aviso de 1,2 s no chão e nas caixas (`PalcoRingue`), faixa "TRANCO!" só no
  primeiro. `Amplificadores` marca o ritmo (Ringue e simulador); a IA sai da borda conforme o nível.
- `breu` (só na Defesa): o `escuro` com a luz em 0,4 do raio.
- `torneio` (Arena Alpha Zero): o cansaço do Galo corta o fôlego máximo (`Lutador.cansar`; o simulador usa
  `opcoes["cansaco_a"]`) e a plataforma acende uma lâmpada por luta vencida (`LampadasDoTorneio`).
- `torre` (Torre da Fortuna): no lugar do minuto final, o círculo encolhe o tempo todo (25% do raio por minuto, mínimo
  0,7; `RegraRingue.encolher`); para no Despertar.
- `Galo.deslocamento_sprite`: recua o desenho de galos de cauda longa (Sumatra, Onagadori), sem mexer na física.
- Outras regras entram como novo id em `RegraRingue`; a fase só escolhe pelo nome.
- Truque `lag` (Viniboy): a cada 3,5 s chia (aviso 0,6 s antes), some 0,25 s e reaparece 30 px adiante; começa com a
  torcida toda dele.
- Conexão rachada (depois do Viniboy, até a Estrada Velha): o Galo do protagonista perde Garra e Canto, sem perder
  pontos nem Dom; a HUD mostra a barra rachada.

### IA

- `Temperamento` (`dados/temperamentos/*.tres`, ligado à raça por `Galo.temperamento`): agressivo, contra-atacador,
  veloz, pesado. Só preferências (distância, agressividade, carregado, esquiva, punição, centro).
- `NivelIA` (`dados/ia/nivel_1..5.tres`, escolhido pela luta em `Global.nivel_ia`): tempo de reação, esquiva, intervalo
  entre golpes, hesitação. O nível não muda atributo de galo. Derrotas seguidas podem baixar um nível
  ([`campanha-e-granja.md`](campanha-e-granja.md)).
- Sorteios só nas decisões (a cada `tempo_reacao`), nunca por frame. O `rng` é injetável.
- Flag de debug `iaparada`: a IA não inicia nada.

### Fim da luta

- Minuto final: nos últimos 15 s (`minuto_final_segundos`), o raio do ringue encolhe 20% (`minuto_final_encolhe`) em
  3 s, com o aviso "MINUTO FINAL!". A borda desenhada e a saída acompanham o encolhimento. O Rei dos Galos não tem
  relógio nem fim por tempo, então não encolhe (regra única: o minuto final só existe nas lutas com relógio).
- Finta (`LutaDef.finta_a_cada`, Gambá Fingido): a cada N s o `ControladorIA` começa um golpe leve e o desfaz logo no
  preparo (`Lutador.cancelar_preparo`), para atrair a esquiva.
- Tempo: quando o relógio acaba, a trena do Fiscal Galdino decide se a diferença de tontura é menor que 5
  (`trena_diferenca`): vence quem está mais perto do centro. Empate só se a distância também empatar (diferença menor que
  1 px). A decisão sai num cartão com o retrato do Fiscal ("O FISCAL MEDIU: ...") e vale como vitória ou derrota, com
  `pela_trena` no resultado.
- Fim por saída do ringue: vence o outro, sem trena.

### Sensação e pagamento

- No acerto, os galos param por `hitstop_*` (o `Lutador` consulta `Ringue.em_pausa_de_impacto`) e a câmera treme
  (`tremida_*`).
- O jogador nunca aposta (ADR 0013). Vitória na luta de rua paga `cache_vitoria` mais a gorjeta: fração do pote da
  plateia por feito de estilo (`RegrasLuta.fracao_gorjeta`: vitória rápida, virada, saída do ringue, golpes carregados,
  esquivas).

## HUD, efeitos e tutorial

A arte vem da esteira (`assets/hud_luta/` e `assets/fx/`, cada pasta com `manifesto.json`); posições, quadros, fps,
laço e âncoras são lidos do manifesto (`luta/ManifestoArte.gd`), não repetidos no código.

- `HudLuta` mostra uma placa por galo (`PlacaLutador`): jogador à esquerda, rival à direita, com retrato, nome, barra
  de tontura com o número e barra de fôlego. A tontura fica verde abaixo de 50, amarela até `tontura_perigo` e vermelha
  daí em diante; a barra enche em 150 (o número segue subindo). Tentar agir sem fôlego faz a barra piscar e tremer
  (`Lutador.faltou_folego`). O nome do rival é o do dono do galo na campanha, o do campeão no Rei dos Galos e a raça na
  rua.
- Com a Garra ativa, uma barra de Garra fica sob a placa do Galo. Com ela cheia, o botão do Canto aparece acima do
  ataque (toque, pulsando) e a tecla `E` (ou a ação `canto`, no teclado e no controle) dispara.
- O relógio fica no centro do topo e a pausa abaixo da placa do rival (`Ringue.layout_hud`, sobre a área visível somada
  aos insets). O pote da torcida (`PoteTorcida`) não aparece na luta: só entra no pagamento.
- A marca "VOCÊ" (`MarcaJogador`) fica sobre o galo do jogador no começo, some depois de alguns segundos e volta quando
  ele se recupera de um golpe ou sai do ringue. Ela cede a vez enquanto um texto de golpe passa em cima dela.
- `EfeitosDaLuta` cria os efeitos (`EfeitoLuta`) a partir do que acontece com os galos: impacto no acerto (forte e com
  penas no carregado), poeira na esquiva e na saída, carga enquanto segura o golpe, estrelas no atordoado ou acima da
  tontura de perigo, e os efeitos dos Cantos. Com `Lutador.sem_visual` nada é criado.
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

## Medição e ferramentas

- `luta/SimuladorLuta.gd` roda a luta sem cena. `lutar` aceita um Dictionary de opções, todas desligadas por padrão:
  `conexao_a` e `conexao_b` (nível 1 a 5; ausente = sem Conexão), `dom_b` e `canto_b` (o rival só tem o que a luta libera),
  `trena` e `minuto_final`. O resultado traz `canto_a`, `canto_b` e `pela_trena`, além de duração, golpes, tontura e
  esquivas. `serie` roda N lutas do mesmo par com a mesma regra.
- `test/simulacao/simular_lutas.gd` mede todas as raças contra todas ([`test/simulacao/LEIAME.md`](../test/simulacao/LEIAME.md)).
- `test/ferramentas/mede_racas.gd` mede o equilíbrio do Dom: cada raça com Dom contra as outras dez, IA nível 3, sem
  janela. Imprime uma linha por raça com a taxa de vitória. Roda pelo Godot:

  ```
  <godot> --headless --fixed-fps 600 --path . -s test/ferramentas/mede_racas.gd -- --lutas=60 --conexao=4 --nivel=3 --seed=1000
  ```

  `--conexao=4` é o padrão (os dois lados com Conexão 4, Dom e Canto); `--conexao=0` mede sem Conexão. As metas de
  equilíbrio são 40% a 60% com Conexão 4 e 30% a 70% sem Conexão.

## Integração

- `Ringue` liga os dois lutadores à HUD, aos efeitos, à marca, ao tutorial e ao truque do chefe, e publica `feitos()` em
  `Global.feitos_luta` para a tela de resultado (gosto, feitos do gosto, Canto usado, saída do ringue, trena).
- Clipes do modelo: `attack`, `charge`, `heavy`, `dodge`, `hurt`, `dizzy` (parado com tontura acima de
  `tontura_perigo`), `idle`, `walk`, e os dos Cantos (`powerup`, `heavy`, `attack`, `dodge` reaproveitados). Os de um tiro
  só são encaixados na janela do estado (`Lutador.janela_do_clipe`).
- `Dados` e a `LutaDef` alimentam a Conexão e o Dom: `Jogador` liga o nível de Conexão do Galo do jogador e `Inimigo`
  liga só o que `rival_com_dom` e `rival_com_canto` liberam. Hoje nenhuma luta da campanha liga essas flags.

## Gotchas

- `Lutador.passo(cmd, delta)` é público para a simulação e os testes; no jogo quem chama é o `_physics_process`.
- A simulação não usa a física do motor: a colisão entre os corpos e a saída do ringue são aproximadas. Serve para
  comparar valores, não para provar um número exato do jogo.
- Mudar tempo de golpe muda o encaixe do clipe; mudar `freio_ao_ser_atacado` muda a distância de todo empurrão.
