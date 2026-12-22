# Produção — o que custa e em que ordem

> Tradução do roteiro e do game design em trabalho: o que já existe e serve, o que precisa de arte, o que precisa de
> código, e a ordem. Pensado para um dev solo com a esteira de sprites e conteúdo por dados.

## 1. O que já existe e serve

| Já existe | Uso no plano novo |
|---|---|
| Luta (tontura, fôlego, carga, esquiva, borda, leitura, torcida, mestre à beira do ringue) | Base de tudo. Entram Garra, Canto, Dom, regra do ringue e truque |
| Campanha por dados (`BairroDef`, `LutaDef`, falas, `@fundo`, prêmio, tutorial) | Vira "fase". Ganha os campos da seção 9 do game design |
| Vila Pintinho jogável (Seu Zé, Tonhão, Kelly, Wendel) | É a fase 3, com dois adversários a mais. Ids mantidos |
| Escolha do protagonista (ele ou ela) e a introdução ilustrada | Mantidas. Quatro das ilustrações servem; entram duas (beco, treino) |
| Granja (poleiro, milharal, paiol, banca, produção offline) | Base. Entram lotes de mato, ciscar, chocadeira, terreiro |
| Os cinco Reis, com retrato, folha e Galo especial | Chefes das fases 3 a 7 |
| Retratos: Dona Neide, Kelly, Seu Zé, Tonhão, Wendel, tigrinho, protagonistas | Todos reaproveitados |
| 7 raças comuns e 5 especiais com arte | 12 Galos do catálogo já prontos |
| Simulador de lutas | Fica como juiz do equilíbrio; precisa aprender Dom e Canto |

## 2. Arte por fase

**Pessoa** = retrato para a caixa de fala (e folha à beira do ringue, quando for chefe). **Fundo** = ilustração atrás
do diálogo. **Ringue** = o chão e o entorno da luta. **Mínimo** é o que a fase precisa para ser jogada; adversário
comum sem retrato usa a caixa só com o nome, que o jogo já faz.

| Fase | Pessoas (mínimo) | Pessoas (completo) | Galos novos | Fundos | Ringue |
|---|---|---|---|---|---|
| Prólogo | Estranho, Tião Marmita, Fiscal Galdino | os mesmos | Índio Combatente | beco, treino | — |
| 1 Sarjeta | Rei dos Mendigos | + 5 do beco | Leghorn, Polonesa, Galo Esquisito | (beco) | giz no asfalto |
| 2 Granja | Dona Lenora | a mesma | raposa, gambá, Fantasma (paleta), Canela-Preta | granja à noite | terreiro com mato |
| 3 Vila Pintinho | Ruan Bicudo | + Vó Zuleide, Juninho | Silkie, Frizzle, Peloco | vila (tem boteco e quintal) | o atual |
| 4 Centrão | Viniboy (tem) | + 5 do Centrão | Modern Game, Serama, Cochin, Sultan, Sussex, Old English Game | centrão | praça com plateia |
| 5 Estrada Velha | Wilk (tem) | + 5 da estrada | Jersey, Barbuda, Sumatra, Onagadori, Ayam Cemani | estrada, cemitério | encruzilhada escura |
| 6 Baixada | Maneka (tem), versão de capuz | + 5 da banda | Malaio; 5 paletas do American Game | baixada | palco |
| 7 Arena | Laerte (tem), Mascarado (variação da Lenora) | os mesmos | Orpington | arena | arena |
| 8 Torre | — | + 5 funcionários | Wyandotte, Marans; 2 paletas; o Tigrinho | torre, cofre, amanhecer | ringue virtual |

**Totais**

| | Mínimo | Completo |
|---|---|---|
| Pessoas novas | 7 (Estranho, Tião, Galdino, Rei, Lenora, Ruan, Mascarado) | 34 |
| Raças novas até o fim da história | 22 moldes de galo e 8 paletas | o mesmo |
| Criaturas fora do molde de galo | 1 molde quadrúpede (raposa, gambá, gato) e a fantasia do rato | o mesmo |
| Fundos de diálogo | 12 | 12 |
| Ringues | 7 (o da Vila já existe) | 7 |
| Raças do pós-jogo | 7 e o ganso | o mesmo |

O que mais pesa é **galo novo** (22) e **ringue** (7). Por isso a ordem abaixo entrega a história em ondas, e cada
onda só pede as raças que as suas fases usam.

## 3. Ordem de implementação

Cada marco termina jogável e publicável. Sistema e conteúdo andam juntos.

