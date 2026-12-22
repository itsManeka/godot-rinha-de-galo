# Granja — a base do jogador

> Proposta de design ([ADR 0013](../../adr/0013-campanha-como-espinha-e-granja-como-base.md)). Referência do dono:
> a base do Palworld. Os valores implementados ficam em `dados/granja/` e valem mais que este arquivo.

## O que copiar da referência, e o que não

A base do Palworld funciona por quatro ideias. As três primeiras servem aqui.

1. **As criaturas trabalham.** Quem não está na aventura fica na base produzindo. Aqui: o galo que não está escalado
   para lutar é posto numa estrutura e produz.
2. **A base cresce em degraus visíveis.** Cada nível novo libera estruturas e exige ter progredido na aventura. Aqui:
   a fama da campanha libera os níveis.
3. **Produção contínua, coleta quando volta.** Aqui: produção em tempo real, inclusive com o jogo fechado, até um teto.
4. Construção livre no mapa. **Não copiar:** é o item mais caro e o que menos importa num jogo de sessão curta no
   celular. A granja é um terreno fixo com lugares marcados.

## Ciclo

```
luta (campanha, rua) ──> dinheiro e fama
        ▲                      │
        │                      ▼
galo mais forte <── milho <── estruturas (galos trabalhando)
```

- **Dinheiro:** vem das lutas. Constrói e melhora estruturas, compra ovo e ração.
- **Milho:** vem do milharal. Entra no custo dos níveis altos e, no futuro, alimenta treino e descanso.
- **Fama:** vem das lutas da campanha. Nunca é gasta; libera níveis e bairros.

## Estruturas

| Estrutura | O que faz | Galos trabalhando | Estado |
|---|---|---|---|
| Poleiro | Quantos galos cabem no plantel (substitui o Aviário) | — | implementado |
| Milharal | Produz milho por hora, por galo trabalhando | até 1 por nível | implementado |
| Paiol | Quanto milho cabe guardado (teto da produção offline) | — | implementado |
| Banca | A loja: ovo e ração. Nível alto baixa o preço | — | implementado (leva à loja atual) |
| Terreiro | Treino: galo ganha XP por hora, gastando milho | 1 por nível | planejado (E6, com XP do E4) |
| Chocadeira | Choca ovo; no futuro, cruzamento | 1 | planejado (E6) |
| Banho de areia | Descanso: tira cansaço mais rápido | 1 por nível | planejado (E4, com cansaço) |
| Arquibancada | Torcida própria: lutas em casa com gorjeta maior | — | planejado (E7) |

Todas têm níveis de 1 a 5. Cada nível tem custo em dinheiro, custo em milho e fama mínima. Nível 0 = não construída.

## Regras da produção

- A produção é calculada pela diferença entre o relógio de agora e o instante da última coleta gravado no save.
- Tempo contado: no máximo 8 horas por coleta (teto offline). Relógio que anda para trás conta zero.
- O milho produzido não passa da capacidade do paiol.
- O galo que trabalha continua podendo lutar (versão atual). Quando houver cansaço (E4), trabalhar e lutar passam a
  competir pelo mesmo galo: é aí que o plantel grande compensa.

## Tela

Uma tela só, a base do jogo depois do prólogo:

- Topo: dinheiro, milho (atual / capacidade), fama.
- Centro: lista das estruturas com nível, o que produz e o botão de melhorar com o custo. Sem dinheiro, milho ou fama,
  o botão fica desligado e diz o que falta.
- Base: os destinos — **Campanha** (ação principal), **Luta de rua**, **Poleiro**, **Banca**.

A versão implementada usa só o kit de interface que já existe. O desenho final (terreno visto de cima com as
estruturas no lugar e os galos andando) depende da rodada de arte "fundo e itens da granja" do inventário da esteira.

## Perguntas em aberto (dono)

1. Trabalhar cansa o galo? (recomendado: sim, quando houver cansaço)
2. O jogador vê os galos andando pela granja? (recomendado: sim; é o que cria apego; depende de arte)
3. Vender milho? (recomendado: não; milho só serve à granja, para não virar fonte infinita de dinheiro)
