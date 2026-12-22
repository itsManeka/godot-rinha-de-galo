# Game design — Super Galo Fighter Alpha Zero

> Como o universo e o roteiro viram jogo. Parte do que **já está implementado** (luta de 60 s por saída do ringue,
> tontura em %, fôlego, golpe carregado, esquiva, temperamento, campanha por dados, granja com produção offline) e diz
> o que entra, em que ordem e com que número de partida. Todo número aqui é ponto de partida para o simulador de
> lutas ajustar. Referências de cada decisão: [`pesquisa/02-jogos-semelhantes.md`](pesquisa/02-jogos-semelhantes.md).

## 1. Pilares

1. **Um minuto, um ringue, um parceiro.** A luta é curta, legível e sem barra de vida: empurrar para fora, como sumô.
   Toda mecânica nova tem de caber num minuto e em dois botões.
2. **O Galo é o personagem, não o equipamento.** Progresso é Conexão: jogar do jeito que ele gosta. Nada de trocar o
   Galo por um de número maior.
3. **A granja é a casa.** Tudo o que se ganha na rua volta para ela, e ela devolve Galos mais prontos.
4. **O jogo é contra a aposta.** Nenhuma recompensa sorteada se compra, nada decai por ausência, e a única
   aposta do jogo é a do vilão, que o jogador nunca aceita.

## 2. O ciclo

```
        ┌────────────── Mapa ──────────────┐
        │  Fase (5 lutas + chefe)   Cidade │
        ▼                                  ▼
      Luta ──> dinheiro, fama, Conexão ──> Granja ──> milho, treino, ovos, tesouros
        ▲                                                   │
        └────────────── Galo mais pronto ◄──────────────────┘
```

- **Sessão-alvo:** 5 a 10 minutos. Coletar a granja (30 s), duas ou três lutas (1 min cada), uma cena de história.
- **Volta diária:** o milho encheu, o treino terminou, o ovo chocou, o Galo que ciscava achou algo.

## 3. Luta

### 3.1 O que fica como está

Stick e dois botões (ataque: toque é bicada, segurar é golpe carregado; esquiva). Tontura em %: quanto mais tonto,
mais longe o empurrão joga. Fôlego limita as ações. Só empurrão de golpe tira do ringue (a exceção, de história, é o
Galo sob Turbo na fase 7, que não obedece). 60 segundos.

### 3.2 O que entra

| # | Mudança | Por quê | Referência |
|---|---|---|---|
| 1 | **Garra e Canto** (3.3) | É o "poder destravado pela Conexão" do rascunho | Gash Bell, Pokémon (um especial por luta) |
| 2 | **Dom da raça** (seção 6) | Dá função a quase 40 raças sem 40 conjuntos de golpes | Palworld, Monster Rancher |
| 3 | **Regra do ringue por fase** (3.4) | A dificuldade sobe mudando o problema, não o número | Pesquisa de shonen, item 2 |
| 4 | **Truque do chefe** (3.5) | Cada chefe é uma prova de uma coisa só, com sinal claro | Punch-Out!! |
| 5 | **Minuto final**: nos últimos 15 s o ringue encolhe 20%, com aviso | Acaba com a luta que morre no relógio | Brawl Stars |
| 6 | **A trena do Fiscal**: empate no tempo (diferença de tontura menor que 5) é de quem estiver mais perto do centro; o Fiscal mede com trena | Empate é anticlímax (0,3% hoje), e o minuto do Acordo não se estica | Sumô |
| 7 | **Vitória vale diferente**: saída do ringue paga mais fama e gorjeta que vitória no tempo; virada paga mais ainda | Premia o que é bonito de ver | Beyblade X |

### 3.3 Garra e Canto

- **Garra** é uma barra pequena sob a placa do Galo, de 0 a 100. Só existe para Galo com **Conexão 3 ou mais**.
- Enche com o **gosto do temperamento** (a mesma lista da Conexão, seção 4): +25 por feito do gosto. Enche pouco com
  qualquer acerto (+5) e com apanhar (+8: quem está perdendo chega ao Canto antes).
- Cheia, aparece o **botão do Canto** acima do botão de ataque, pulsando. **Um Canto por luta.**
- Ao tocar: a luta congela meio segundo, entra o recorte do mestre na tela, o nome do golpe em letra enorme, e o Canto
  sai. Errou, o Galo fica um segundo exposto.
