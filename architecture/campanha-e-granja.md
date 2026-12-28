# Campanha e granja

## Contexto

A campanha é o modo principal e a granja é a base do jogador
([ADR 0013](../docs/adr/0013-campanha-como-espinha-e-granja-como-base.md)). As duas são dados mais regras puras:
fase, luta, fala, estrutura, nível e custo moram em `.tres`; o código só conhece os ids de estrutura que têm efeito no
jogo e a luta que abre o fliperama. O conteúdo (falas, fases, chefes, ovos) vem do roteiro em
`docs/design/roteiro/`, a fonte da história; o enredo antigo, em
[`docs/design/campanha/enredo.md`](../docs/design/campanha/enredo.md), ficou superado. Desenho da granja:
[`docs/design/granja/design.md`](../docs/design/granja/design.md).

## Regras

### Fases e lutas

- Dados: `dados/campanha/campanha.tres` (`CampanhaDef`: prólogo, falas de fim de conteúdo, pontos do mapa e a lista de
  fases em ordem) e um `BairroDef` por arquivo em `dados/campanha/bairros/`, com as `LutaDef` dentro. Fase nova é um
  `.tres` acrescentado à lista; só regra de ringue ou truque novos pedem código.
- Ordem linear: a próxima luta é a primeira ainda não feita (`Campanha.proxima_luta`). Uma luta está feita quando foi
  vencida ou quando passou por uma derrota que segue na história (abaixo). Uma fase abre quando todas as lutas das
  anteriores estão feitas. A última luta da fase é o chefe.
- Fases atuais, na ordem: `beco` (uma luta, o Tião Marmita, com tutorial), `sarjeta` (seis lutas, chefe Rei dos
  Mendigos), `granja_lenora` (seis lutas: cinco criaturas da noite e a Dona Lenora como chefe), `vila_pintinho` (seis
  lutas, chefe Wendel), `centrao` (sete lutas: o chefe é o Viniboy, penúltimo; a luta extra com o Ruan fecha a fase e
  segue na derrota), `baixada_metal` (seis lutas, chefe Maneka com o HellGalo; vencê-lo libera o banho de areia e
  inscreve no Desafio Alpha Zero), `arena_alpha_zero` (fase 7, torneio: cinco lutas e o Laerte; depois do
  encerramento vem a oferta do tigrinho e, recusada, `falas_apos_oferta` e o fim provisório; marca "Alpha Zero:
  campeão" no mapa), `torre_tigrinho` (fase 8: cinco andares e o Tigrinho; a notificação tem um botão só,
  "Desinstalar" (`BairroDef.unico_botao`), depois vêm `Creditos` e as falas finais; a vitória grava os marcos de
  `PosJogo` no bloco `posjogo` do save e deixa o Galo desperto) e `estrada_velha`, que vem antes da Baixada (seis lutas, chefe Wilk; no fim a Conexão é refeita, com o cartão
  `@ficha:vinculo`, vem a Classe Beta e a Cidade ganha o Ninhal, `menus/Ninhal`, com os ovos das cinco raças a
  R$ 300). Os `.tres` das fases saem de `test/ferramentas/gera_fases.py` (`python test/ferramentas/gera_fases.py .`).
- No Centrão, vencer o Viniboy racha a Conexão do Galo do protagonista (sem Garra nem Canto, até o fim da Estrada
  Velha). Fundo sem arte cai no provisório (`Campanha.FUNDO_PROVISORIO`); ringue sem arte, no padrão (`ArteRingue`).
- A `LutaDef` define adversário, raça, nível da IA, cachê, fama, dica, falas de antes e de depois e, quando couber,
  `chefe`, `tutorial`, `criatura`, `segue_na_derrota`, `truque`, `premio_ovo` e `premio_raca`. O `id` vai para o save:
  nunca renomear depois de publicado.
- Fala no formato `QUEM: texto` (nome em maiúsculas, até 24 caracteres); sem nome é narração. Até 80 caracteres. A
  linha `@fundo:<id>` não é fala: troca o lugar atrás do diálogo (`assets/campanha/fundo_<id>.png`, ou a ilustração
  `<id>.png` de tela cheia).
