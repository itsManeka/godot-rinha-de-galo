# Relatorio de paridade: referencia 3.6 x captura 4.7.2

Gerado por `test/paridade/comparar.mjs`; nao edite a mao (rodar de novo com a mesma entrada da o mesmo arquivo).

## Leitura da T12 (bloco escrito a mao; o resto do arquivo e gerado por `comparar.mjs`)

Captura do HEAD `839927c` (branch `epic/rinha-e1-migracao-e-base`), Godot 4.7.2, janela real com monitor ativo, em copia descartavel fora do repo com a autoload `CapturaRef` registrada so nela (o `project.godot` do repo nao foi tocado). Comparado com a 3.6 e com o baseline `RELATORIO-2f3519f.md` (`--aceito`). Este relatorio e da **segunda rodada**: a primeira, com a captura antiga, foi descartada (ver "Correcao da captura").

**Aviso: a correcao da captura (`test/paridade/CapturaRef.gd.txt`, `Global.proximo_campeao()` depois de `reseta_campeao()`) NAO esta commitada**; o `839927c` do nome do relatorio e o HEAD, e a captura usou o `.gd.txt` da working tree (`git status` do repo: `M test/paridade/CapturaRef.gd.txt` e este relatorio).

- Prova da T4: a captura rodou ate o fim nas duas resolucoes, exit 0, 15 PNG + `medidas.json` por resolucao (30 PNG), sem travar e **sem nenhuma linha `ERROR`/`SCRIPT ERROR` no log** (a primeira rodada tinha `ERROR: Index p_frame = -1` e `SCRIPT ERROR: ... 'get_sprite' in base 'Nil'` em `ReiDosGalos.gd:16-17`).
- Veredito mecanico: **REPROVADO** (as 24 telas estaticas passam de 1%, como no baseline; 5 falhas de categoria 1 por resolucao). Com `--aceito`: **exit 1**, 27 falhas novas ou piores que o baseline (10 campos de categoria 1 + 17 telas que subiram de %, todas por menos de 0,04 ponto, ver item 5).
- Issues (conferidas no GitHub pelo orchestrator): #5 cheats da Loja em producao, #6 golpe acerta a cada frame, #7 Rei dos Galos avanca campeao ao recarregar, #8 sorteio de galo em loop, #10 plateia aposta no galo que apanha, #12 perambular float, #13 collision_mask bit 31, #14 typos.

### Correcao da captura (T4) e o que mudou na rodada