- **Você não fala. Quem grita o nome do golpe é o Tião Marmita, do canto do ringue, e ele inventa na hora.** Os nomes
  saem de uma lista por temperamento, sempre com comida ("BICADA SUPREMA DO FEIJÃO TROPEIRO!"). No golpe final do jogo,
  o elenco inteiro grita junto. Quando o Tião não está no canto (ele é adversário na fase 7 e segura um andar na
  fase 8), quem grita é a Dona Lenora, contrariada, com nome de remédio caseiro.

| Temperamento | Canto | Efeito |
|---|---|---|
| Veloz | **Rasante** | Cruza o ringue em linha reta; quem está no caminho leva empurrão médio. Não pode ser atingido durante |
| Pesado | **Pisão** | Onda em volta do Galo; empurra para longe quem estiver perto |
| Agressivo | **Rajada** | Cinco bicadas seguidas que somam tontura; a última empurra |
| Contra-atacador | **Espelho** | Postura de 1,5 s; se for atingido, devolve com o dobro do empurrão |

São **quatro Cantos para o catálogo inteiro** (um por temperamento): quatro animações novas, não quarenta. Os Galos
especiais têm Canto próprio, que é o truque do chefe na mão do jogador.

O adversário comum só usa Canto da fase 4 em diante. Galo de aluguel da Torre nunca usa: não tem Conexão.

### 3.4 Regra do ringue por fase

| Fase | Ringue | Regra |
|---|---|---|
| 1 Sarjeta | Risco de giz | Nenhuma |
| 2 Granja | Terreiro | Borda de mato alto: quem entra some da vista por um instante |
| 3 Vila Pintinho | Oficial | Nenhuma (primeiro placar) |
| 4 Centrão | Praça | A torcida pesa: quem ela apoia recupera fôlego mais rápido; o apoio muda com golpe forte e esquiva limpa |
| 5 Estrada Velha | Encruzilhada | Escuro: fora do círculo de luz não se vê a tontura do rival |
| 6 Baixada do Metal | Palco | Amplificadores: um tranco periódico empurra os dois para fora; o chão avisa |
| 7 Arena | O maior | Torneio: o cansaço passa de uma luta para a outra |
| 8 Torre | Virtual | O círculo encolhe e cada andar trapaceia de um jeito, sempre anunciado |

Regra de ouro: **toda regra vale para os dois lados e é avisada antes** (som e desenho no chão). A exceção é a fase 8,
onde a trapaça é o assunto, e mesmo lá ela aparece escrita na tela.

### 3.5 Truque do chefe

| Chefe | Truque | Sinal | O que prova |
|---|---|---|---|
| Rei dos Mendigos | A fantasia cai com golpe carregado; sem ela, mais rápido e mais leve | A fantasia balança | Guardar o golpe forte |
| Dona Lenora | O Prata só é sólido quando ataca | Brilho prateado | Esquivar e punir |
| Wendel | Padrão fixo e um continue | A ficha girando | Ler padrão; vencer duas vezes |
| Viniboy | Lag e torcida toda contra | Chiado antes do salto | Virar a plateia |
| Wilk | Tontura escondida, sem estrelas | Só a distância do empurrão | Ler o corpo, não a barra |
| Maneka | Notas de atualização mudam a regra | Faixa na tela, 2 s antes | Adaptar |
| Laerte | Melhor de três; um temperamento por round | A quina vira | Tudo |
| O Tigrinho | As cinco trapaças, prorrogação e cashback | Anúncio em maiúsculas | Recusar, e a Conexão |

Chefe vencido volta no pós-jogo com um truque a mais (Defesa do cinturão).

## 4. Conexão

O vínculo mestre e Galo do rascunho, por Galo, de 1 a 5.

| Nível | Pontos | Destrava |
|---|---|---|
| 1 Estranhos | 0 | — |
| 2 Parceiros | 30 | Dom de luta da raça |
| 3 Sintonia | 100 | Garra e Canto |
| 4 Um só | 220 | Dom de luta reforçado e Canto mais forte |
| 5 Despertar | história | Forma desperta do Galo do protagonista; nos outros, aparência dourada no pós-jogo |

**De onde vêm os pontos**

| Fonte | Pontos |
|---|---|
| Lutar junto | +4 |
| Vencer | +4 |
| Cada feito do **gosto** dele na luta (até 3) | +2 |
| Primeira luta do dia com ele | +5 |
| Dividir o milho (uma vez por dia, custa milho) | +3 |

