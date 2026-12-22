# Campanha — enredo, tom e estrutura

> **Substituído em 22/12/2026** por [`docs/design/roteiro/`](../roteiro/README.md): a história passou a ter oito fases
> (a Vila Pintinho é a fase 3) e segue o rascunho do dono. Este arquivo fica como registro do que está implementado hoje.

> Proposta de design ([ADR 0013](../../adr/0013-campanha-como-espinha-e-granja-como-base.md)). A premissa é do dono;
> o resto é proposta para ele cortar e reescrever. Os textos implementados ficam em `dados/campanha/` e valem mais que
> este arquivo quando divergirem.

## Tom

Subúrbio brasileiro contado como anime de torneio. Tudo é levado a sério demais por gente que não devia: o dono do
boteco fala do próprio galo como técnico de seleção, o narrador grita bordão, o galo encara a câmera. Regras do tom:

1. **O galo é atleta, nunca vítima.** Ele quer lutar, tem ego, faz pose. Ninguém se machuca: quem sai do ringue fica
   tonto e vê estrelas. Nada de sangue, espora, morte.
2. **A piada é com gente.** Com o protagonista falido, com o influenciador, com o próprio autor do jogo.
3. **O tigrinho é o vilão.** Aposta online é tratada como o que tirou tudo do protagonista. O jogo nunca convida o
   jogador a apostar.
4. **Frase curta.** Cada fala cabe em duas linhas da caixa (até 80 caracteres). Sem parágrafo.
5. **Paródia de jogo de luta no vocabulário:** "ROUND 1", "NOVO DESAFIANTE", "PERFECT", cinturão, bordão de vitória.

## Personagens fixos

| Quem | Papel | Voz |
|---|---|---|
| Você | Ex-apostador falido. Sem nome e sem rosto: o jogador | Não fala; as escolhas são dele |
| O galo | Nasceu do ovo achado. O jogador dá o nome. Rhode Island Red | Não fala; "CÓ!" e reticências dizem tudo |
| Dona Neide | Vizinha, feirante, sabe tudo de galo. Tutora e dona do terreno que vira a granja | Direta, carinhosa, cobra aluguel |
| Tigrinho | O aplicativo. Aparece como notificação no celular | Simpático demais, sempre em maiúscula |
| Narrador | Voz das lutas | Grita |

## Estrutura

Prólogo e cinco bairros. Cada bairro tem três lutas de rua e o chefe. Vencer o chefe abre o bairro seguinte, entrega
um nível novo de estruturas para a granja e o galo especial do chefe como companheiro de plantel.

| # | Bairro | Cenário | Chefe | Galo do chefe | Quem é |
|---|---|---|---|---|---|
| 0 | Prólogo: Zerado | Quarto, rua, terreno baldio | — | — | A queda, o ovo, a primeira luta |
| 1 | Vila Pintinho | Quintais, boteco, feira | Wendel | Galo 16 Bits | Dono do fliperama; só respeita quem zera sem continue |
| 2 | Centrão | Camelódromo, lan house, praça | Viniboy | e-Galo | Influenciador; a luta é conteúdo, o galo tem patrocínio |
| 3 | Estrada Velha | Sítio, encruzilhada, cemitério | Wilk | Galo-sem-cabeça | Coveiro contador de causo; ninguém sabe se o galo é dele |
| 4 | Baixada do Metal | Garagem, bar de rock, estúdio | Maneka | HellGalo | O programador que fez este jogo; reclama do próprio código |
| 5 | Arena Alpha Zero | Ginásio, cobertura | Laerte | Galo 3D | O Rei dos Galos; o galo dele veio de outra dimensão |

Depois do bairro 5: epílogo. O tigrinho manda a última notificação ("DOBRE SEU CINTURÃO"). O jogador escolhe apagar o
aplicativo. Créditos. O jogo continua na granja, com as lutas de rua e os eventos.

## Prólogo (implementado)

