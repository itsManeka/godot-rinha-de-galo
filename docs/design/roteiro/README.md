# Super Galo Fighter Alpha Zero — game design e roteiro

> Planejamento de 22/12/2026, a partir do `rascunho.txt` do dono. O rascunho é o cânone: o que está nele foi mantido e
> está marcado **[dono]** nos documentos. O resto é proposta, para cortar e reescrever.

## O que tem aqui

| Arquivo | O que é |
|---|---|
| [`rascunho.txt`](rascunho.txt) | O rascunho original do dono, intocado |
| [`01-universo.md`](01-universo.md) | Bíblia do mundo: as sete regras, lugares, elenco, o segredo da história |
| [`02-game-design.md`](02-game-design.md) | Como vira jogo: luta, Conexão, Canto, raças, ovos, granja, mapa, economia |
| [`03-roteiro.md`](03-roteiro.md) | A história completa: prólogo, 8 fases, epílogo e pós-jogo, com as falas no formato do jogo |
| [`04-galos.md`](04-galos.md) | As raças: correções de nome, famílias, temperamento, Dom, em que fase entra |
| [`05-producao.md`](05-producao.md) | Custo de arte por fase, ordem de implementação e o que muda nos epics |
| [`pesquisa/`](pesquisa/) | As três pesquisas, com fonte por afirmação |

## A história em dez linhas

1. Você perdeu tudo no tigrinho: o dinheiro, a fama e o seu Galo. Mora no Beco do Papelão.
2. Um estranho de capuz entrega um ovo: "Cuida dele direito. Dessa vez."
3. Nasce um Índio Combatente que bica a sua canela. Vocês vencem a Copa Papelão e o Rei dos Mendigos.
4. A Dona Lenora, a primeira Rainha dos Galos, põe você à prova contra o Galo Fantasma Prateado e entrega a granja.
5. Você sobe na liga (Vila Pintinho, Centrão), ganha um rival patrocinado pelo tigrinho e descobre que os Reis escondem algo.
6. No meio da história o tigrinho conta ao vivo que você já teve um Galo e o perdeu. O seu Galo vira as costas.
7. Na Estrada Velha você refaz a Conexão e descobre: Galo penhorado volta ao ovo e vai para o Cofre dos Ovos.
8. O estranho era o Maneka, que programou o aplicativo. O tigrinho tem ficha de Galo no Sindicato: pode ser desafiado por um Alpha.
9. Você vence o Desafio Alpha Zero; o rival perde o Galo dele na frente de todos; você sobe a Torre da Fortuna.
10. No cofre, o seu Galo vê a prateleira 13 vazia e lembra: **o ovo era ele**. A segunda chance era com o mesmo parceiro.

## Rascunho do dono × jogo de hoje × decisão