**O gosto é a "compatibilidade" do rascunho:** cada temperamento gosta de um jeito de lutar. Jogar do jeito dele faz a
Conexão (e a Garra) subirem mais depressa.

| Temperamento | Gosta de | Já é medido hoje? |
|---|---|---|
| Veloz | Esquiva limpa (o golpe do rival passa no vazio) | Sim (feito "Esquivas") |
| Pesado | Golpe carregado que acerta | Sim (feito "Golpes fortes") |
| Agressivo | Três bicadas seguidas sem apanhar | Não: contador novo |
| Contra-atacador | Acertar até 1 s depois de esquivar | Não: contador novo |

No fim da luta, a tela de resultado mostra o que ele achou: "Ele gostou: 3 esquivas limpas (+6)".

**A Conexão nunca desce.** Não há punição por não abrir o jogo, não alimentar ou perder. A única "queda" é a rachadura
da fase 4, que é da história: trava o Canto do Galo do protagonista até o fim da fase 5 e não apaga ponto nenhum.

## 5. Progressão do Galo

Dois eixos, e só dois:

| Eixo | Sobe com | Dá |
|---|---|---|
| **Conexão** | Jogar e conviver | Habilidades (Dom, Canto) |
| **Treino** | Milho e tempo, no terreiro da granja | Atributos |

- **Treino:** força, velocidade e resistência têm graus de 0 a 8; cada grau soma 3% ao atributo. O grau máximo depende
  da Classe do jogador (Zero 0, Delta 2, Gama 4, Beta 6, Alpha 8): ninguém chega ao chefe da fase 3 com Galo de fase 7.
- Treinar ocupa o Galo por um tempo real (de 10 minutos no grau 1 a 8 horas no grau 8) e gasta milho. Ele continua
  podendo lutar; só não trabalha no milharal enquanto treina.
- **Sem nível de experiência, sem decaimento, sem cansaço fora do torneio da fase 7.**
- **O Galo do protagonista é obrigatório só nas lutas de história marcadas** (chefes das fases 4, 5 e 8 e a luta com
  o Ruan). No resto, o jogador escala quem quiser do plantel.

## 6. Raças, Dons e ovos

Detalhe das 38 raças (e dos cinco uniformes do American Game) em [`04-galos.md`](04-galos.md).

- Uma raça = atributos + porte + **temperamento** (um dos quatro, já existe) + **um Dom**.
- **Dom de luta:** uma passiva curta, uma linha de regra (ex.: "perde 20% menos fôlego ao esquivar").
- **Dom de granja:** um trabalho que a família dessa raça faz melhor (ex.: **Faro**, o Dom de achar tesouro do
  rascunho). Vale desde a Conexão 1: trabalhar é natural, lutar junto é que se conquista.
- Raça nova custa: atributos (dados), um Dom (quase sempre só dados) e a arte na esteira. Não custa golpe novo.

**Como se consegue Galo.** Galo não se compra: choca-se.

| Ovo | De onde vem | O que nasce |
|---|---|---|
| **Ovo de banca** | Banca da Dona Neide, por dinheiro do jogo | Uma raça já apresentada na história, da família escolhida, mostrada pela silhueta e pela cor da casca. Não repete raça que o jogador já tem |
| **Ovo de chefe** | Primeira vitória sobre o chefe (menos a Dona Lenora e o Tigrinho) | O Galo especial do chefe (o do Rei dos Mendigos é uma batata pintada; nasce um rato assim mesmo). O da fase 1 fica guardado até haver chocadeira |
| **Ovo misterioso** | Vencer a Dona Lenora; tesouros raros | Uma raça da Corte dos Penachos que o jogador ainda não tem |
| **Ovo do ninhal** | Wilk, depois da fase 5; cresce no pós-jogo | As raças da Estrada Velha e, no pós-jogo, as que faltam para o álbum |

- A **chocadeira** choca um ovo por vez, em tempo real (de 1 a 8 horas). Um Galo com Dom de choco acelera.
- O poleiro limita o plantel, como hoje. Galo que não cabe fica no ovo, esperando: ninguém é descartado.
- **Nunca por dinheiro real, e nunca sorteio cego:** o jogador sempre sabe a família e a silhueta antes de pagar.

## 7. Granja

O que o rascunho pede e o que já existe, numa tela só (a de hoje).

### 7.1 Espaço **[dono]**