1. Tela preta, notificação: **TIGRINHO:** "SÓ MAIS UMA RODADA, CAMPEÃO!"
2. "Saldo: R$ 0,00." / "Era o dinheiro do aluguel."
3. "Você volta para casa a pé. Pelo terreno baldio, para ninguém ver."
4. "No meio do mato tem um ovo. Quente."
5. "Você leva o ovo. Não tem mais nada para levar mesmo."
6. "De madrugada, o ovo racha." / **GALO:** "CÓ."
7. "Ele olha o quarto vazio. Olha você. Dá uma bicada na sua canela."
8. **DONA NEIDE:** "Isso aí não é pinto de granja, não. Isso é galo fighter."
9. **DONA NEIDE:** "O Seu Zé do boteco paga vinte reais para quem tirar o galo dele do risco."
10. **DONA NEIDE:** "Ninguém se machuca. Saiu do círculo, perdeu. Vai lá."
11. Primeira luta (de graça, adversário fácil, ensina mover e bater).
12. Vitória: **DONA NEIDE:** "Vinte reais. Mais do que você tinha ontem." / "O terreno baldio é meu. Limpa aquilo e
    cria esse bicho direito." A granja abre.

## Bairro 1 — Vila Pintinho (implementado)

| Luta | Adversário | Raça | O que ensina | Antes | Depois |
|---|---|---|---|---|---|
| 1 | Seu Zé do Boteco | Plymouth Rock | Mover e bater | "Meu galo nunca saiu desse risco. Nem para ciscar." | "Vou botar na sua conta. Quer dizer, na minha." |
| 2 | Tonhão do Gás | Brahma | Golpe carregado contra galo pesado | "Ele é igual botijão: pesado e ninguém tira do lugar." | "Tá. Mas o gás você continua comprando comigo." |
| 3 | Kelly da Feira | American Game | Esquiva contra galo rápido | "Pisca que ele já te deu três." | "Ele é rápido. Você foi mais. Odiei." |
| Chefe | Wendel | Galo 16 Bits | Tudo junto | "Vinte anos de fliperama. Nunca perdi uma ficha." / "Insert coin, novato." | "GAME OVER... para mim?" / "Leva ele. Ele gosta de quem ganha." |

Recompensa do chefe: Galo 16 Bits no plantel; estruturas da granja nível 2; bairro 2 aberto.

## Bairros 2 a 5 (roteiro por escrever)

Entram como dados no mesmo formato, um bairro por atualização. O que cada um precisa antes de ser escrito:

- **Centrão:** as três lutas são contra gente que filma tudo. Mecânica nova sugerida: a gorjeta da torcida vale mais
  (plateia maior). Arte: retrato do Viniboy, ringue da praça.
- **Estrada Velha:** lutas de noite. Sugestão de ringue: menor. Arte: ringue da encruzilhada.
- **Baixada do Metal:** o chefe "corrige bugs" no meio da luta (habilidade do HellGalo). Arte: ringue do bar.
- **Arena Alpha Zero:** três fases seguidas sem voltar para a granja. Arte: ginásio.

Rivais recorrentes, retratos e ringues próprios pedem rodada de arte na esteira (ficha em `PESSOAS.md` antes da spec).
Enquanto não houver retrato, a caixa de fala mostra só o nome.

## Formato dos dados

- `BairroDef` (`dados/campanha/bairros/*.tres`): `id`, `nome`, `descricao`, `fama_minima`, `lutas` (lista de `LutaDef`).
- `LutaDef`: `id`, `adversario` (nome do dono), `raca`, `nivel_ia` (1 a 5), `cache`, `fama`, `chefe`, `falas_antes`,
  `falas_depois`, `premio_raca` (raça entregue ao vencer; vazio = nenhuma).
- Fala: texto no formato `Quem: fala`; sem `Quem:` é narração.
- Progresso no save: lista dos `id` de luta vencidos e a `fama`.
