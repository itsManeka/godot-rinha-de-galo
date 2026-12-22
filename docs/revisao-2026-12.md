# Revisão de dezembro de 2026 — análise, design e rumo

> Documento de trabalho da revisão pedida pelo dono em 2026-12-22. Confere item a item a
> [`analise-inicial.md`](analise-inicial.md), registra os achados de design, UX, jogabilidade, HUD e personalidade e
> diz o que foi implementado nesta revisão e o que ficou para os epics. Quem continua o trabalho (chat limpo) lê este
> arquivo depois do [`planejamento-implementacao.md`](planejamento-implementacao.md).

## 1. Diagnóstico em uma página

O jogo está tecnicamente sólido (Godot 4.7, oráculo, save, toque, tela, arte da esteira) e **ainda é o protótipo da jam
por dentro**: a luta, a economia e o fluxo de telas são os de 2022. Os dois epics já entregues gastaram o esforço em
base e apresentação; nenhum mexeu no que faz o jogador querer jogar. Três problemas mandam em todos os outros:

1. **A luta não tem decisão.** O dono descreveu duas vezes: "colocar o joy em direção ao adversário e ficar clicando em
   ataque". O golpe não tem preparação nem custo, o empurrão não escala, a IA sorteia estados. Nada do que vem depois
   (liga, granja, campanha) se sustenta sobre essa luta.
2. **O jogo não tem protagonista nem motivo.** O menu oferece quatro modos soltos com o mesmo peso (Aviário, Loja,
   Rinha, Rei dos Galos). Não há começo, objetivo, personagem nem progresso visível. O humor que existe (galos
   especiais, nomes dos campeões) está escondido atrás de 5 mil reais de grind.
3. **O ciclo econômico não fecha.** Vencer rápido dá prejuízo, a ração é infinita e o único destino do dinheiro é
   comprar galo aleatório. Não há nada para construir.

A resposta desta revisão: **campanha vira a espinha do jogo e a granja vira o lugar onde o jogador mora**
([ADR 0013](adr/0013-campanha-como-espinha-e-granja-como-base.md)). A luta ganha verbos e desfecho. Rinha avulsa, loja
e aviário deixam de ser modos do menu e passam a ser lugares e funções dentro da campanha e da granja.

## 2. Itens da análise inicial, um a um

Veredito: **feito** (já estava no repo), **agora** (implementado nesta revisão), **epic** (segue no roadmap, com o epic
dono), **mudou** (a proposta original foi trocada por outra), **fora** (descartado).

### 2.1 Problemas encontrados no código