- Fundos: `CampanhaDef.fundo_prologo` (início do prólogo), `BairroDef.fundo` (falas antes das lutas e cartaz da fase),
  `BairroDef.fundo_encerramento` (encerramento, se for outro) e `CampanhaDef.fundo_granja` (quando a fase não tem o seu).
- Vitória paga o cachê mais a gorjeta da torcida. Fama e prêmio (raça e ovo) só na primeira vitória; vitória por saída
  do ringue soma `Balanceamento.fama_saida_do_ringue` de fama nessa primeira vitória. Derrota e empate não pagam e não
  custam. A luta da campanha não cobra entrada.
- Derrotas seguidas na mesma luta: a partir de três (`Campanha.DERROTAS_PARA_AJUDA`), o adversário fica um nível de IA
  mais fácil e o cartão mostra uma dica de ajuda. Vitória zera a contagem.

### Luta que segue na derrota

- `LutaDef.segue_na_derrota` (hoje só o chefe da Dona Lenora): perder ou empatar não trava a história. A luta vai para as
  passadas, a fase toca o encerramento de derrota e a história anda; a luta continua aberta para a revanche. Vencê-la
  depois tira o id das passadas e paga os prêmios da primeira vitória.
- Nas demais lutas, derrota e empate repetem a mesma luta (o cartão e o resultado oferecem a revanche).

### Introdução, falas e encerramentos

- `Global.cena_da_abertura(destino, marcar)` prepara o prólogo. Sem protagonista escolhido (`Dados.protagonista == ""`),
  passa antes por `campanha/EscolhaProtagonista` ("Quem é você?"). A escolha (`"m"`/`"f"`) vai para o bloco `campanha` do
  save e decide o retrato de "VOCÊ" (`Retratos.arquivo`). As falas e ilustrações nunca mostram o rosto nem usam gênero.
- `prologo_visto` só é gravado quando o prólogo termina ou é pulado (`Global.marcar_prologo_ao_concluir`, lido em
  `Dialogo.concluir`). "Rever introdução" nas opções chama a mesma função com `marcar = false`.
- Introdução da fase (`BairroDef.introducao`): mostrada uma vez, antes da primeira luta dela, e marcada em
  `introducoes_vistas`. Quando a fase anterior fecha com o jogador sem granja, a introdução da seguinte entra nas falas
  da vitória; com granja, fica para quando ele for até a fase.
- Encerramento de vitória (`encerramento_vitoria`), depois do chefe; encerramento de derrota (`encerramento_derrota`), só
  quando o chefe é `segue_na_derrota`. Com todas as lutas feitas, `CampanhaDef.fim_por_enquanto` fecha o conteúdo.
- Falas da luta: `falas_antes` antes do ringue; `falas_depois` só depois de vencer.
- Oferta do tigrinho (`BairroDef.oferta_tigrinho`: texto da oferta e reação do Galo): depois do encerramento de vitória
  da fase, em vez da granja ou da campanha, abre a notificação (ver abaixo). Hoje só a Vila Pintinho tem oferta.
- Fala sem nome é narração: legenda clara numa faixa escura, sem a placa. O diálogo mostra o texto letra a letra; o
  primeiro toque completa, o segundo avança. O retrato vem do nome de quem fala (`campanha/Retratos`); quem não tem
  retrato usa a caixa centrada.

### Ringue e truque da fase

- `BairroDef.ringue`: arte do chão e do círculo (`ArteRingue`). Hoje `giz` (beco e sarjeta), `terreiro` (granja), `praca`
  (Centrão), `encruzilhada` (Estrada Velha), `palco` (Baixada do Metal), `arena` (fase 7) e vazio (padrão, na vila).
- `BairroDef.regra_ringue`: regra do ringue da fase (`RegraRingue`). Hoje `mato` na granja, `torcida` no Centrão,
  `escuro` na Estrada Velha, `amplificadores` na Baixada do Metal e `torneio` na Arena. Detalhes em
  [`luta.md`](luta.md).
- `LutaDef.truque`: truque do chefe (`TruqueChefe`). Hoje `fantasia` no Rei dos Mendigos, `fantasma` na Dona Lenora,
  `continue` no Wendel, `lag` no Viniboy, `sem_cabeca` no Wilk e `notas` no Maneka; na Arena, `manjado` (Tião),
  `fantasia` (Rei), `mascarado`, `turbo` (Ruan) e `quina` (Laerte).
