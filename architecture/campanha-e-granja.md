# Campanha e granja

## Contexto

A campanha é o modo principal e a granja é a base do jogador
([ADR 0013](../docs/adr/0013-campanha-como-espinha-e-granja-como-base.md)). As duas são dados mais regras puras:
bairro, luta, fala, estrutura, nível e custo moram em `.tres`; o código não conhece nenhum bairro nem estrutura pelo
nome, salvo os quatro ids de estrutura que têm efeito no jogo. Roteiro planejado (oito fases):
[`docs/design/roteiro/`](../docs/design/roteiro/README.md). Enredo implementado hoje:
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
- Fala no formato `QUEM: texto` (nome em maiúsculas, até 24 caracteres); sem nome é narração. Até 80 caracteres. A
  linha `@fundo:<id>` não é fala: troca o lugar atrás do diálogo (`assets/campanha/fundo_<id>.png`).
- Fundos: `CampanhaDef.fundo_prologo` (início do prólogo), `BairroDef.fundo` (falas antes das lutas do bairro) e
  `CampanhaDef.fundo_granja` (falas depois da vitória).
- Mapa: `CampanhaDef.mapa_nomes` e `mapa_pontos`, na ordem dos bairros; ponto sem `BairroDef` aparece trancado, "em
  breve". Tocar num bairro diz o estado dele.
- Vitória paga o cachê da luta mais a gorjeta da torcida. Fama e prêmio só na primeira vitória. Derrota e empate não
  pagam e não custam: a luta continua esperando.
- A luta da campanha não cobra entrada.

### Introdução e protagonista

- `Global.cena_da_abertura(destino, marcar)` prepara o prólogo. Sem protagonista escolhido (`Dados.protagonista == ""`),
  passa antes por `campanha/EscolhaProtagonista` ("Quem é você?"). A escolha (`"m"`/`"f"`) vai para o bloco `campanha` do
  save e decide o retrato de "VOCÊ" (`Retratos.arquivo`). As falas e ilustrações nunca mostram o rosto nem usam gênero.
- `prologo_visto` só é gravado quando o prólogo termina ou é pulado (`Global.marcar_prologo_ao_concluir`, lido em
  `Dialogo.concluir`). "Rever introdução" nas opções chama a mesma função com `marcar = false`.
- No diálogo, a linha `@fundo:<id>` aceita lugar (`fundo_<id>.png`) ou ilustração de tela cheia (`<id>.png`, como
  `abertura_ovo`). Fala sem nome é narração: legenda clara numa faixa escura, sem a placa. O fundo passeia devagar.

### Navegação de volta

- `Global.sair_de(cena)` marca de onde o jogador saiu (menu ou granja); `Global.cena_de_volta()` é o destino do "Voltar"
  da loja, do aviário e da seleção, do fim de luta avulsa e da saída pela pausa. Sem origem marcada, vale `cena_base()`.
- A luta de rua sorteia o rival em `Global.prepara_luta_de_rua()`; a revanche não prepara de novo, então repete o galo.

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
- `campanha/Dialogo`, `campanha/CampanhaTela` e `granja/Granja` montam por código a arte de `assets/granja`,
  `assets/campanha` e `assets/retratos` com o tema do jogo (`menus/PecasUI.gd`). Os cenários têm 720×270 e o quadro
  começa em x 120: a sobra cobre janela larga. `PecasUI.fundo` usa o `FundoLegado` das cenas de menu (quadro novo): a
  tela fica no retângulo seguro e o fundo cobre a janela inteira; no diálogo, o toque vale nela toda.
- Granja: cada estrutura é uma construção no estágio do nível (1–2, 3–4, 5; o milharal tem o "não construído"), tocável
  e focável; o toque abre o `PainelEstrutura` (nível, efeito, custo, construir ou melhorar, galos no milharal, "Ver
  galos" no poleiro, "Abrir loja" na banca). `Quintal` passeia até 6 galos do plantel, só de enfeite.
- Diálogo: o texto aparece letra a letra; o primeiro toque completa, o segundo avança. O retrato vem do nome de quem
  fala (`campanha/Retratos`); quem não tem retrato usa a caixa centrada.

## Gotchas

- Bairro novo: criar o `.tres`, acrescentar em `campanha.tres` e conferir que as raças citadas existem no catálogo.
  Nenhum código muda.
- Estrutura nova com efeito novo precisa de código (`GranjaRegras`); estrutura só com níveis e custo, não. Sem arte em
  `granja/ArteGranja`, ela aparece só com a etiqueta.
- Posições e âncoras da granja e nomes dos retratos espelham os `manifesto.json` da arte (teste confere).
- Galo da granja parado não avança o clipe: cada quadro novo custa um render do modelo.
- `Dados.granja` é um dicionário cru: toda mudança passa por `GranjaRegras`, que devolve um estado novo.
- O save antigo (sem os blocos) abre com campanha zerada e granja inicial; nada é perdido.
