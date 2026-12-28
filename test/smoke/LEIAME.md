# Roteiros de smoke (`*.smoke.json`)

Rodados pelo `game-smoke` (export web debug, ponte `window.__GAME_STATE__` do autoload `GameState`) e, com
`--pular-passos-web`, pelo `game-bot` (nativo, atual x referencia `4754c25`). Formato e operadores: cabecalho de
`.claude/scripts/game-smoke.mjs` no workspace; chaves aceitas em `expect`: `PonteEstado.CHAVES_PUBLICADAS`.
O formato dos roteiros e conferido pelo GUT `test/test_smoke_roteiros.gd`.

| Roteiro | Fluxo |
|---|---|
| `rinha.smoke.json` | entrada `?tela=campanha_mapa` -> `Cidade` -> `Luta de rua` -> selecao (`dinheiro` 160) -> `Batalhar` -> luta (`Space` x6, seta) -> resultado |
| `toque-luta.smoke.json` | entrada `?tela=campanha_mapa` -> `Cidade` -> `Luta de rua` -> selecao -> `Batalhar` -> luta so com `touches` (stick arrastado a direita + 3 toques no ataque enquanto o stick esta arrastado) -> `jogador.x` > 190 e `jogador.ataques` >= 1 |
| `rei-dos-galos.smoke.json` | entrada `?tela=campanha_fim` (todas as fases vencidas) -> `Cidade` -> `Fliperama` -> selecao (`campeao` -1) -> `Batalhar` -> rei (`Wendel`) -> `Lutar` -> luta |
| `loja.smoke.json` | entrada `?tela=campanha_mapa` -> `Cidade` -> `Loja` -> loja (`dinheiro` 160) -> toque na `Ração Especial` da prateleira (abre a ficha) -> toque no `Comprar` (R$ 100) -> `dinheiro` 60 |
| `campanha.smoke.json` | menu `Novo jogo` (342, 282) -> dialogo (prologo) -> `Pular` -> cartaz do beco (`Luta 1 de 1`, `dinheiro` 160) -> `Lutar` (direto as falas do Tiao, sem selecao) -> `Pular` -> luta tutorial (`tipo_luta` campanha; seta a direita segurada + toques no botao de ataque, `?toque=1`) -> resultado (`ganhou`, `dinheiro` > 160) -> `Continuar` -> falas -> `Pular` -> cartaz `A Sarjeta` (`fase` campanha) |
| `tela-granja.smoke.json`, `tela-campanha.smoke.json` | entrada direta `?tela=granja` (granja aberta, R$ 600 e fama 12) e `?tela=campanha` (primeira luta): `fase` granja e campanha |
| `aviario.smoke.json` | entrada `?tela=granja` -> toque no `Poleiro` (`Alvo_poleiro`, abre o painel) -> `Ver galos` -> `fase` aviario -> `Voltar` -> granja |
| `tela-safe-area-paisagem.smoke.json` | 960x540, `?safe=24,0,24,12&tela=campanha_mapa`: `Cidade` -> `Luta de rua` -> selecao -> `Batalhar` -> luta (`tela.escala` 2, `safe.*` = override) |
| `tela-safe-area-retrato.smoke.json` | 360x640, mesmo override e entrada pelo mapa: toques = centro logico de `Cidade` (50, 47) e `Luta de rua` (74, 117) no quadro 480x270 + barra (y logico + 291; x * 0,75): (38, 254) e (56, 306); `tela.escala` 1 |
| `tela-menu-inicial.smoke.json` | menu inicial (`fase` menu): toca `Configuracoes` (342, 382) e `Voltar` (fase `menu` nas tres telas; `menu.sub` `""`, `opcoes`, `""`; prints `menu-*`) |
| `tela-campanha_sarjeta.smoke.json` | entrada direta `?tela=campanha_sarjeta`: cartaz da fase A Sarjeta (fases anteriores vencidas); `fase` campanha |
| `tela-campanha_mapa.smoke.json` | entrada direta `?tela=campanha_mapa`: mapa recem-aberto (granja concluida); toca `Cidade` (100, 94) e tira o print do painel |
| `tela-granja_chocando.smoke.json`, `tela-granja_pronta.smoke.json` | entrada direta `?tela=granja_chocando` e `granja_pronta`: toca a chocadeira (`Alvo_chocadeira`); a pronta toca `Recolher` no painel (`fase` granja) |
| `tela-notificacao.smoke.json` | entrada direta `?tela=notificacao` (oferta do tigrinho, `fase` dialogo): 3 toques em `DOBRAR!` (o botao foge: (190, 460), depois (829, 143) e (111, 272), encolhendo 0,78 a cada fuga) e `Recusar` (750, 458) -> campanha |
| `tela-luta_campanha_sarjeta_rei.smoke.json`, `tela-luta_campanha_granja_lenora.smoke.json` | entrada direta `?tela=luta_campanha_<luta>`: luta da campanha direto no ringue (`fase` luta, `tipo_luta` campanha; so o print de inicio) |
| `tela-luta_campanha_arena_ruan.smoke.json` | `?seed=42&semderrota=1&iaparada=1&tela=luta_campanha_arena_ruan` (o truque `turbo` remonta o galo): luta ate o empate -> resultado -> `Revanche` (328, 464) -> empate -> `Continuar` (632, 464). O `game-smoke` nao reprova linha `ERROR:`: conferir `Parameter "material" is null` no `console.log` |
| `tela-hud-ko.smoke.json` | entrada direta `?tela=hud_ko`: luta ja terminada por K.O. (`fase` luta, `tipo_luta` rinha) |
| alvos do Canto e do fim de luta (sem roteiro proprio; so para olhar) | `?tela=luta_canto_<temperamento>`: luta de rua com o galo do jogador do temperamento (`veloz` leghorn, `pesado` brahma, `agressivo` shamo, `contra_atacador` asil), Conexao 4 e Garra cheia no comeco (o botao do Canto ja pulsa; `Space`/`E` ou toque nele). `?tela=luta_minuto_final`: relogio 5 s antes do minuto final. `?tela=luta_trena`: 3 s do fim, rival parado (`&iaparada=1` vale tambem no `luta_canto_*`), jogador mais perto do centro: a trena decide |
| alvos dos defeitos do playtest (sem roteiro proprio; so para olhar) | `?tela=resultado_ovo`: vitoria de campanha no chefe da Estrada Velha com o ovo de nome mais longo (Galo-sem-cabeça) no resultado. `?tela=granja_tutorial_mais`: 3 galos, tutorial no passo do `+`, painel fechado (toque no milharal para o ver aberto). `?tela=luta_marca_texto`: galos colados no porte maximo, rival parado; a cada 3 s sai um texto de golpe em cima do galo do jogador (dura 1,1 s) e a marca `VOCÊ` se renova: ela some enquanto o texto passa em cima dela e volta depois. A marca some por menos de 0,2 s: use captura em sequencia, um print avulso quase nunca pega |
| `tela-rei-laerte.smoke.json`, `tela-rei-maneka.smoke.json`, `tela-rei-viniboy.smoke.json`, `tela-rei-wilk.smoke.json` | entrada direta `?tela=rei_<nome>`: `fase` rei com `campeao` 4, 3, 1 e 2 |
| `tela-selecao-galos.smoke.json`, `tela-aviario-galos.smoke.json` | entrada direta `?tela=selecao_3` e `?tela=aviario_3`: lista com 3 galos (`fase` selecao e aviario) |
| `tela-selecao-descricao-longa.smoke.json` | `?tela=selecao_3&racas=e_galo,hell_galo,galo_sem_cabeca`: semeia as 3 racas de descricao mais longa e toca cada item da lista (centros 2x do quadro: x 104, y 82/218/354), com um print do painel por galo |