- `LutaDef.nome_curto`: nome na placa da luta quando o do adversário não cabe nela.

### Classe do Sindicato e terreiro

- A Classe não é gravada: `Classe.do_progresso` a deriva (Zero; Delta com a introdução da Vila vista ou luta dela feita;
  Gama com o Wendel vencido; Beta e Alpha com as fases Estrada Velha e Arena concluídas). O mapa mostra o crachá com a
  letra e o "Nº 13"; a ficha do Sindicato é a linha `@ficha:<classe>` nas falas.
- A Classe limita o grau de treino (0, 2, 4, 6, 8). O teto de estrutura segue a fase alcançada
  (`GranjaRegras.TETO_POR_FASE`: 1 na fase 2, 2 na 3, 3 na 5, 4 na 6, 5 na 7); save acima do teto não rebaixa.
- `BairroDef.em_producao` + `CampanhaDef.bairros_em_producao`: fase com dados prontos e sem arte, fora da campanha
  jogável (hoje nenhuma).
- `LutaDef.galo_obrigatorio`: a seleção tranca os outros Galos.
- Banho de areia (abre com o Maneka vencido): um Galo por vez, +1 ponto de Conexão por dia de descanso (acumula até 7
  com o jogo fechado; `Dados.conclui_banho`). Descansando ele pode lutar, mas não vai ao milharal, lotes nem terreiro.
  `granja/BanhoCena` troca entre a arte vazia e a com o galo deitado. O banho também tira o cansaço do torneio.
- Torneio (fase 7): `Galo.cansaco` (0 a 5; `Cansaco`) tira 6% do fôlego máximo por ponto, só nas lutas do torneio.
  Vitória: quem lutou +2, o resto do plantel -1. Derrota não cansa. No intervalo (`campanha/Torneio`, o corner do
  ringue) o jogador escolhe uma coisa: descansar no caixote (-1) ou trocar de galo. O intervalo é gravado no bloco
  `torneio` do save (`Dados.torneio`); ao vencer a final todos descansam.
- Terreiro (abre em Delta): três atributos por Galo, graus 0 a 8, cada um +3% na luta (`Treino.aplica`). Custo em milho
  e tempo real por grau (10 min a 8 h); um Mestre treinando ao lado encurta. Galo treinando luta, mas não vai ao
  milharal nem aos lotes.

### Prêmio em ovo e notificação

- `LutaDef.premio_ovo` (`Ovos`): ovo entregue na primeira vitória e guardado em `Dados.ovos`, até 99. Hoje o Rei dos
  Mendigos entrega `chefe:Galo Esquisito`, a Dona Lenora entrega `misterioso`, o Wendel entrega `chefe:Galo 16 Bits` e
  o Maneka entrega `chefe:HellGalo`; o Laerte entrega `chefe:Galo 3D`.
  `premio_raca` continua no dado, mas nenhuma fase atual o usa.
- Notificação (`campanha/Notificacao`): mostra a oferta e só um botão funciona, "Recusar". "DOBRAR!" foge do dedo e
  encolhe duas vezes; na terceira tentativa o Galo bica o botão e ele some. Não existe caminho de código que aceite a
  oferta. Recusar leva ao destino guardado (`Global.cena_apos_oferta`).

### Mapa, cartaz e Cidade

- Mapa (`CampanhaDef.mapa_nomes`, `mapa_pontos`, `mapa_ids`): sete pontos, na ordem de `mapa_nomes`. Ponto sem fase
  cadastrada aparece como "em breve". Cada ponto é trancado, atual ou vencido, conforme as fases anteriores.
- Antes de o mapa abrir, a tela da campanha é o cartaz da fase em curso: o lugar ao fundo, escurecido, e uma marca por
  luta (vencida, atual ou trancada); o chefe leva a marca "chefe". O mapa abre quando a Granja da Dona Lenora é concluída.
- Com o mapa aberto, tocar num ponto diz o estado dele e, se a fase estiver aberta, troca o cartão para a luta dela. O
  cartão mostra etapa, adversário, galo, cachê, fama, prêmio e dica; "Lutar" leva à seleção de galo ou direto às falas,
  "Voltar" leva à base.
