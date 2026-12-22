# Super Galo Fighter Alpha Zero (origem: Rinha de Galo) — análise e projeção

Repositório: `itsManeka/godot-rinha-de-galo` (Godot 3, ~960 linhas de GDScript, um commit de outubro de 2022, feito para a #JamSecreto).

Objetivo: transformar o protótipo em um jogo completo, que mantenha o jogador fiel por bastante tempo e tenha elementos online.

---

## 1. O que o jogo é hoje

- **Luta:** um "sumô" de galos visto de cima. Quem sair do ringue perde; se os 60s acabarem, é empate.
- **Controles:** setas movem, espaço ataca. Só teclado.
- **Economia:** entrada de R$20 por rinha. A plateia aposta durante a luta e o jogador leva 25% do pote na vitória e 10% no empate.
- **Loja:** galo normal aleatório (R$200), galo especial aleatório (R$500) e ração especial (R$100, +10% em todos os atributos).
- **Aviário:** ver os galos e aplicar ração.
- **Rei dos Galos:** sequência de 5 campeões (Wendel, Viniboy, Wilk, Maneka, Laerte) com galos especiais. Prêmio de R$5.000.
- **Conteúdo:** 12 galos (7 normais, 5 especiais), cada um com tamanho, velocidade, força e resistência.
- **Exportação:** apenas HTML5.

A base é boa: tem identidade, humor e um ciclo lutar → ganhar → comprar → melhorar já fechado. Falta profundidade no combate e motivo para continuar jogando.

---

## 2. Problemas encontrados no código

### Economia
- **Vencer rápido dá prejuízo.** O pote começa em R$40 e recebe de R$2 a R$20 a cada 1,5–3,5s. Uma vitória em 5s rende cerca de R$15, menos que os R$20 de entrada. Enrolar até perto do fim paga mais, e até o empate (10% de um pote grande) pode render mais que uma vitória rápida.
- **Ração sem limite.** Cada ração dá +10% composto em tudo, sem teto. Com dinheiro suficiente qualquer galo fica imbatível.
- **Derrota sem consequência.** Perder custa só os R$20. O galo nunca se machuca nem cansa.
- **Compra aleatória pode repetir galo** que o jogador já tem.
- **Cheat codes na loja** (`macacoagiota`, `birl!` etc.) — divertidos no jam, incompatíveis com economia online.

### Combate
- **O golpe do jogador acerta a cada frame.** `Jogador.ataque()` roda em todo `_physics_process` durante os 0,5s da animação e chama `inimigo.recebeu_ataque()` repetidamente. Isso reaplica o empurrão e infla o contador de golpes que guia as apostas da plateia.
- **O inimigo não dá chance de reação.** Ele acerta 0,1s depois de encostar, sem animação de preparação, e o golpe é garantido.
- **IA sem personalidade.** Sorteia entre buscar, parar e perambular a cada 0,2–0,7s, igual para todas as raças.
- **A luta não escala.** O empurrão é sempre `força − resistência`. Não há vida, dano acumulado nem fôlego, então muitas lutas se arrastam até o empate.
- **Um botão só.** Sem esquiva, defesa ou golpe carregado, não há decisão a tomar além de posicionamento.

### Estrutura
- **Sem save.** `Dados.gd` guarda tudo em memória; fechar o jogo perde o progresso.
- **Sem áudio** nenhum.
- **`Galo` é um `Node2D`** dentro de uma cena-gerenciador, quando deveria ser dado puro (`Resource`).
- **Pasta `.import` versionada** e sem `.gitignore`.
- **Godot 3**, sem toque nem controle.

---

## 3. Mudanças para virar um jogo completo e divertido

### Combate
1. **Tontura %.** Cada golpe recebido aumenta uma porcentagem que multiplica o empurrão. A luta sempre caminha para um desfecho e fica tensa perto da borda.
2. **Mais verbos:** esquiva com invulnerabilidade curta, golpe carregado (segurar o botão) e barra de fôlego que limita o abuso de ambos.
3. **Acerto único por golpe:** hitbox na frente do galo, ativada só no frame de impacto da animação.
4. **Atributos com papel claro:** força = empurrão, resistência = quanto a tontura sobe, velocidade = movimento e recuperação, tamanho = alcance versus alvo maior.

### IA
- Preparação visível de ~0,3s antes de cada golpe, para o jogador poder esquivar.
- Estilo por raça: agressivo, contra-atacador, veloz que cansa o adversário, pesado que segura o centro.
- Dificuldade crescente por divisão, variando tempo de reação e uso de esquiva.

### Economia e apostas
- O jogador escolhe quanto apostar, com odds calculadas pela diferença de atributos.
- O pote da plateia vira bônus por estilo: combos, viradas, salvamentos na borda.
- Teto de ração por galo e custo crescente.

### Progressão
- Liga com divisões no lugar da rinha aleatória; o Rei dos Galos vira o topo dela.
- XP e nível por galo.
- Cansaço e ferimentos que pedem descanso, forçando o revezamento do plantel.
- Treinos como minijogos curtos.

### Conteúdo
- Habilidade única por galo especial (HellGalo, e-Galo, Galo-sem-cabeça, Galo 16 Bits, Galo 3D).
- Ringue próprio para cada campeão, com formato ou obstáculo diferente.

### Sensação
- Pausa de impacto (hitstop), tremida de câmera, penas voando, plateia reagindo, música e efeitos sonoros.

### Técnico
- Save em `user://`.
- `Galo` como `Resource`.
- Porte para Godot 4.
- Suporte a toque e controle.
- `.gitignore` e remoção da pasta `.import` do repositório.

---

## 4. Projeção: jogo de longa retenção com online

### Mudança de centro
O protagonista passa a ser **o galo do jogador**, não a luta. Hoje um galo é só uma raça com 4 atributos. Num jogo de longo prazo, cada galo é único: nome, genética, cicatrizes, histórico de lutas e linhagem. O apego é o que traz o jogador de volta.

### Ciclos de retenção
| Escala | O que acontece |
|---|---|
| Minutos | Sessão de 3 a 5 lutas curtas, mais treinar e alimentar |
| Dias | Torneio diário, descanso e treino em tempo real, loja rotativa |
| Semanas | Temporada com ranking, campeão novo e galo especial exclusivo |
| Meses | Criação: cruzar galos, herdar traços, montar uma linhagem lendária |

### Elementos online, em ordem de custo
1. **Ranking e desafio diário.** Mesma luta para todos, placar global. Barato e já cria rotina.
2. **PvP assíncrono.** O jogador enfrenta galos de outros jogadores controlados pela IA, e o dele defende enquanto está fora. Não exige gente online ao mesmo tempo.
3. **Apostas sociais.** A "luta do dia" entre galos de jogadores reais, com todos apostando moeda do jogo. É o diferencial do tema.
4. **Granjas (clãs) e mercado.** Metas semanais em grupo, cruzamento com galo de amigo, troca.
5. **PvP em tempo real.** Só entre amigos e por último. Um jogo de empurrão físico exige netcode difícil, e fila vazia mata jogo indie.

### O que muda no jogo atual por causa do online
- Galo vira dado único com ID, genes, nível e histórico.
- A IA vira "temperamento" treinável, porque é ela que representa o jogador no PvP assíncrono.
- Dinheiro e resultados passam a ser validados no servidor. Cheat codes e ração infinita saem.
- Controles de toque e sessões curtas, já que esse formato vive no celular.
- Backend: Firebase cobre conta, save na nuvem, ranking e funções de validação.

### Riscos
- **Compromisso contínuo.** Jogo online vive de temporada nova. Cada temporada deve ser só dados (um campeão, um galo, um ringue), ou a manutenção consome o desenvolvedor.
- **Aposta com moeda comprável** pode ser enquadrada como jogo de azar. A moeda de aposta deve ser só ganha jogando, sem saque.
- **Tema.** Rinha é ilegal no Brasil e as lojas de aplicativos podem barrar. Assumir a fantasia absurda que os galos especiais já têm reduz o risco, mas as políticas precisam ser checadas antes de investir.
- **Trapaça.** É o custo escondido de qualquer economia online.

---

## 5. Fases

1. **Núcleo offline.** Combate divertido, IA com estilos, economia corrigida, save e liga. Publicar no itch e medir se as pessoas voltam.
2. **Conta e rotina.** Login, save na nuvem, ranking e desafio diário.
3. **Competição.** PvP assíncrono, temporadas e apostas sociais.
4. **Comunidade.** Granjas, criação com mercado e partidas em tempo real entre amigos.

A fase 1 decide tudo. Se a luta não fizer o jogador voltar no dia seguinte sem online, o online não vai consertar isso.