| Assunto | Rascunho (cânone) | Jogo hoje | Decisão |
|---|---|---|---|
| Quem entrega o ovo | Um estranho, no beco | O protagonista acha o ovo num terreno baldio | **Rascunho.** O estranho é o Maneka (revelado na fase 6) |
| Onde começa | Beco, dormindo em papelão | Quarto, volta para casa a pé | **Rascunho.** Uma ilustração nova (beco) e uma de treino; as outras quatro da abertura servem |
| Galo inicial | Índio Combatente | Rhode Island Red | **Rascunho.** Raça nova na esteira; a Rhode Island Red vira a galinha do Tião Marmita |
| Mentora | Dona Lenora, dona da granja | Dona Neide, vizinha e dona do terreno | **As duas.** Lenora é a mentora e a chefe da fase 2. A Neide (já tem retrato) vira a feirante da banca na Cidade |
| Tutorial | Luta contra outro morador de rua | Luta contra o Seu Zé do Boteco | **Rascunho.** Tião Marmita. O Seu Zé abre a fase 3 |
| Tamanho da fase | 5 adversários comuns e 1 chefe | 3 e 1 | **Rascunho.** A Vila Pintinho ganha 2 adversários; os ids já publicados não mudam |
| Primeiras fases | A Sarjeta; a Granja da Dona Lenora | Vila Pintinho é a primeira | **Rascunho.** A Vila vira a fase 3 |
| Fim de fase com derrota | Fase 2 avança ganhando ou perdendo | Derrota sempre repete | **Rascunho, como exceção marcada no dado da luta.** Vale na fase 2 e na luta com o rival (fase 4) |
| Menu inicial | Novo jogo/Continuar e Configurações | Cinco modos no menu | **Rascunho.** Os modos vão para o mapa (Cidade) e para a granja |
| Mapa | Cidade (loja, luta de rua) e Granja | Mapa só de bairros | **Rascunho**, mais os pontos das fases |
| Granja inicial | Espaço inicial + mato alto; milho, poleiro e paiol grátis no nível 1 | Terreno fixo com quatro estruturas | **Rascunho.** O mato alto vira lotes para roçar |
| Tesouros | Galos com habilidade de achar | Não existe | **Rascunho.** Dom "Faro" e a ação de ciscar |
| Ovo misterioso | Item dado pela Dona Lenora | Não existe | **Rascunho.** Choca na chocadeira velha da granja; nasce uma raça da Corte dos Penachos |
| Poder pela conexão | A conexão compatível desbloqueia poderes | Não existe | **Rascunho.** Conexão 1 a 5, Dom, Garra e Canto |
| Os cinco Reis | Não aparecem (o rascunho para na fase 2) | Wendel, Viniboy, Wilk, Maneka e Laerte, com arte pronta | **Mantidos** como chefes das fases 3 a 7. Os Galos especiais deles ganham origem: passaram por máquinas de aposta e não saíram iguais |
| Galo do chefe como prêmio | — | O chefe entrega o próprio Galo | **Muda:** o chefe entrega um ovo. Ninguém dá o parceiro |
| Quantidade de raças | 42 comuns e 4 especiais | 7 comuns e 5 especiais | **Em ondas**, por fase. Ver `04-galos.md` e `05-producao.md` |
| Lista de raças | Sebastopol, Petoloco, Barbuda do Catolé, Onogadori, cinco linhagens americanas | — | **Corrigida pela pesquisa:** Sebastopol é ganso (vira piada); Peloco; Barbuda e Caneludo do Catolé são duas; Onagadori; as cinco linhagens viram uniformes do American Game. Ficam 38 raças e 5 uniformes |
| Raposa e gambá | Listados entre os "galos especiais" | Não existem | **Adversários, não jogáveis.** Lutam na fase 2; não entram no plantel |
| Duração da luta | 1 minuto ou saída do ringue | Igual, com empate possível | **Rascunho.** O minuto não se estica; empate é decidido pela distância do centro |

## Decisões que tomei sem perguntar (para o dono cortar)

1. **O ovo é o Galo que você perdeu.** É o que amarra "segunda chance", o tigrinho e o final.
2. **Galo sem Conexão volta ao ovo.** Dá perda sem morte, explica o cofre e o Fantasma Prateado (a exceção).
3. **O tigrinho é um gato da sorte de camelô registrado como Galo.** A piada do "tem bico, tem ficha, é Galo", que
   começa com o rato do rascunho, é o que permite desafiá-lo no fim.
4. **O Maneka é o estranho e o programador do tigrinho.** O autor do jogo como o culpado arrependido, não como herói.
5. **Quatro Cantos (um por temperamento), não um por raça.** É o que torna 38 raças viáveis para um dev solo.
6. **Galo não se compra, choca-se,** e o chefe entrega ovo, não o parceiro.
7. **O protagonista continua sem fala.** Quem grita o nome do golpe é o Tião Marmita.
8. **Nome da cidade:** Canto Alto. **Nome padrão do Galo:** Treze. **Rival:** Ruan Bicudo e o Shamo Xogum.

**Cortes e trocas em coisa que já estava planejada ou aprovada:**

9. **A loja deixa de vender Galo pronto.** Vende ovo (com a silhueta à mostra), ração e itens.
10. **XP, cansaço global e liga saem** (estavam no E4). Entram Conexão, Treino e as Classes do Sindicato.
11. **Cruzamento de raças sai do escopo** (estava no E6).
12. **Raposa e gambá não são jogáveis**, embora o rascunho os liste entre os Galos especiais. O rato e o Fantasma são.
13. **O Fantasma Prateado só se ganha no pós-jogo** (luta secreta das doze relíquias): ele nunca volta ao ovo.
14. **Os modos Rei dos Galos, Luta de rua, Aviário e Loja saem do menu** e vão para o mapa e a granja.
15. **A Classe sobe pela história** (vencer o chefe), não por uma conta de fama.## Como ler junto com o resto do repositório

- Este diretório é a fonte do enredo e do desenho do jogo. Substitui `docs/design/campanha/enredo.md` (que descreve a
  campanha anterior, de cinco bairros) e amplia `docs/design/granja/design.md`.
- Os textos implementados continuam valendo mais que estes documentos quando divergirem: `dados/campanha/`.
- A ordem de implementação e o encaixe nos epics estão em [`05-producao.md`](05-producao.md) e resumidos em
  [`../../planejamento-implementacao.md`](../../planejamento-implementacao.md).