- Cidade (botão no mapa): Loja e Luta de rua. O Fliperama (Rei dos Galos) entra depois de vencer o Wendel.
- Na luta de rua, o rival raramente é o Ganso (fora do plantel, do álbum, da banca e do ninhal).

### Pós-jogo

Abre quando o chefe final cai (`posjogo.historia_concluida`, `Dados.pos_jogo_aberto`). Nada dele mexe no progresso da
campanha: as lutas são `LutaPosJogo` (ringue, regra, fundo e reforço na própria luta) e a derrota não conta.

- Mapa: sem luta pendente, o cartão resume coroas, álbum e relíquias e leva ao fliperama, ao Sindicato, ao ninhal e ao
  evento (`CartaoPosJogo`); o foguete do Circuito Galáctico vira um marco no mapa. A Cidade ganha o Sindicato.
- Defesa do cinturão (`posjogo/DefesaTela`, `DefesaCinturao`): o fliperama troca o Rei dos Galos pelos sete chefes, um
  por vez, cada um com um truque a mais; os vencidos aceitam revanche. Cada coroa (`posjogo.coroas`) aparece na estante
  do quintal (`PrateleiraCoroas`), no vão entre o quintal e os lotes.
- Ninhal: além da Estrada Velha, todas as raças comuns que faltam, em páginas de cinco. Sete raças (`Galo.so_no_ninhal`)
  só chegam por ovo dele e ficam fora de banca, rua e ovo misterioso antes do fim; a Bankiva é rara e custa mais.
- Álbum do Sindicato (`posjogo/AlbumTela`): uma página dupla por família, só raças comuns. Colada = está no plantel;
  silhueta = enfrentada, apresentada ou com ovo guardado; "?" = as demais.
- Luta secreta: com as 12 relíquias, o álbum do caixote oferece "Acordar o Prata". Vencer põe o Fantasma Prateado no
  plantel, sem ovo e mesmo com o poleiro cheio.
- Eventos: ver [`docs/eventos.md`](../docs/eventos.md).

### Granja

- Dados: um `EstruturaDef` por arquivo em `dados/granja/`, com vetores por nível (custo em dinheiro, custo em milho,
  fama mínima, valor do efeito, vagas de trabalho). Nível 0 = não construída.
- Estruturas com efeito: poleiro (galos que cabem no plantel), milharal (milho por hora por galo trabalhando), paiol
  (milho que cabe guardado) e banca (% de desconto na loja).
- Estado (`GranjaRegras`): níveis, milho, instante da última coleta, quantos galos trabalham no milharal e a chocadeira.
- Produção em tempo real, inclusive com o jogo fechado: `produção por hora × tempo desde a última coleta`, com o tempo
  limitado a 8 horas e o resultado limitado ao espaço do paiol. Relógio que anda para trás conta zero.
- Um galo sempre fica livre para lutar: no máximo `plantel − 1` trabalham, e nunca mais que as vagas do nível.
- Subir de nível exige fama mínima (nunca é gasta), dinheiro e milho. A mensagem diz o que falta.
- A loja não vende galo com o poleiro cheio. Prêmio de chefe entra mesmo com o poleiro cheio.
- Abertura: a granja, a chocadeira, o caixote e o mapa se abrem com a Granja da Dona Lenora (`BairroDef.abre`). Antes, a
  base do jogador é o menu. O caixote abre o álbum das relíquias (`AlbumReliquias`, 12 medalhões, `granja.reliquias`); ao
  recolher uma relíquia num lote, o álbum abre nela quando o tesouro acaba de subir.
- Tutorial (`TutorialGranja`), nesta ordem: milharal, chocar, recolher, `+`, roçar o lote 1, mandar o galo com Faro
  ciscar e recolher o primeiro tesouro. Passo já cumprido ou impossível no save é saltado. Só nele o ovo e as tarefas do
  lote levam `SEGUNDOS_DE_TUTORIAL`. Quem já viu não repete.
- Galo num lote não conta no milharal: no máximo `min(plantel − 1, plantel − galos nos lotes)`, além das vagas. Ao
  escalar para um lote, o excedente sai do milharal (o milho já produzido é guardado antes).
