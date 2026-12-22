# Captura de paridade (Godot 4)

Porte para a Godot 4 da captura da referencia 3.6 (`test/referencia-3.6/captura/CapturaRef.gd.txt`). Gera, para o
commit que se quer medir, os 15 prints das telas e o `medidas.json` nas duas resolucoes (`320x180` e `640x360`), com os
mesmos nomes de PNG e as mesmas chaves da referencia, para a comparacao de paridade com `test/referencia-3.6/`.

A captura e uma ferramenta de teste: **nunca** entra no `project.godot` do repo (a ponte de estado do jogo e de outra
feature). Ela roda numa **copia descartavel** do commit, com a autoload registrada so na copia. O arquivo e `.txt` para
o Godot e o GUT nao tentarem carrega-lo.

## Conteudo

| Caminho | O que e |
|---|---|
| `CapturaRef.gd.txt` | autoload de captura (GDScript 4 tipado; o `project.godot` do jogo trata declaracao sem tipo como erro) |
| `comparar.mjs` | comparador Node puro (sem `package.json`, sem dependencia): `medidas.json` por valor em 3 categorias + 30 PNGs (par, diff, metrica) |
| `RELATORIO-<sha>.md` | relatorio gerado pelo comparador para a captura do commit `<sha>` (nao edite a mao) |

PNGs e `medidas.json` gerados **nao sao versionados**: grave-os fora do repo (parametro `--out`, abaixo). A
referencia versionada e a da 3.6, em `test/referencia-3.6/`.

## Como rodar

Pre-requisito: executavel do Godot 4.7.2 (`_console.exe` no Windows) em `ecosystems.rinha-de-galo.tools.godot` do
`.claude/workspace-config.json` do workspace (nao fica fixado aqui). Use a **janela visivel**: sem `--headless`,
porque o print precisa de renderizacao. `<repo>` = raiz deste repo, `<copia>` = diretorio vazio **fora** do repo,
`<saida>` = pasta fora do repo para PNGs e JSON, `<godot>` = executavel.

1. Exporte o commit para a copia, sem `git worktree` (nunca dentro do repo):

   ```
   git -C <repo> archive <sha> | tar -x -C <copia>
   ```

2. Copie a autoload para a raiz da copia:

   ```
   cp <repo>/test/paridade/CapturaRef.gd.txt <copia>/CapturaRef.gd
   ```

3. Em `<copia>/project.godot`, na secao `[autoload]`, acrescente depois da linha de `GameState` (a ultima autoload):

   ```
   CapturaRef="*res://CapturaRef.gd"
   ```

   A ordem importa: a captura roda `Global.aplicar_semente(633)` no `_ready` e precisa vir depois de `Global` (que
   sorteia ou fixa a seed no `_ready`) e de `GameState`. Registrada antes de `Global`, a seed seria sobrescrita. Regra
   geral: depois de todas as autoloads que o `project.godot` da copia ja tem.

   `Global.aplicar_semente` (e nao `seed()` puro) fixa tambem o `Global.rng_plateia` (RNG separado das apostas da plateia),
   que senao seria sorteado a cada rodada. Efeito no comparador: nenhum campo da categoria 1 depende da plateia; o
   `pote_final`, o `pote_usado` dos ganhos e os PNGs dos `Ringue_*`/`LutaConcluida_*` (categoria 2 e telas
   registradas) passam a se repetir entre rodadas, mas nao voltam a bater com a 3.6, que nao tinha RNG separado. O
   agregado sha256 do baseline `2f3519f` nao foi medido com esta captura: se a plateia entrar nos PNGs, uma captura
   nova pode diferir dele sem regressao; confira o par e o diff antes de tratar como falha.
   A referencia `test/referencia-3.6/` nao e tocada.

4. Importe a copia (gera `.godot/` e o cache de classes; sem isso o log acusa classe nao declarada):

   ```
   <godot> --headless --path <copia> --import
   ```

