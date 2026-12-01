# Referencia do jogo na Godot 3.6.3

Fotografia do jogo no commit `e15d113`, na versao Godot 3 que a migracao para a Godot 4 substitui. Serve de
comparacao para a versao migrada: prints de todas as telas e medidas numericas da luta com seed fixa.

Origem: commit `e15d113` (citado em `docs/adr/0001-migrar-para-godot-4.md`).

## Conteudo

| Caminho | O que e |
|---|---|
| `320x180/*.png`, `640x360/*.png` | 15 prints por resolucao (cada pasta usa janela e viewport do tamanho da resolucao, stretch `2d`) |
| `320x180/medidas.json`, `640x360/medidas.json` | medidas da luta, valores iniciais, racao, ganhos e cobertura |
| `reprodutibilidade.json` | prova de que as duas rodadas geraram o mesmo resultado (diff vazio, mesmo sha256) |
| `captura/CapturaRef.gd.txt` | fonte da autoload que gera tudo isso (`.txt` para o Godot 4 e o GUT nao tentarem carrega-lo) |

Seed usada em todas as capturas e medidas: **633**. Versao do motor: **Godot 3.6.3** (`versao_godot` no JSON).

## Como reproduzir

Pre-requisito: o executavel do Godot 3.6.3 e o caminho em `ecosystems.rinha-de-galo.tools.godot3` do
`.claude/workspace-config.json` do workspace (nao fica fixado aqui). Use a janela visivel: sem `--no-window` nem
`--headless`, porque o print precisa de renderizacao.

Os passos 1 e 2 rodam com o diretorio atual na raiz do repo.

1. Crie um diretorio vazio fora do repo (ex.: `<copia>`) e exporte o commit para ele, sem worktree (cwd na raiz do repo):

   ```
   git archive e15d113 | tar -x -C <copia>
   ```

2. Copie a autoload para a raiz da copia (cwd na raiz do repo, onde existe `test/referencia-3.6/`):

   ```
   cp test/referencia-3.6/captura/CapturaRef.gd.txt <copia>/CapturaRef.gd
   ```

3. Em `<copia>/project.godot`, na secao `[autoload]`, acrescente depois da linha de `GaloManager`, na mesma sintaxe
   das linhas vizinhas:

   ```
   CapturaRef="*res://CapturaRef.gd"
   ```

   A ordem importa: a captura roda `seed(633)` no `_ready` e precisa vir depois de `Global`, que chama `randomize()`.

4. Rode uma vez por resolucao (`<godot3>` e o caminho do executavel, `<WxH>` e `320x180` ou `640x360`):

   ```
   <godot3> --path <copia> --fixed-fps 60 --resolution <WxH> -- --out=<copia>/_out --tag=<WxH>
   ```

   Cada execucao fecha sozinha com exit 0. A saida fica em `<copia>/_out/<WxH>/` (PNGs e `medidas.json`).

5. Compare com a referencia: `medidas.json` deve ser identico ao de `test/referencia-3.6/<WxH>/`, e os PNGs devem ter o
   mesmo sha256.

## Cobertura das telas (`menus/*.tscn`)

Cada `.tscn` de `menus/` aparece abaixo. Os que sao componentes nao tem PNG proprio: aparecem dentro da tela indicada.

| `.tscn` | Tipo | PNG que o mostra |
|---|---|---|
| `menus/MenuIniciar.tscn` | tela (cena principal) | `MenuIniciar.png`; painel Sobre em `MenuIniciar_sobre.png` |
| `menus/SelecionarGalo.tscn` | tela | `SelecionarGalo.png`; variante REI (dinheiro oculto) em `SelecionarGalo_rei.png` |
| `menus/LutaConcluida.tscn` | tela | `LutaConcluida_vitoria.png`, `_derrota`, `_empate`; variantes REI em `LutaConcluida_rei_vencido.png` e `_rei_derrota.png` |
| `menus/Loja.tscn` | tela | `Loja.png` |
| `menus/Aviario.tscn` | tela (galo selecionado) | `Aviario.png` |
| `menus/ReiDosGalos.tscn` | tela (campeao 0) | `ReiDosGalos.png` |
| `menus/Apostas.tscn` | componente (HUD do pote, dentro do ringue) | `Ringue_inicio.png` |
| `menus/PainelGalo.tscn` | componente (dentro de SelecionarGalo, Aviario e ReiDosGalos) | `SelecionarGalo.png` |
| `menus/grids/GaloPanel.tscn` | componente (grade de galos) | `SelecionarGalo.png` |
| `menus/grids/GridVerticalGalos.tscn` | componente (grade de galos) | `SelecionarGalo.png` |

O mapeamento completo fica no campo `cobertura_tscn` de cada `medidas.json`.

## Determinismo

Duas rodadas com a mesma seed e o mesmo comando, na maquina de origem (Windows, Godot 3.6.3 win64), geraram
`medidas.json` identico nas duas resolucoes e os 30 PNGs com o mesmo sha256. Tudo abaixo e determinista; nenhum item
virou faixa (`deterministico: false` nao aparece).

Ressalvas para quem le as medidas:

- `Ringue_meio` segura o jogador no lugar ate t=30 s (posicao fixada a cada frame). Sem isso ele sairia do ringue antes.
- `Ringue_fim` antecipa o fim por tempo (contador forcado a 1 s): o desfecho desse print e EMPATE, nao o da luta real.
- A duracao e o pote da luta vem de luta real, sem fixar posicao nem forcar tempo, em dois roteiros declarados em
  `medidas.a_duracao_luta` (sem entrada; jogador apertando ataque a cada 30 frames). Esses numeros nao dependem dos prints.
- Os campos `ringue_meio` e `ringue_fim` do JSON e os `png_*` sao da captura de prints, nao da luta real.
- Achado no codigo, registrado como dado e nao corrigido: o sinal `recebeu_ataque` de `Jogador` e `Inimigo` nao esta
  conectado em `Ringue.tscn` (linhas 192-197). Por isso `ataques_recebidos_jogador` e `ataques_recebidos_inimigo` ficam
  sempre em 0, e o ramo das apostas que depende deles nunca roda. Os campos `golpes_no_*_contados_pela_captura` sao
  contagem feita pela captura ao ouvir esse sinal, e nao substituem os `ataques_recebidos_*`.

## Uso na migracao

O QA final da migracao para a Godot 4.7.2 roda o jogo migrado com as mesmas seeds e compara:

- os prints das 15 telas nas duas resolucoes com os PNGs desta pasta;
- o `medidas.json` com o da referencia (valores iniciais, racao, empurrao, ganhos e duracao da luta).

Atencao: na luta real as duas rodadas declaradas (sem entrada e ataque a cada 30 frames) terminam em PERDEU; nenhuma
cobre GANHOU. Vitoria e empate so existem como tela forcada (`LutaConcluida_vitoria`, `LutaConcluida_empate`,
`Ringue_fim`), nao como desfecho de luta medida.

Diferenca em prints ou medidas e para ser investigada: ou e regressao, ou e mudanca intencional registrada no
historico da migracao. O `game-bot` (que roda a versao 4.7.2) nao roda a referencia, por isso a comparacao e feita
sobre estes arquivos.