Parametro de debug `racas=<arquivo>,<arquivo>` (so build debug; nome de arquivo de `dados/galos/`, ate 12): com `tela=selecao_N`/`aviario_N`/`granja` os galos semeados sao exatamente essas racas, na ordem; nome desconhecido e descartado; sem `racas` o comportamento nao muda (`TelaDebug.racas_de`).

Os roteiros `tela-*` de entrada direta (menos os `tela-safe-area-*`) so valem em export debug (`?tela=` e ignorado no release) e
nao alteram o save: o do `?tela=` e um temporario (`TelaDebug`); so `tela-selecao-descricao-longa` toca (troca de galo na lista). Validacao estatica: `test_smoke_roteiros.gd` (C383).

A rajada de `tela-aviario-galos`, `tela-rei-*` e `tela-selecao-galos` leva `"still": true` (a luta do `tela-hud-ko` nao: a torcida comemora em laco depois do K.O.; os prints tem de
ser identicos): o jogo ja abre na tela pedida, e sem isso o `game-bot` reprova o roteiro por nao sair da tela inicial.

Menu e selecao so por toque (`tap`), nunca `click` (o mouse nao vira toque no export; `test_smoke_roteiros.gd` reprova
`click`). `tela-menu-inicial` toca `Opções`/`Voltar` (878, 58)/(120, 472): a ponte publica a fase `menu` em `Opções`, e a subtela vai em
`menu.sub` (`""` no menu e fora dele, `opcoes`; valor fora da lista vira `""`):
o `expect` de `menu.sub` falha se o toque abrir a subtela errada (a imagem vem dos prints `menu-*`).
Alvo do `tap` = centro do no no quadro 480x270 (fator 2; o menu inicial ocupa o quadro sem deslocamento, os botoes de modo
88x69 ficam, com a granja fechada, em x 52/148/244/340, y 170; as demais cenas legadas ficam centralizadas, deslocadas de (160, 90)
no viewport; o GUT `test_smoke_roteiros.gd` mede cada um na cena):
modos escondidos no menu novo (so referencia da yaml: nenhum roteiro os toca mais) Aviario (576, 409), Loja (768, 409), Rinha (192, 409), Mestre (384, 409); o botao `Novo jogo`/`Continuar` (342, 282), `Configuracoes` (342, 382), e o
`Continuar` do resultado sem revanche (480, 468); a Selecao e o Aviario
ja estao no quadro novo, sem deslocamento: `Batalhar` (816, 472), `Voltar` (120, 472); o Rei dos Galos tambem
(f854 T7), com `Voltar` (120, 484) e `Lutar` (816, 484); a Loja ja esta no quadro novo, sem deslocamento: `Ração Especial` (656, 276; a lista rola, mas a Ração fica inteira à vista sem rolar). Stick, ataque e pausa ficam nas bordas do quadro,
sem deslocamento (deriva de `ControlesToqueConfig.layout_dp` na metrica de referencia, dpr 1 e fator 2, e de `Ringue.regiao_pausa`,
conferido pelo GUT): o stick (80 dp = 40 px logicos) e o ataque (64 dp = 32 px logicos) ficam a 48 dp (24 px) da borda lateral e a
24 dp (12 px) acima do limite inferior, que ja descontou a faixa do indicador de Home. `toque-luta` arrasta o stick do centro dele,
(88, 452), ate (128, 452) e toca o ataque no centro dele, (880, 460), toca a pausa (906, 130), que fica abaixo da placa do rival, depois dos `touches` (o botao so aparece
com os controles de toque: em dispositivo de toque ou com `?toque=1`, desde a abertura da luta, ADR 0012), confere `still` e toca `Retomar` (480, 242). A pausa e so de toque: mouse no desktop nao pausa (decisao Q2).