- A granja começa com o **espaço inicial** liberado. O resto é **mato alto**, em lotes.
- **Roçar** um lote: escolhe o lote, escala Galos, espera (de 30 minutos a 8 horas, conforme a distância). Lote roçado
  vira lugar para estrutura nova e pode esconder um **tesouro**.
- São 12 lotes além do inicial. Os mais distantes pedem Classe mais alta.

### 7.2 Estruturas

| Estrutura | O que faz | Quando abre | Estado |
|---|---|---|---|
| Plantação de milho | Milho por hora, por Galo trabalhando | Fase 2, nível 1 grátis **[dono]** | Existe |
| Poleiro | Tamanho do plantel | Fase 2, nível 1 grátis **[dono]** | Existe |
| Paiol | Quanto milho cabe (teto do offline) | Fase 2, nível 1 grátis **[dono]** | Existe |
| Banca | Atalho para a loja; nível alto baixa preço | Fase 2 | Existe |
| Chocadeira | Choca ovos | Fase 2 (a velha, da Dona Lenora) | Nova |
| Terreiro | Treino de atributos | Fase 3 | Nova |
| Banho de areia | Tira o cansaço do torneio; Conexão +1 por dia para quem descansa | Fase 6 | Nova |
| Arquibancada | Luta em casa: desafios na própria granja, com gorjeta maior | Fase 7 | Nova |
O nível máximo das estruturas segue a história: 1 na fase 2, 2 na fase 3, 3 na fase 5, 4 na fase 6 e 5 na fase 7.

| O caixote | Não faz nada. É do Galo. Não pode ser movido | Sempre | Enfeite com história |

### 7.3 Tesouros **[dono]**

"Tem tesouros escondidos pela granja que Galos com habilidade de encontrar tesouros podem achar."

- Galo com o Dom **Faro** pode ser posto para **ciscar** num lote já roçado. Leva tempo real (2 a 8 horas).
- Cada lote tem uma lista fixa de achados, em ordem (não é sorteio): o jogador vê quantos faltam no lote.
- O Índio Combatente do protagonista tem Faro: o primeiro tesouro sai no tutorial da granja. Quem quiser ciscar em
  mais de um lote ao mesmo tempo precisa chocar outros Galos da família Prata da Casa.

| Achado | Para que serve |
|---|---|
| Moedas antigas | Dinheiro |
| Saco de milho | Milho |
| Bugiganga | Enfeite da granja |
| Ovo enterrado | Um ovo misterioso |
| **Relíquia da Lenora** (12 no total) | Cada uma mostra uma cena da história da primeira Rainha e do Prata. As 12 abrem a luta secreta do pós-jogo |

## 8. Mapa, menus e fluxo

**Menu inicial [dono]:** só `Novo jogo / Continuar` e `Configurações`.

**Mapa** (abre no fim da fase 2 **[dono]**):

| Lugar | O que tem |
|---|---|
| **Granja** | A base (seção 7) |
| **Cidade** | Loja (banca da Dona Neide) e Luta de rua **[dono]**; posto do Sindicato (Classe, fama, álbum de raças); fliperama do Wendel (revanches) a partir da fase 3 |
| **Fases** | Um ponto por fase, na ordem; o ponto diz quantas lutas faltam |

Os modos do menu antigo não somem, mudam de lugar: Luta de rua e Loja vão para a Cidade; Aviário vira o poleiro da
granja (já é assim); Rei dos Galos vira a Defesa do cinturão no fliperama, depois do fim da história.

```
Novo jogo ─> Quem é você? ─> Prólogo ─> Tutorial ─> Fase 1 ─> Fase 2 ─> [Mapa abre]
Mapa ─> Fase ─> introdução ─> luta 1..5 ─> chefe ─> encerramento ─> Granja
```

Nas fases 1 e 2 não há mapa nem granja: o jogador vai de luta em luta, com o beco (e depois a granja vazia) de pano
de fundo. A primeira meia hora é só lutar e rir.

## 9. A fase como dado

A campanha já é dado (`BairroDef` e `LutaDef`). O que o molde do dono acrescenta:

| Campo novo | Onde | Para quê |
|---|---|---|
| `introducao`, `encerramento_vitoria`, `encerramento_derrota` | fase | As cenas do molde (hoje só há falas por luta) |
| `segue_na_derrota` | luta | Perder também avança, com outro encerramento: a Dona Lenora (fase 2, sem o ovo) e o Ruan (fase 4) |
| `regra_ringue` | fase | Seção 3.4 |
| `truque` | luta | Seção 3.5 |
| `galo_obrigatorio` | luta | Lutas de história com o Galo do protagonista |
| `premio_ovo` | luta | Substitui a raça entregue pronta |
| `criatura` | luta | Adversário sem mestre (raposa, gambá): quem fala é o Fiscal |

