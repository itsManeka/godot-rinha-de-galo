# Jogos semelhantes ao Super Galo Fighter Alpha Zero

Pesquisa feita em 22/12/2026, partindo das mecânicas já implementadas (ring out, percentual de tontura, luta de até 60 s, criação de galos, Granja e campanha por bairros).

**Como ler as fontes.** A maior parte das afirmações vem de trechos devolvidos pela busca, não da leitura integral das páginas. Várias fontes são wikis de fãs ou guias de terceiros. Algumas páginas recusaram a leitura direta (wiki da Fandom, StrategyWiki, LegendCup). O que não foi possível sustentar está marcado como **não confirmado**. Não encontrei palestra da GDC nem postmortem de desenvolvedor sobre os temas pesquisados. Itens marcados como "proposta" são sugestões de design, a validar em playtest.

---

## Parte 1. Fichas dos jogos

### A. Ring out, percentual de dano e sumô

**1. Super Smash Bros.** Luta de plataforma em que o dano acumulado aumenta o arremesso.
- Mecânica: da era Melee em diante, o knockback é, em resumo, `((((p/10 + p·d/20) · 200/(peso+100) · 1,4) + 18) · crescimento + base) · modificadores`, onde `p` é o percentual do alvo e `d` o dano do golpe ([SmashWiki, Knockback](https://www.ssbwiki.com/Knockback)). Há a "rage": quem está com percentual alto arremessa um pouco mais longe; no Ultimate o bônus máximo é de 10% ([mesma fonte](https://www.ssbwiki.com/Knockback)).
- Copiar: a fórmula separada em **base** (bicada leve quase não cresce) e **crescimento** (golpe carregado cresce muito), com o peso do galo no denominador. Uma "rage" discreta ("galo invocado") ajuda a virada.
- Não copiar: a quantidade de modificadores; o jogador de celular não vai perceber.

**2. Rivals of Aether.** Platform fighter indie sem escudo.
- Mecânica: não há escudo nem bloqueio tradicionais ([wiki GBL](https://wiki.gbl.gg/w/Rivals_of_Aether/System)); o arremesso vem de knockback base, escala e percentual do alvo, resultando em uma velocidade inicial ([Rivals Academy](https://rivals-academy.pages.dev/library/glossary)).
- Copiar: a defesa ativa. A sua esquiva já cumpre esse papel; vale premiar a esquiva no tempo certo.
- Não copiar: a exigência técnica de jogo competitivo.

**3. Brawlhalla.** Platform fighter gratuito com vidas.
- Mecânica: 3 vidas e 8 minutos por padrão; no fim do tempo vence quem tem mais vidas; empatados vão para morte súbita com dano alto e uma vida ([wiki](https://brawlhalla.wiki.gg/wiki/Stock)).
- Copiar: **morte súbita com tontura alta** quando o tempo acaba empatado ou quase empatado.
- Não copiar: partidas longas; 8 minutos não cabem no seu formato.

**4. Gang Beasts.** Pancadaria com física em arenas perigosas.
- Mecânica: agarrar e arremessar para fora é a forma mais comum de eliminar, e o contra-agarrão inverte a situação; quem é nocauteado se levanta depois de alguns segundos ([Giant Bomb](https://giantbomb.com/wiki/Games/Gang_Beasts), [TheGamer](https://www.thegamer.com/gang-beasts-best-tips-beginners/)).
- Copiar: a comédia do "quase caiu" na borda (galo se equilibrando, batendo asa).
- Não copiar: controle deliberadamente desajeitado.

**5. Party Animals.** Variação mais polida do mesmo gênero.
- Mecânica: em modos de ring out, quem sai ainda consegue influenciar a partida ([PC Gamer](https://www.pcgamer.com/its-no-gang-beasts-killer-but-party-animals-has-made-me-fall-in-love-with-physics-based-mayhem-all-over-again)). Medidor de fôlego: **não confirmado**.
- Copiar: a plateia da rinha podendo atirar objetos (proposta derivada).
- Não copiar: o caos de muitos corpos; o seu formato é 1x1.

**6. Sumo (Table 9 Studio) e Circle of Sumo.** Jogos de empurrar para fora da arena.
- Mecânica: *Sumo* (2024) é um party game de até quatro jogadores com habilidades especiais e perigos de arena, com 72% de 70 análises positivas ([Steam](https://store.steampowered.com/app/858960/Sumo/)). *Circle of Sumo* usa esquiva, corrida e contra-ataque, e tem nota de usuários 5,4 com queixas de desempenho ([Metacritic](https://www.metacritic.com/game/circle-of-sumo/user-reviews/)). Um jogo de sumô resenhado pela GameSpot combina vida e energia mental, com vitória por empurrar ou arremessar ([GameSpot](https://www.gamespot.com/reviews/sumo-wrestling-review/1900-6100296/)).
- Copiar: perigos de arena como variação por bairro (chão molhado, bueiro, ventilador de feira).
- Não copiar: perigos aleatórios que decidem a luta sozinhos.
- Sumô mobile 1x1 de referência: **não encontrado** na busca.

**7. Beyblade X: Xone.** Duelo de piões com várias formas de vencer.
- Mecânica: 1 ponto se o rival para de girar, 2 se estoura, 3 em nocaute durante a fase X; vence quem chega à pontuação combinada ([Siliconera](https://www.siliconera.com/review-beyblade-x-xone-isnt-revolutionary/)).
- Copiar: **finais com valores diferentes**. Ring out pode render mais fama e gorjeta que vitória no tempo.
- Não copiar: a repetição criticada na mesma análise.

**8. Custom Robo e Medabots.** Arenas em que a montagem do lutador decide a luta.
- Mecânica: em *Custom Robo Arena* o objetivo é zerar 1000 pontos de energia do rival ([Wikipedia](https://en.wikipedia.com/wiki/Custom_Robo_Arena)). Em *Medabots*, vence quem destrói a cabeça do rival ou causa mais dano até o tempo acabar, em equipes de até três robôs ([wiki](https://breezewiki.discard.no/medabots/wiki/Robattle)). Medidor de queda do Custom Robo e Medaforce: **não confirmados**.
- Copiar: a preparação antes da luta (um "item de poleiro" ou habilidade escolhida).
- Não copiar: dezenas de peças combináveis.

**9. Brawl Stars (Duelos e Showdown).** Arena mobile de partidas curtíssimas.
- Mecânica: Showdown costuma terminar em menos de dois minutos, com uma zona de perigo que fecha ([Red Bull](https://www.redbull.com/au-en/competitive-analysis-brawl-stars)). Duelos é uma série curta, mas as fontes divergem sobre o formato exato ([The Click](https://www.theclick.gg/brawl-stars-duels/)).
- Copiar: **arena que encolhe** nos últimos 15 s (proposta: o ringue diminui e força o desfecho).
- Não copiar: progressão presa a caixas e moedas.

**10. Clash Royale.** Duelo mobile com relógio curto.
- Mecânica: partida de até três minutos, com prorrogação em caso de empate ([Giant Bomb](https://www.giantbomb.com/wd/3030-52342/)); a duração atual da prorrogação é **não confirmada** (fontes divergem).
- Copiar: o trecho final anunciado e mais intenso.
- Não copiar: monetização e escada competitiva.

### B. Criação de monstros e luta

**11. Monster Rancher 1 e 2 (a referência mais próxima).** Criação em fazenda, agenda semanal e torneios.
- Mecânica: a cada semana escolhe-se trabalhar (sobe atributos e rende dinheiro, cansa), treinar (custa dinheiro, dura um mês, sobe muito um atributo, pode ensinar técnica), lutar ou descansar; cansaço alto causa doença e até morte ([manual oficial Koei Tecmo](https://www.koeitecmoamerica.com/manual/mrdx/mr1/en/2200.html)). Lealdade vai de 0 a 100: baixa aumenta confusão em torneio, alta aumenta o empenho ([mesmo manual](https://www.koeitecmoamerica.com/manual/mrdx/mr1/en/2200.html)). O estilo de criação vai de mimado a cruel: o suave prolonga a vida e falha mais, o duro rende mais e encurta a vida ([mesmo manual](https://www.koeitecmoamerica.com/manual/mrdx/mr1/en/2200.html)). Há seis graus oficiais (E, D, C, B, A, S), torneios oficiais em março, junho, setembro e dezembro, e vencer promove de grau ([guia MGW](https://www.magicgameworld.com/monster-rancher-1-2-dx-tournaments-guide/)). No MR2, a lealdade é a média de "mimo" e "medo" (0 a 100 cada), segundo FAQ da comunidade ([LegendCup](https://legendcup.com/MRM/discus/messages/10/12635306a.php)). Um guia da comunidade diz que cada expedição tira ao menos 7 semanas de vida e cada torneio ao menos 4 ([guia Steam](https://steamcommunity.com/sharedfiles/filedetails/?id=2969204536)).
- Copiar: agenda curta com escolha clara, eixo mimo x rigor, graus de torneio, lealdade visível.
- Não copiar: morte permanente, envelhecimento que apaga o galo favorito e fórmulas ocultas que obrigam a ler guia.

**12. Digimon World (PS1).** Cuidar de um parceiro que evolui e tem ciclo de vida.
- Mecânica: cada evolução tem quatro grupos de requisito (atributos, peso, erros de cuidado, bônus) e basta cumprir três; o contador de erros zera a cada evolução; exemplos de erro são sujar o chão e pular o sono ([FAQ](https://www.video-games-museum.com/en/faqs/Playstation/26217-Digimon-World.pdf)).
- Copiar: **"cumpra 3 de 4"** para destravar um poder, que perdoa e permite caminhos diferentes.
- Não copiar: cuidado obrigatório em tempo apertado (cocô, sono) e vida útil.

**13. Pokémon.** Amizade numérica e ginásios.
- Mecânica: amizade de 0 a 255, com valor inicial por espécie; a partir da geração VII passou a ter efeitos em batalha que antes eram do "afeto" ([Bulbapedia](https://bulbapedia.bulbagarden.net/wiki/Friendship)). Um resumo da geração V dá +5 por nível até 99, +4 até 199 e +3 até 255, ou seja, ganho decrescente ([PokéBase](https://pokemondb.net/pokebase/366933/what-are-all-the-ways-you-can-raise-lower-pokemons-friendship)).
- Copiar: ganho decrescente e ginásios com tema legível.
- Não copiar: números invisíveis.

**14. Temtem.** Colecionador com dojos e cruzamento limitado.
- Mecânica: 8 dojos, com líderes de foco definido e revanches mais difíceis depois da história ([wiki](https://temtem.fandom.com/wiki/Dojo)). Cada Temtem tem fertilidade de 0 a 8, que cai 1 por cruzamento ([Windows Central](https://windowscentral.com/how-breed-temtem)).
- Copiar: **limite de cruzamentos por galo** e revanche de chefe mais forte.
- Não copiar: a estrutura de MMO.

**15. Cassette Beasts.** RPG de criaturas com fusão.
- Mecânica: quaisquer duas das 120 formas podem ser fundidas, com sprites gerados para a combinação ([site oficial](https://cassettebeasts.com/?p=13)).
- Copiar: variação barata de arte (partes intercambiáveis: crista, cauda, paleta) para chegar a 40+ raças.
- Não copiar: a fusão completa, cara demais para um dev solo em pixel art.

**16. Monster Sanctuary e Coromon.** Colecionadores indie.
- Mecânica: *Monster Sanctuary* tem 111 monstros, cada um com habilidade própria e árvore de habilidades ([Steam](https://store.steampowered.com/app/814370)). *Coromon* tem "potencial" de 1 a 21: comum (1 a 16), potente (17 a 20) e perfeito (21) ([wiki](https://coromon.wiki.gg/wiki/Potentiflator), [Gamepur](https://www.gamepur.com/guides/what-are-potent-and-perfect-coromon-in-coromon)).
- Copiar: uma habilidade de assinatura por raça.
- Não copiar: a caça ao perfeito (fontes citam chance de 1 em 3194), que vira grind.

**17. Dragon Quest Monsters: The Dark Prince.** Síntese de monstros.
- Mecânica: mais de 500 monstros (um guia lista 526), síntese a partir do nível 10, com combinações especiais que geram resultados de grau superior ([Game8](https://game8.co/games/DQM-Dark-Prince/archives/436472), [Shacknews](https://shacknews.com/article/138088/5-synthesis-tips-to-become-a-better-monster-wrangler-dragon-quest-monsters-the-dark-prince?amphtml=1)).
- Copiar: **receitas especiais** de ovo (dois galos específicos geram um raro).
- Não copiar: descartar os pais, que quebra o vínculo.

**18. Yo-kai Watch.** Recrutamento por comida e sorte.
- Mecânica: o recrutamento é sorteado após a luta; comida favorita aumenta a chance e até comida ruim ajuda mais que nada ([Destructoid](https://destructoid.com/?p=175017)).
- Copiar: preferência de comida por raça, que dá uso ao milho e a variações dele.
- Não copiar: recompensa principal dependente de sorte. Para o galo de chefe, mantenha a entrega garantida.

**19. Ooblets.** Fazenda, comédia e batalhas de dança.
- Mecânica: em vez de luta há disputa de dança com cartas, em turnos, até uma meta de pontos; vencer rende semente para plantar e obter a criatura ([Gamepur](https://www.gamepur.com/guides/how-dance-battles-work-in-ooblets), [análise](https://godisageek.com/reviews/ooblets-review/)).
- Copiar: o tom e a ideia de que vencer gera algo que se cultiva na base (ovo do rival).
- Não copiar: economia cara, criticada na análise.

**20. Palworld (base).** Criaturas trabalham na base.
- Mecânica: cada Pal tem aptidões de trabalho (um resumo lista 12 tipos) ([wiki](https://palworld.wiki.gg/wiki/Work_suitability)); sanidade baixa faz o Pal render menos, parar ou adoecer, e comida e fontes termais recuperam ([Windows Central](https://www.windowscentral.com/gaming/palworld-how-to-increase-sanity-and-stop-pals-from-slacking-off)). Produção offline: **não confirmada**.
- Copiar: cada raça com **uma aptidão** de Granja (ciscar tesouro, chocar, vigiar o paiol).
- Não copiar: microgestão de fome e sanidade.

### C. Criação e fazenda ligadas a arena

**21. Chao Garden (Sonic Adventure 2).** Criação que alimenta corridas e caratê.
- Mecânica: atributos Swim, Fly, Run, Power e Stamina, cada um com grau de E a S, mais um eixo moral ([Chao Island](https://chao-island.com/wiki/Stats_(SA2DC))). No Chao Karate, atributos viram esquiva, velocidade de ataque, força e vida ([Sonic Retro](https://info.sonicretro.org/Chao_Karate), trecho pouco legível). Aprender a correr exige faixas de atributo, visíveis na animação ([Chao Island](https://chao-island.com/wiki/Stats_(SA2DC))).
- Copiar: **evolução visível no corpo e no jeito de andar** e grau por atributo (talento) separado do nível.
- Não copiar: treino por coleta repetitiva fora do jogo principal.

**22. Chocobos (Final Fantasy VII).** Criação, corrida e cruzamento.
- Mecânica: cruzamento com nozes, corridas para subir de classe (um guia recomenda 4 vitórias nos pais) e cerca de 8 a 10 horas e 300 mil gil até o chocobo dourado; os guias divergem nos detalhes ([guia speedrun](https://www.speedrun.com/ff7/guide/9eglc), [Jegged](https://jegged.com/Games/Final-Fantasy-VII/Side-Quests/Chocobo-Racing-and-Breeding.html)).
- Copiar: um "galo lendário" como meta de longo prazo.
- Não copiar: receita opaca que exige guia externo.

**23. Punch Club.** Treino, luta e comédia.
- Mecânica: atributos decaem a cada dia; é a principal queixa das análises, por inflar o jogo ([Nintendo Life](https://www.nintendolife.com/reviews/3ds-eshop/punch_club), [Nintendo World Report](http://www.nintendoworldreport.com/review/47293/punch-club-switch-review)). A versão de PC ganhou um modo fácil sem decaimento. O humor com referências é elogiado.
- Copiar: o humor de referências.
- Não copiar: **decaimento de atributos**, nunca.

**24. Stardew Valley (galinhas).** Afeto que melhora a produção.
- Mecânica: amizade de 0 a 1000, mostrada como 5 corações; influencia a chance de produto melhor ([wiki](https://stardewvalleywiki.com/Chickens)).
- Copiar: coração por galo, que melhora a produção na Granja.
- Não copiar: obrigação diária de carinho um por um quando houver 40 galos.

**25. Hades.** Hub que cresce e presentes que destravam poder.
- Mecânica: dar Néctar a um personagem rende uma lembrança equipável; a relação aparece em corações ([RPG Site](https://www.rpgsite.net/feature/10266-hades-nectar-guide-who-to-gift-nectar-to-for-keepsakes)). Reformas são compradas com o empreiteiro da casa ([Prima Games](https://primagames.com/gaming/hades-guide-house-of-hades-house-contractor-upgrades/2)).
- Copiar: o primeiro marco de afeto entrega **um item ou poder equipável**; a derrota também avança alguma coisa.
- Não copiar: volume de diálogo.

### D. Campanha de luta para um jogador

**26. Punch-Out!! (Wii).** Chefes com padrões legíveis.
- Mecânica: o jogador lê os sinais do rival para esquivar; golpe no momento certo (provocação, riso) rende estrela, até três, perdidas ao apanhar; o contador de "corações" deixa Little Mac incapaz de atacar quando zera; há três rounds, e três quedas num round dão TKO. Depois do título, a Defesa do Título traz os mesmos rivais com truques novos ([Wikipedia](https://en.wikipedia.org/wiki/Punch-Out!!_(2009_video_game))). Os devs ligam o novo estilo à regra de atordoar o rival que erra ([Kotaku](https://kotaku.com/punch-out-devs-talk-graphics-difficulty-nixed-princes-5320198)).
- Copiar: **um tell por chefe**, janela de punição depois do erro, e "defesa do título" como pós-jogo barato.
- Não copiar: padrão totalmente fixo, que vira decoreba depois de aprendido.

**27. Shadow Fight 2.** Atos com capangas e chefe.
- Mecânica: sete atos, cada um girando em torno de um demônio ([Wikipedia](https://en.wikipedia.org/wiki/Shadow_Fight_2)). O primeiro chefe, Lynx, só é desafiado depois de vencer seus **cinco guarda-costas** ([wiki](https://shadowfight.fandom.com/wiki/Lynx_(SF2))). O Ato I tem torneio, história, sobrevivência e duelo ([wiki](https://shadowfight.fandom.com/wiki/Act_I:_Hero_Reborn)); a sobrevivência abre após 7 etapas de torneio e vai até 10 inimigos; desafios abrem depois de 6 etapas e usam regras e armas sorteadas (trechos de wiki; o número exato varia entre fontes). O torneio teria 24 etapas por ato (**não confirmado**, inferido de um trecho que compara um torneio de 8 com "os 24 usuais"). Lutas em melhor de três e energia de cinco lutas por recarga ([Wikipedia](https://en.wikipedia.org/wiki/Shadow_Fight_2)).
- Como funciona na prática: a história é uma fila curta (guarda-costas, depois chefe) e os modos laterais são a fonte de moeda para chegar forte nela.
- Copiar: **5 adversários + chefe** como espinha, com modos laterais opcionais por bairro (torneio, sobrevivência, desafio com regra maluca).
- Não copiar: **energia** e a dificuldade que empurra para compra ou grind.

**28. Smash Ultimate, World of Light.** Campanha de centenas de lutas com modificadores.
- Mecânica: mapa enorme, cerca de 30 a 40 horas, quase só lutas; a repetição é a queixa principal ([WhatCulture](https://whatculture.com/gaming/super-smash-bros-ultimate-review-5-ups-3-downs?page=4)).
- Copiar: lutas com modificador (vento, chão liso, rival gigante).
- Não copiar: volume sem variedade.

**29. Windjammers 2 e Lethal League Blaze.** Duelos arcade de regras simples.
- Mecânica: no *Windjammers 2*, o set vai a 15 pontos ou tempo, e a partida é de quem vence dois; a zona do gol vale 3 ou 5 e o chão 2; não há modo história de fato, só arcade com chefe no fim ([Shacknews](https://www.shacknews.com/article/128412/windjammers-2-review-big-swingin-discs), [ProGameGuides](https://progameguides.com/?p=229418)). No *Lethal League Blaze*, a bola acelera a cada rebatida; o modo história dura uma a duas horas e dividiu a crítica ([GamingTrend](https://gamingtrend.com/reviews/brutal-baseball-lethal-league-blaze-review/), [TrustedReviews](https://trustedreviews.com/reviews/lethal-league-blaze)).
- Copiar: escalada dentro da própria luta.
- Não copiar: campanha de um jogador tratada como apêndice.

**30. Pocket Fighter (Super Gem Fighter Mini Mix).** Luta cômica com gemas.
- Mecânica: golpes derrubam gemas que sobem o nível do especial correspondente; o rival também pode pegá-las ([Wikipedia](https://en.wikipedia.org/wiki/Super_Gem_Fighter_Mini_Mix)).
- Copiar: **milho ou bugiganga que cai no ringue** quando alguém apanha, disputado pelos dois.
- Não copiar: acumular três trilhas de nível em tela pequena.

**31. Pocket Bravery.** Luta 2D brasileira em pixel art (Statera Studio).
- Mecânica e posicionamento: totalmente localizada em português, com narrador nos menus como recurso de acessibilidade ([Xbox Wire](https://news.xbox.com/pt-br/2025/04/14/pocket-bravery-aposta-na-acessibilidade-para-tornar-os-jogos-de-lutas-melhores-e-mais-inclusivos/)). Estrutura do modo história: **não confirmada**.
- Copiar: identidade brasileira assumida e acessibilidade.
- Não copiar: complexidade de comandos de fighting game clássico.

### E. Jogos de galo: concorrência direta

**32. Cock Fight Simulator (Steam).** 3D em terceira pessoa, PvP 1x1, acesso antecipado desde 29/11/2024, 81% de 80 análises positivas, gratuito no acesso antecipado, com armas como espadas e rifles, feito por quatro universitários; a própria página avisa que a última atualização tem mais de dois anos ([Steam](https://store.steampowered.com/app/3330460/Cock_Fight_Simulator/)).

**33. Jogos de "rooster fight" no Google Play.** Há vários, muitos com texto genérico: [Rooster Fight: Battle Arena](https://play.google.com/store/apps/details?id=com.tecknack.rooster.fightinggames) (criar, treinar e competir), [Village Rooster Fight](https://play.google.com/store/apps/details?id=com.Teckanck.VillagecockFight&hl=en_US), [Street Rooster Fight Kung Fu](https://play.google.com/store/apps/details?id=com.DefaultCompany.StreetRoosterFightKungFu&hl=en_US) (offline) e [Farm Rooster Fighting Chicks](https://play.google.com/store/apps/details?id=com.farm.rooster.fighting.angry.chicks.ring.fighter&hl=en_US) (ringue em torneio). Downloads e notas: **não confirmados**.
- Leitura: o tema não é bloqueado por si só, mas o nicho parece raso. Comédia, pixel art, Granja e sumô são diferenciais. Jogo brasileiro de galo equivalente: **não encontrado** (a busca foi limitada).
- Vale saber: existe o anime *Rooster Fighter* (2026), classificado 16+ no [Prime Video](https://www.primevideo.com/detail/0R9X1CNJ6GD85IZRDTBGMTA0CO/). O nome "Super Galo Fighter" não é igual, mas confira marca antes de publicar.

**34. Far Cry 6 (minijogo de rinha).** Luta de galos no estilo Mortal Kombat, sem sangue nem morte, opcional e com conquista associada; a PETA Latino pediu a remoção no dia do lançamento, em 07/10/2021 ([VGC](https://videogameschronicle.com/news/animal-rights-group-urges-removal-of-far-cry-6s-cockfighting-mini-game), [PETA](https://www.peta.org/media/news-releases/peta-latino-statement-cockfighting-in-far-cry-6/)).
- Lição: tirar sangue e morte não evita crítica quando a cena imita a rinha real (aposta, esporas, galpão).

---

## Parte 2. Sínteses

### Como jogos de criação com luta curta amarram base e torneio

O ciclo comum é **cuidar → treinar → lutar → recompensa → base**, com um gargalo que obriga a escolher:

| Jogo | Gargalo | O que a luta devolve à base |
|---|---|---|
| Monster Rancher | semana do calendário, cansaço, vida útil | grau, dinheiro, acesso a torneios |
| Digimon World | tempo, cuidado, vida útil | caminho de evolução |
| Chao Garden | itens de treino | prêmios de corrida e caratê |
| Ooblets | ações por turno, dinheiro | sementes de novas criaturas |
| Shadow Fight 2 | energia | moedas para equipamento |
| Hades | tentativa (run) | recursos para reformar o hub |

(Fontes nas fichas; a linha do Chao Garden resume a relação geral e os prêmios específicos são **não confirmados**.)

Para o Super Galo (proposta): o gargalo deve ser **o galo descansado**, não energia paga. Quem lutou fica "de ressaca" por um tempo curto e pode trabalhar na Granja nesse intervalo. Isso usa o elenco de 40+ raças, sem impedir ninguém de jogar com outro galo. Cada vitória deve devolver algo que muda a Granja (ovo, peça de estrutura, semente de milho especial), não só dinheiro.

### Vínculo e afeto como mecânica

| Modelo | Como se calcula | Efeito |
|---|---|---|
| Pokémon | 0 a 255, ganho menor quanto mais alto | efeitos em batalha desde a geração VII |
| Monster Rancher | lealdade 0 a 100 (no MR2, média de mimo e medo) | confusão em torneio se baixa, empenho se alta |
| Monster Rancher (estresse) | no MR1, guia da comunidade dá índice = estresse/10 + cansaço/20, truncados, ligado à perda de vida ([LegendCup](https://legendcup.com/raisingmethodsmr1.php), atribuição pelo trecho da busca) | encurta a vida |
| Stardew | 0 a 1000, 5 corações | qualidade do ovo |
| Hades | corações por presente | lembrança equipável |
| Palworld | sanidade | rendimento no trabalho |

Proposta: **um medidor único, 0 a 5 corações, que só sobe**. Sobe ao lutar junto (vencendo ou perdendo), ao dar a comida favorita (limite diário baixo) e em marcos (ring out, virada). Marcos: 1 coração, apelido e pose; 2, bônus de trabalho na Granja; 3, poder ativo ou passivo da raça; 4, faro de tesouro melhor; 5, visual especial. Perder afeto por ausência pune quem passou uma semana fora e não combina com o tom do jogo.

### Progressão do monstro

- **Nível e XP:** simples e legível, mas apaga a diferença entre raças se o nível dominar.
- **Treino de atributos:** dá escolha (Monster Rancher, Chao). Risco: grind.
- **Vida útil e decaimento:** criam drama, mas são a fonte das maiores frustrações; o decaimento do Punch Club é criticado de forma consistente.
- **Habilidades passivas:** uma de assinatura por raça (Monster Sanctuary tem habilidade própria por monstro).
- **Evolução:** requisitos flexíveis como o "3 de 4" do Digimon World.
- **Cruzamento e ovo:** fertilidade limitada (Temtem), receitas especiais (DQM), potencial sorteado (Coromon, com risco de grind).

Proposta: nível baixo e com teto (por exemplo, 10), treino que redistribui poucos pontos entre os quatro atributos, temperamento fixo por raça, uma passiva por raça e **ovo misterioso** com silhueta e dicas visíveis, chocando em tempo real na Granja. O ovo nunca deve ser comprado com dinheiro real.

Para 40+ raças com um dev só (proposta): organizar como matriz de **4 temperamentos × famílias de corpo**, com poucas variações mecânicas por combinação. Cada raça nova ganha uma passiva, paleta e peças (crista, cauda, esporão de desenho animado). Lançar em ondas; 12 raças bem distintas valem mais que 40 parecidas.

### Estrutura de campanha e chefes

- **Punch-Out:** o chefe ensina por sinal visual, janela de punição e repetição; a revanche muda o truque.
- **Shadow Fight 2:** cinco capangas antes do chefe, com modos laterais para juntar recursos.
- **Temtem e Pokémon:** o líder tem tema; a revanche pós-história reaproveita conteúdo.

Modelo proposto por bairro:
1. Lutas 1 e 2: apresentam a mecânica do chefe em versão fraca (ex.: investida com aviso longo).
2. Lutas 3 e 4: a mesma mecânica combinada com um temperamento diferente.
3. Luta 5: "capitão" do chefe, com aviso mais curto.
4. Chefe: usa a mecânica completa e uma variação na segunda metade dos 60 s.
5. Depois: galo do chefe entregue, e revanche opcional com truque novo.

Exemplos de lição por bairro (proposta): esquivar da investida; não carregar golpe perto da borda; punir o contra-atacador só depois do blefe; administrar o fôlego contra o pesado; lidar com ringue que encolhe.

### Retenção sem predatório

- Offline com teto é comum em jogos idle; um tutorial cita teto de 8 h que cresce com melhorias, e observa que o **armazém cheio** costuma limitar antes do relógio ([DEV](https://dev.to/hssolution/idle-game-offline-progress-the-cap-that-actually-matters-24d0)). O seu teto de 8 h se encaixa. O Paiol pode ampliar a capacidade.
- Um artigo sobre Roblox recomenda ganho offline abaixo do ganho jogando e critica login diário punitivo ([RoWatcher](https://rowatcher.com/news/the-afk-revolution-how-idle-mechanics-conquered-roblox)); é fonte de baixa autoridade.
- **Desafio do dia** como o Daily Climb do *Slay the Spire*: poucos modificadores fixos, iguais para todos ([Kotaku](https://kotaku.com/slay-the-spires-daily-challenges-keep-getting-better-1823780588)). Funciona offline usando a data como semente (proposta).
- Proposta: encomendas da Cidade que **acumulam até 3**, sem sequência de dias, sem energia, sem gacha, sem contagem regressiva para assustar. Eventos de calendário brasileiro (festa junina, carnaval) que voltam todo ano.

### Riscos de loja para o tema

**Violência contra animais**
- Apple 1.1.2: veta retratos **realistas** de pessoas ou animais sendo mortos, mutilados, torturados ou abusados, e conteúdo que incentive violência ([App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/)).
- Google Play: lista como violação representações **gráficas** de violência realista contra pessoas ou animais ([Inappropriate Content](https://support.google.com/googleplay/android-developer/answer/9878810?hl=en)). Violência fictícia em jogos costuma ser permitida, segundo resumo da política ([Developer Program Policy](https://support.google.com/googleplay/android-developer/answer/16933379?hl=en)).
- Não encontrei caso de jogo de galo removido das lojas. Isso não é garantia; há vários publicados.
- PEGI trata violência não gráfica contra animais como um dos descritores possíveis em PEGI 12 ([ajuda do Google Play](https://support.google.com/googleplay/answer/6209544?hl=en), trecho resumido). Critério atual do PEGI e da ClassInd para animais: **não confirmado**.

**Apostas**
- Google Play: a página de apostas traz a frase "App must not provide simulated gambling content (for example, social casino apps...)" entre os requisitos para exibir anúncios de aposta, e lista como violação o cassino simulado que leva a cassino real ([Real-Money Gambling](https://support.google.com/googleplay/android-developer/answer/9877032?hl=en)). Um resumo da busca apresenta isso como proibição geral; pela leitura da página, **não confirmei** esse alcance. Ler o texto oficial antes de publicar.
- Apps no programa para famílias não podem ter aposta real nem simulada ([política](https://support.google.com/googleplay/android-developer/answer/17190352?hl=en)).
- PEGI: aposta simulada levava automaticamente a 18; o PEGI revisou os critérios para envios a partir de junho de 2026, e itens aleatórios pagos partem de 16 ([Lewis Silkin](https://www.lewissilkin.com/insights/2026/03/18/pegi-announces-major-update-to-age-rating-criteria-what-games-businesses-need-to-102mn9y), [Game Developer](https://gamedeveloper.com/business/gambling-in-your-game-will-now-automatically-land-it-a-pegi-18-rating)). Os níveis novos para aposta: **não confirmados**.
- Brasil: a Lei 15.211/2025 (ECA Digital) veda caixas de recompensa em jogos de acesso provável por menores, com vigência em março de 2026 ([Hardware.com.br](https://www.hardware.com.br/noticias/brasil-proibe-loot-boxes-menores/), [TechTudo](https://www.techtudo.com.br/guia/2026/03/eca-digital-entenda-como-a-lei-felca-pode-afetar-os-games-no-brasil-edjogos.ghtml)). O alcance sobre sorteios sem dinheiro real é **não confirmado**.

**Contexto legal brasileiro.** Rinha real é crime de maus-tratos (Lei 9.605/98, art. 32), e o STF validou norma estadual que multa envolvidos ([STF](https://noticias.stf.jus.br/?p=94292)). Não achei fonte que trate um jogo de ficção como ilícito. O risco é de imagem.

**Medidas práticas (proposta):** sem sangue, morte, ferimento ou espora de metal; galo derrotado fica tonto, com estrelinhas, e volta para casa; chamar de "disputa" ou "sumô de galo" na ficha da loja em vez de "rinha" e "cockfight"; público sem maços de dinheiro; a gorjeta deve parecer chapéu de artista de rua; o "tigrinho" nunca aparece como caça-níquel jogável ou animado girando; não entrar no programa infantil; responder os questionários de classificação com cuidado. O próprio nome "Rinha" é o ponto de maior atrito e vale reavaliar na vitrine.

---

## Parte 3. 15 recomendações

Todos os números abaixo são pontos de partida propostos.

1. **Fórmula de empurrão com base e crescimento** separados e peso no denominador; bicada com pouco crescimento, carregado com muito. Ref.: Smash.
2. **Morte súbita** se o tempo acabar com tontura quase igual: ambos a 100%, próximo empurrão decide. Ref.: Brawlhalla.
3. **Ringue que encolhe** nos últimos 15 s, com aviso sonoro. Ref.: Brawl Stars Showdown.
4. **Finais valem diferente**: ring out rende mais fama e gorjeta que vitória no tempo; virada rende mais ainda. Ref.: Beyblade X.
5. **Um tell por chefe** e janela de punição clara depois do erro; a plateia reage ao acerto da janela. Ref.: Punch-Out.
6. **Bairro = 5 adversários + chefe**, com a mecânica do chefe apresentada aos poucos, e um modo lateral opcional (sobrevivência ou regra maluca). Ref.: Shadow Fight 2.
7. **Revanche do título** no pós-jogo: mesmos chefes, truque novo. Ref.: Punch-Out Title Defense.
8. **Corações que só sobem**, com um poder equipável no 3º. Ref.: Hades, Stardew.
9. **Poder da raça com "3 de 4" requisitos** (coração, vitórias, treino, item). Ref.: Digimon World.
10. **Agenda curta por galo** (treinar, trabalhar, descansar, lutar), com cansaço que só reduz um bônus e nunca mata. Ref.: Monster Rancher.
11. **Uma aptidão de Granja por raça** (faro de tesouro, chocadeira, vigia do paiol, adubo), para os 40+ galos terem função. Ref.: Palworld.
12. **Evolução visível** no sprite (crista, cauda, pose, andar) ao subir atributo, usando peças reaproveitáveis. Ref.: Chao Garden.
13. **Ovo misterioso** por receitas e por vitória especial, com dica de silhueta, fertilidade limitada e sem dinheiro real. Ref.: DQM, Temtem, Ooblets.
14. **Nada de decaimento** de atributos, energia ou perda de afeto por ausência; o offline fica com teto de 8 h ampliável em capacidade. Ref.: Punch Club (contraexemplo).
15. **Milho ou bugiganga que cai no ringue** quando alguém apanha, para disputa de posição e tensão na borda, com efeito pequeno. Ref.: Pocket Fighter.

**Ordem sugerida:** 1, 2, 4 e 5 (melhoram a luta que já existe); depois 6 e 8; por último ovo, cruzamento e expansão de raças.

---

## Lacunas desta pesquisa

- Sem GDC talk ou postmortem.
- Sem sumô mobile de referência e sem levantamento de downloads dos jogos de galo.
- Moonstone Island, Graveyard Keeper e roguelites além de Hades ficaram sem pesquisa útil.
- Critérios atuais de ClassInd e PEGI para violência contra animais precisam ser lidos no texto oficial antes da publicação.
- App Review Guidelines 5.3 (apostas da Apple) não foi lido por truncamento da página.