- `campeao_reidosgalos` voltou a **0** (igual a 3.6) e a tela `ReiDosGalos.png` voltou a mostrar "Wendel / Galo 16 Bits / Forca 96 / Resistencia 32" nos dois lados (par 320x180 lido: identico em estrutura, texto e sprite). Pct 9,3194% (320x180) e 10,4761% (640x360) contra 9,3142% e 10,4844% no baseline: igual ao baseline dentro de 0,01 ponto (o 640x360 ate melhorou). A causa da rodada anterior era so a captura: desde a f641 (`66a80a1`, issue #7) o `ReiDosGalos._ready` apenas le o campeao, entao a captura precisa avancar antes de abrir a cena. Nao e regressao visivel do jogo.
- `MenuIniciar.png` 640x360: **5,7760%, igual ao baseline** (na rodada anterior deu 6,57% com a caixa de descricao preenchida por "Derrote os 5 campeoes e seus galos especiais e seja o Rei dos Galos."). Os pares 320x180 e 640x360 lidos agora mostram a caixa de descricao **vazia nos dois lados**. Causa: hover/foco do mouse do desktop sobre o botao "Rei dos galos" durante a primeira rodada (janela real); nao repete e nao e diferenca do jogo. Fica como ruido conhecido da captura com janela real; para evitar, nao mexer o mouse sobre a janela durante a rodada.

### Diferencas restantes e atribuicao

1. **Adversario diferente com a seed 633 (uma causa so)**: `inimigo.raca` = "Rhode Island Red" (3.6 e baseline: "Plymouth Rock") nas duas resolucoes e nos dois roteiros. Causa: o consumo da RNG global mudou no intervalo `2f3519f..HEAD` por **#8** (sorteio de galo em loop) e **#10** (commit `955da02`: plateia com RNG propria), conforme conferido pelo orchestrator; a sequencia da 3.6 deixou de se reproduzir. **Consequencia, nao causas separadas**: `inimigo.forca` 60 -> 90, `inimigo.resistencia` 10 -> 20, `b_empurrao.casos[0].modulo_medido` 80 -> 70 e `casos[1]` 40 -> 70 (as 2 falhas de categoria 1 em `modulo_medido`; direcao e divergencia continuam iguais), `galo_atacante`/`galo_alvo`, posicoes finais, duracao da luta (sem entrada 553 frames contra 1529; com ataque 1002 contra 2606), `pote_final` (63,98 contra 163,92), ganho da vitoria (15,99 contra 40,98; `delta_dinheiro` continua igual a 25%/10% do `pote_usado` da propria rodada) e `tempo_label_restante`. Prints: `Ringue_inicio/meio/fim` mostram o adversario vermelho onde a 3.6 mostra o claro. A parte da duracao/pote atribuivel a #12/#13 em vez do adversario nao foi separada aqui. Vira registro/issue: o comparador nao deve exigir "Plymouth Rock" nem os valores do adversario antigo (o "modulo_medido" derivado da raca deve ser lido contra o adversario da propria rodada).
2. **`ataques_recebidos_*` != 0** (3.6 sempre 0): 4.7.2 mede 3 (jogador) e 5 (inimigo) no roteiro de ataque e 3/0 sem entrada, **exatamente iguais** a `golpes_no_jogador/inimigo_contados_pela_captura` (3, 5, 3, 0). Ou seja, o contador do Ringue agora e incrementado pelo sinal de ataque, que na 3.6 nao estava conectado: causa = **sinal conectado** (a captura da 3.6 ja registrava esse achado). **#6** (golpe acerta a cada frame) so explica por que a contagem de golpes caiu (3.6: 8 e 40 golpes; 4.7.2: 3 e 5), junto com a luta mais curta do item 1; nao e a causa de o contador sair de 0. Falha de categoria 1 por expectativa velha do `comparar.mjs` ("0"): vira issue de ajuste do comparador (esses 3 campos passam a categoria 2 ou a "igual aos golpes contados").
3. **Textos**: `Racao Especial` -> `Ração Especial` (Loja), `Usar racao` -> `Usar ração` (Aviario), `Inicio` -> `Início` (LutaConcluida), conferidos nos pares 640x360. Esperado: **#14**.
4. **Campo "cheat codes" da Loja** com borda/sombra arredondada na 4.7.2 e plano na 3.6 (par da Loja 640x360). Esperado: **#5** (cheats da Loja em producao: campo estilizado/gated) ou o tema da 4.7.2 (a "sombra dos botoes" ja aceita no baseline). Nao separei as duas causas sem ler o codigo.
5. **Subida de 0,005 a 0,04 ponto das telas em relacao ao baseline** (17 telas: SelecionarGalo e _rei 320x180, LutaConcluida_* , Loja, Aviario nas duas resolucoes; ReiDosGalos 320x180 +0,005): sao os textos acentuados do item 3 e o ruido de renderizacao; nenhuma tela perdeu elemento nem ganhou elemento.
6. **Resto das telas estaticas**: quebra e passo de linha do `RichTextLabel` (barra de rolagem da 3.6 ausente na 4.7.2 no Aviario/SelecionarGalo) e sombra dos botoes, ja aceitas por olho no baseline (issue #4).
7. **Sem diferenca de #12 (perambular float) e #13 (collision_mask) visiveis nos prints**: nenhuma das duas aparece em tela estatica; so poderiam estar na duracao/posicao da luta (item 1), que nao separei.

### Leitura dos prints e limites

- Lidos a olho nesta rodada: `ReiDosGalos.png` e `MenuIniciar.png` (320x180); `MenuIniciar.png` (640x360); e, na rodada anterior, os pares 640x360 de Loja, Aviario, SelecionarGalo, LutaConcluida_vitoria/rei_vencido, Ringue_inicio/fim e ReiDosGalos (as diferencas de texto/adversario do item 1, 3, 4 valem para esses; a captura nova so mudou o ReiDosGalos e o hover do MenuIniciar, pelos pct). Os demais PNG (incluindo `MenuIniciar_sobre` e o 320x180 restante) nao foram lidos a olho.
- Os agregados sha256 nao sao comparaveis ao baseline `2f3519f` (medido antes de `Global.aplicar_semente`/`rng_plateia` na captura; ver LEIAME).

## Resumo

- Referencia: commit `e15d113`, Godot 3.6.3 (`test/referencia-3.6/`, so lida).
- Captura medida: commit `839927c`, Godot 4.7.2.
- 320x180: categoria 1 = 163 iguais, 5 com falha; categoria 2 = 108 campos (62 diferem); categoria 3 = 35 ignorados.
- 640x360: categoria 1 = 163 iguais, 5 com falha; categoria 2 = 108 campos (62 diferem); categoria 3 = 35 ignorados.
- 320x180: telas estaticas que passam o limiar de 1%: 0 de 12.
- 640x360: telas estaticas que passam o limiar de 1%: 0 de 12.
- Veredito: **REPROVADO**.
- Baseline aceito: `test/paridade/RELATORIO-2f3519f.md`; falhas novas ou piores: 27 (exit 1).

## Falhas

- [320x180] medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.ataques_recebidos_inimigo: esperado 0; difere da 3.6
- [320x180] medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.ataques_recebidos_jogador: esperado 0; difere da 3.6
- [320x180] medidas.a_duracao_luta.roteiros.sem_entrada.medido.ataques_recebidos_jogador: esperado 0; difere da 3.6
- [320x180] medidas.b_empurrao.casos[0].modulo_medido: difere da 3.6
- [320x180] medidas.b_empurrao.casos[1].modulo_medido: difere da 3.6
- [640x360] medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.ataques_recebidos_inimigo: esperado 0; difere da 3.6
- [640x360] medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.ataques_recebidos_jogador: esperado 0; difere da 3.6
- [640x360] medidas.a_duracao_luta.roteiros.sem_entrada.medido.ataques_recebidos_jogador: esperado 0; difere da 3.6
- [640x360] medidas.b_empurrao.casos[0].modulo_medido: difere da 3.6
- [640x360] medidas.b_empurrao.casos[1].modulo_medido: difere da 3.6
- [320x180] MenuIniciar.png: REPROVA (acima de 1%)
- [320x180] MenuIniciar_sobre.png: REPROVA (acima de 1%)
- [320x180] SelecionarGalo.png: REPROVA (acima de 1%)
- [320x180] SelecionarGalo_rei.png: REPROVA (acima de 1%)
- [320x180] LutaConcluida_vitoria.png: REPROVA (acima de 1%)
- [320x180] LutaConcluida_derrota.png: REPROVA (acima de 1%)
- [320x180] LutaConcluida_empate.png: REPROVA (acima de 1%)
- [320x180] LutaConcluida_rei_vencido.png: REPROVA (acima de 1%)
- [320x180] LutaConcluida_rei_derrota.png: REPROVA (acima de 1%)
- [320x180] Loja.png: REPROVA (acima de 1%)
- [320x180] Aviario.png: REPROVA (acima de 1%)
- [320x180] ReiDosGalos.png: REPROVA (acima de 1%)
- [640x360] MenuIniciar.png: REPROVA (acima de 1%)
- [640x360] MenuIniciar_sobre.png: REPROVA (acima de 1%)
- [640x360] SelecionarGalo.png: REPROVA (acima de 1%)
- [640x360] SelecionarGalo_rei.png: REPROVA (acima de 1%)
- [640x360] LutaConcluida_vitoria.png: REPROVA (acima de 1%)
- [640x360] LutaConcluida_derrota.png: REPROVA (acima de 1%)
- [640x360] LutaConcluida_empate.png: REPROVA (acima de 1%)
- [640x360] LutaConcluida_rei_vencido.png: REPROVA (acima de 1%)
- [640x360] LutaConcluida_rei_derrota.png: REPROVA (acima de 1%)
- [640x360] Loja.png: REPROVA (acima de 1%)
- [640x360] Aviario.png: REPROVA (acima de 1%)
- [640x360] ReiDosGalos.png: REPROVA (acima de 1%)

## sha256 das rodadas

Agregado = sha256 do texto com uma linha `<resolucao>/<arquivo>.png <sha256 do arquivo>` por imagem, na ordem das telas abaixo (320x180 e depois 640x360). O sha de cada PNG esta na tabela de prints.

| Rodada | Commit | Agregado dos 30 PNGs |
| --- | --- | --- |
| 3.6 (referencia) | `e15d113` | `8eb0976d779e9ba71cb148756c58fb2c449f606e933705ed6d39ffa995f500bc` |
| 4.7.2 (captura) | `839927c` | `724e2b27a07d881eff439c7cf43dff2213b7403e7f36c71e29102ae0aab63d10` |

## Primeira leitura de RNG

`inimigo.raca` com a seed 633: "Plymouth Rock" na 4.7.2 = a sequencia de RNG se reproduziu.

| Resolucao | Roteiro | 3.6 | 4.7.2 | Leitura |
| --- | --- | --- | --- | --- |
| 320x180 | `ataque_a_cada_30_frames` | `"Plymouth Rock"` | `"Rhode Island Red"` | DIFERE: medidas de RNG viram faixa (nao bloqueia) |
| 320x180 | `sem_entrada` | `"Plymouth Rock"` | `"Rhode Island Red"` | DIFERE: medidas de RNG viram faixa (nao bloqueia) |
| 640x360 | `ataque_a_cada_30_frames` | `"Plymouth Rock"` | `"Rhode Island Red"` | DIFERE: medidas de RNG viram faixa (nao bloqueia) |
| 640x360 | `sem_entrada` | `"Plymouth Rock"` | `"Rhode Island Red"` | DIFERE: medidas de RNG viram faixa (nao bloqueia) |

## Categoria 1: igualdade exata obrigatoria

Valor parseado do JSON (nao bytes). `d_ganhos.*.delta_dinheiro` = 25% / 10% / 0 do `pote_usado` da propria rodada (5000 no Rei), tolerancia 1e-4; `valor_label` de vitoria/empate = esse delta com 2 casas; `modulo_medido` = |forca_atacante - resistencia_alvo|. `projeto.*` e `valores_nulos_iniciais.*` so existem no 4.7.2 (campos novos da captura).

### 320x180

| Campo | 3.6 | 4.7.2 | Delta | Veredito |
| --- | --- | --- | --- | --- |
| `campeao_reidosgalos` | `0` | `0` | 0 | igual |
| `cobertura_tscn.menus/Apostas.tscn` | `"Ringue_inicio.png"` | `"Ringue_inicio.png"` | - | igual |
| `cobertura_tscn.menus/Aviario.tscn` | `"Aviario.png"` | `"Aviario.png"` | - | igual |
| `cobertura_tscn.menus/Loja.tscn` | `"Loja.png"` | `"Loja.png"` | - | igual |
| `cobertura_tscn.menus/LutaConcluida.tscn` | `"LutaConcluida_vitoria.png"` | `"LutaConcluida_vitoria.png"` | - | igual |
| `cobertura_tscn.menus/MenuIniciar.tscn` | `"MenuIniciar.png"` | `"MenuIniciar.png"` | - | igual |
| `cobertura_tscn.menus/PainelGalo.tscn` | `"SelecionarGalo.png"` | `"SelecionarGalo.png"` | - | igual |
| `cobertura_tscn.menus/ReiDosGalos.tscn` | `"ReiDosGalos.png"` | `"ReiDosGalos.png"` | - | igual |
| `cobertura_tscn.menus/SelecionarGalo.tscn` | `"SelecionarGalo.png"` | `"SelecionarGalo.png"` | - | igual |
| `cobertura_tscn.menus/grids/GaloPanel.tscn` | `"SelecionarGalo.png"` | `"SelecionarGalo.png"` | - | igual |
| `cobertura_tscn.menus/grids/GridVerticalGalos.tscn` | `"SelecionarGalo.png"` | `"SelecionarGalo.png"` | - | igual |
| `fps` | `60` | `60` | 0 | igual |
| `janela[0]` | `320` | `320` | 0 | igual |
| `janela[1]` | `180` | `180` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.ataques_recebidos_inimigo` | `0` | `5` | +5 | FALHA: esperado 0; difere da 3.6 |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.ataques_recebidos_jogador` | `0` | `3` | +3 | FALHA: esperado 0; difere da 3.6 |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.jogador.forca` | `90` | `90` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.jogador.pos_ini[0]` | `104` | `104` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.jogador.pos_ini[1]` | `88` | `88` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.jogador.raca` | `"Rhode Island Red"` | `"Rhode Island Red"` | - | igual |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.jogador.resistencia` | `20` | `20` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.ataques_recebidos_inimigo` | `0` | `0` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.ataques_recebidos_jogador` | `0` | `3` | +3 | FALHA: esperado 0; difere da 3.6 |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.jogador.forca` | `90` | `90` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.jogador.pos_ini[0]` | `104` | `104` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.jogador.pos_ini[1]` | `88` | `88` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.jogador.raca` | `"Rhode Island Red"` | `"Rhode Island Red"` | - | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.jogador.resistencia` | `20` | `20` | 0 | igual |
| `medidas.b_empurrao.casos[0].divergencia_modulo_menos_abs_formula` | `0` | `0` | 0 | igual |
| `medidas.b_empurrao.casos[0].modulo_medido` | `80` | `70` | -10 | FALHA: difere da 3.6 |
| `medidas.b_empurrao.casos[0].velocidade_aponta_para_longe_do_atacante` | `true` | `true` | - | igual |
| `medidas.b_empurrao.casos[1].divergencia_modulo_menos_abs_formula` | `0` | `0` | 0 | igual |
| `medidas.b_empurrao.casos[1].modulo_medido` | `40` | `70` | +30 | FALHA: difere da 3.6 |
| `medidas.b_empurrao.casos[1].velocidade_aponta_para_longe_do_atacante` | `true` | `true` | - | igual |
| `medidas.b_empurrao.casos[2].divergencia_modulo_menos_abs_formula` | `0` | `0` | 0 | igual |
| `medidas.b_empurrao.casos[2].modulo_medido` | `10` | `10` | 0 | igual |
| `medidas.b_empurrao.casos[2].velocidade_aponta_para_longe_do_atacante` | `false` | `false` | - | igual |
| `medidas.b_empurrao.casos[3].divergencia_modulo_menos_abs_formula` | `0` | `0` | 0 | igual |
| `medidas.b_empurrao.casos[3].modulo_medido` | `10` | `10` | 0 | igual |
| `medidas.b_empurrao.casos[3].velocidade_aponta_para_longe_do_atacante` | `false` | `false` | - | igual |
| `medidas.c_pote.pote_inicial_medido` | `40` | `40` | 0 | igual |
| `medidas.d_ganhos.casos.derrota.delta_dinheiro` | `0` | `0` | 0 | igual |
| `medidas.d_ganhos.casos.derrota.titulo` | `"Derrota!"` | `"Derrota!"` | - | igual |
| `medidas.d_ganhos.casos.derrota.valor_label` | `"0.00"` | `"0.00"` | - | igual |
| `medidas.d_ganhos.casos.derrota.valor_label_visivel` | `true` | `true` | - | igual |
| `medidas.d_ganhos.casos.empate.delta_dinheiro` | `16.392132` | `6.39780437993065` | -9.99433 | igual |
| `medidas.d_ganhos.casos.empate.titulo` | `"Empate!"` | `"Empate!"` | - | igual |
| `medidas.d_ganhos.casos.empate.valor_label` | `"16.39"` | `"6.40"` | - | igual |
| `medidas.d_ganhos.casos.empate.valor_label_visivel` | `true` | `true` | - | igual |
| `medidas.d_ganhos.casos.rei_derrota.delta_dinheiro` | `0` | `0` | 0 | igual |
| `medidas.d_ganhos.casos.rei_derrota.titulo` | `"Derrota! Volte quando estiver mais forte."` | `"Derrota! Volte quando estiver mais forte."` | - | igual |
| `medidas.d_ganhos.casos.rei_derrota.valor_label` | `"20.00"` | `"20.00"` | - | igual |
| `medidas.d_ganhos.casos.rei_derrota.valor_label_visivel` | `false` | `false` | - | igual |
| `medidas.d_ganhos.casos.rei_vencido.delta_dinheiro` | `5000` | `5000` | 0 | igual |
| `medidas.d_ganhos.casos.rei_vencido.titulo` | `"Você venceu os campeões e agora é o Rei dos Galos!"` | `"Você venceu os campeões e agora é o Rei dos Galos!"` | - | igual |
| `medidas.d_ganhos.casos.rei_vencido.valor_label` | `"5000.00"` | `"5000.00"` | - | igual |
| `medidas.d_ganhos.casos.rei_vencido.valor_label_visivel` | `true` | `true` | - | igual |
| `medidas.d_ganhos.casos.vitoria.delta_dinheiro` | `40.980329` | `15.9945109498266` | -24.9858 | igual |
| `medidas.d_ganhos.casos.vitoria.titulo` | `"Vitória!"` | `"Vitória!"` | - | igual |
| `medidas.d_ganhos.casos.vitoria.valor_label` | `"40.98"` | `"15.99"` | - | igual |
| `medidas.d_ganhos.casos.vitoria.valor_label_visivel` | `true` | `true` | - | igual |
| `medidas.e_valores_iniciais.dinheiro_inicial.confere` | `true` | `true` | - | igual |
| `medidas.e_valores_iniciais.dinheiro_inicial.esperado` | `160` | `160` | 0 | igual |
| `medidas.e_valores_iniciais.dinheiro_inicial.valor` | `160` | `160` | 0 | igual |
| `medidas.e_valores_iniciais.entrada.botao_desabilitado_com_19_99` | `true` | `true` | - | igual |
| `medidas.e_valores_iniciais.entrada.botao_desabilitado_com_20_00` | `false` | `false` | - | igual |
| `medidas.e_valores_iniciais.entrada.esperado` | `20` | `20` | 0 | igual |
| `medidas.e_valores_iniciais.entrada.valor` | `20` | `20` | 0 | igual |
| `medidas.e_valores_iniciais.galo_inicial.forca` | `90` | `90` | 0 | igual |
| `medidas.e_valores_iniciais.galo_inicial.raca` | `"Rhode Island Red"` | `"Rhode Island Red"` | - | igual |
| `medidas.e_valores_iniciais.galo_inicial.resistencia` | `20` | `20` | 0 | igual |
| `medidas.e_valores_iniciais.galo_inicial.velocidade_maxima` | `80` | `80` | 0 | igual |
| `medidas.e_valores_iniciais.precos_loja.esperado[0]` | `200` | `200` | 0 | igual |
| `medidas.e_valores_iniciais.precos_loja.esperado[1]` | `500` | `500` | 0 | igual |
| `medidas.e_valores_iniciais.precos_loja.esperado[2]` | `100` | `100` | 0 | igual |
| `medidas.e_valores_iniciais.precos_loja.galo_especial` | `500` | `500` | 0 | igual |
| `medidas.e_valores_iniciais.precos_loja.galo_normal` | `200` | `200` | 0 | igual |
| `medidas.e_valores_iniciais.precos_loja.racao` | `100` | `100` | 0 | igual |
| `medidas.e_valores_iniciais.precos_loja.texto_galo_especial` | `"R$ 500.00"` | `"R$ 500.00"` | - | igual |
| `medidas.e_valores_iniciais.precos_loja.texto_galo_normal` | `"R$ 200.00"` | `"R$ 200.00"` | - | igual |
| `medidas.e_valores_iniciais.precos_loja.texto_racao` | `"R$ 100.00"` | `"R$ 100.00"` | - | igual |
| `medidas.f_racao.antes.forca` | `90` | `90` | 0 | igual |
| `medidas.f_racao.antes.resistencia` | `20` | `20` | 0 | igual |
| `medidas.f_racao.antes.velocidade_maxima` | `80` | `80` | 0 | igual |
| `medidas.f_racao.conta_2a` | `"forca 99 + int(99*0.1 = 9.9) = 99 + 9 = 108 (sem truncar seria 108...` | `"forca 99 + int(99*0.1 = 9.9) = 99 + 9 = 108 (sem truncar seria 108...` | - | igual |
| `medidas.f_racao.depois_1a_racao.forca` | `99` | `99` | 0 | igual |
| `medidas.f_racao.depois_1a_racao.resistencia` | `22` | `22` | 0 | igual |
| `medidas.f_racao.depois_1a_racao.velocidade_maxima` | `88` | `88` | 0 | igual |
| `medidas.f_racao.depois_2a_racao.forca` | `108` | `108` | 0 | igual |
| `medidas.f_racao.depois_2a_racao.resistencia` | `24` | `24` | 0 | igual |
| `medidas.f_racao.depois_2a_racao.velocidade_maxima` | `96` | `96` | 0 | igual |
| `medidas.f_racao.esperado_1a.forca` | `99` | `99` | 0 | igual |
| `medidas.f_racao.esperado_1a.resistencia` | `22` | `22` | 0 | igual |
| `medidas.f_racao.esperado_1a.velocidade_maxima` | `88` | `88` | 0 | igual |
| `medidas.f_racao.esperado_2a_com_truncamento.forca` | `108` | `108` | 0 | igual |
| `medidas.f_racao.esperado_2a_com_truncamento.resistencia` | `24` | `24` | 0 | igual |
| `medidas.f_racao.esperado_2a_com_truncamento.velocidade_maxima` | `96` | `96` | 0 | igual |
| `medidas.f_racao.raca` | `"Rhode Island Red"` | `"Rhode Island Red"` | - | igual |
| `png_Aviario.erro` | `0` | `0` | 0 | igual |
| `png_Aviario.h` | `180` | `180` | 0 | igual |
| `png_Aviario.w` | `320` | `320` | 0 | igual |
| `png_Loja.erro` | `0` | `0` | 0 | igual |
| `png_Loja.h` | `180` | `180` | 0 | igual |
| `png_Loja.w` | `320` | `320` | 0 | igual |
| `png_LutaConcluida_derrota.erro` | `0` | `0` | 0 | igual |
| `png_LutaConcluida_derrota.h` | `180` | `180` | 0 | igual |
| `png_LutaConcluida_derrota.w` | `320` | `320` | 0 | igual |
| `png_LutaConcluida_empate.erro` | `0` | `0` | 0 | igual |
| `png_LutaConcluida_empate.h` | `180` | `180` | 0 | igual |
| `png_LutaConcluida_empate.w` | `320` | `320` | 0 | igual |
| `png_LutaConcluida_rei_derrota.erro` | `0` | `0` | 0 | igual |
| `png_LutaConcluida_rei_derrota.h` | `180` | `180` | 0 | igual |
| `png_LutaConcluida_rei_derrota.w` | `320` | `320` | 0 | igual |
| `png_LutaConcluida_rei_vencido.erro` | `0` | `0` | 0 | igual |
| `png_LutaConcluida_rei_vencido.h` | `180` | `180` | 0 | igual |
| `png_LutaConcluida_rei_vencido.w` | `320` | `320` | 0 | igual |
| `png_LutaConcluida_vitoria.erro` | `0` | `0` | 0 | igual |
| `png_LutaConcluida_vitoria.h` | `180` | `180` | 0 | igual |
| `png_LutaConcluida_vitoria.w` | `320` | `320` | 0 | igual |
| `png_MenuIniciar.erro` | `0` | `0` | 0 | igual |
| `png_MenuIniciar.h` | `180` | `180` | 0 | igual |
| `png_MenuIniciar.w` | `320` | `320` | 0 | igual |
| `png_MenuIniciar_sobre.erro` | `0` | `0` | 0 | igual |
| `png_MenuIniciar_sobre.h` | `180` | `180` | 0 | igual |
| `png_MenuIniciar_sobre.w` | `320` | `320` | 0 | igual |
| `png_ReiDosGalos.erro` | `0` | `0` | 0 | igual |
| `png_ReiDosGalos.h` | `180` | `180` | 0 | igual |
| `png_ReiDosGalos.w` | `320` | `320` | 0 | igual |
| `png_Ringue_fim.erro` | `0` | `0` | 0 | igual |
| `png_Ringue_fim.h` | `180` | `180` | 0 | igual |
| `png_Ringue_fim.w` | `320` | `320` | 0 | igual |
| `png_Ringue_inicio.erro` | `0` | `0` | 0 | igual |
| `png_Ringue_inicio.h` | `180` | `180` | 0 | igual |
| `png_Ringue_inicio.w` | `320` | `320` | 0 | igual |
| `png_Ringue_meio.erro` | `0` | `0` | 0 | igual |
| `png_Ringue_meio.h` | `180` | `180` | 0 | igual |
| `png_Ringue_meio.w` | `320` | `320` | 0 | igual |
| `png_SelecionarGalo.erro` | `0` | `0` | 0 | igual |
| `png_SelecionarGalo.h` | `180` | `180` | 0 | igual |
| `png_SelecionarGalo.w` | `320` | `320` | 0 | igual |
| `png_SelecionarGalo_rei.erro` | `0` | `0` | 0 | igual |
| `png_SelecionarGalo_rei.h` | `180` | `180` | 0 | igual |
| `png_SelecionarGalo_rei.w` | `320` | `320` | 0 | igual |
| `pngs[0]` | `"MenuIniciar"` | `"MenuIniciar"` | - | igual |
| `pngs[1]` | `"MenuIniciar_sobre"` | `"MenuIniciar_sobre"` | - | igual |
| `pngs[2]` | `"SelecionarGalo"` | `"SelecionarGalo"` | - | igual |
| `pngs[3]` | `"SelecionarGalo_rei"` | `"SelecionarGalo_rei"` | - | igual |
| `pngs[4]` | `"Ringue_inicio"` | `"Ringue_inicio"` | - | igual |
| `pngs[5]` | `"Ringue_meio"` | `"Ringue_meio"` | - | igual |
| `pngs[6]` | `"Ringue_fim"` | `"Ringue_fim"` | - | igual |
| `pngs[7]` | `"LutaConcluida_vitoria"` | `"LutaConcluida_vitoria"` | - | igual |
| `pngs[8]` | `"LutaConcluida_derrota"` | `"LutaConcluida_derrota"` | - | igual |
| `pngs[9]` | `"LutaConcluida_empate"` | `"LutaConcluida_empate"` | - | igual |
| `pngs[10]` | `"LutaConcluida_rei_vencido"` | `"LutaConcluida_rei_vencido"` | - | igual |
| `pngs[11]` | `"LutaConcluida_rei_derrota"` | `"LutaConcluida_rei_derrota"` | - | igual |
| `pngs[12]` | `"Loja"` | `"Loja"` | - | igual |
| `pngs[13]` | `"Aviario"` | `"Aviario"` | - | igual |
| `pngs[14]` | `"ReiDosGalos"` | `"ReiDosGalos"` | - | igual |
| `projeto.viewport_height` | `(ausente)` | `180` | - | igual |
| `projeto.viewport_width` | `(ausente)` | `320` | - | igual |
| `ringue_fim.label_fim` | `true` | `true` | - | igual |
| `ringue_fim.resultado` | `2` | `2` | 0 | igual |
| `ringue_meio.tempo` | `30` | `30` | 0 | igual |
| `ringue_meio.terminou_antes` | `false` | `false` | - | igual |
| `seed` | `633` | `633` | 0 | igual |
| `valores_nulos_iniciais.Global.resultado_luta` | `(ausente)` | `null` | - | igual |
| `valores_nulos_iniciais.Global.tipo_luta_iniciado` | `(ausente)` | `null` | - | igual |
| `valores_nulos_iniciais.Ringue.resultado_luta` | `(ausente)` | `null` | - | igual |

### 640x360

| Campo | 3.6 | 4.7.2 | Delta | Veredito |
| --- | --- | --- | --- | --- |
| `campeao_reidosgalos` | `0` | `0` | 0 | igual |
| `cobertura_tscn.menus/Apostas.tscn` | `"Ringue_inicio.png"` | `"Ringue_inicio.png"` | - | igual |
| `cobertura_tscn.menus/Aviario.tscn` | `"Aviario.png"` | `"Aviario.png"` | - | igual |
| `cobertura_tscn.menus/Loja.tscn` | `"Loja.png"` | `"Loja.png"` | - | igual |
| `cobertura_tscn.menus/LutaConcluida.tscn` | `"LutaConcluida_vitoria.png"` | `"LutaConcluida_vitoria.png"` | - | igual |
| `cobertura_tscn.menus/MenuIniciar.tscn` | `"MenuIniciar.png"` | `"MenuIniciar.png"` | - | igual |
| `cobertura_tscn.menus/PainelGalo.tscn` | `"SelecionarGalo.png"` | `"SelecionarGalo.png"` | - | igual |
| `cobertura_tscn.menus/ReiDosGalos.tscn` | `"ReiDosGalos.png"` | `"ReiDosGalos.png"` | - | igual |
| `cobertura_tscn.menus/SelecionarGalo.tscn` | `"SelecionarGalo.png"` | `"SelecionarGalo.png"` | - | igual |
| `cobertura_tscn.menus/grids/GaloPanel.tscn` | `"SelecionarGalo.png"` | `"SelecionarGalo.png"` | - | igual |
| `cobertura_tscn.menus/grids/GridVerticalGalos.tscn` | `"SelecionarGalo.png"` | `"SelecionarGalo.png"` | - | igual |
| `fps` | `60` | `60` | 0 | igual |
| `janela[0]` | `640` | `640` | 0 | igual |
| `janela[1]` | `360` | `360` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.ataques_recebidos_inimigo` | `0` | `5` | +5 | FALHA: esperado 0; difere da 3.6 |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.ataques_recebidos_jogador` | `0` | `3` | +3 | FALHA: esperado 0; difere da 3.6 |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.jogador.forca` | `90` | `90` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.jogador.pos_ini[0]` | `104` | `104` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.jogador.pos_ini[1]` | `88` | `88` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.jogador.raca` | `"Rhode Island Red"` | `"Rhode Island Red"` | - | igual |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.jogador.resistencia` | `20` | `20` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.ataques_recebidos_inimigo` | `0` | `0` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.ataques_recebidos_jogador` | `0` | `3` | +3 | FALHA: esperado 0; difere da 3.6 |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.jogador.forca` | `90` | `90` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.jogador.pos_ini[0]` | `104` | `104` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.jogador.pos_ini[1]` | `88` | `88` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.jogador.raca` | `"Rhode Island Red"` | `"Rhode Island Red"` | - | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.jogador.resistencia` | `20` | `20` | 0 | igual |
| `medidas.b_empurrao.casos[0].divergencia_modulo_menos_abs_formula` | `0` | `0` | 0 | igual |
| `medidas.b_empurrao.casos[0].modulo_medido` | `80` | `70` | -10 | FALHA: difere da 3.6 |
| `medidas.b_empurrao.casos[0].velocidade_aponta_para_longe_do_atacante` | `true` | `true` | - | igual |
| `medidas.b_empurrao.casos[1].divergencia_modulo_menos_abs_formula` | `0` | `0` | 0 | igual |
| `medidas.b_empurrao.casos[1].modulo_medido` | `40` | `70` | +30 | FALHA: difere da 3.6 |
| `medidas.b_empurrao.casos[1].velocidade_aponta_para_longe_do_atacante` | `true` | `true` | - | igual |
| `medidas.b_empurrao.casos[2].divergencia_modulo_menos_abs_formula` | `0` | `0` | 0 | igual |
| `medidas.b_empurrao.casos[2].modulo_medido` | `10` | `10` | 0 | igual |
| `medidas.b_empurrao.casos[2].velocidade_aponta_para_longe_do_atacante` | `false` | `false` | - | igual |
| `medidas.b_empurrao.casos[3].divergencia_modulo_menos_abs_formula` | `0` | `0` | 0 | igual |
| `medidas.b_empurrao.casos[3].modulo_medido` | `10` | `10` | 0 | igual |
| `medidas.b_empurrao.casos[3].velocidade_aponta_para_longe_do_atacante` | `false` | `false` | - | igual |
| `medidas.c_pote.pote_inicial_medido` | `40` | `40` | 0 | igual |
| `medidas.d_ganhos.casos.derrota.delta_dinheiro` | `0` | `0` | 0 | igual |
| `medidas.d_ganhos.casos.derrota.titulo` | `"Derrota!"` | `"Derrota!"` | - | igual |
| `medidas.d_ganhos.casos.derrota.valor_label` | `"0.00"` | `"0.00"` | - | igual |
| `medidas.d_ganhos.casos.derrota.valor_label_visivel` | `true` | `true` | - | igual |
| `medidas.d_ganhos.casos.empate.delta_dinheiro` | `16.392132` | `6.39780437993065` | -9.99433 | igual |
| `medidas.d_ganhos.casos.empate.titulo` | `"Empate!"` | `"Empate!"` | - | igual |
| `medidas.d_ganhos.casos.empate.valor_label` | `"16.39"` | `"6.40"` | - | igual |
| `medidas.d_ganhos.casos.empate.valor_label_visivel` | `true` | `true` | - | igual |
| `medidas.d_ganhos.casos.rei_derrota.delta_dinheiro` | `0` | `0` | 0 | igual |
| `medidas.d_ganhos.casos.rei_derrota.titulo` | `"Derrota! Volte quando estiver mais forte."` | `"Derrota! Volte quando estiver mais forte."` | - | igual |
| `medidas.d_ganhos.casos.rei_derrota.valor_label` | `"20.00"` | `"20.00"` | - | igual |
| `medidas.d_ganhos.casos.rei_derrota.valor_label_visivel` | `false` | `false` | - | igual |
| `medidas.d_ganhos.casos.rei_vencido.delta_dinheiro` | `5000` | `5000` | 0 | igual |
| `medidas.d_ganhos.casos.rei_vencido.titulo` | `"Você venceu os campeões e agora é o Rei dos Galos!"` | `"Você venceu os campeões e agora é o Rei dos Galos!"` | - | igual |
| `medidas.d_ganhos.casos.rei_vencido.valor_label` | `"5000.00"` | `"5000.00"` | - | igual |
| `medidas.d_ganhos.casos.rei_vencido.valor_label_visivel` | `true` | `true` | - | igual |
| `medidas.d_ganhos.casos.vitoria.delta_dinheiro` | `40.980329` | `15.9945109498266` | -24.9858 | igual |
| `medidas.d_ganhos.casos.vitoria.titulo` | `"Vitória!"` | `"Vitória!"` | - | igual |
| `medidas.d_ganhos.casos.vitoria.valor_label` | `"40.98"` | `"15.99"` | - | igual |
| `medidas.d_ganhos.casos.vitoria.valor_label_visivel` | `true` | `true` | - | igual |
| `medidas.e_valores_iniciais.dinheiro_inicial.confere` | `true` | `true` | - | igual |
| `medidas.e_valores_iniciais.dinheiro_inicial.esperado` | `160` | `160` | 0 | igual |
| `medidas.e_valores_iniciais.dinheiro_inicial.valor` | `160` | `160` | 0 | igual |
| `medidas.e_valores_iniciais.entrada.botao_desabilitado_com_19_99` | `true` | `true` | - | igual |
| `medidas.e_valores_iniciais.entrada.botao_desabilitado_com_20_00` | `false` | `false` | - | igual |
| `medidas.e_valores_iniciais.entrada.esperado` | `20` | `20` | 0 | igual |
| `medidas.e_valores_iniciais.entrada.valor` | `20` | `20` | 0 | igual |
| `medidas.e_valores_iniciais.galo_inicial.forca` | `90` | `90` | 0 | igual |
| `medidas.e_valores_iniciais.galo_inicial.raca` | `"Rhode Island Red"` | `"Rhode Island Red"` | - | igual |
| `medidas.e_valores_iniciais.galo_inicial.resistencia` | `20` | `20` | 0 | igual |
| `medidas.e_valores_iniciais.galo_inicial.velocidade_maxima` | `80` | `80` | 0 | igual |
| `medidas.e_valores_iniciais.precos_loja.esperado[0]` | `200` | `200` | 0 | igual |
| `medidas.e_valores_iniciais.precos_loja.esperado[1]` | `500` | `500` | 0 | igual |
| `medidas.e_valores_iniciais.precos_loja.esperado[2]` | `100` | `100` | 0 | igual |
| `medidas.e_valores_iniciais.precos_loja.galo_especial` | `500` | `500` | 0 | igual |
| `medidas.e_valores_iniciais.precos_loja.galo_normal` | `200` | `200` | 0 | igual |
| `medidas.e_valores_iniciais.precos_loja.racao` | `100` | `100` | 0 | igual |
| `medidas.e_valores_iniciais.precos_loja.texto_galo_especial` | `"R$ 500.00"` | `"R$ 500.00"` | - | igual |
| `medidas.e_valores_iniciais.precos_loja.texto_galo_normal` | `"R$ 200.00"` | `"R$ 200.00"` | - | igual |
| `medidas.e_valores_iniciais.precos_loja.texto_racao` | `"R$ 100.00"` | `"R$ 100.00"` | - | igual |
| `medidas.f_racao.antes.forca` | `90` | `90` | 0 | igual |
| `medidas.f_racao.antes.resistencia` | `20` | `20` | 0 | igual |
| `medidas.f_racao.antes.velocidade_maxima` | `80` | `80` | 0 | igual |
| `medidas.f_racao.conta_2a` | `"forca 99 + int(99*0.1 = 9.9) = 99 + 9 = 108 (sem truncar seria 108...` | `"forca 99 + int(99*0.1 = 9.9) = 99 + 9 = 108 (sem truncar seria 108...` | - | igual |
| `medidas.f_racao.depois_1a_racao.forca` | `99` | `99` | 0 | igual |
| `medidas.f_racao.depois_1a_racao.resistencia` | `22` | `22` | 0 | igual |
| `medidas.f_racao.depois_1a_racao.velocidade_maxima` | `88` | `88` | 0 | igual |
| `medidas.f_racao.depois_2a_racao.forca` | `108` | `108` | 0 | igual |
| `medidas.f_racao.depois_2a_racao.resistencia` | `24` | `24` | 0 | igual |
| `medidas.f_racao.depois_2a_racao.velocidade_maxima` | `96` | `96` | 0 | igual |
| `medidas.f_racao.esperado_1a.forca` | `99` | `99` | 0 | igual |
| `medidas.f_racao.esperado_1a.resistencia` | `22` | `22` | 0 | igual |
| `medidas.f_racao.esperado_1a.velocidade_maxima` | `88` | `88` | 0 | igual |
| `medidas.f_racao.esperado_2a_com_truncamento.forca` | `108` | `108` | 0 | igual |
| `medidas.f_racao.esperado_2a_com_truncamento.resistencia` | `24` | `24` | 0 | igual |
| `medidas.f_racao.esperado_2a_com_truncamento.velocidade_maxima` | `96` | `96` | 0 | igual |
| `medidas.f_racao.raca` | `"Rhode Island Red"` | `"Rhode Island Red"` | - | igual |
| `png_Aviario.erro` | `0` | `0` | 0 | igual |
| `png_Aviario.h` | `360` | `360` | 0 | igual |
| `png_Aviario.w` | `640` | `640` | 0 | igual |
| `png_Loja.erro` | `0` | `0` | 0 | igual |
| `png_Loja.h` | `360` | `360` | 0 | igual |
| `png_Loja.w` | `640` | `640` | 0 | igual |
| `png_LutaConcluida_derrota.erro` | `0` | `0` | 0 | igual |
| `png_LutaConcluida_derrota.h` | `360` | `360` | 0 | igual |
| `png_LutaConcluida_derrota.w` | `640` | `640` | 0 | igual |
| `png_LutaConcluida_empate.erro` | `0` | `0` | 0 | igual |
| `png_LutaConcluida_empate.h` | `360` | `360` | 0 | igual |
| `png_LutaConcluida_empate.w` | `640` | `640` | 0 | igual |
| `png_LutaConcluida_rei_derrota.erro` | `0` | `0` | 0 | igual |
| `png_LutaConcluida_rei_derrota.h` | `360` | `360` | 0 | igual |
| `png_LutaConcluida_rei_derrota.w` | `640` | `640` | 0 | igual |
| `png_LutaConcluida_rei_vencido.erro` | `0` | `0` | 0 | igual |
| `png_LutaConcluida_rei_vencido.h` | `360` | `360` | 0 | igual |
| `png_LutaConcluida_rei_vencido.w` | `640` | `640` | 0 | igual |
| `png_LutaConcluida_vitoria.erro` | `0` | `0` | 0 | igual |
| `png_LutaConcluida_vitoria.h` | `360` | `360` | 0 | igual |
| `png_LutaConcluida_vitoria.w` | `640` | `640` | 0 | igual |
| `png_MenuIniciar.erro` | `0` | `0` | 0 | igual |
| `png_MenuIniciar.h` | `360` | `360` | 0 | igual |
| `png_MenuIniciar.w` | `640` | `640` | 0 | igual |
| `png_MenuIniciar_sobre.erro` | `0` | `0` | 0 | igual |
| `png_MenuIniciar_sobre.h` | `360` | `360` | 0 | igual |
| `png_MenuIniciar_sobre.w` | `640` | `640` | 0 | igual |
| `png_ReiDosGalos.erro` | `0` | `0` | 0 | igual |
| `png_ReiDosGalos.h` | `360` | `360` | 0 | igual |
| `png_ReiDosGalos.w` | `640` | `640` | 0 | igual |
| `png_Ringue_fim.erro` | `0` | `0` | 0 | igual |
| `png_Ringue_fim.h` | `360` | `360` | 0 | igual |
| `png_Ringue_fim.w` | `640` | `640` | 0 | igual |
| `png_Ringue_inicio.erro` | `0` | `0` | 0 | igual |
| `png_Ringue_inicio.h` | `360` | `360` | 0 | igual |
| `png_Ringue_inicio.w` | `640` | `640` | 0 | igual |
| `png_Ringue_meio.erro` | `0` | `0` | 0 | igual |
| `png_Ringue_meio.h` | `360` | `360` | 0 | igual |
| `png_Ringue_meio.w` | `640` | `640` | 0 | igual |
| `png_SelecionarGalo.erro` | `0` | `0` | 0 | igual |
| `png_SelecionarGalo.h` | `360` | `360` | 0 | igual |
| `png_SelecionarGalo.w` | `640` | `640` | 0 | igual |
| `png_SelecionarGalo_rei.erro` | `0` | `0` | 0 | igual |
| `png_SelecionarGalo_rei.h` | `360` | `360` | 0 | igual |
| `png_SelecionarGalo_rei.w` | `640` | `640` | 0 | igual |
| `pngs[0]` | `"MenuIniciar"` | `"MenuIniciar"` | - | igual |
| `pngs[1]` | `"MenuIniciar_sobre"` | `"MenuIniciar_sobre"` | - | igual |
| `pngs[2]` | `"SelecionarGalo"` | `"SelecionarGalo"` | - | igual |
| `pngs[3]` | `"SelecionarGalo_rei"` | `"SelecionarGalo_rei"` | - | igual |
| `pngs[4]` | `"Ringue_inicio"` | `"Ringue_inicio"` | - | igual |
| `pngs[5]` | `"Ringue_meio"` | `"Ringue_meio"` | - | igual |
| `pngs[6]` | `"Ringue_fim"` | `"Ringue_fim"` | - | igual |
| `pngs[7]` | `"LutaConcluida_vitoria"` | `"LutaConcluida_vitoria"` | - | igual |
| `pngs[8]` | `"LutaConcluida_derrota"` | `"LutaConcluida_derrota"` | - | igual |
| `pngs[9]` | `"LutaConcluida_empate"` | `"LutaConcluida_empate"` | - | igual |
| `pngs[10]` | `"LutaConcluida_rei_vencido"` | `"LutaConcluida_rei_vencido"` | - | igual |
| `pngs[11]` | `"LutaConcluida_rei_derrota"` | `"LutaConcluida_rei_derrota"` | - | igual |
| `pngs[12]` | `"Loja"` | `"Loja"` | - | igual |
| `pngs[13]` | `"Aviario"` | `"Aviario"` | - | igual |
| `pngs[14]` | `"ReiDosGalos"` | `"ReiDosGalos"` | - | igual |
| `projeto.viewport_height` | `(ausente)` | `180` | - | igual |
| `projeto.viewport_width` | `(ausente)` | `320` | - | igual |
| `ringue_fim.label_fim` | `true` | `true` | - | igual |
| `ringue_fim.resultado` | `2` | `2` | 0 | igual |
| `ringue_meio.tempo` | `30` | `30` | 0 | igual |
| `ringue_meio.terminou_antes` | `false` | `false` | - | igual |
| `seed` | `633` | `633` | 0 | igual |
| `valores_nulos_iniciais.Global.resultado_luta` | `(ausente)` | `null` | - | igual |
| `valores_nulos_iniciais.Global.tipo_luta_iniciado` | `(ausente)` | `null` | - | igual |
| `valores_nulos_iniciais.Ringue.resultado_luta` | `(ausente)` | `null` | - | igual |

## Categoria 2: registrado, sem bloquear (RNG, fisica e campo fora das listas 1 e 3)

Campo desconhecido cai aqui e nunca e ignorado. A 3.6 grava floats com 6 casas; diferenca de ate 1e-6 e arredondamento. Cada diferenca restante e esperada (RNG/fisica) e vira issue ou justificativa "dentro da faixa registrada" na revisao.

### 320x180

| Campo | 3.6 | 4.7.2 | Delta | Veredito |
| --- | --- | --- | --- | --- |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.descricao` | `"jogador parado, acao ataque pressionada nos frames de fisica multi...` | `"jogador parado, acao ataque pressionada nos frames de fisica multi...` | - | igual |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.aposta_adv` | `139.944408` | `45.3550243200595` | -94.5894 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.aposta_galo` | `110.16332` | `51.7311242751151` | -58.4322 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.frames_fisica` | `2606` | `1002` | -1604 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.frames_fisica_engine` | `2606` | `1002` | -1604 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.golpes_no_inimigo_contados_pela_captura` | `40` | `5` | -35 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.golpes_no_jogador_contados_pela_captura` | `8` | `3` | -5 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.inimigo.forca` | `60` | `90` | +30 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.inimigo.pos_fim[0]` | `95.015976` | `111.025909423828` | +16.0099 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.inimigo.pos_fim[1]` | `106.737297` | `76.6028747558594` | -30.1344 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.inimigo.pos_ini[0]` | `216.316849` | `215.583847045898` | -0.733002 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.inimigo.pos_ini[1]` | `88.270584` | `88.0208435058594` | -0.24974 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.inimigo.raca` | `"Plymouth Rock"` | `"Rhode Island Red"` | - | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.inimigo.resistencia` | `10` | `20` | +10 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.jogador.pos_fim[0]` | `77.938477` | `82.8284301757813` | +4.88995 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.jogador.pos_fim[1]` | `92.74939` | `62.860782623291` | -29.8886 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.limite_atingido` | `false` | `false` | - | igual |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.pote_final` | `250.107728` | `97.0861485951746` | -153.022 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.pote_inicial` | `40` | `40` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.resultado` | `"PERDEU"` | `"PERDEU"` | - | igual |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.segundos` | `43.433333` | `16.7` | -26.7333 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.tempo_label_restante` | `17` | `44` | +27 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.terminou` | `true` | `true` | - | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.descricao` | `"jogador sem nenhuma entrada (nenhuma acao pressionada); posicao na...` | `"jogador sem nenhuma entrada (nenhuma acao pressionada); posicao na...` | - | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.aposta_adv` | `90.107061` | `36.6966355719595` | -53.4104 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.aposta_galo` | `73.814257` | `27.2814082273469` | -46.5328 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.frames_fisica` | `1529` | `553` | -976 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.frames_fisica_engine` | `1529` | `553` | -976 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.golpes_no_inimigo_contados_pela_captura` | `0` | `0` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.golpes_no_jogador_contados_pela_captura` | `7` | `3` | -4 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.inimigo.forca` | `60` | `90` | +30 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.inimigo.pos_fim[0]` | `99.944412` | `95.8150787353516` | -4.12933 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.inimigo.pos_fim[1]` | `84.454544` | `98.9593124389648` | +14.5048 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.inimigo.pos_ini[0]` | `216.316849` | `215.583847045898` | -0.733002 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.inimigo.pos_ini[1]` | `88.270584` | `88.0208435058594` | -0.24974 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.inimigo.raca` | `"Plymouth Rock"` | `"Rhode Island Red"` | - | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.inimigo.resistencia` | `10` | `20` | +10 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.jogador.pos_fim[0]` | `78.890907` | `77.8862152099609` | -1.00469 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.jogador.pos_fim[1]` | `92.904732` | `81.5586929321289` | -11.346 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.limite_atingido` | `false` | `false` | - | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.pote_final` | `163.921318` | `63.9780437993064` | -99.9433 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.pote_inicial` | `40` | `40` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.resultado` | `"PERDEU"` | `"PERDEU"` | - | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.segundos` | `25.483333` | `9.21666666666667` | -16.2667 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.tempo_label_restante` | `35` | `51` | +16 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.terminou` | `true` | `true` | - | igual |
| `medidas.a_duracao_luta.seed_reaplicada_antes_de_cada_luta` | `633` | `633` | 0 | igual |
| `medidas.a_duracao_luta.unidade` | `"frames de fisica; fps = 60"` | `"frames de fisica; fps = 60"` | - | igual |
| `medidas.b_empurrao.casos[0].atacante` | `"jogador"` | `"jogador"` | - | igual |
| `medidas.b_empurrao.casos[0].forca_atacante` | `90` | `90` | 0 | igual |
| `medidas.b_empurrao.casos[0].formula_forca_menos_resistencia` | `80` | `70` | -10 | difere (registrado) |
| `medidas.b_empurrao.casos[0].galo_alvo` | `"Plymouth Rock"` | `"Rhode Island Red"` | - | difere (registrado) |
| `medidas.b_empurrao.casos[0].galo_atacante` | `"Rhode Island Red"` | `"Rhode Island Red"` | - | igual |
| `medidas.b_empurrao.casos[0].resistencia_alvo` | `10` | `20` | +10 | difere (registrado) |
| `medidas.b_empurrao.casos[0].resistencia_forcada_em_memoria` | `false` | `false` | - | igual |
| `medidas.b_empurrao.casos[0].vetor_velocidade[0]` | `79.999763` | `70` | -9.99976 | difere (registrado) |
| `medidas.b_empurrao.casos[0].vetor_velocidade[1]` | `0.192729` | `0.0130757763981819` | -0.179653 | difere (registrado) |
| `medidas.b_empurrao.casos[1].atacante` | `"inimigo"` | `"inimigo"` | - | igual |
| `medidas.b_empurrao.casos[1].forca_atacante` | `60` | `90` | +30 | difere (registrado) |
| `medidas.b_empurrao.casos[1].formula_forca_menos_resistencia` | `40` | `70` | +30 | difere (registrado) |
| `medidas.b_empurrao.casos[1].galo_alvo` | `"Rhode Island Red"` | `"Rhode Island Red"` | - | igual |
| `medidas.b_empurrao.casos[1].galo_atacante` | `"Plymouth Rock"` | `"Rhode Island Red"` | - | difere (registrado) |
| `medidas.b_empurrao.casos[1].resistencia_alvo` | `20` | `20` | 0 | igual |
| `medidas.b_empurrao.casos[1].resistencia_forcada_em_memoria` | `false` | `false` | - | igual |
| `medidas.b_empurrao.casos[1].vetor_velocidade[0]` | `-39.999882` | `-70` | -30.0001 | difere (registrado) |
| `medidas.b_empurrao.casos[1].vetor_velocidade[1]` | `-0.096364` | `-0.0130757763981819` | +0.0832882 | difere (registrado) |
| `medidas.b_empurrao.casos[2].atacante` | `"jogador"` | `"jogador"` | - | igual |
| `medidas.b_empurrao.casos[2].forca_atacante` | `90` | `90` | 0 | igual |
| `medidas.b_empurrao.casos[2].formula_forca_menos_resistencia` | `-10` | `-10` | 0 | igual |
| `medidas.b_empurrao.casos[2].galo_alvo` | `"Plymouth Rock"` | `"Rhode Island Red"` | - | difere (registrado) |
| `medidas.b_empurrao.casos[2].galo_atacante` | `"Rhode Island Red"` | `"Rhode Island Red"` | - | igual |
| `medidas.b_empurrao.casos[2].resistencia_alvo` | `100` | `100` | 0 | igual |
| `medidas.b_empurrao.casos[2].resistencia_forcada_em_memoria` | `true` | `true` | - | igual |
| `medidas.b_empurrao.casos[2].vetor_velocidade[0]` | `-9.99997` | `-10` | -0.00003 | difere (registrado) |
| `medidas.b_empurrao.casos[2].vetor_velocidade[1]` | `-0.024091` | `-0.00186796812340617` | +0.022223 | difere (registrado) |
| `medidas.b_empurrao.casos[3].atacante` | `"inimigo"` | `"inimigo"` | - | igual |
| `medidas.b_empurrao.casos[3].forca_atacante` | `60` | `90` | +30 | difere (registrado) |
| `medidas.b_empurrao.casos[3].formula_forca_menos_resistencia` | `-10` | `-10` | 0 | igual |
| `medidas.b_empurrao.casos[3].galo_alvo` | `"Rhode Island Red"` | `"Rhode Island Red"` | - | igual |
| `medidas.b_empurrao.casos[3].galo_atacante` | `"Plymouth Rock"` | `"Rhode Island Red"` | - | difere (registrado) |
| `medidas.b_empurrao.casos[3].resistencia_alvo` | `70` | `100` | +30 | difere (registrado) |
| `medidas.b_empurrao.casos[3].resistencia_forcada_em_memoria` | `true` | `true` | - | igual |
| `medidas.b_empurrao.casos[3].vetor_velocidade[0]` | `9.99997` | `10` | +0.00003 | difere (registrado) |
| `medidas.b_empurrao.casos[3].vetor_velocidade[1]` | `0.024091` | `0.00186796812340617` | -0.022223 | difere (registrado) |
| `medidas.b_empurrao.formula` | `"velocidade = -direcao * (forca_atacante - resistencia_alvo); modul...` | `"velocidade = -direcao * (forca_atacante - resistencia_alvo); modul...` | - | igual |
| `medidas.c_pote.achado_sinais_nao_conectados.efeito` | `"ataques_recebidos_jogador/inimigo ficam sempre 0 (ver a_duracao_lu...` | `"ataques_recebidos_jogador/inimigo ficam sempre 0 (ver a_duracao_lu...` | - | igual |
| `medidas.c_pote.nota` | `"pote final depende do instante do fim da luta e da fila de rand do...` | `"pote final depende do instante do fim da luta e da fila de rand do...` | - | igual |
| `medidas.c_pote.pote_final_ataque_a_cada_30_frames` | `250.107728` | `97.0861485951746` | -153.022 | difere (registrado) |
| `medidas.c_pote.pote_final_sem_entrada` | `163.921318` | `63.9780437993064` | -99.9433 | difere (registrado) |
| `medidas.c_pote.pote_inicial_esperado` | `40` | `40` | 0 | igual |
| `medidas.d_ganhos.casos.derrota.calculado_0` | `0` | `0` | 0 | igual |
| `medidas.d_ganhos.casos.derrota.pote_entrada` | `163.921318` | `63.9780437993064` | -99.9433 | difere (registrado) |
| `medidas.d_ganhos.casos.derrota.resultado` | `"PERDEU"` | `"PERDEU"` | - | igual |
| `medidas.d_ganhos.casos.empate.calculado_10pct` | `16.392132` | `6.39780437993064` | -9.99433 | difere (registrado) |
| `medidas.d_ganhos.casos.empate.pote_entrada` | `163.921318` | `63.9780437993064` | -99.9433 | difere (registrado) |
| `medidas.d_ganhos.casos.empate.resultado` | `"EMPATE"` | `"EMPATE"` | - | igual |
| `medidas.d_ganhos.casos.rei_derrota.esperado` | `"label de ganhos oculto, sem ganho"` | `"label de ganhos oculto, sem ganho"` | - | igual |
| `medidas.d_ganhos.casos.rei_derrota.pote_entrada` | `0` | `0` | 0 | igual |
| `medidas.d_ganhos.casos.rei_derrota.resultado` | `"PERDEU"` | `"PERDEU"` | - | igual |
| `medidas.d_ganhos.casos.rei_vencido.esperado` | `5000` | `5000` | 0 | igual |
| `medidas.d_ganhos.casos.rei_vencido.pote_entrada` | `0` | `0` | 0 | igual |
| `medidas.d_ganhos.casos.rei_vencido.resultado` | `"REI_DOS_GALOS"` | `"REI_DOS_GALOS"` | - | igual |
| `medidas.d_ganhos.casos.vitoria.calculado_25pct` | `40.980329` | `15.9945109498266` | -24.9858 | difere (registrado) |
| `medidas.d_ganhos.casos.vitoria.pote_entrada` | `163.921318` | `63.9780437993064` | -99.9433 | difere (registrado) |
| `medidas.d_ganhos.casos.vitoria.resultado` | `"GANHOU"` | `"GANHOU"` | - | igual |
| `medidas.d_ganhos.pote_usado` | `163.921318` | `63.9780437993064` | -99.9433 | difere (registrado) |
| `ringue_fim.frames_ate_fim` | `58` | `58` | 0 | igual |
| `ringue_meio.frames_ate_t30` | `1793` | `1794` | +1 | difere (registrado) |

### 640x360

| Campo | 3.6 | 4.7.2 | Delta | Veredito |
| --- | --- | --- | --- | --- |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.descricao` | `"jogador parado, acao ataque pressionada nos frames de fisica multi...` | `"jogador parado, acao ataque pressionada nos frames de fisica multi...` | - | igual |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.aposta_adv` | `139.944408` | `45.3550243200595` | -94.5894 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.aposta_galo` | `110.16332` | `51.7311242751151` | -58.4322 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.frames_fisica` | `2606` | `1002` | -1604 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.frames_fisica_engine` | `2606` | `1002` | -1604 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.golpes_no_inimigo_contados_pela_captura` | `40` | `5` | -35 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.golpes_no_jogador_contados_pela_captura` | `8` | `3` | -5 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.inimigo.forca` | `60` | `90` | +30 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.inimigo.pos_fim[0]` | `95.015976` | `111.025909423828` | +16.0099 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.inimigo.pos_fim[1]` | `106.737297` | `76.6028747558594` | -30.1344 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.inimigo.pos_ini[0]` | `216.316849` | `215.583847045898` | -0.733002 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.inimigo.pos_ini[1]` | `88.270584` | `88.0208435058594` | -0.24974 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.inimigo.raca` | `"Plymouth Rock"` | `"Rhode Island Red"` | - | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.inimigo.resistencia` | `10` | `20` | +10 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.jogador.pos_fim[0]` | `77.938477` | `82.8284301757813` | +4.88995 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.jogador.pos_fim[1]` | `92.74939` | `62.860782623291` | -29.8886 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.limite_atingido` | `false` | `false` | - | igual |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.pote_final` | `250.107728` | `97.0861485951746` | -153.022 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.pote_inicial` | `40` | `40` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.resultado` | `"PERDEU"` | `"PERDEU"` | - | igual |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.segundos` | `43.433333` | `16.7` | -26.7333 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.tempo_label_restante` | `17` | `44` | +27 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.terminou` | `true` | `true` | - | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.descricao` | `"jogador sem nenhuma entrada (nenhuma acao pressionada); posicao na...` | `"jogador sem nenhuma entrada (nenhuma acao pressionada); posicao na...` | - | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.aposta_adv` | `90.107061` | `36.6966355719595` | -53.4104 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.aposta_galo` | `73.814257` | `27.2814082273469` | -46.5328 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.frames_fisica` | `1529` | `553` | -976 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.frames_fisica_engine` | `1529` | `553` | -976 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.golpes_no_inimigo_contados_pela_captura` | `0` | `0` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.golpes_no_jogador_contados_pela_captura` | `7` | `3` | -4 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.inimigo.forca` | `60` | `90` | +30 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.inimigo.pos_fim[0]` | `99.944412` | `95.8150787353516` | -4.12933 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.inimigo.pos_fim[1]` | `84.454544` | `98.9593124389648` | +14.5048 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.inimigo.pos_ini[0]` | `216.316849` | `215.583847045898` | -0.733002 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.inimigo.pos_ini[1]` | `88.270584` | `88.0208435058594` | -0.24974 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.inimigo.raca` | `"Plymouth Rock"` | `"Rhode Island Red"` | - | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.inimigo.resistencia` | `10` | `20` | +10 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.jogador.pos_fim[0]` | `78.890907` | `77.8862152099609` | -1.00469 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.jogador.pos_fim[1]` | `92.904732` | `81.5586929321289` | -11.346 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.limite_atingido` | `false` | `false` | - | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.pote_final` | `163.921318` | `63.9780437993064` | -99.9433 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.pote_inicial` | `40` | `40` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.resultado` | `"PERDEU"` | `"PERDEU"` | - | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.segundos` | `25.483333` | `9.21666666666667` | -16.2667 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.tempo_label_restante` | `35` | `51` | +16 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.terminou` | `true` | `true` | - | igual |
| `medidas.a_duracao_luta.seed_reaplicada_antes_de_cada_luta` | `633` | `633` | 0 | igual |
| `medidas.a_duracao_luta.unidade` | `"frames de fisica; fps = 60"` | `"frames de fisica; fps = 60"` | - | igual |
| `medidas.b_empurrao.casos[0].atacante` | `"jogador"` | `"jogador"` | - | igual |
| `medidas.b_empurrao.casos[0].forca_atacante` | `90` | `90` | 0 | igual |
| `medidas.b_empurrao.casos[0].formula_forca_menos_resistencia` | `80` | `70` | -10 | difere (registrado) |
| `medidas.b_empurrao.casos[0].galo_alvo` | `"Plymouth Rock"` | `"Rhode Island Red"` | - | difere (registrado) |
| `medidas.b_empurrao.casos[0].galo_atacante` | `"Rhode Island Red"` | `"Rhode Island Red"` | - | igual |
| `medidas.b_empurrao.casos[0].resistencia_alvo` | `10` | `20` | +10 | difere (registrado) |
| `medidas.b_empurrao.casos[0].resistencia_forcada_em_memoria` | `false` | `false` | - | igual |
| `medidas.b_empurrao.casos[0].vetor_velocidade[0]` | `79.999763` | `70` | -9.99976 | difere (registrado) |
| `medidas.b_empurrao.casos[0].vetor_velocidade[1]` | `0.192729` | `0.0130757763981819` | -0.179653 | difere (registrado) |
| `medidas.b_empurrao.casos[1].atacante` | `"inimigo"` | `"inimigo"` | - | igual |
| `medidas.b_empurrao.casos[1].forca_atacante` | `60` | `90` | +30 | difere (registrado) |
| `medidas.b_empurrao.casos[1].formula_forca_menos_resistencia` | `40` | `70` | +30 | difere (registrado) |
| `medidas.b_empurrao.casos[1].galo_alvo` | `"Rhode Island Red"` | `"Rhode Island Red"` | - | igual |
| `medidas.b_empurrao.casos[1].galo_atacante` | `"Plymouth Rock"` | `"Rhode Island Red"` | - | difere (registrado) |
| `medidas.b_empurrao.casos[1].resistencia_alvo` | `20` | `20` | 0 | igual |
| `medidas.b_empurrao.casos[1].resistencia_forcada_em_memoria` | `false` | `false` | - | igual |
| `medidas.b_empurrao.casos[1].vetor_velocidade[0]` | `-39.999882` | `-70` | -30.0001 | difere (registrado) |
| `medidas.b_empurrao.casos[1].vetor_velocidade[1]` | `-0.096364` | `-0.0130757763981819` | +0.0832882 | difere (registrado) |
| `medidas.b_empurrao.casos[2].atacante` | `"jogador"` | `"jogador"` | - | igual |
| `medidas.b_empurrao.casos[2].forca_atacante` | `90` | `90` | 0 | igual |
| `medidas.b_empurrao.casos[2].formula_forca_menos_resistencia` | `-10` | `-10` | 0 | igual |
| `medidas.b_empurrao.casos[2].galo_alvo` | `"Plymouth Rock"` | `"Rhode Island Red"` | - | difere (registrado) |
| `medidas.b_empurrao.casos[2].galo_atacante` | `"Rhode Island Red"` | `"Rhode Island Red"` | - | igual |
| `medidas.b_empurrao.casos[2].resistencia_alvo` | `100` | `100` | 0 | igual |
| `medidas.b_empurrao.casos[2].resistencia_forcada_em_memoria` | `true` | `true` | - | igual |
| `medidas.b_empurrao.casos[2].vetor_velocidade[0]` | `-9.99997` | `-10` | -0.00003 | difere (registrado) |
| `medidas.b_empurrao.casos[2].vetor_velocidade[1]` | `-0.024091` | `-0.00186796812340617` | +0.022223 | difere (registrado) |
| `medidas.b_empurrao.casos[3].atacante` | `"inimigo"` | `"inimigo"` | - | igual |
| `medidas.b_empurrao.casos[3].forca_atacante` | `60` | `90` | +30 | difere (registrado) |
| `medidas.b_empurrao.casos[3].formula_forca_menos_resistencia` | `-10` | `-10` | 0 | igual |
| `medidas.b_empurrao.casos[3].galo_alvo` | `"Rhode Island Red"` | `"Rhode Island Red"` | - | igual |
| `medidas.b_empurrao.casos[3].galo_atacante` | `"Plymouth Rock"` | `"Rhode Island Red"` | - | difere (registrado) |
| `medidas.b_empurrao.casos[3].resistencia_alvo` | `70` | `100` | +30 | difere (registrado) |
| `medidas.b_empurrao.casos[3].resistencia_forcada_em_memoria` | `true` | `true` | - | igual |
| `medidas.b_empurrao.casos[3].vetor_velocidade[0]` | `9.99997` | `10` | +0.00003 | difere (registrado) |
| `medidas.b_empurrao.casos[3].vetor_velocidade[1]` | `0.024091` | `0.00186796812340617` | -0.022223 | difere (registrado) |
| `medidas.b_empurrao.formula` | `"velocidade = -direcao * (forca_atacante - resistencia_alvo); modul...` | `"velocidade = -direcao * (forca_atacante - resistencia_alvo); modul...` | - | igual |
| `medidas.c_pote.achado_sinais_nao_conectados.efeito` | `"ataques_recebidos_jogador/inimigo ficam sempre 0 (ver a_duracao_lu...` | `"ataques_recebidos_jogador/inimigo ficam sempre 0 (ver a_duracao_lu...` | - | igual |
| `medidas.c_pote.nota` | `"pote final depende do instante do fim da luta e da fila de rand do...` | `"pote final depende do instante do fim da luta e da fila de rand do...` | - | igual |
| `medidas.c_pote.pote_final_ataque_a_cada_30_frames` | `250.107728` | `97.0861485951746` | -153.022 | difere (registrado) |
| `medidas.c_pote.pote_final_sem_entrada` | `163.921318` | `63.9780437993064` | -99.9433 | difere (registrado) |
| `medidas.c_pote.pote_inicial_esperado` | `40` | `40` | 0 | igual |
| `medidas.d_ganhos.casos.derrota.calculado_0` | `0` | `0` | 0 | igual |
| `medidas.d_ganhos.casos.derrota.pote_entrada` | `163.921318` | `63.9780437993064` | -99.9433 | difere (registrado) |
| `medidas.d_ganhos.casos.derrota.resultado` | `"PERDEU"` | `"PERDEU"` | - | igual |
| `medidas.d_ganhos.casos.empate.calculado_10pct` | `16.392132` | `6.39780437993064` | -9.99433 | difere (registrado) |
| `medidas.d_ganhos.casos.empate.pote_entrada` | `163.921318` | `63.9780437993064` | -99.9433 | difere (registrado) |
| `medidas.d_ganhos.casos.empate.resultado` | `"EMPATE"` | `"EMPATE"` | - | igual |
| `medidas.d_ganhos.casos.rei_derrota.esperado` | `"label de ganhos oculto, sem ganho"` | `"label de ganhos oculto, sem ganho"` | - | igual |
| `medidas.d_ganhos.casos.rei_derrota.pote_entrada` | `0` | `0` | 0 | igual |
| `medidas.d_ganhos.casos.rei_derrota.resultado` | `"PERDEU"` | `"PERDEU"` | - | igual |
| `medidas.d_ganhos.casos.rei_vencido.esperado` | `5000` | `5000` | 0 | igual |
| `medidas.d_ganhos.casos.rei_vencido.pote_entrada` | `0` | `0` | 0 | igual |
| `medidas.d_ganhos.casos.rei_vencido.resultado` | `"REI_DOS_GALOS"` | `"REI_DOS_GALOS"` | - | igual |
| `medidas.d_ganhos.casos.vitoria.calculado_25pct` | `40.980329` | `15.9945109498266` | -24.9858 | difere (registrado) |
| `medidas.d_ganhos.casos.vitoria.pote_entrada` | `163.921318` | `63.9780437993064` | -99.9433 | difere (registrado) |
| `medidas.d_ganhos.casos.vitoria.resultado` | `"GANHOU"` | `"GANHOU"` | - | igual |
| `medidas.d_ganhos.pote_usado` | `163.921318` | `63.9780437993064` | -99.9433 | difere (registrado) |
| `ringue_fim.frames_ate_fim` | `58` | `58` | 0 | igual |
| `ringue_meio.frames_ate_t30` | `1793` | `1794` | +1 | difere (registrado) |

## Categoria 3: difere por construcao (ignorado)

### 320x180

| Campo | 3.6 | 4.7.2 | Delta | Veredito |
| --- | --- | --- | --- | --- |
| `aviso_prints` | `"ringue_meio/ringue_fim e png_* sao da captura de prints (captura d...` | `"ringue_meio/ringue_fim e png_* sao da captura de prints (captura d...` | - | ignorado (difere por construcao) |
| `commit` | `"e15d113"` | `"839927c"` | - | ignorado (difere por construcao) |
| `medidas.a_duracao_luta.inicio_contagem` | `"2 idle frames apos change_scene (Ringue ja em _ready); erro estima...` | `"2 process frames apos change_scene_to_file (Ringue ja em _ready); ...` | - | ignorado (difere por construcao) |
| `medidas.a_duracao_luta.modo` | `"runtime"` | `"runtime"` | - | ignorado (difere por construcao) |
| `medidas.a_duracao_luta.origem.entrada_jogador` | `"jogador/Jogador.gd:76-77,89"` | `"jogador/Jogador.gd:76-77,89"` | - | ignorado (difere por construcao) |
| `medidas.a_duracao_luta.origem.ia` | `"inimigo/Inimigo.gd:61-94"` | `"inimigo/Inimigo.gd:61-94"` | - | ignorado (difere por construcao) |
| `medidas.a_duracao_luta.origem.ring_out` | `"Ringue.gd:36-51"` | `"Ringue.gd:36-51"` | - | ignorado (difere por construcao) |
| `medidas.a_duracao_luta.origem.tempo_total_60s_empate` | `"Ringue.gd:15,71-87"` | `"Ringue.gd:15,71-87"` | - | ignorado (difere por construcao) |
| `medidas.b_empurrao.modo` | `"runtime"` | `"runtime"` | - | ignorado (difere por construcao) |
| `medidas.b_empurrao.origem.inimigo_empurrado_pelo_jogador` | `"inimigo/Inimigo.gd:119-124"` | `"inimigo/Inimigo.gd:119-124"` | - | ignorado (difere por construcao) |
| `medidas.b_empurrao.origem.jogador_empurrado_pelo_inimigo` | `"jogador/Jogador.gd:98-103"` | `"jogador/Jogador.gd:98-103"` | - | ignorado (difere por construcao) |
| `medidas.c_pote.achado_sinais_nao_conectados.modo` | `"codigo + runtime"` | `"codigo + runtime"` | - | ignorado (difere por construcao) |
| `medidas.c_pote.achado_sinais_nao_conectados.origem` | `"Ringue.tscn:192-197 (nenhuma conexao de recebeu_ataque de Jogador/...` | `"Ringue.tscn:192-197 (nenhuma conexao de recebeu_ataque de Jogador/...` | - | ignorado (difere por construcao) |
| `medidas.c_pote.modo` | `"runtime"` | `"runtime"` | - | ignorado (difere por construcao) |
| `medidas.c_pote.origem.apostas_plateia` | `"Ringue.gd:95-110"` | `"Ringue.gd:95-110"` | - | ignorado (difere por construcao) |
| `medidas.c_pote.origem.pote_inicial` | `"menus/Apostas.gd:10-11"` | `"menus/Apostas.gd:10-11"` | - | ignorado (difere por construcao) |
| `medidas.c_pote.origem.soma` | `"menus/Apostas.gd:27-28"` | `"menus/Apostas.gd:27-28"` | - | ignorado (difere por construcao) |
| `medidas.d_ganhos.modo` | `"runtime (LutaConcluida aberta com o pote como aposta; valor_label ...` | `"runtime (LutaConcluida aberta com o pote como aposta; valor_label ...` | - | ignorado (difere por construcao) |
| `medidas.d_ganhos.origem.derrota_0` | `"menus/LutaConcluida.gd:22"` | `"menus/LutaConcluida.gd:22"` | - | ignorado (difere por construcao) |
| `medidas.d_ganhos.origem.empate_10pct` | `"menus/LutaConcluida.gd:14"` | `"menus/LutaConcluida.gd:14"` | - | ignorado (difere por construcao) |
| `medidas.d_ganhos.origem.rei_derrota_sem_ganho` | `"menus/LutaConcluida.gd:31-34"` | `"menus/LutaConcluida.gd:31-34"` | - | ignorado (difere por construcao) |
| `medidas.d_ganhos.origem.rei_vencido_5000` | `"menus/LutaConcluida.gd:29-30"` | `"menus/LutaConcluida.gd:29-30"` | - | ignorado (difere por construcao) |
| `medidas.d_ganhos.origem.vitoria_25pct` | `"menus/LutaConcluida.gd:18"` | `"menus/LutaConcluida.gd:18"` | - | ignorado (difere por construcao) |
| `medidas.e_valores_iniciais.dinheiro_inicial.modo` | `"runtime (script Dados.gd instanciado sem _ready, le o default da v...` | `"runtime (script Dados.gd instanciado sem _ready, le o default da v...` | - | ignorado (difere por construcao) |
| `medidas.e_valores_iniciais.dinheiro_inicial.origem` | `"Dados.gd:3"` | `"Dados.gd:9 (Balanceamento.padrao().dinheiro_inicial)"` | - | ignorado (difere por construcao) |
| `medidas.e_valores_iniciais.entrada.modo` | `"runtime (aperta _on_Batalhar_button_down com 160.00)"` | `"runtime (aperta _on_Batalhar_button_down com 160.00)"` | - | ignorado (difere por construcao) |
| `medidas.e_valores_iniciais.entrada.origem` | `"menus/SelecionarGalo.gd:20 (limite) e :30 (deducao)"` | `"menus/SelecionarGalo.gd:20 (limite) e :30 (deducao)"` | - | ignorado (difere por construcao) |
| `medidas.e_valores_iniciais.galo_inicial.modo` | `"runtime"` | `"runtime"` | - | ignorado (difere por construcao) |
| `medidas.e_valores_iniciais.galo_inicial.origem` | `"Dados.gd:8; forca em dados/GaloManager.tscn:25; velocidade e resis...` | `"Dados.gd:37-41 (_estado_inicial: copia de Rhode Island Red do Galo...` | - | ignorado (difere por construcao) |
| `medidas.e_valores_iniciais.precos_loja.modo` | `"runtime (propriedades da cena Loja instanciada)"` | `"runtime (propriedades da cena Loja instanciada)"` | - | ignorado (difere por construcao) |
| `medidas.e_valores_iniciais.precos_loja.origem` | `"menus/Loja.gd:3-5 (exports; sem override no Loja.tscn)"` | `"menus/Loja.gd:3-5 (exports; sem override no Loja.tscn)"` | - | ignorado (difere por construcao) |
| `medidas.f_racao.modo` | `"runtime (duplicata do Rhode Island Red de GaloManager)"` | `"runtime (duplicata do Rhode Island Red de GaloManager)"` | - | ignorado (difere por construcao) |
| `medidas.f_racao.origem` | `"dados/Galo.gd:38-41"` | `"dados/Galo.gd:38-42 (fator de Balanceamento.padrao().fator_racao)"` | - | ignorado (difere por construcao) |
| `medidas.legenda` | `"origem = arquivo:linha no e15d113; modo = runtime (medido rodando ...` | `"origem = arquivo:linha no e15d113 (referencia 3.6); modo = runtime...` | - | ignorado (difere por construcao) |
| `versao_godot` | `"3.6.3"` | `"4.7.2"` | - | ignorado (difere por construcao) |

### 640x360

| Campo | 3.6 | 4.7.2 | Delta | Veredito |
| --- | --- | --- | --- | --- |
| `aviso_prints` | `"ringue_meio/ringue_fim e png_* sao da captura de prints (captura d...` | `"ringue_meio/ringue_fim e png_* sao da captura de prints (captura d...` | - | ignorado (difere por construcao) |
| `commit` | `"e15d113"` | `"839927c"` | - | ignorado (difere por construcao) |
| `medidas.a_duracao_luta.inicio_contagem` | `"2 idle frames apos change_scene (Ringue ja em _ready); erro estima...` | `"2 process frames apos change_scene_to_file (Ringue ja em _ready); ...` | - | ignorado (difere por construcao) |
| `medidas.a_duracao_luta.modo` | `"runtime"` | `"runtime"` | - | ignorado (difere por construcao) |
| `medidas.a_duracao_luta.origem.entrada_jogador` | `"jogador/Jogador.gd:76-77,89"` | `"jogador/Jogador.gd:76-77,89"` | - | ignorado (difere por construcao) |
| `medidas.a_duracao_luta.origem.ia` | `"inimigo/Inimigo.gd:61-94"` | `"inimigo/Inimigo.gd:61-94"` | - | ignorado (difere por construcao) |
| `medidas.a_duracao_luta.origem.ring_out` | `"Ringue.gd:36-51"` | `"Ringue.gd:36-51"` | - | ignorado (difere por construcao) |
| `medidas.a_duracao_luta.origem.tempo_total_60s_empate` | `"Ringue.gd:15,71-87"` | `"Ringue.gd:15,71-87"` | - | ignorado (difere por construcao) |
| `medidas.b_empurrao.modo` | `"runtime"` | `"runtime"` | - | ignorado (difere por construcao) |
| `medidas.b_empurrao.origem.inimigo_empurrado_pelo_jogador` | `"inimigo/Inimigo.gd:119-124"` | `"inimigo/Inimigo.gd:119-124"` | - | ignorado (difere por construcao) |
| `medidas.b_empurrao.origem.jogador_empurrado_pelo_inimigo` | `"jogador/Jogador.gd:98-103"` | `"jogador/Jogador.gd:98-103"` | - | ignorado (difere por construcao) |
| `medidas.c_pote.achado_sinais_nao_conectados.modo` | `"codigo + runtime"` | `"codigo + runtime"` | - | ignorado (difere por construcao) |
| `medidas.c_pote.achado_sinais_nao_conectados.origem` | `"Ringue.tscn:192-197 (nenhuma conexao de recebeu_ataque de Jogador/...` | `"Ringue.tscn:192-197 (nenhuma conexao de recebeu_ataque de Jogador/...` | - | ignorado (difere por construcao) |
| `medidas.c_pote.modo` | `"runtime"` | `"runtime"` | - | ignorado (difere por construcao) |
| `medidas.c_pote.origem.apostas_plateia` | `"Ringue.gd:95-110"` | `"Ringue.gd:95-110"` | - | ignorado (difere por construcao) |
| `medidas.c_pote.origem.pote_inicial` | `"menus/Apostas.gd:10-11"` | `"menus/Apostas.gd:10-11"` | - | ignorado (difere por construcao) |
| `medidas.c_pote.origem.soma` | `"menus/Apostas.gd:27-28"` | `"menus/Apostas.gd:27-28"` | - | ignorado (difere por construcao) |
| `medidas.d_ganhos.modo` | `"runtime (LutaConcluida aberta com o pote como aposta; valor_label ...` | `"runtime (LutaConcluida aberta com o pote como aposta; valor_label ...` | - | ignorado (difere por construcao) |
| `medidas.d_ganhos.origem.derrota_0` | `"menus/LutaConcluida.gd:22"` | `"menus/LutaConcluida.gd:22"` | - | ignorado (difere por construcao) |
| `medidas.d_ganhos.origem.empate_10pct` | `"menus/LutaConcluida.gd:14"` | `"menus/LutaConcluida.gd:14"` | - | ignorado (difere por construcao) |
| `medidas.d_ganhos.origem.rei_derrota_sem_ganho` | `"menus/LutaConcluida.gd:31-34"` | `"menus/LutaConcluida.gd:31-34"` | - | ignorado (difere por construcao) |
| `medidas.d_ganhos.origem.rei_vencido_5000` | `"menus/LutaConcluida.gd:29-30"` | `"menus/LutaConcluida.gd:29-30"` | - | ignorado (difere por construcao) |
| `medidas.d_ganhos.origem.vitoria_25pct` | `"menus/LutaConcluida.gd:18"` | `"menus/LutaConcluida.gd:18"` | - | ignorado (difere por construcao) |
| `medidas.e_valores_iniciais.dinheiro_inicial.modo` | `"runtime (script Dados.gd instanciado sem _ready, le o default da v...` | `"runtime (script Dados.gd instanciado sem _ready, le o default da v...` | - | ignorado (difere por construcao) |
| `medidas.e_valores_iniciais.dinheiro_inicial.origem` | `"Dados.gd:3"` | `"Dados.gd:9 (Balanceamento.padrao().dinheiro_inicial)"` | - | ignorado (difere por construcao) |
| `medidas.e_valores_iniciais.entrada.modo` | `"runtime (aperta _on_Batalhar_button_down com 160.00)"` | `"runtime (aperta _on_Batalhar_button_down com 160.00)"` | - | ignorado (difere por construcao) |
| `medidas.e_valores_iniciais.entrada.origem` | `"menus/SelecionarGalo.gd:20 (limite) e :30 (deducao)"` | `"menus/SelecionarGalo.gd:20 (limite) e :30 (deducao)"` | - | ignorado (difere por construcao) |
| `medidas.e_valores_iniciais.galo_inicial.modo` | `"runtime"` | `"runtime"` | - | ignorado (difere por construcao) |
| `medidas.e_valores_iniciais.galo_inicial.origem` | `"Dados.gd:8; forca em dados/GaloManager.tscn:25; velocidade e resis...` | `"Dados.gd:37-41 (_estado_inicial: copia de Rhode Island Red do Galo...` | - | ignorado (difere por construcao) |
| `medidas.e_valores_iniciais.precos_loja.modo` | `"runtime (propriedades da cena Loja instanciada)"` | `"runtime (propriedades da cena Loja instanciada)"` | - | ignorado (difere por construcao) |
| `medidas.e_valores_iniciais.precos_loja.origem` | `"menus/Loja.gd:3-5 (exports; sem override no Loja.tscn)"` | `"menus/Loja.gd:3-5 (exports; sem override no Loja.tscn)"` | - | ignorado (difere por construcao) |
| `medidas.f_racao.modo` | `"runtime (duplicata do Rhode Island Red de GaloManager)"` | `"runtime (duplicata do Rhode Island Red de GaloManager)"` | - | ignorado (difere por construcao) |
| `medidas.f_racao.origem` | `"dados/Galo.gd:38-41"` | `"dados/Galo.gd:38-42 (fator de Balanceamento.padrao().fator_racao)"` | - | ignorado (difere por construcao) |
| `medidas.legenda` | `"origem = arquivo:linha no e15d113; modo = runtime (medido rodando ...` | `"origem = arquivo:linha no e15d113 (referencia 3.6); modo = runtime...` | - | ignorado (difere por construcao) |
| `versao_godot` | `"3.6.3"` | `"4.7.2"` | - | ignorado (difere por construcao) |

## Prints

Metrica: % de pixels com algum canal (RGBA) acima de 24/255; limiar 1% nas telas estaticas. `Ringue_*` so registra a metrica (julgamento por estrutura: HUD, ringue, sprites, fonte, contorno). Par = 3.6 | 4.7.2 lado a lado; diff = vermelho onde passa do limiar, cinza escuro no resto. Caminhos relativos ao `--out`.

### 320x180

| Imagem | Tipo | Pixels acima do limiar | Veredito | sha256 3.6 | sha256 4.7.2 | Par | Diff |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `MenuIniciar.png` | estatica | 7.1181% (4100 de 57600) | REPROVA (acima de 1%) | `f7c6e00dfba2ea36cb1f8f161d46616cb389bc46b91c474fb733c7397159052c` | `71afdaef6e76d889fdb7944748009e4a2cfffb45d563736fc80dc4ec73ea40fc` | `320x180/MenuIniciar_par.png` | `320x180/MenuIniciar_diff.png` |
| `MenuIniciar_sobre.png` | estatica | 18.8698% (10869 de 57600) | REPROVA (acima de 1%) | `0893c8243a3f22f0a75eda914952fdb9c3a36ee205b4f193e951d23e85bbacb3` | `a9d9045301ea4d7fa75433498958bc0844260c2e487a1772663091c3aaac737f` | `320x180/MenuIniciar_sobre_par.png` | `320x180/MenuIniciar_sobre_diff.png` |
| `SelecionarGalo.png` | estatica | 15.9531% (9189 de 57600) | REPROVA (acima de 1%) | `e13a989a580993b824005a92b69ac1456a7e48f5c24d71195cb70d386510293d` | `c722d75d8f10200a6723ec041360148660b98cbdbcb4613b7791f2dd89e13b6b` | `320x180/SelecionarGalo_par.png` | `320x180/SelecionarGalo_diff.png` |
| `SelecionarGalo_rei.png` | estatica | 15.8003% (9101 de 57600) | REPROVA (acima de 1%) | `95ddbcc5e0e2599d926180926b075652c45f54a0eba8bf4d5f3b9571908581fd` | `c58e566c911a618328981b9e87c0f2f9fddcd46d611ad324e5babcf7d19c6cda` | `320x180/SelecionarGalo_rei_par.png` | `320x180/SelecionarGalo_rei_diff.png` |
| `Ringue_inicio.png` | Ringue | 1.8785% (1082 de 57600) | registrada (julgamento por estrutura, na revisao visual) | `7e54453f19d48e7df41e430e325cbcd9e7dcc4e34bb8cec8196611fcc62fcb2a` | `d67a640cc5497bc18390b0182697116c9dbfb2f7ebf617cccbeee79c542dda96` | `320x180/Ringue_inicio_par.png` | `320x180/Ringue_inicio_diff.png` |
| `Ringue_meio.png` | Ringue | 2.3646% (1362 de 57600) | registrada (julgamento por estrutura, na revisao visual) | `34b632d20f8f9f93759c5fca9b64e64e99d7898bb104532a49ae6ed76bb9de3a` | `e10d80ddc349a28148c4cbf05d340f883bfa4b673e862500e6040b883748b3aa` | `320x180/Ringue_meio_par.png` | `320x180/Ringue_meio_diff.png` |
| `Ringue_fim.png` | Ringue | 2.9427% (1695 de 57600) | registrada (julgamento por estrutura, na revisao visual) | `725d4cc0e32e58671e9a53418e6c0921a6003fb68055d06e6022565e567e4faa` | `e9a2d9cb1850f8985b2d40456f80d60981bce9b2bb1205100f1972b4ecf218c4` | `320x180/Ringue_fim_par.png` | `320x180/Ringue_fim_diff.png` |
| `LutaConcluida_vitoria.png` | estatica | 2.5712% (1481 de 57600) | REPROVA (acima de 1%) | `ee8ebc847963fade7d2cd8b4801af05bd798a5581fbe04eff678f3f4cbc3d346` | `65f8cecd6e293412c4f7ebb7ea59b109b9bc429664d790e70c40d40825ba0b7b` | `320x180/LutaConcluida_vitoria_par.png` | `320x180/LutaConcluida_vitoria_diff.png` |
| `LutaConcluida_derrota.png` | estatica | 2.7135% (1563 de 57600) | REPROVA (acima de 1%) | `f748baf21577485c16f4e7b729a30eabb693306246568d08683fcbe37dddca4a` | `5ea4adea941488fd622cc8ba8853f1544d83a53a0323964abb034e4e4f755ccf` | `320x180/LutaConcluida_derrota_par.png` | `320x180/LutaConcluida_derrota_diff.png` |
| `LutaConcluida_empate.png` | estatica | 2.2396% (1290 de 57600) | REPROVA (acima de 1%) | `de6c643faaa7168a6509230e391a90bb184bcaf435d0d1bde78b4d721f1425c3` | `dc6ea90eea35b2274e36b34795aaa270f4d76847007516f26460243acf557971` | `320x180/LutaConcluida_empate_par.png` | `320x180/LutaConcluida_empate_diff.png` |
| `LutaConcluida_rei_vencido.png` | estatica | 11.5035% (6626 de 57600) | REPROVA (acima de 1%) | `377cd8e61967fd452812a047bd36232912e6d3e9c5d8ae2e3a0a6727e3c7e8d5` | `96055bcebcc35ea23ba3286b1c38d3411f60ed275548b248b42be4139737b308` | `320x180/LutaConcluida_rei_vencido_par.png` | `320x180/LutaConcluida_rei_vencido_diff.png` |
| `LutaConcluida_rei_derrota.png` | estatica | 7.8993% (4550 de 57600) | REPROVA (acima de 1%) | `1bb885eca04a4ee089078e4874b19d7788d9730c923b3c9aa087221140556712` | `df846ce908c0a77fd49a0f05d1d2c86cc6b4dcf9dfb6ba7f19b288a0c6433f4d` | `320x180/LutaConcluida_rei_derrota_par.png` | `320x180/LutaConcluida_rei_derrota_diff.png` |
| `Loja.png` | estatica | 3.4965% (2014 de 57600) | REPROVA (acima de 1%) | `8e24ee9938fe481a01c49ccd06febe28b2ccf688df8d6928bf9d19a8f8e9bf65` | `560e81887450fc99a35574d3790d622467141e02bc1f319f528bee59d62f2b23` | `320x180/Loja_par.png` | `320x180/Loja_diff.png` |
| `Aviario.png` | estatica | 15.9253% (9173 de 57600) | REPROVA (acima de 1%) | `1abc14216d0ac37fefc243a33b87930154363fa31ad70c45d63173992322b002` | `f9c94d2e012524d213a9ba299fbb9b01ce37b8cfb7dd5aa63524b36c2f569190` | `320x180/Aviario_par.png` | `320x180/Aviario_diff.png` |
| `ReiDosGalos.png` | estatica | 9.3194% (5368 de 57600) | REPROVA (acima de 1%) | `07f3d20b55f0b45945b47e249d1a6c158e30f0e2b1119b4b24afd5b32746b49e` | `274ffdb34d441ff222bea55304fbe542861246a17b60266e95e4675a13aa1736` | `320x180/ReiDosGalos_par.png` | `320x180/ReiDosGalos_diff.png` |

### 640x360

| Imagem | Tipo | Pixels acima do limiar | Veredito | sha256 3.6 | sha256 4.7.2 | Par | Diff |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `MenuIniciar.png` | estatica | 5.7760% (13308 de 230400) | REPROVA (acima de 1%) | `5a6eff673028f6fc19d02ccf639596a08bbed1961312ea1dc1cfe9333cd683ce` | `c54d98188d9a3c97c7de2fca529f45a3908badf02af41122495486865c5ff2bb` | `640x360/MenuIniciar_par.png` | `640x360/MenuIniciar_diff.png` |
| `MenuIniciar_sobre.png` | estatica | 16.3346% (37635 de 230400) | REPROVA (acima de 1%) | `2ed1c949f63b9ca126b40c5ad8fc3b4816277a60acd6dce5d0e50c0badf763a7` | `d29dd56cf02944dad84e36ee472ea8b91f36f88da1f2bac70efc74ccef5ed90e` | `640x360/MenuIniciar_sobre_par.png` | `640x360/MenuIniciar_sobre_diff.png` |
| `SelecionarGalo.png` | estatica | 17.5642% (40468 de 230400) | REPROVA (acima de 1%) | `41d974a711639ce48bc427dd26b79f5490d08879d5fc7d4944c96c2c010cc743` | `f2090fce1fd32795b808a284558c3b897225a637a19ea6c789464419c8f72065` | `640x360/SelecionarGalo_par.png` | `640x360/SelecionarGalo_diff.png` |
| `SelecionarGalo_rei.png` | estatica | 17.5260% (40380 de 230400) | REPROVA (acima de 1%) | `29726315f1c0e61f5508c5cfc0b01d2cabadf392d9bfa6d9a86dad1a5de36ae9` | `d787d35ca3e0e56c3a210ac9e2b9778c9cc70d65f474be3f44d7efc9a7b935fe` | `640x360/SelecionarGalo_rei_par.png` | `640x360/SelecionarGalo_rei_diff.png` |
| `Ringue_inicio.png` | Ringue | 1.6832% (3878 de 230400) | registrada (julgamento por estrutura, na revisao visual) | `6b1e59b2afdb1abd3a44b06bf4f225baf50845c0f7cb3ec55e7b69615d8f9f44` | `d84cc4ee2d8e72d04a34d399bf79da1a56613b35abb7943039d25f16c70a90bb` | `640x360/Ringue_inicio_par.png` | `640x360/Ringue_inicio_diff.png` |
| `Ringue_meio.png` | Ringue | 2.2075% (5086 de 230400) | registrada (julgamento por estrutura, na revisao visual) | `2d86573b146c1ad593b30bd8fdf95adf9f33325ce773763abcb6c3b9b8e29bef` | `e184d04038d99275ff12de9008c3cf38374bbe4ed1bea408ccbae91486ede801` | `640x360/Ringue_meio_par.png` | `640x360/Ringue_meio_diff.png` |
| `Ringue_fim.png` | Ringue | 2.4436% (5630 de 230400) | registrada (julgamento por estrutura, na revisao visual) | `8e4de03375c4c823d17e4292e72c06e9b53e4511578371c93b0219b2d0056be8` | `2d59610dd3f6c7cfe0ab8191766043bb6ee9327b1a3b9c230e39f296afea1e66` | `640x360/Ringue_fim_par.png` | `640x360/Ringue_fim_diff.png` |
| `LutaConcluida_vitoria.png` | estatica | 2.2365% (5153 de 230400) | REPROVA (acima de 1%) | `edac89f62b8a950b78216287f18bc61f335afe43fa3f5c6467e695038ffe7171` | `3631b459175c2c7054fdfd73a85755f20c50bfe1a0f1007382b936429225ad78` | `640x360/LutaConcluida_vitoria_par.png` | `640x360/LutaConcluida_vitoria_diff.png` |
| `LutaConcluida_derrota.png` | estatica | 1.4922% (3438 de 230400) | REPROVA (acima de 1%) | `e07512825dd594fbccbe82d043b0b55b8619edb81a4167de3acb93ade1e935cf` | `8f3b64f101c28db8e71c52faa83ad4c036c73b00438d49c77fadef4acb545664` | `640x360/LutaConcluida_derrota_par.png` | `640x360/LutaConcluida_derrota_diff.png` |
| `LutaConcluida_empate.png` | estatica | 1.5981% (3682 de 230400) | REPROVA (acima de 1%) | `b2a749f57c85fc54f14a97bb9f1e9121964599fdb844f770d6436ba8d3df3974` | `a75133e59bdbecb13ba4200197059fbf060607353f273f447d792ee59e12f947` | `640x360/LutaConcluida_empate_par.png` | `640x360/LutaConcluida_empate_diff.png` |
| `LutaConcluida_rei_vencido.png` | estatica | 14.4319% (33251 de 230400) | REPROVA (acima de 1%) | `54d3fe8c94753f62ea3e62ba01a8b6ce28c678136600188f33401051c580abca` | `9e6d0b9c49c30a86383b1f4063f963a70e061615f5334b38aa99bf388fa4bbb4` | `640x360/LutaConcluida_rei_vencido_par.png` | `640x360/LutaConcluida_rei_vencido_diff.png` |
| `LutaConcluida_rei_derrota.png` | estatica | 4.2821% (9866 de 230400) | REPROVA (acima de 1%) | `1de7af750063d3a376497485b24b4248b11002d77217a57ec6230b275011c9e9` | `1cb00c3a88cd87f5c81981aaf4e7e2de9500fc1dbefb307d28ffc55945afad30` | `640x360/LutaConcluida_rei_derrota_par.png` | `640x360/LutaConcluida_rei_derrota_diff.png` |
| `Loja.png` | estatica | 4.3524% (10028 de 230400) | REPROVA (acima de 1%) | `d636ae2783d457ea38dae247d2fc08b7c211f7c95e41fa1c4f47fef6700c449b` | `b1e4af1f2054250803e67426cd6e210ee06999a0eb1465bb099d8898a52fbdf3` | `640x360/Loja_par.png` | `640x360/Loja_diff.png` |
| `Aviario.png` | estatica | 17.5773% (40498 de 230400) | REPROVA (acima de 1%) | `2e60037019ad360a6957c20bcadedac465ed7edae9709898193ad3a8f547af2d` | `8cd3e132c176f03c25fd8fe0a13f02a02fb159387a681b3d0ff1a29e4f269bfa` | `640x360/Aviario_par.png` | `640x360/Aviario_diff.png` |
| `ReiDosGalos.png` | estatica | 10.4761% (24137 de 230400) | REPROVA (acima de 1%) | `a9f30d83ed9a59208b5fc88436233e86cbcf7eb6b5e582ffedac70d72c6b1a6b` | `20a7325ab38555b007e1dceed52d7a265018d26cd0d6d0e1ff8a1295d2bc071a` | `640x360/ReiDosGalos_par.png` | `640x360/ReiDosGalos_diff.png` |

## Como repetir

1. Capture o commit a medir nas duas resolucoes com `test/paridade/CapturaRef.gd.txt` (passos 1 a 5 de `test/paridade/LEIAME.md`).
2. Compare (Node 18+, sem dependencia; `--out` fora do repo, nunca PNG dentro dele):

   ```
   node test/paridade/comparar.mjs --ref=test/referencia-3.6 --novo=<saida da captura 4.7.2> --out=<pasta fora do repo> --relatorio=test/paridade/RELATORIO-<sha>.md
   ```

3. Exit 0 = categoria 1 igual e telas estaticas dentro do limiar; exit 1 = reprovado (lista na secao Falhas). Com `--aceito=<relatorio aceito>`, exit 0 tambem quando todas as falhas ja estao nesse relatorio e nenhuma tela piorou. As telas `Ringue_*` e a leitura dos glifos/contorno sao julgadas pelo par e pelo diff em `--out`.
4. A referencia nao muda: `git diff --stat -- test/referencia-3.6` tem de sair vazio.