| Marco | O que entrega | Sistemas | Conteúdo e arte |
|---|---|---|---|
| **M1 — Do Zero** | Prólogo novo, tutorial, fases 1 e 2, granja entregue pela Lenora, mapa com Cidade e Granja, menu de dois botões | Fase com introdução e encerramento; encerramento de derrota; chocadeira simples e ovo como item; adversário criatura; truque do chefe (os dois primeiros); mapa; menu novo; notificação que se recusa | Onda 1 de raças; 5 pessoas mínimas; beco, granja à noite; ringues de giz e de terreiro |
| **M2 — Conexão** | O poder do vínculo jogável | Conexão 1 a 5, gosto por temperamento, Garra, os quatro Cantos, Dom de luta; resultado mostra "ele gostou"; simulador com Dom e Canto; minuto final e desempate pela trena | Animações dos quatro Cantos; recorte do Tião gritando |
| **M3 — A granja viva** | Mato alto, ciscar, tesouros, ovos na banca | Lotes; Dom de granja; ovos por família na banca; relíquias | Arte dos lotes e dos ovos por família |
| **M4 — A Liga** | Fases 3, 4 e 5; a virada do meio | Regra do ringue (torcida, escuro); Conexão rachada; luta que segue na derrota; terreiro e treino; Classes | Onda 2 e metade da 3; Centrão, estrada, cemitério; 2 ringues |
| **M5 — A Casa Cai** | Fases 6, 7 e 8, epílogo e créditos | Regras de ringue restantes; torneio com cansaço; melhor de três; Turbo; trapaças anunciadas; Despertar; desinstalar | Resto da onda 3 e onda 4; baixada, arena, torre, cofre, amanhecer; 3 ringues; banho de areia e arquibancada |
| **M6 — Pós-jogo** | Defesa do cinturão, ninhal, luta secreta, primeiro evento do Circuito Galáctico | Truque extra por chefe; álbum; eventos por dados | Onda 5 |

M1 já mostra ao jogador o jogo novo inteiro em pequeno: história, piada, chefe com truque, granja. M2 e M3 podem
trocar de ordem; M2 vem antes porque muda a luta, que é o que se joga a cada minuto.

## 4. O que muda nos epics

| Epic | Como estava | Como fica |
|---|---|---|
| **E3 — Combate e IA** | Restos da revisão de dezembro | Recebe o **M2**: Garra, Canto, Dom de luta, minuto final, desempate pela trena do Fiscal, IA que usa Canto, simulador com Dom |
| **E4 — Economia e progressão** | XP, cansaço, liga | Troca XP por **Conexão e Treino**; cansaço só no torneio; liga vira as **Classes** do Sindicato |
| **E6 — Granja e criação** | Terreiro, chocadeira, banho de areia, galo único | Recebe o **M3**: lotes de mato, ciscar, tesouros, relíquias, ovos por família. Cruzamento sai do escopo |
| **E7 — Campanha** | Bairros 2 a 5 | Vira **as oito fases**: M1, M4 e M5. É o maior epic; convém partir em três |
| **E5 — Conteúdo e eventos** | Eventos por dados | Sem mudança de desenho; ganha nome na história: **Circuito Galáctico** (M6) |
| **E8 — Áudio e acabamento** | Áudio final | Ganha a lista de sons que a história pede: avisos das regras de ringue, o grito do Canto, a voz em maiúsculas do tigrinho |
| **E9 — Publicação** | Lojas | Ganha os cuidados da seção 13 do game design: descrição como sumô de Galos mágicos, "aposta" fora dos textos, leitura das políticas |
| E10 a E12 (online, versus local) | Depois do lançamento | Sem mudança |

## 5. Riscos

| Risco | O que fazer |
|---|---|
| 22 raças novas é muita arte | As ondas. E o molde de galo é um só: raça nova é spec de proporção, cor e um traço marcante |
| Quadrúpede é molde novo na esteira | Um molde serve raposa, gambá e o Tigrinho. Se atrasar, a fase 2 pode sair com "raposa fantasiada de galo", na mesma piada do rato |
| Equilíbrio com Dom e Canto | Simulador primeiro (M2), raça depois. Meta de 40% a 60% |
| A história depende da virada da fase 4 | As pistas estão marcadas fase a fase no roteiro; escrever os dados já com elas |
| Lei de apostas em mudança | A pesquisa registrou uma medida provisória de setembro de 2026 que proíbe apostas online, ainda sem votação. O roteiro não cita lei nem data; reconferir antes de publicar |
| Lojas e o tema | Ver a seção 13 do game design |

## 6. Em aberto para o dono

Nada aqui bloqueia o M1. São escolhas de gosto que mudam texto, não estrutura.

1. O segredo (o ovo é o Galo perdido) fica? É a decisão que mais pesa na história.
2. O Maneka como o estranho e como quem programou o tigrinho.
3. Os nomes: Canto Alto, Treze, Ruan Bicudo, Xogum, Tião Marmita, Fiscal Galdino.
4. O chefe entregar ovo em vez do próprio Galo.
5. O ganso.