Convencoes: viewport `[960, 540]` nos roteiros de paisagem (quadro 480x270 x 2; o de retrato mantem `[360, 640]`); `?seed=42` no `path`; todo `expect` de
transicao tem um `wait` imediatamente antes (o bot pula `expect` e os prints precisam cair na mesma tela). A luta da
Rinha espera `wait` 65000 + `expect fase=resultado` com `timeout_ms` 70000 (60 s do empate + 1,5 s do
`TimerTerminou`; o `game-smoke` nao tem teto de `timeout_ms`). Seta segurada com `down` e solta com `up` no fim.

Contrato `tela.dpr`: devicePixelRatio em milesimos, inteiro (dpr 2,625 publica 2625; 1,0 publica 1000, tambem no nativo).
`tela.escala` e o fator inteiro (floor) do quadro na janela. `tela.fator` e o fator efetivo, float: fracionario sob a variante
A (menor razao janela/quadro, ex. 1601x721 -> 2,670), inteiro sob B e off; os insets de `safe.*` saem dele. Os `expect` de `tela.*`
leem esses valores.

Chave `mundo` (`?mundo=A|B|off` no web debug, `-- --mundo=A|B|off` no nativo debug; padrao A, valor invalido cai no padrao):
A = mundo em fator fracionario, sem barras (a janela inteira mostra cenario); B = fator inteiro com barras; off = sem
container (como antes do mundo em `SubViewport`). Nenhum roteiro a fixa: `toque-luta` e `rinha` rodam no padrao A; para
checar B ou off, acrescente `&mundo=B` (ou `&mundo=off`) ao `path` do roteiro.