- Dons aplicados fora do lote: Colheita e Fôlego somam milho pelos galos livres que mais rendem entre os que trabalham
  (`granja.bonus_milho`, recalculado por `Dados`); Choco encurta a chocadeira se há um galo das Ocultas no plantel.

### Chocadeira e ovos

- A chocadeira guarda um ovo por vez, em tempo real (`granja.chocadeira`: id do ovo e instante em que racha). O ovo
  misterioso leva 1 h e o de chefe, 2 h. Os ovos esperando ficam em `Dados.ovos`.
- O ovo misterioso nasce a primeira raça de `Ovos.RACAS_DO_MISTERIOSO` (só as que têm galo no catálogo) que o plantel
  não tem; esgotadas, uma raça comum que falte. O ovo de chefe nasce a raça do chefe.
- Quando o ovo racha, "Recolher" põe o Galo no plantel. Com o plantel cheio, o ovo espera: nada é descartado.
- Galo não se compra na granja; sai de ovo.

### Conexão fora da luta

- Ganho por luta (uma vez por luta terminada, vitória, derrota ou empate, na campanha, na rua e no Rei dos Galos): 4 por
  lutar, mais 4 por vencer, mais 2 por feito do gosto do Galo (até três), mais 5 na primeira luta do dia do Galo
  (`Dados.registra_conexao_da_luta`; o dia segue o fuso do aparelho).
- Dividir o milho: no Vínculo do Galo, no Poleiro (aviário). Uma vez por dia por Galo, custa 10 de milho da granja e dá
  +3 de Conexão. Sem milho, a caixa diz o motivo.
- Níveis (`Conexao`): a Conexão nunca desce.

| Nível | Nome | Pontos | Destrava |
|---|---|---|---|
| 1 | Estranhos | 0 | nada |
| 2 | Parceiros | 30 | Dom de luta da raça |
| 3 | Sintonia | 100 | Garra e Canto |
| 4 | Um só | 220 | Dom reforçado e Canto mais forte |
| 5 | Despertar | só pela história (`desperto`) | forma desperta |

- Ao subir de nível, o resultado da luta mostra o destaque "Subiu!" com o que foi destravado.

### Famílias, lotes e banca (M3)

- Cada raça do catálogo tem `Galo.familia` (sete famílias, `Familias`). O Dom de granja vem da família, desde a Conexão 1.
  Mapeamento raça→família provisório (`dados/galos/*.tres`): falta a fonte `04-galos.md`.
- Lotes (`LotesRegras`): doze lotes além do espaço inicial, com distância (1 a 12) e fama mínima (0 a 10). Roçar leva
  30 min (lote mais perto) a 8 h (mais longe); Roçado (x0,75) e Fôlego (x0,9) encurtam. Ciscar (só Faro, lote limpo) leva
  2 h a 8 h; Fôlego encurta. O galo com tarefa fica indisponível para outra tarefa de lote, mas continua podendo lutar
  (rua, campanha e Rei dos Galos) e o trabalho segue correndo. O plantel pode ter raça repetida: o lote guarda a chave do
  galo (`LotesRegras.chaves`: a raça; a segunda cópia é `raça#2`).
- Achados: cada lote tem lista fixa e ordenada (moedas, saco de milho, ovo enterrado, bugiganga, reliquia). Cada ciscagem
  tira o proximo; lista acabada = lote esgotado. Moedas 40, saco de milho 25. Achado sem lugar (paiol sem espaço para o
  saco inteiro, ou 99 ovos guardados) não é consumido: o lote segue em "achado" e o aviso diz o que liberar.
- Banca (`BancaRegras`): familia a venda quando tem raca comum apresentada e ainda nao possuida; a raca que nasce e a
  primeira dessas no catalogo e vai no id do ovo. Ovo de familia custa 250. Racao segue na mesma banca. Raça de ovo de
  família ainda por chocar conta como possuída.
- Apresentada (`Dados.racas_apresentadas`): a fase de entrada da raça (`BancaRegras.FASE_DE_ENTRADA`: prólogo, Sarjeta,
  Granja, Vila) já foi concluída, ou a raça já foi enfrentada numa luta feita.

## Integração