5. Rode uma vez por resolucao (`<WxH>` = `320x180` ou `640x360`; `<sha-curto>` so informativo, vai em `commit`):

   ```
   <godot> --path <copia> --fixed-fps 60 --resolution <WxH> -- --save=user://captura_ref.json --out=<saida> --tag=<WxH> --commit=<sha-curto>
   ```

   `--save=user://captura_ref.json` e obrigatorio: a captura aperta botoes que gravam o save (`Dados.salva`) e, sem
   `--save`, o jogo usa o save real (`user://save.json`). Sem ele a captura imprime o erro e sai com exit 2 sem tocar em
   nada. O `--save` vale so em build debug nativo (o Godot lancado pela linha de comando e debug) e so aceita caminho
   `user://` (sem `..` nem `\`); outro caminho e ignorado e a captura recusa rodar. A captura reinicia o estado
   (`Dados._estado_inicial()`: R$ 160,00, 1 Rhode Island Red, 0 racao) mesmo que o arquivo exista de uma rodada
   anterior; o arquivo `captura_ref.json` fica em `%APPDATA%/Godot/app_userdata/Super Galo Fighter Alpha Zero/` e pode ser apagado depois.

   Cada execucao fecha sozinha com exit 0. A saida fica em `<saida>/<WxH>/` (15 PNGs e `medidas.json`). `--out` deve
   ser caminho absoluto. Sem `--out` a autoload nao captura nada.

6. Compare com `test/referencia-3.6/` (so leitura) pelo comparador, a partir da raiz do repo. `<saida>` e a pasta do
   passo 5 (com `320x180/` e `640x360/`) e `<comparacao>` e uma pasta **fora** do repo para o par e o diff de cada
   imagem (o comparador recusa `--out` dentro do repo: PNG ali faria o `--import` gerar `.import`):

   ```
   node test/paridade/comparar.mjs --ref=test/referencia-3.6 --novo=<saida> --out=<comparacao> --relatorio=test/paridade/RELATORIO-<sha-curto>.md
   ```

   Exit 0 = categoria 1 (valores determinados por codigo) igual e telas estaticas com no maximo 1% dos pixels acima de
   24/255; exit 1 = reprovado (a secao "Falhas" do relatorio lista o que); exit 2 = uso incorreto. A categoria 2
   (RNG/fisica) e as telas `Ringue_*` so sao registradas: o par e o diff em `<comparacao>` sao lidos a olho.
   `git diff --stat -- test/referencia-3.6` tem de continuar vazio.

## Resultado esperado (commit da migracao, `2f3519f`)

O relatorio versionado e `RELATORIO-2f3519f.md`. Repetindo os passos acima nesse commit, o comparador sai com
**exit 1**, e esse e o resultado esperado:

- Categoria 1: 168 de 168 campos iguais nas duas resolucoes.
- `inimigo.raca` com a seed 633 = `"Plymouth Rock"`, como na 3.6. A sequencia de RNG se reproduz.
- Categoria 2 (fisica e RNG da luta): 32 de 108 campos diferem. Fica so registrada.
- As 12 telas estaticas ficam acima do limiar de 1%, entre 1,5% e 18,9%. A diferenca vem da quebra e do passo de
  linha do `RichTextLabel` e da sombra dos botoes na 4.7.2.
- Agregado sha256 dos 15 PNGs de cada resolucao (o comando do `cap`: `sha256sum *.png | sha256sum`):
  `320x180` comeca com `a53f8795b8f1bbda` e `640x360` com `cc461027e6082254`.

Por decisao do dono (migracao para Godot 4, issue #4, commit `4754c25`, 2026-11-30), a paridade visual foi **aceita por olho** a partir da leitura dos pares e dos
diffs. O limiar de 1% das telas estaticas passou a ser so registro, como ja era nas telas `Ringue_*`. Daqui em diante o
exit 1 so indica regressao se:

- a categoria 1 tiver alguma falha;
- uma tela estatica passar da porcentagem registrada no relatorio versionado;
- o agregado mudar sem mudanca de cena, tema ou fonte.

### Baseline aceito (`--aceito`)

O `RELATORIO-2f3519f.md` e o baseline aceito pelo dono. Para a regressao so acusar o que mudou, passe-o ao comparador:

```
node test/paridade/comparar.mjs --ref=test/referencia-3.6 --novo=<saida> --out=<comparacao> --aceito=test/paridade/RELATORIO-2f3519f.md
```

- Exit 0: todas as falhas do run ja estao na secao "Falhas" do baseline e nenhuma tela estatica passou da % de pixels
  registrada na tabela "Prints" dele (folga de 0,0001 ponto percentual, o arredondamento do relatorio; sha256 igual ao
  do baseline dispensa a conta). O veredito mecanico continua impresso e gravado no `--relatorio`.
- Exit 1: falha nova (tela ou campo da categoria 1 fora do baseline) ou tela que piorou; a saida cita `[<res>] <tela>`.
- Exit 2: `--aceito` ilegivel ou que nao e um relatorio do comparador (sem a secao "Falhas").
- Sem `--aceito` o comportamento e o de sempre (exit 1 enquanto houver tela acima de 1%).

Para repetir sem a captura original (so existe fora do repo), reproduza os passos 1 a 5 acima no commit `2f3519f`.

## Diferencas de `medidas.json` em relacao a referencia 3.6

Mesmas chaves, mais dois campos novos (a 3.6 nao os tem):

- `projeto.viewport_width` / `projeto.viewport_height`: `ProjectSettings` em runtime (esperado 320 e 180).
- `valores_nulos_iniciais`: `Global.tipo_luta_iniciado`, `Global.resultado_luta` e `Ringue.resultado_luta` antes da 1a
  atribuicao (esperado: todos `null`).

O JSON sai com chaves ordenadas e indentado (`JSON.stringify`); compare por valor, nao por bytes. Traducoes do porte:
`yield`->`await`, `change_scene`->`change_scene_to_file`, `get_data()`+`flip_y()`->`get_image()`,
`Engine.iterations_per_second`->`Engine.physics_ticks_per_second`, o sinal `recebeu_ataque` do Jogador/Inimigo e o
`foi_atacado` na 4 (conexao por `Callable`).

## Determinismo e ruido do log

Duas rodadas com o mesmo comando (commit `84099a0`, Godot 4.7.2, Windows, Vulkan Forward+) deram `medidas.json`
identico nas duas resolucoes e os 30 PNGs com o mesmo sha256.

A captura com janela precisa do **monitor ativo**. Com a tela em repouso, o ritmo de quadros cai cerca de 7 vezes e a
rodada nao termina. Para rodar sem ninguem na maquina, segure a tela ligada durante a execucao (no Windows:
`SetThreadExecutionState(ES_CONTINUOUS | ES_DISPLAY_REQUIRED)` no processo que dispara o Godot).

O log de encerramento traz linhas `ERROR:`/`WARNING:` do motor sobre vazamento no fim (`RID allocations ... leaked at
exit`, `resources still in use at exit`, `ObjectDB instances were leaked`): o mesmo ruido aparece em
`--headless --quit-after 120` do jogo sem a captura. Quem le o log separa esse rabo do motor das linhas do jogo.