Flag de debug `semderrota` (`?semderrota=1` no web debug, `-- --semderrota` no nativo debug; valor vazio vale;
release ignora): a saida do **jogador** do ringue nao termina a luta (sem `fase=resultado`/`perdeu`). A saida do
adversario ainda da `ganhou` e o tempo ainda da `empate`. Decisor: `Ringue.sem_derrota_por_flag`. A camera nao segue o
galo: com a flag, o jogador que sai do ringue pode sumir da tela. Serve para roteiro de gesto longo ficar determinista
(ex.: `index.html?seed=42&semderrota=1`); roteiro que prova a derrota nao a usa. Os roteiros sem o parametro levam `notes`
com a palavra "derrota" (o aviso do `final` de roteiro sem `semderrota` checa `name`/`notes`): os que nao lutam dizem "nao ha
derrota possivel"; os que entram na luta sem esperar o fim dizem "sem derrota em jogo"; `tela-hud-ko` diz "prova a derrota".
`toque-luta` e `rinha` usam `?seed=42&semderrota=1`: a luta longa sob CPU disputada perdia por saida do
jogador do ringue antes do `expect` (toque-luta 6/10 na linha de base); `loja`, `rei-dos-galos`, `aviario` e os de
tela nao a usam. O `rinha` chega a `resultado` pelo empate (60 s + 1,5 s), dentro do `wait` 65000.

Flag de debug `iaparada` (`?iaparada=1` no web debug, `-- --iaparada` no nativo debug; valor vazio vale; release
ignora): o adversario nao inicia nada (nao anda nem perambula, nao ataca); recuo ao receber golpe, colisao, dano, K.O. do
adversario e fim de luta seguem iguais. Decisor: `Inimigo.ia_parada_por_flag`. `toque-luta` e `rinha` usam
`?seed=42&semderrota=1&iaparada=1`: a medicao de 10 rodadas mostrou que so `semderrota` deixava 6/10 e 8/10 (jogador empurrado
para tras, golpe perdido), sem nenhuma derrota. Os demais roteiros nao a usam.