| Item | Veredito | Observação |
|---|---|---|
| Vencer rápido dá prejuízo | agora | Prêmio fixo por vitória + bônus da torcida; ver seção 5 |
| Ração sem limite | agora | Teto por galo e custo crescente |
| Derrota sem consequência | epic (E4) | Cansaço e ferimento dependem do plantel da granja; ficam com a granja |
| Compra aleatória repete galo | agora | Sorteio só entre raças que o jogador não tem |
| Cheat codes na loja | feito | Só em build debug desde o E1 |
| Golpe do jogador acerta a cada frame (#6) | agora | Golpe com preparação, janela ativa e recuperação; um acerto por golpe |
| Inimigo não dá chance de reação (#18) | agora | A IA usa o mesmo golpe do jogador, com a mesma preparação visível |
| IA sem personalidade | agora | Temperamento por raça como dado |
| A luta não escala | agora | Tontura % multiplica o empurrão |
| Um botão só | agora | Golpe carregado, esquiva e fôlego |
| Sem save | feito | `user://save.json` (E1) |
| Sem áudio | epic (E8) | Decisão do dono: som no fim |
| `Galo` como `Node2D` | feito | `Resource` (E1) |
| `.import` versionada, sem `.gitignore` | feito | E1 |
| Godot 3, sem toque nem controle | feito / epic | Godot 4 e toque feitos; controle (gamepad) segue sem dono: entra no E12 (versus local) |

### 2.2 Mudanças propostas

| Item | Veredito | Observação |
|---|---|---|
| Tontura % | agora | |
| Esquiva, golpe carregado, fôlego | agora | |
| Acerto único por golpe | agora | |
| Atributos com papel claro | agora | força = empurrão; resistência = quanto a tontura sobe e quanto o empurrão é absorvido; velocidade = movimento e recuperação de fôlego; tamanho = alcance e alvo |
| IA: preparação visível, estilo por raça, dificuldade crescente | agora | Dificuldade por nível em dado; a campanha escolhe o nível por luta |
| Jogador escolhe quanto apostar, odds por atributo | **mudou** | Ver seção 4.3: o protagonista é um ex-apostador; quem aposta é a torcida. Sai do roadmap |
| Pote da plateia vira bônus por estilo | agora (parcial) | Bônus por vitória rápida, virada e golpe carregado; combos e salvamento na borda ficam para o E4 |
| Teto de ração e custo crescente | agora | |
| Liga com divisões, Rei dos Galos no topo | **mudou** | A campanha por bairros é a liga; os 5 campeões são os chefes de bairro |
| XP e nível por galo | epic (E4) | |
| Cansaço e ferimentos, revezamento | epic (E4) | Depende do plantel na granja |
| Treinos como minijogos | epic (E6) | Estação de treino da granja |
| Habilidade única por galo especial | epic (E7) | |
| Ringue próprio por campeão | epic (E7) | Depende de rodada de arte |
| Hitstop, tremida, penas, plateia reagindo | agora (parcial) | Hitstop, tremida e recuo por código; penas, impacto e plateia reagindo dependem de arte da esteira (E3) |
| Save, `Galo` como `Resource`, Godot 4, toque, `.gitignore` | feito | |

### 2.3 Projeção de longa retenção e online

| Item | Veredito | Observação |
|---|---|---|
| O galo do jogador como protagonista (nome, genética, histórico) | epic (E6) | O primeiro galo da campanha nasce do ovo e recebe nome: é o começo disso |
| Ciclos de minutos, dias, semanas, meses | epic | Granja (produção em tempo real) cobre minutos e dias; eventos (E5) cobrem semanas |
| Ranking, desafio diário, PvP assíncrono, apostas sociais, clãs | epic (E10, E11) | "Apostas sociais" precisa ser revista à luz da seção 4.3 antes do E11 |
| PvP em tempo real | fora | ADR 0003 |
| IA como temperamento treinável | epic (E11) | A base (temperamento como dado) entra agora |
| Validação no servidor | epic (E10) | |

## 3. Achados de jogabilidade

1. **Golpe sem anatomia.** Apertar o botão acerta na hora, todo frame, sem alcance definido. Não existe errar, punir
   nem esperar. Corrigido: preparação, janela ativa, recuperação; errar custa tempo.
2. **Empurrão constante.** `força − resistência` é o mesmo no primeiro e no último segundo. Corrigido: tontura
   acumulada multiplica o empurrão, como em jogos de plataforma de luta. A borda fica perigosa com o tempo.
3. **Empate como resultado comum.** 60 s com empurrão constante terminam em empate com frequência. Com tontura, o
   tempo vira raridade; a medição IA contra IA está em `test/simulacao/`.
4. **Sem risco e recompensa.** Não havia golpe forte nem defesa. Corrigido: golpe carregado (lento, empurra muito,
   deixa aberto) e esquiva (curta, invulnerável, gasta fôlego). O fôlego impede o abuso dos dois.
5. **IA ilegível.** O inimigo acertava 0,1 s depois de encostar, sem animação. Agora a IA dirige o mesmo galo que o
   jogador: todo golpe dela tem a mesma preparação visível.
6. **Movimento lento para o tamanho do ringue.** Aceleração baixa dava a sensação de "truncado" relatada no celular.
   Aceleração e frenagem subiram; o valor fica em `balanceamento.tres` para o dono afinar jogando.
7. **Jogador e adversário eram dois scripts diferentes.** Cada regra teria de ser escrita duas vezes. Agora os dois são
   o mesmo `Lutador`, dirigido por um `Controlador` (humano ou IA). É a base do versus local e do PvP assíncrono.

## 4. Achados de design, UX, HUD e personalidade

### 4.1 Personalidade

- O nome novo promete paródia de jogo de luta de fliperama; o jogo entrega um menu marrom de quatro botões. Não há
  voz. Os textos são de enciclopédia ("A Plymouth Rock é uma raça da galinha que...").
- O tema "rinha" é o maior risco de loja e o jogo não faz nada para se afastar dele. A saída é assumir a fantasia: os
  galos são **atletas** de um esporte absurdo, o "galo fighter". Ninguém se machuca: quem sai do ringue perde, fica
  tonto, vê estrelas. O adversário é sempre outro competidor, com dono, nome e bordão.
- Tom proposto: subúrbio brasileiro com exagero de anime de torneio. Narrador de luta, bordões, pix, boteco, feira,
  fliperama. Piada com o protagonista, nunca com o animal.

### 4.2 Estrutura e fluxo

- **O menu inicial não é um começo.** Primeiro contato: quatro ícones e "Dinheiro (R$): 160,00". Proposta: o jogo abre
  na história (prólogo curto) e, depois dele, na granja. Os modos antigos viram lugares.
- **A Rinha cobra entrada antes de o jogador saber jogar.** A primeira luta tem de ser de graça e ensinar.
- **O Rei dos Galos é o melhor conteúdo e está fora de alcance.** Cinco chefes com galo próprio, vistos só depois de
  muito grind. Na campanha, cada um fecha um bairro.
- **Loja vende sorteio.** "Galo aleatório" sem mostrar o que vem e podendo repetir. Proposta: a loja vira o ovo (você
  vê o ovo, não o galo) e a ração; galo especial só se conquista do chefe.
- **Aviário é uma lista.** Vira o poleiro da granja.

### 4.3 Apostas: o tema bate de frente com a história

A campanha parte de alguém que perdeu tudo em aposta online. Um jogo cujo progresso depende de o jogador apostar
dinheiro contradiz a história e agrava o risco de loja (ADR 0002). Proposta registrada no ADR 0013: **o jogador nunca
aposta**. Quem aposta é a torcida, entre si; o lutador recebe cachê pela vitória e gorjeta da torcida pelo espetáculo.
O "tigrinho" aparece na história como vilão e piada recorrente, nunca como mecânica.

### 4.4 HUD da luta

- A placa "Apostas (R$) — Seu galo / Galo adv" ocupa o canto mais nobre com um número que o jogador não controla e
  não lê durante a luta. O que ele precisa ler é **quão perto cada galo está de voar** (tontura) e **quanto fôlego tem**.
- Proposta implementada: tontura % de cada galo e barra de fôlego do jogador no HUD; a torcida vira um número só
  ("Torcida R$"), pequeno.
- O cronômetro deixa de ser o centro: com tontura a luta acaba antes. Fica, menor em importância.
- Fim de luta: "K.O!" serve; faltam motivo e número (quanto ganhou e por quê) na tela de resultado.

### 4.5 Toque

- Dois verbos novos pedem um botão novo (esquiva). Golpe carregado usa o mesmo botão de ataque (segurar). O botão de
  esquiva segue o padrão do ADR 0007 (desenhado por código, em dp).
- Menus com alvo abaixo de 48 dp (#36) e botões que trocam de tela no toque (#39) seguem abertos no E9.

### 4.6 Achados da captura das telas (jogo de antes da revisão)

Capturas do jogo rodando no commit de partida, tela a tela. O que a revisão já resolveu está marcado; o resto tem dono
no plano.

| Achado | Situação |
|---|---|
| Luta sem estado legível: não dava para saber quem estava ganhando | Resolvido: tontura % dos dois e fôlego no topo |
| Painel "Apostas (R$)" domina a HUD sem explicação e o resultado não dizia de onde vinha o dinheiro | Parcial: o resultado agora detalha cachê e gorjeta; o painel da luta segue igual (E4) |
| "Ganhos" positivos no empate sem descontar a entrada | Resolvido: cachê de empate menor que a entrada, e o detalhe mostra a conta |
| Custo da entrada não aparece antes de "Batalhar" | Aberto (E4); o menu já diz o valor na descrição da Rinha |
| Resultado sem resumo, sem saldo e sem revanche (3 toques para lutar de novo) | Aberto (E4) |
| Galos pequenos perto dos torcedores; ringue ocupa pouco da tela; câmera fixa | Aberto (E3, decisão de arte do dono) |
| Sem efeito de golpe e plateia parada | Parcial: hitstop e tremida entraram; partículas e plateia dependem da esteira (E3) |
| Nada marca qual galo é o do jogador | Aberto (E3) |
| "K.O!" pequeno, sem faixa nem destaque do vencedor | Aberto (E3) |
| Relógio em caixa igual a botão, ao lado da pausa | Aberto (E3, junto da HUD desenhada) |
| Luta do Rei dos Galos sem plateia, relógio e apostas: parece outra build | Aberto: o modo é absorvido pelo último bairro da campanha (E4/E7) |
| Adversário da luta do Rei não se parece com o galo da ficha do campeão | Não verificado; conferir ao levar os campeões para a campanha (E7) |
| Menus em marrom chapado com caixas bege, sem cenário nem identidade por tela | Aberto: fundos por tela na esteira (E6 granja, E7 campanha, E8 o resto) |
| Menu: quatro modos com o mesmo peso e foco inicial fora da ação principal | Parcial: botão da campanha em destaque; a recomposição do menu fica com o E7 |
| Fichas como formulário, texto de enciclopédia, atributo sem barra nem comparação | Aberto (E4, com os ícones de atributo) |
| Lista de galos só com o sprite: três iguais ficam indistinguíveis | Aberto (E6, galo com nome) |
| Erro de texto "se sentir-se" | Resolvido |
| Rei dos Galos sem progresso, prêmio nem fala do campeão | Coberto pela tela da campanha (etapa, prêmio, dica e falas) |

## 5. O que esta revisão implementou

Ver o estado por item em [`planejamento-implementacao.md`](planejamento-implementacao.md), seção "Revisão de dezembro
de 2026". Resumo:

- **Luta:** `Lutador` único com `Controlador` humano ou IA; golpe com preparação, janela ativa e recuperação; tontura
  %; golpe carregado; esquiva; fôlego; hitstop e tremida; IA com temperamento por raça e nível de dificuldade.
- **Medição:** simulação IA contra IA sem janela, com duração, empates e vitórias por raça.
- **Economia:** cachê de vitória, gorjeta da torcida por estilo, teto e custo crescente de ração, compra sem repetir.
- **Campanha:** dados dos bairros, lutas e chefes; diálogos como dado; progresso no save; prólogo jogável.
- **Granja:** dados das estruturas e níveis; produção em tempo real com teto offline; tela da granja como base.

### 5.1 Segunda passada: a cara do jogo

Depois do primeiro playtest do dono (telas novas com cara de formulário, luta sem explicação), entrou arte da esteira e
a recomposição de todas as telas. A tabela da seção 4.6 descreve o jogo de antes; o estado depois desta passada:

- **Luta:** placa de cada lutador com retrato, tontura e fôlego por ícone; marca "VOCÊ"; efeitos de golpe, tonto, carga
  e queda; faixa de K.O.; botões de toque com glifo; primeira luta da campanha guiada por cartões. O painel de apostas
  saiu da luta.
- **Granja:** quintal com as construções tocáveis no terreno, galos andando e painel de melhoria.
- **Campanha:** mapa da cidade com marcadores e cartão da próxima luta com retrato.
- **Diálogo:** fundo do lugar e retrato de quem fala, com texto letra a letra.
- **Menus:** tela de título com a campanha como ação principal; seleção e aviário com atributos em barra, jeito de lutar
  e custo da entrada; loja em cartões; resultado com faixa, resumo, saldo e revanche.

Continua aberto: plateia reagindo, escala galo x torcedor, equilíbrio entre raças, bairros 2 a 5, vendedor da loja
refeito na esteira, e tudo o que só o dono confere jogando no celular (sensação, leitura, toque).

### 5.2 Terceira passada: playtest do dono (2026-12-22)

O dono jogou o PR #53 mesclado e devolveu 21 pontos. O que entrou no branch `playtest/correcoes-dezembro`:

- **Navegação:** "Voltar" e o fim de luta avulsa voltam para a tela de onde o jogador veio (`Global.cena_de_volta`); a
  revanche da luta de rua repete o rival; o botão principal do menu diz "Minha granja" e o da granja, "Próxima luta".
- **Luta:** só golpe tira do ringue (esquiva e andar param na borda); barra de carga e texto de acerto, esquiva e falta
  de fôlego sobre os galos; botões de toque apagam quando a ação não vale; torcida animada que reage; mestre do galo
  à beira do ringue no Rei dos Galos; estrelas de tontura com transparência.
- **Arte:** seleção sem gaiolas; ícone de força novo; vendedor sentado atrás do balcão; retrato e ícone novos para as 12
  raças (nenhuma tela cai mais no sprite do protótipo); menu inicial em camadas, com o galo animado.
- **História:** escolha do protagonista (ele ou ela), introdução com ilustrações de tela cheia, "Rever introdução" e
  "Apagar progresso" nas opções. O botão "?" do protótipo saiu.

Continua aberto: equilíbrio entre raças (#41), escala galo x torcedor (#47), bairros 2 a 5, som, e a conferência no
celular real.

## 6. O que ficou para depois

Listado por epic no plano. O que depende do dono está em "Decisões para o dono" do ADR 0013.