- `Dados` (autoload) guarda `fama`, `lutas_vencidas`, `lutas_passadas`, `introducoes_vistas`, `ovos`,
  `derrotas_seguidas`, `prologo_visto`, `protagonista` e `granja`, e expõe as operações (`registra_vitoria_campanha`,
  `registra_derrota_campanha`, `poe_para_chocar`, `recolhe_da_chocadeira`, `coleta_milho`, `melhora_estrutura`,
  `define_trabalhando`, `capacidade_plantel`, `preco_na_banca`, `registra_conexao_da_luta`, `divide_o_milho`). O relógio é
  injetável (`Dados.relogio`).
- Save: blocos opcionais `campanha` e `granja` do mesmo arquivo ([`docs/save-usuario.md`](../docs/save-usuario.md)).
- `Global` leva o estado entre cenas: `prepara_luta_campanha`, `prepara_luta_de_rua`, `cena_com_falas`,
  `luta_campanha`, `nivel_ia`, `cena_base`, `cena_de_volta`, `cena_apos_oferta`.
- Ponte de estado: fases `granja`, `campanha` e `dialogo`.
- Entrada direta de debug: `tela=granja`, `tela=campanha`, `tela=dialogo`, `tela=luta_campanha`.
- `campanha/Dialogo`, `campanha/CampanhaTela` e `granja/Granja` montam por código a arte de `assets/granja`,
  `assets/campanha` e `assets/retratos` com o tema do jogo (`menus/PecasUI.gd`). Os cenários têm 720×270 e o quadro
  começa em x 120: a sobra cobre janela larga. `PecasUI.fundo` usa o `FundoLegado` das cenas de menu (quadro novo): a
  tela fica no retângulo seguro e o fundo cobre a janela inteira; no diálogo, o toque vale nela toda.
- Granja: cada estrutura é uma construção no estágio do nível (1–2, 3–4, 5; o milharal tem o "não construído"), tocável
  e focável; o toque abre o `PainelEstrutura` (nível, efeito, custo, construir ou melhorar, galos no milharal, "Ver
  galos" no poleiro, "Abrir loja" na banca). A chocadeira abre o `PainelChocadeira` (ovo, tempo, lista de ovos,
  "Recolher"). `Quintal` passeia até 6 galos do plantel, só de enfeite.
- Fluxo de telas:

```
Menu ──Novo jogo──> (prólogo, 1ª vez; escolha de protagonista) ──> Campanha ──Lutar──> Seleção ──> (falas) ──> Luta
Menu ──Continuar──> Granja (se aberta) ou Campanha
Luta ──> Resultado ──> vitória: falas, encerramento e oferta ──> Granja (se aberta) ou Campanha
                  └─ derrota/empate: revanche da mesma luta (ou, na luta que segue, a história anda)
Granja ──> Campanha | Luta de rua (Seleção) | Poleiro (Aviário) | Banca (Loja) | Menu
```

- Base do jogador (`Global.cena_base`): o menu até a granja abrir; a granja depois. "Voltar" da loja, do aviário, da
  seleção, a saída pela pausa e o fim de luta levam à base (ou à tela de onde o jogador saiu, em luta avulsa).
- O menu inicial mostra o botão principal da campanha e Configurações; ver [`menus.md`](menus.md).

## Gotchas

- Bairro novo: criar o `.tres`, acrescentar em `campanha.tres` e conferir que as raças citadas existem no catálogo.
  Nenhum código muda. Regra de ringue ou truque novos pedem código (`RegraRingue`, `TruqueChefe`).
- Estrutura nova com efeito novo precisa de código (`GranjaRegras`); estrutura só com níveis e custo, não. Sem arte em
  `granja/ArteGranja`, ela aparece só com a etiqueta.
- Posições e âncoras da granja e nomes dos retratos espelham os `manifesto.json` da arte (teste confere).
- Galo da granja parado não avança o clipe: cada quadro novo custa um render do modelo.
- `Dados.granja` é um dicionário cru: toda mudança passa por `GranjaRegras`, que devolve um estado novo.
- O save antigo (sem os blocos) abre com campanha zerada e granja inicial; nada é perdido. Bloco `campanha` sem
  `versao` (anterior às fases novas) recebe as fases de `campanha.fases_novas_v2` como feitas, sem voltar ao começo.
