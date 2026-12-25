# Save do usuario

Origem: [issue #11](https://github.com/itsManeka/godot-rinha-de-galo/issues/11).

O autoload `Dados` guarda dinheiro, galos e racao em `user://save.json` e regrava o arquivo a cada mudanca
(`adiciona_galo`, `deduz_dinheiro`, `soma_dinheiro`, `add_racao`, `deduz_racao` e a melhora de galo no Aviario).
No boot, `Dados._ready` le o arquivo; sem save valido o jogo comeca no estado inicial.

## Onde fica

- Desktop (Windows): `%APPDATA%/Godot/app_userdata/Super Galo Fighter Alpha Zero/save.json` (pasta antiga nao migrada: [ADR 0002](adr/0002-nome-provisorio-e-risco-de-loja.md)).
- Web: ver a secao propria abaixo.

## Formato

JSON com a versao atual `VERSAO = 1` (`dados/SaveUsuario.gd`). Valores abaixo sao de exemplo:

```json
{
  "versao": 1,
  "dinheiro": 123.45,
  "racao": 4,
  "galos": [
    { "raca": "Rhode Island Red", "forca": 13, "velocidade_maxima": 15, "resistencia": 12 }
  ]
}
```

- Cada galo guarda so a raca e os atributos mutaveis (`forca`, `velocidade_maxima`, `resistencia`). Sprite, descricao
  e demais campos vem do catalogo de racas (`GaloManager`), nunca do arquivo.
- Galos sao uma lista ordenada sem id: dois galos da mesma raca sao entradas distintas, na ordem do array.

### Opcoes de toque (campos opcionais)

O mesmo arquivo guarda as opcoes da tela Opcoes, sem subir a versao:

```json
{ "versao": 1, "dinheiro": 123.45, "racao": 4, "galos": [], "modo_stick": "FLUTUANTE", "canhoto": false }
```

- `modo_stick`: nome de um valor de `ControlesToqueConfig.ModoStick` (texto, nao numero: reordenar o enum nao muda o save).
- `canhoto`: booleano.
- Ausentes (save antigo) ou invalidos (modo fora do enum, `canhoto` que nao e booleano) caem em `MODO_PADRAO` e
  `CANHOTO_PADRAO`; opcao invalida nunca invalida o save. `SaveUsuario.le_opcoes` le so esses campos, e
  `grava_opcoes` regrava o arquivo sem mexer em dinheiro, racao e galos.
- O autosave do estado (`SaveUsuario.grava`) preserva as opcoes que ja estao no arquivo.
- A luta (`Ringue`) le as opcoes de `Dados.caminho_save` ao abrir e as aplica aos controles de toque.
- Apagar progresso (tela Opcoes, dois toques) chama `Dados.apaga_progresso()`: volta ao estado inicial de dinheiro, galos,
  racao, campanha e granja e grava. As opcoes de toque ficam no mesmo arquivo e sobrevivem.

### Racoes por galo (campo opcional)

Cada galo pode trazer `"racoes": <int>`: quantas racoes ja recebeu (teto em `Balanceamento.racao_teto`). Ausente ou
invalido = 0; o save antigo continua valido.

### Conexao por galo (campos opcionais)

Cada galo tambem pode trazer os campos da Conexao (vinculo com o mestre, de 1 a 5):

```json
{ "raca": "Rhode Island Red", "forca": 13, "velocidade_maxima": 15, "resistencia": 12, "racoes": 0,
  "conexao": 34, "desperto": false, "dia_da_ultima_luta": 20500, "dia_do_milho": -1 }
```

- `conexao`: pontos (inteiro). So sobe; negativo, invalido ou ausente = 0; acima do teto (`MAX_ATRIBUTO`) e cortado.
- `desperto`: booleano, vem da historia (nivel 5). Invalido ou ausente = `false`.
- `dia_da_ultima_luta` e `dia_do_milho`: dia (`Conexao.dia`, dias desde a epoca no fuso do aparelho) da ultima luta
  e do ultimo milho dividido com o galo. `-1` = nunca; invalido, ausente ou abaixo de `-1` = `-1`.
- Save antigo, sem esses campos, carrega com zeros e `-1`; o save continua valido e nada se perde.
- O nivel nao e gravado: sai de `conexao` (e `desperto`) em `Conexao.nivel`.

### Treino por galo (campos opcionais)

`treino_forca`, `treino_velocidade`, `treino_resistencia` (grau de 0 a 8), `treinando` (`"forca"`, `"velocidade"`,
`"resistencia"` ou `""`) e `treino_fim` (segundos unix). Ausente ou invalido = sem treino; grau acima de 8 e cortado.
O treino termina offline; `treino_fim` adiante demais (relogio mexido) e cortado para a duracao do grau. A Classe do
Sindicato nao e gravada: sai do progresso da campanha.

### Cansaco e torneio (opcionais)

`galos[].cansaco` (0 a 5) e o bloco `torneio` (`{ "veio": <raca>, "galo": <raca>, "escolha": "" | "descanso" |
"troca" }`, o intervalo entre duas lutas do torneio). Ausentes = sem cansaco e fora do torneio.

### Campanha e granja (blocos opcionais)

O mesmo arquivo guarda o progresso da campanha e o estado da granja. A versao do arquivo continua `1`; o bloco `campanha`
tem versao propria (`"versao": 3`, a atual; antes da 3, quem ja tinha passado da Vila Pintinho recebe as duas lutas novas
dela como passadas):

```json
{
  "versao": 1, "dinheiro": 123.45, "racao": 4, "galos": [],
  "campanha": { "versao": 2, "vencidas": ["vila_seu_ze"], "passadas": ["granja_lenora"], "vistas": ["beco"],
    "ovos": ["misterioso"], "derrotas": { "sarjeta_latinha": 2 }, "fama": 2, "prologo_visto": true, "protagonista": "f" },
  "granja": {
    "niveis": { "poleiro": 1, "milharal": 1, "paiol": 1, "banca": 1 },
    "milho": 12.5, "coletado_em": 1798000000, "trabalhando": 1,
    "chocadeira": { "ovo": "misterioso", "pronto_em": 1798003600 }
  }
}
```

- `campanha.vencidas`: `id` das lutas vencidas (`LutaDef.id`); `id` desconhecido e descartado. `fama` negativa vira 0.
- `campanha.passadas`: lutas que seguem a historia sem terem sido vencidas (derrota numa luta que segue na derrota); mesmo
  formato de `vencidas`. Vencer a luta depois a tira daqui.
- `campanha.vistas`: `id` das fases cuja introducao o jogador ja viu (`BairroDef.id`).
- `campanha.ovos`: ids de ovo guardados (`misterioso` ou `chefe:<raca>`), ate 99; id invalido e descartado.
- `campanha.derrotas`: derrotas seguidas por `id` de luta (inteiro de 0 a 99); zera na vitoria. `id` desconhecido e descartado.
- Bloco `campanha` sem `versao` (save anterior as fases novas): as fases de `campanha.fases_novas_v2` entram como vistas e
  passadas, para nao voltar ao comeco nem perder a granja e o mapa; as lutas seguem abertas.
- `granja.niveis`: nivel por `id` de estrutura, ajustado ao intervalo do catalogo (nunca abaixo do nivel inicial).
  `milho` e limitado a capacidade do paiol; `coletado_em` (segundos unix) nunca fica no futuro; `trabalhando` e
  limitado as vagas do milharal.
- `campanha.protagonista`: `"m"`, `"f"` ou `""` (ainda nao escolheu; save antigo sem o campo cai aqui e o retrato e o de sempre).
- `granja.tutorial_visto` (opcional, bool): o tutorial da granja (primeira visita depois de ganha-la) ja foi visto ou pulado.
  Ausente = nao visto. `granja.niveis.milharal` abaixo do nivel 1 (save antigo) sobe para 1 ao carregar (migracao pelo
  `nivel_inicial`, idempotente).
- `galos[].nome` (opcional, texto, ate 24): nome dado ao galo; o do protagonista nasce "Treze". Ausente = vazio.
- `granja.chocadeira` (opcional): `{ "ovo": <id de ovo>, "pronto_em": <segundos unix> }`, o ovo que esta chocando. Ausente,
  ovo invalido ou `pronto_em` que nao e numero = chocadeira vazia. `pronto_em` nunca passa da leitura mais o tempo do ovo
  (1 h para o misterioso, 2 h para o de chefe).
- `granja.lotes` (opcional, M3): um objeto por `id` de lote (`lote_01` a `lote_12`): `{ "estado": "mato" | "rocando" |
  "ciscando" | "limpo" | "achado", "galo": <raca>, "fim": <segundos unix>, "achados": <int> }`. `fim` e o fim da tarefa
  (roçar ou ciscar), o estado de espera vira sozinho depois dele, offline. `achados` = quantos da lista do lote ja saiu.
  Ausente, estado fora da lista ou tarefa sem galo = mato. `fim` nunca passa de agora mais 8 h.
- `granja.enfeites` (opcional, lista de texto): bugigangas recolhidas (`bugiganga:<nome>`). Sem repetir; ausente = vazia.
- `granja.reliquias` (opcional, lista de texto): reliquias da Lenora recolhidas (`reliquia:r01` a `reliquia:r12`). Ausente = vazia.
- Ovos da banca entram em `campanha.ovos` como `familia:<familia>:<raca>` (ex.: `familia:prata_da_casa:Leghorn`); a raca
  ja esta no id. Ovo com raca de outra familia ou especial e invalido e nao chega ao estoque.
- Save antigo (sem `lotes`, `enfeites` ou `reliquias`) migra sem perda: doze lotes em mato, listas vazias.
- Bloco ausente ou invalido = campanha zerada e granja inicial; nunca invalida o save.
- `Dados.salva` grava os dois blocos junto com o resto. Validacao: `Campanha.progresso_de_dicionario` e
  `GranjaRegras.de_dicionario`.

## Leitura e validacao

- Arquivo ausente, vazio, JSON invalido, raiz que nao e objeto ou `versao` diferente de `1` = estado inicial. Nao ha
  migracao entre versoes e nao ha crash.
- Raca desconhecida descarta so aquele galo. Se nenhum galo sobrar, o save e invalido (estado inicial).
- `dinheiro` negativo carrega como 0; `racao` negativa invalida o save.
- Atributos aceitam inteiro exato (o JSON devolve numero como float; `80.0` vale, `80.5` nao). Atributo negativo
  (`forca`, `velocidade_maxima`, `resistencia`) invalida o save.
- Tetos: valor acima do teto e cortado nele, sem invalidar o save (invalidar faria o jogo cair no estado inicial e o
  proximo autosave apagaria o save): atributo em `MAX_ATRIBUTO` (1 000 000 000), `dinheiro` em `MAX_DINHEIRO`
  (1e12), `racao` em `MAX_RACAO` (1 000 000). A lista de galos processa so os primeiros `MAX_GALOS` (1000).

## Gravacao

- A escrita vai para `user://save.json.tmp` e depois renomeia sobre o destino: uma falha no meio nao trunca o save
  bom. Falha de escrita gera aviso e o jogo segue com o valor em memoria.
- Um arquivo que o jogo nao conseguiu ler (versao desconhecida ou corrompido) e sobrescrito na proxima mudanca, sem
  copia `.bak`.

## O que nao e salvo

- Progresso do Rei dos Galos e o estado da luta (`Global`, `GameState`, `PonteEstado`). Fechar o jogo no meio da
  sessao descarta o progresso dela.
- Garra, Canto (usado ou nao), feitos do gosto e o gosto em si: a Garra e os feitos zeram a cada luta, e o gosto sai do
  temperamento da raca. So a Conexao (e `desperto`) fica no galo.

## Argumento `--save=<caminho>`

Em build de debug nativo, `-- --save=<caminho>` troca o arquivo do save (para jogador local de teste ou bot).
Web, release, valor vazio e qualquer caminho que nao seja `user://` sao ignorados. Vale so `user://` (esquema exato
`user://`, minusculo), sem segmento `..` e sem `\`: `res://`, caminho absoluto (`C:/...`, `/...`) e relativo sao
recusados. A mesma regra vale na leitura e na gravacao (`SaveUsuario.caminho_valido`), nao so no argumento.

O `game-bot.mjs` (Godot nativo) roda numa copia do projeto com pasta de usuario propria (`custom_user_dir_name`),
entao nao toca o save real nem precisa de `--save`.

## Testes

A suite GUT redireciona o save para `user://gut_save_tmp.json` no pre-run (`test/gut_pre_run.gd`). O boot do jogo le
o save real antes desse redirecionamento, mas nao grava nele.

## Web

- `user://` no navegador e o IndexedDB, isolado por origem (dominio).
- Limpar os dados do site apaga o save.
- Navegacao privada nao persiste entre sessoes.
- Iframe de terceiros (como o do itch.io) pode ter o armazenamento bloqueado pela politica do navegador. Esse caso
  ainda nao foi testado em navegador real.
