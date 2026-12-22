# Campanha e granja

## Contexto

A campanha é o modo principal e a granja é a base do jogador
([ADR 0013](../docs/adr/0013-campanha-como-espinha-e-granja-como-base.md)). As duas são dados mais regras puras:
bairro, luta, fala, estrutura, nível e custo moram em `.tres`; o código não conhece nenhum bairro nem estrutura pelo
nome, salvo os quatro ids de estrutura que têm efeito no jogo. Enredo e tom:
[`docs/design/campanha/enredo.md`](../docs/design/campanha/enredo.md). Desenho da granja:
[`docs/design/granja/design.md`](../docs/design/granja/design.md).

## Regras

### Campanha

- Dados: `dados/campanha/campanha.tres` (`CampanhaDef`: falas do prólogo, falas de abertura da granja, falas de fim de
  conteúdo e a lista de bairros) e um `BairroDef` por arquivo em `dados/campanha/bairros/`, com as `LutaDef` dentro.
- Ordem linear: a próxima luta é a primeira ainda não vencida (`Campanha.proxima_luta`). Um bairro abre quando todas
  as lutas dos anteriores foram vencidas. A última luta do bairro é o chefe.
- A `LutaDef` define adversário, raça, nível da IA, cachê, fama, prêmio (raça entregue na primeira vitória), dica e as
  falas de antes e de depois. O `id` da luta vai para o save: nunca renomear depois de publicado.
- Fala no formato `QUEM: texto` (nome em maiúsculas, até 24 caracteres); sem nome é narração. Até 80 caracteres.
- Vitória paga o cachê da luta mais a gorjeta da torcida. Fama e prêmio só na primeira vitória. Derrota e empate não
  pagam e não custam: a luta continua esperando.
- A luta da campanha não cobra entrada.

### Granja

- Dados: um `EstruturaDef` por arquivo em `dados/granja/`, com vetores por nível (custo em dinheiro, custo em milho,
  fama mínima, valor do efeito, vagas de trabalho). Nível 0 = não construída.
- Estruturas com efeito hoje: poleiro (galos que cabem no plantel), milharal (milho por hora por galo trabalhando),
  paiol (milho que cabe guardado), banca (% de desconto na loja).
- Estado (`GranjaRegras`): níveis, milho, instante da última coleta e quantos galos trabalham no milharal.
- Produção em tempo real, inclusive com o jogo fechado: `produção por hora × tempo desde a última coleta`, com o tempo
  limitado a 8 horas e o resultado limitado ao espaço do paiol. Relógio que anda para trás conta zero.
- Um galo sempre fica livre para lutar: no máximo `plantel − 1` trabalham, e nunca mais que as vagas do nível.
- Subir de nível exige fama mínima (nunca é gasta), dinheiro e milho. A mensagem diz o que falta.
- A loja não vende galo com o poleiro cheio. Prêmio de chefe entra mesmo com o poleiro cheio.

### Fluxo de telas

```
Menu ──Campanha──> (prólogo, 1ª vez) ──> Campanha ──Lutar──> Seleção ──> (falas) ──> Luta ──> Resultado
                                             ▲                                                   │
                                             └── derrota/empate ─────────────────────────────────┤
Granja <── (falas de depois) <── vitória ────────────────────────────────────────────────────────┘
Granja ──> Campanha | Luta de rua (Seleção) | Poleiro (Aviário) | Banca (Loja) | Menu
```

- Base do jogador (`Global.cena_base`): o menu até a primeira vitória da campanha; a granja depois. "Voltar" do
  aviário, da loja e da seleção, a saída pela pausa e o fim de luta levam à base.
- O menu inicial continua sendo a cena de abertura, com os quatro modos antigos e o botão da campanha.

## Integração

- `Dados` (autoload) guarda `fama`, `lutas_vencidas`, `prologo_visto` e `granja` e expõe as operações
  (`registra_vitoria_campanha`, `coleta_milho`, `melhora_estrutura`, `define_trabalhando`, `capacidade_plantel`,
  `preco_na_banca`). O relógio é injetável (`Dados.relogio`).
- Save: blocos opcionais `campanha` e `granja` do mesmo arquivo ([`docs/save-usuario.md`](../docs/save-usuario.md)).
- `Global` leva o estado entre cenas: `prepara_luta_campanha`, `prepara_luta_de_rua`, `cena_com_falas`,
  `luta_campanha`, `nivel_ia`.
- Ponte de estado: fases `granja`, `campanha` e `dialogo`.
- Entrada direta de debug: `tela=granja`, `tela=campanha`, `tela=dialogo`, `tela=luta_campanha`.
- As telas `campanha/Dialogo`, `campanha/CampanhaTela` e `granja/Granja` são montadas por código com `menus/PecasUI.gd`
  e o tema do jogo, porque ainda não têm composição na esteira.

## Gotchas

- Bairro novo: criar o `.tres`, acrescentar em `campanha.tres` e conferir que as raças citadas existem no catálogo.
  Nenhum código muda.
- Estrutura nova com efeito novo precisa de código (`GranjaRegras`); estrutura só com níveis e custo, não.
- `Dados.granja` é um dicionário cru: toda mudança passa por `GranjaRegras`, que devolve um estado novo.
- O save antigo (sem os blocos) abre com campanha zerada e granja inicial; nada é perdido.