Rajada de golpes da Rinha (`Space` x6): cada golpe e um toque curto, `down` (60 ms), `up` e `wait` 470 ms. Segurar alem
de `golpe_preparo` (0,16 s) vira golpe carregado (mais caro e mais lento, nao cabe nos 530 ms do ritmo): o toque fica bem
abaixo desse limite para o jitter do navegador nao o ultrapassar. O 1o golpe e repetido
(2 golpes antes do 1o `expect` de `jogador.ataques` `gte` 1, que cobre um 1o golpe perdido); depois cada golpe leva um
`expect` de `jogador.ataques` com `gte` crescente (2 a 5). A animacao `ataque` dura 0,5 s (`Jogador.tscn`) e o Space so conta com o
galo em movimento: 530 ms entre dois `down` deixam o golpe seguinte contar. O `expect` confirma o golpe pela ponte, sem
`wait` fixo de 400 ms. O 7o golpe foi removido com 20/20 da variante de 6 golpes sob
`semderrota=1&iaparada=1` (adversario parado; com a IA ativa a causa A5 nao foi medida de novo).

## Prints que se espera diferir (`game-bot --ref`)

A luta e o resultado dependem de sorteio (galo adversario, IA, apostas): o `pairs[].same` desses prints nao e exigido.
Os prints de menu, selecao e tela do campeao do Rei sao deterministicos, mas tambem diferem da ref do E1 (`4754c25`)
desde os menus tocaveis (f684) e a composicao da esteira (f760/f770): layout, icones, botoes, acentos e o numero com
virgula decimal (`Formato.gd`, f770: `160,00` no lugar de `160.00`). Contra essa ref, compare-os pelo print lado a lado,
nao pelo `same`; `same == true` so vale contra uma ref posterior a f770.

- `luta-rinha-inicio`
- `luta-rinha-seta`
- `resultado-rinha`
- `luta-rei-inicio`
- `luta-hud-ko` (roteiro `tela-hud-ko`)
- `luta-campanha-arena-ruan-inicio`, `luta-campanha-arena-ruan-revanche`, `resultado-arena-ruan` e
  `resultado-arena-ruan-revanche` (roteiro `tela-luta_campanha_arena_ruan`)
- `luta-campanha-sarjeta-rei-inicio` (roteiro `tela-luta_campanha_sarjeta_rei`) e `luta-campanha-granja-lenora-inicio` (roteiro `tela-luta_campanha_granja_lenora`)
- `luta-toque-inicio`, `luta-toque-arraste`, `luta-toque-pausa-aberta` e `luta-toque-pausa-retomada` (roteiro `toque-luta`)
- `luta-paisagem-inicio` e `luta-retrato-inicio` (roteiros `tela-safe-area-*`; a validacao estatica deles e
  `test/test_smoke_roteiros_tela.gd`, que aceita viewport proprio)

No `game-smoke` (web, `?seed=42`) os mesmos prints de luta tambem nao se repetem entre rodadas: a posicao dos galos
no instante do print depende do timing do navegador (o inimigo perambula desde o inicio da luta). Compare a luta pelo
estado da ponte (`fase`, `ataques`, `resultado`, `dinheiro`), nao pelo PNG.

## Diferencas esperadas contra a ancora `4754c25` (textos e cheats)

Depois da ancora, os textos de algumas telas foram corrigidos; contra `--ref=4754c25` esses prints diferem so pelo texto:

- Loja: item "Ração Especial" (era "Racao Especial") e mensagem "Comprou ração especial." (era "epecial").
- Aviario: botao "Usar ração" (era "Usar racao").
- PainelGalo: "Força:" e "Resistência:" (eram "Forca:" e "Resistença:").
- LutaConcluida: botao "Início" (era "Inicio").
- Menu: descricao do Aviario "Visualize e gerencie seus galos." (era "gerêncie").

Cheat codes da Loja (campo `CheatCodes` e botao `Cheat`) so existem em build debug **e quando pedidos**: `?cheats=1` no
export de debug web ou `-- --cheats=1` no nativo. Sem o parametro, e sempre num export de release
(`--export-release "Web"`), a Loja abre sem os dois nos.