- 5 comuns e o chefe por fase. As lutas comuns são vencidas em ordem; depois de vencidas, podem ser repetidas por um
  cachê menor.
- **Derrota nunca pune:** não custa nada e a luta continua esperando. Depois de três derrotas seguidas no mesmo
  adversário, o Tião oferece uma dica e o adversário fica um nível de IA mais fácil.
- Os ids das lutas da Vila Pintinho já publicados continuam valendo: a Vila vira a fase 3 sem mexer no save.

## 10. Economia

| Recurso | Entra por | Sai por |
|---|---|---|
| **Dinheiro** | Cachê da luta, gorjeta da torcida, moedas dos tesouros | Ovos, ração, estruturas |
| **Milho** | Plantação, sacos dos tesouros | Níveis de estrutura, treino, dividir com o Galo |
| **Fama** | Primeira vitória de cada luta de fase; saída do ringue rende mais | Nunca é gasta: libera lotes da granja e é o placar do jogador |

A Classe vem da história, não de uma conta de fama:

| Classe | Quando | Cachê típico de luta de fase |
|---|---|---|
| Zero | Início | R$ 10 a 20 |
| Delta | Registro no Sindicato (começo da fase 3) | R$ 30 a 50 |
| Gama | Vencer o Wendel | R$ 60 a 100 |
| Beta | Vencer o Wilk | R$ 120 a 200 |
| Alpha | Vencer o Laerte | R$ 250 a 400 |

O milho não se vende (não vira dinheiro infinito). Não existe moeda comprada.

## 11. O tigrinho como mecânica

O vilão tem uma mecânica só: **a oferta que se recusa**.

- Depois de cada Rei vencido (fases 3, 4, 6 e 7), o celular do protagonista vibra e a tela mostra uma notificação do tigrinho.
- Há um botão "Recusar", que funciona, e um botão de aceitar que nunca funciona: foge do dedo, encolhe, o Galo bica
  antes. Não existe caminho de código para aceitar.
- O Galo reage cada vez mais forte: bica a tela, racha a tela, joga o celular no balde.
- No fim do jogo, o único botão é "Desinstalar".
- O jogo **nunca mostra roleta girando, caça-níquel ou qualquer coisa jogável do aplicativo**. O tigrinho só fala.
- O nome, o mascote e a tela do aplicativo são criação própria: nada que lembre a interface de um jogo de aposta real.

## 12. Retenção sem armadilha

| Faz | Não faz |
|---|---|
| Produção offline com teto de 8 horas | Energia, vidas, espera para lutar |
| Primeira luta do dia dá Conexão a mais | Sequência de dias que se perde |
| Ovo, treino e tesouro terminando enquanto se está fora | Acelerar com dinheiro |
| Eventos por atualização (Circuito Galáctico) | Caixa sorteada, passe pago |
| Álbum de raças e relíquias | Conteúdo que expira |

## 13. Riscos de loja e de tom

- **Tema.** As lojas barram violência realista ou gratuita contra animais. O jogo é sumô de Galos mágicos: sem sangue,
  sem espora, sem ferimento, um minuto, estrelinhas. Na vitrine, descrever assim. O nome interno "rinha" nunca aparece
  para o jogador nem no texto da loja.
- **Aposta.** O arquivo e os textos que ainda falam em "aposta" da plateia passam a dizer "gorjeta" e "torcida" (o
  jogador nunca aposta desde a revisão de dezembro; falta o nome acompanhar).
- **Ovos.** Só com dinheiro do jogo, e sempre com a silhueta à mostra.
- **Gente da rua.** Os personagens do beco têm nome, ofício, orgulho e vitória. Nenhuma piada tem a pobreza como alvo.
- Antes de publicar: ler o texto oficial das políticas das lojas e da classificação indicativa (a pesquisa só chegou a
  resumos).

## 14. O que não entra

Cruzamento de raças, jogador contra jogador em tempo real, construção livre no terreno, cansaço fora do torneio,
decaimento de qualquer coisa, compra com dinheiro real, e qualquer mecânica de sorte que se pague.
