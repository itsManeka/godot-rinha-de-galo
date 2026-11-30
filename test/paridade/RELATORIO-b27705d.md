# Relatorio de paridade: referencia 3.6 x captura 4.7.2

Gerado por `test/paridade/comparar.mjs`; nao edite a mao (rodar de novo com a mesma entrada da o mesmo arquivo).

## Resumo

- Referencia: commit `e15d113`, Godot 3.6.3 (`test/referencia-3.6/`, so lida).
- Captura medida: commit `b27705d`, Godot 4.7.2.
- 320x180: categoria 1 = 168 iguais, 0 com falha; categoria 2 = 108 campos (32 diferem); categoria 3 = 35 ignorados.
- 640x360: categoria 1 = 168 iguais, 0 com falha; categoria 2 = 108 campos (32 diferem); categoria 3 = 35 ignorados.
- 320x180: telas estaticas que passam o limiar de 1%: 0 de 12.
- 640x360: telas estaticas que passam o limiar de 1%: 0 de 12.
- Veredito: **REPROVADO**.

## Falhas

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
| 4.7.2 (captura) | `b27705d` | `8c710d657c00c9a9921b063ca516932368003a4e59994c24578f26573da7421f` |

## Primeira leitura de RNG

`inimigo.raca` com a seed 633: "Plymouth Rock" na 4.7.2 = a sequencia de RNG se reproduziu.

| Resolucao | Roteiro | 3.6 | 4.7.2 | Leitura |
| --- | --- | --- | --- | --- |
| 320x180 | `ataque_a_cada_30_frames` | `"Plymouth Rock"` | `"Plymouth Rock"` | sequencia de RNG reproduzida |
| 320x180 | `sem_entrada` | `"Plymouth Rock"` | `"Plymouth Rock"` | sequencia de RNG reproduzida |
| 640x360 | `ataque_a_cada_30_frames` | `"Plymouth Rock"` | `"Plymouth Rock"` | sequencia de RNG reproduzida |
| 640x360 | `sem_entrada` | `"Plymouth Rock"` | `"Plymouth Rock"` | sequencia de RNG reproduzida |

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
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.ataques_recebidos_inimigo` | `0` | `0` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.ataques_recebidos_jogador` | `0` | `0` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.jogador.forca` | `90` | `90` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.jogador.pos_ini[0]` | `104` | `104` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.jogador.pos_ini[1]` | `88` | `88` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.jogador.raca` | `"Rhode Island Red"` | `"Rhode Island Red"` | - | igual |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.jogador.resistencia` | `20` | `20` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.ataques_recebidos_inimigo` | `0` | `0` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.ataques_recebidos_jogador` | `0` | `0` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.jogador.forca` | `90` | `90` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.jogador.pos_ini[0]` | `104` | `104` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.jogador.pos_ini[1]` | `88` | `88` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.jogador.raca` | `"Rhode Island Red"` | `"Rhode Island Red"` | - | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.jogador.resistencia` | `20` | `20` | 0 | igual |
| `medidas.b_empurrao.casos[0].divergencia_modulo_menos_abs_formula` | `0` | `0` | 0 | igual |
| `medidas.b_empurrao.casos[0].modulo_medido` | `80` | `80` | 0 | igual |
| `medidas.b_empurrao.casos[0].velocidade_aponta_para_longe_do_atacante` | `true` | `true` | - | igual |
| `medidas.b_empurrao.casos[1].divergencia_modulo_menos_abs_formula` | `0` | `0` | 0 | igual |
| `medidas.b_empurrao.casos[1].modulo_medido` | `40` | `40` | 0 | igual |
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
| `medidas.d_ganhos.casos.empate.delta_dinheiro` | `16.392132` | `17.1710883841415` | +0.778956 | igual |
| `medidas.d_ganhos.casos.empate.titulo` | `"Empate!"` | `"Empate!"` | - | igual |
| `medidas.d_ganhos.casos.empate.valor_label` | `"16.39"` | `"17.17"` | - | igual |
| `medidas.d_ganhos.casos.empate.valor_label_visivel` | `true` | `true` | - | igual |
| `medidas.d_ganhos.casos.rei_derrota.delta_dinheiro` | `0` | `0` | 0 | igual |
| `medidas.d_ganhos.casos.rei_derrota.titulo` | `"Derrota! Volte quando estiver mais forte."` | `"Derrota! Volte quando estiver mais forte."` | - | igual |
| `medidas.d_ganhos.casos.rei_derrota.valor_label` | `"20.00"` | `"20.00"` | - | igual |
| `medidas.d_ganhos.casos.rei_derrota.valor_label_visivel` | `false` | `false` | - | igual |
| `medidas.d_ganhos.casos.rei_vencido.delta_dinheiro` | `5000` | `5000` | 0 | igual |
| `medidas.d_ganhos.casos.rei_vencido.titulo` | `"Você venceu os campeões e agora é o Rei dos Galos!"` | `"Você venceu os campeões e agora é o Rei dos Galos!"` | - | igual |
| `medidas.d_ganhos.casos.rei_vencido.valor_label` | `"5000.00"` | `"5000.00"` | - | igual |
| `medidas.d_ganhos.casos.rei_vencido.valor_label_visivel` | `true` | `true` | - | igual |
| `medidas.d_ganhos.casos.vitoria.delta_dinheiro` | `40.980329` | `42.9277209603538` | +1.94739 | igual |
| `medidas.d_ganhos.casos.vitoria.titulo` | `"Vitória!"` | `"Vitória!"` | - | igual |
| `medidas.d_ganhos.casos.vitoria.valor_label` | `"40.98"` | `"42.93"` | - | igual |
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
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.ataques_recebidos_inimigo` | `0` | `0` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.ataques_recebidos_jogador` | `0` | `0` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.jogador.forca` | `90` | `90` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.jogador.pos_ini[0]` | `104` | `104` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.jogador.pos_ini[1]` | `88` | `88` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.jogador.raca` | `"Rhode Island Red"` | `"Rhode Island Red"` | - | igual |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.jogador.resistencia` | `20` | `20` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.ataques_recebidos_inimigo` | `0` | `0` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.ataques_recebidos_jogador` | `0` | `0` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.jogador.forca` | `90` | `90` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.jogador.pos_ini[0]` | `104` | `104` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.jogador.pos_ini[1]` | `88` | `88` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.jogador.raca` | `"Rhode Island Red"` | `"Rhode Island Red"` | - | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.jogador.resistencia` | `20` | `20` | 0 | igual |
| `medidas.b_empurrao.casos[0].divergencia_modulo_menos_abs_formula` | `0` | `0` | 0 | igual |
| `medidas.b_empurrao.casos[0].modulo_medido` | `80` | `80` | 0 | igual |
| `medidas.b_empurrao.casos[0].velocidade_aponta_para_longe_do_atacante` | `true` | `true` | - | igual |
| `medidas.b_empurrao.casos[1].divergencia_modulo_menos_abs_formula` | `0` | `0` | 0 | igual |
| `medidas.b_empurrao.casos[1].modulo_medido` | `40` | `40` | 0 | igual |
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
| `medidas.d_ganhos.casos.empate.delta_dinheiro` | `16.392132` | `17.1710883841415` | +0.778956 | igual |
| `medidas.d_ganhos.casos.empate.titulo` | `"Empate!"` | `"Empate!"` | - | igual |
| `medidas.d_ganhos.casos.empate.valor_label` | `"16.39"` | `"17.17"` | - | igual |
| `medidas.d_ganhos.casos.empate.valor_label_visivel` | `true` | `true` | - | igual |
| `medidas.d_ganhos.casos.rei_derrota.delta_dinheiro` | `0` | `0` | 0 | igual |
| `medidas.d_ganhos.casos.rei_derrota.titulo` | `"Derrota! Volte quando estiver mais forte."` | `"Derrota! Volte quando estiver mais forte."` | - | igual |
| `medidas.d_ganhos.casos.rei_derrota.valor_label` | `"20.00"` | `"20.00"` | - | igual |
| `medidas.d_ganhos.casos.rei_derrota.valor_label_visivel` | `false` | `false` | - | igual |
| `medidas.d_ganhos.casos.rei_vencido.delta_dinheiro` | `5000` | `5000` | 0 | igual |
| `medidas.d_ganhos.casos.rei_vencido.titulo` | `"Você venceu os campeões e agora é o Rei dos Galos!"` | `"Você venceu os campeões e agora é o Rei dos Galos!"` | - | igual |
| `medidas.d_ganhos.casos.rei_vencido.valor_label` | `"5000.00"` | `"5000.00"` | - | igual |
| `medidas.d_ganhos.casos.rei_vencido.valor_label_visivel` | `true` | `true` | - | igual |
| `medidas.d_ganhos.casos.vitoria.delta_dinheiro` | `40.980329` | `42.9277209603538` | +1.94739 | igual |
| `medidas.d_ganhos.casos.vitoria.titulo` | `"Vitória!"` | `"Vitória!"` | - | igual |
| `medidas.d_ganhos.casos.vitoria.valor_label` | `"40.98"` | `"42.93"` | - | igual |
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
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.aposta_adv` | `139.944408` | `146.652365258114` | +6.70796 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.aposta_galo` | `110.16332` | `98.4120807598037` | -11.7512 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.frames_fisica` | `2606` | `2485` | -121 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.frames_fisica_engine` | `2606` | `2485` | -121 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.golpes_no_inimigo_contados_pela_captura` | `40` | `54` | +14 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.golpes_no_jogador_contados_pela_captura` | `8` | `8` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.inimigo.forca` | `60` | `60` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.inimigo.pos_fim[0]` | `95.015976` | `94.8999633789063` | -0.116013 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.inimigo.pos_fim[1]` | `106.737297` | `69.1240081787109` | -37.6133 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.inimigo.pos_ini[0]` | `216.316849` | `216.316848754883` | -2.45117e-7 | igual (arredondamento da 3.6, 6 casas) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.inimigo.pos_ini[1]` | `88.270584` | `88.2705841064453` | +1.06445e-7 | igual (arredondamento da 3.6, 6 casas) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.inimigo.raca` | `"Plymouth Rock"` | `"Plymouth Rock"` | - | igual |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.inimigo.resistencia` | `10` | `10` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.jogador.pos_fim[0]` | `77.938477` | `78.3275527954102` | +0.389076 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.jogador.pos_fim[1]` | `92.74939` | `81.1038970947266` | -11.6455 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.limite_atingido` | `false` | `false` | - | igual |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.pote_final` | `250.107728` | `245.064446017918` | -5.04328 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.pote_inicial` | `40` | `40` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.resultado` | `"PERDEU"` | `"PERDEU"` | - | igual |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.segundos` | `43.433333` | `41.4166666666667` | -2.01667 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.tempo_label_restante` | `17` | `19` | +2 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.terminou` | `true` | `true` | - | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.descricao` | `"jogador sem nenhuma entrada (nenhuma acao pressionada); posicao na...` | `"jogador sem nenhuma entrada (nenhuma acao pressionada); posicao na...` | - | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.aposta_adv` | `90.107061` | `107.000704539436` | +16.8936 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.aposta_galo` | `73.814257` | `64.7101793019789` | -9.10408 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.frames_fisica` | `1529` | `1449` | -80 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.frames_fisica_engine` | `1529` | `1449` | -80 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.golpes_no_inimigo_contados_pela_captura` | `0` | `0` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.golpes_no_jogador_contados_pela_captura` | `7` | `7` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.inimigo.forca` | `60` | `60` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.inimigo.pos_fim[0]` | `99.944412` | `99.5168075561523` | -0.427604 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.inimigo.pos_fim[1]` | `84.454544` | `87.0761337280273` | +2.62159 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.inimigo.pos_ini[0]` | `216.316849` | `216.316848754883` | -2.45117e-7 | igual (arredondamento da 3.6, 6 casas) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.inimigo.pos_ini[1]` | `88.270584` | `88.2705841064453` | +1.06445e-7 | igual (arredondamento da 3.6, 6 casas) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.inimigo.raca` | `"Plymouth Rock"` | `"Plymouth Rock"` | - | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.inimigo.resistencia` | `10` | `10` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.jogador.pos_fim[0]` | `78.890907` | `78.7012023925781` | -0.189705 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.jogador.pos_fim[1]` | `92.904732` | `91.3044967651367` | -1.60024 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.limite_atingido` | `false` | `false` | - | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.pote_final` | `163.921318` | `171.710883841415` | +7.78957 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.pote_inicial` | `40` | `40` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.resultado` | `"PERDEU"` | `"PERDEU"` | - | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.segundos` | `25.483333` | `24.15` | -1.33333 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.tempo_label_restante` | `35` | `36` | +1 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.terminou` | `true` | `true` | - | igual |
| `medidas.a_duracao_luta.seed_reaplicada_antes_de_cada_luta` | `633` | `633` | 0 | igual |
| `medidas.a_duracao_luta.unidade` | `"frames de fisica; fps = 60"` | `"frames de fisica; fps = 60"` | - | igual |
| `medidas.b_empurrao.casos[0].atacante` | `"jogador"` | `"jogador"` | - | igual |
| `medidas.b_empurrao.casos[0].forca_atacante` | `90` | `90` | 0 | igual |
| `medidas.b_empurrao.casos[0].formula_forca_menos_resistencia` | `80` | `80` | 0 | igual |
| `medidas.b_empurrao.casos[0].galo_alvo` | `"Plymouth Rock"` | `"Plymouth Rock"` | - | igual |
| `medidas.b_empurrao.casos[0].galo_atacante` | `"Rhode Island Red"` | `"Rhode Island Red"` | - | igual |
| `medidas.b_empurrao.casos[0].resistencia_alvo` | `10` | `10` | 0 | igual |
| `medidas.b_empurrao.casos[0].resistencia_forcada_em_memoria` | `false` | `false` | - | igual |
| `medidas.b_empurrao.casos[0].vetor_velocidade[0]` | `79.999763` | `79.9997634887695` | +4.8877e-7 | igual (arredondamento da 3.6, 6 casas) |
| `medidas.b_empurrao.casos[0].vetor_velocidade[1]` | `0.192729` | `0.192728564143181` | -4.35857e-7 | igual (arredondamento da 3.6, 6 casas) |
| `medidas.b_empurrao.casos[1].atacante` | `"inimigo"` | `"inimigo"` | - | igual |
| `medidas.b_empurrao.casos[1].forca_atacante` | `60` | `60` | 0 | igual |
| `medidas.b_empurrao.casos[1].formula_forca_menos_resistencia` | `40` | `40` | 0 | igual |
| `medidas.b_empurrao.casos[1].galo_alvo` | `"Rhode Island Red"` | `"Rhode Island Red"` | - | igual |
| `medidas.b_empurrao.casos[1].galo_atacante` | `"Plymouth Rock"` | `"Plymouth Rock"` | - | igual |
| `medidas.b_empurrao.casos[1].resistencia_alvo` | `20` | `20` | 0 | igual |
| `medidas.b_empurrao.casos[1].resistencia_forcada_em_memoria` | `false` | `false` | - | igual |
| `medidas.b_empurrao.casos[1].vetor_velocidade[0]` | `-39.999882` | `-39.9998817443848` | +2.55615e-7 | igual (arredondamento da 3.6, 6 casas) |
| `medidas.b_empurrao.casos[1].vetor_velocidade[1]` | `-0.096364` | `-0.0963642820715904` | -2.82072e-7 | igual (arredondamento da 3.6, 6 casas) |
| `medidas.b_empurrao.casos[2].atacante` | `"jogador"` | `"jogador"` | - | igual |
| `medidas.b_empurrao.casos[2].forca_atacante` | `90` | `90` | 0 | igual |
| `medidas.b_empurrao.casos[2].formula_forca_menos_resistencia` | `-10` | `-10` | 0 | igual |
| `medidas.b_empurrao.casos[2].galo_alvo` | `"Plymouth Rock"` | `"Plymouth Rock"` | - | igual |
| `medidas.b_empurrao.casos[2].galo_atacante` | `"Rhode Island Red"` | `"Rhode Island Red"` | - | igual |
| `medidas.b_empurrao.casos[2].resistencia_alvo` | `100` | `100` | 0 | igual |
| `medidas.b_empurrao.casos[2].resistencia_forcada_em_memoria` | `true` | `true` | - | igual |
| `medidas.b_empurrao.casos[2].vetor_velocidade[0]` | `-9.99997` | `-9.99997043609619` | -4.36096e-7 | igual (arredondamento da 3.6, 6 casas) |
| `medidas.b_empurrao.casos[2].vetor_velocidade[1]` | `-0.024091` | `-0.0240910705178976` | -7.05179e-8 | igual (arredondamento da 3.6, 6 casas) |
| `medidas.b_empurrao.casos[3].atacante` | `"inimigo"` | `"inimigo"` | - | igual |
| `medidas.b_empurrao.casos[3].forca_atacante` | `60` | `60` | 0 | igual |
| `medidas.b_empurrao.casos[3].formula_forca_menos_resistencia` | `-10` | `-10` | 0 | igual |
| `medidas.b_empurrao.casos[3].galo_alvo` | `"Rhode Island Red"` | `"Rhode Island Red"` | - | igual |
| `medidas.b_empurrao.casos[3].galo_atacante` | `"Plymouth Rock"` | `"Plymouth Rock"` | - | igual |
| `medidas.b_empurrao.casos[3].resistencia_alvo` | `70` | `70` | 0 | igual |
| `medidas.b_empurrao.casos[3].resistencia_forcada_em_memoria` | `true` | `true` | - | igual |
| `medidas.b_empurrao.casos[3].vetor_velocidade[0]` | `9.99997` | `9.99997043609619` | +4.36096e-7 | igual (arredondamento da 3.6, 6 casas) |
| `medidas.b_empurrao.casos[3].vetor_velocidade[1]` | `0.024091` | `0.0240910705178976` | +7.05179e-8 | igual (arredondamento da 3.6, 6 casas) |
| `medidas.b_empurrao.formula` | `"velocidade = -direcao * (forca_atacante - resistencia_alvo); modul...` | `"velocidade = -direcao * (forca_atacante - resistencia_alvo); modul...` | - | igual |
| `medidas.c_pote.achado_sinais_nao_conectados.efeito` | `"ataques_recebidos_jogador/inimigo ficam sempre 0 (ver a_duracao_lu...` | `"ataques_recebidos_jogador/inimigo ficam sempre 0 (ver a_duracao_lu...` | - | igual |
| `medidas.c_pote.nota` | `"pote final depende do instante do fim da luta e da fila de rand do...` | `"pote final depende do instante do fim da luta e da fila de rand do...` | - | igual |
| `medidas.c_pote.pote_final_ataque_a_cada_30_frames` | `250.107728` | `245.064446017918` | -5.04328 | difere (registrado) |
| `medidas.c_pote.pote_final_sem_entrada` | `163.921318` | `171.710883841415` | +7.78957 | difere (registrado) |
| `medidas.c_pote.pote_inicial_esperado` | `40` | `40` | 0 | igual |
| `medidas.d_ganhos.casos.derrota.calculado_0` | `0` | `0` | 0 | igual |
| `medidas.d_ganhos.casos.derrota.pote_entrada` | `163.921318` | `171.710883841415` | +7.78957 | difere (registrado) |
| `medidas.d_ganhos.casos.derrota.resultado` | `"PERDEU"` | `"PERDEU"` | - | igual |
| `medidas.d_ganhos.casos.empate.calculado_10pct` | `16.392132` | `17.1710883841415` | +0.778956 | difere (registrado) |
| `medidas.d_ganhos.casos.empate.pote_entrada` | `163.921318` | `171.710883841415` | +7.78957 | difere (registrado) |
| `medidas.d_ganhos.casos.empate.resultado` | `"EMPATE"` | `"EMPATE"` | - | igual |
| `medidas.d_ganhos.casos.rei_derrota.esperado` | `"label de ganhos oculto, sem ganho"` | `"label de ganhos oculto, sem ganho"` | - | igual |
| `medidas.d_ganhos.casos.rei_derrota.pote_entrada` | `0` | `0` | 0 | igual |
| `medidas.d_ganhos.casos.rei_derrota.resultado` | `"PERDEU"` | `"PERDEU"` | - | igual |
| `medidas.d_ganhos.casos.rei_vencido.esperado` | `5000` | `5000` | 0 | igual |
| `medidas.d_ganhos.casos.rei_vencido.pote_entrada` | `0` | `0` | 0 | igual |
| `medidas.d_ganhos.casos.rei_vencido.resultado` | `"REI_DOS_GALOS"` | `"REI_DOS_GALOS"` | - | igual |
| `medidas.d_ganhos.casos.vitoria.calculado_25pct` | `40.980329` | `42.9277209603538` | +1.94739 | difere (registrado) |
| `medidas.d_ganhos.casos.vitoria.pote_entrada` | `163.921318` | `171.710883841415` | +7.78957 | difere (registrado) |
| `medidas.d_ganhos.casos.vitoria.resultado` | `"GANHOU"` | `"GANHOU"` | - | igual |
| `medidas.d_ganhos.pote_usado` | `163.921318` | `171.710883841415` | +7.78957 | difere (registrado) |
| `ringue_fim.frames_ate_fim` | `58` | `58` | 0 | igual |
| `ringue_meio.frames_ate_t30` | `1793` | `1794` | +1 | difere (registrado) |

### 640x360

| Campo | 3.6 | 4.7.2 | Delta | Veredito |
| --- | --- | --- | --- | --- |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.descricao` | `"jogador parado, acao ataque pressionada nos frames de fisica multi...` | `"jogador parado, acao ataque pressionada nos frames de fisica multi...` | - | igual |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.aposta_adv` | `139.944408` | `146.652365258114` | +6.70796 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.aposta_galo` | `110.16332` | `98.4120807598037` | -11.7512 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.frames_fisica` | `2606` | `2485` | -121 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.frames_fisica_engine` | `2606` | `2485` | -121 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.golpes_no_inimigo_contados_pela_captura` | `40` | `54` | +14 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.golpes_no_jogador_contados_pela_captura` | `8` | `8` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.inimigo.forca` | `60` | `60` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.inimigo.pos_fim[0]` | `95.015976` | `94.8999633789063` | -0.116013 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.inimigo.pos_fim[1]` | `106.737297` | `69.1240081787109` | -37.6133 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.inimigo.pos_ini[0]` | `216.316849` | `216.316848754883` | -2.45117e-7 | igual (arredondamento da 3.6, 6 casas) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.inimigo.pos_ini[1]` | `88.270584` | `88.2705841064453` | +1.06445e-7 | igual (arredondamento da 3.6, 6 casas) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.inimigo.raca` | `"Plymouth Rock"` | `"Plymouth Rock"` | - | igual |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.inimigo.resistencia` | `10` | `10` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.jogador.pos_fim[0]` | `77.938477` | `78.3275527954102` | +0.389076 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.jogador.pos_fim[1]` | `92.74939` | `81.1038970947266` | -11.6455 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.limite_atingido` | `false` | `false` | - | igual |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.pote_final` | `250.107728` | `245.064446017918` | -5.04328 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.pote_inicial` | `40` | `40` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.resultado` | `"PERDEU"` | `"PERDEU"` | - | igual |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.segundos` | `43.433333` | `41.4166666666667` | -2.01667 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.tempo_label_restante` | `17` | `19` | +2 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.ataque_a_cada_30_frames.medido.terminou` | `true` | `true` | - | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.descricao` | `"jogador sem nenhuma entrada (nenhuma acao pressionada); posicao na...` | `"jogador sem nenhuma entrada (nenhuma acao pressionada); posicao na...` | - | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.aposta_adv` | `90.107061` | `107.000704539436` | +16.8936 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.aposta_galo` | `73.814257` | `64.7101793019789` | -9.10408 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.frames_fisica` | `1529` | `1449` | -80 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.frames_fisica_engine` | `1529` | `1449` | -80 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.golpes_no_inimigo_contados_pela_captura` | `0` | `0` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.golpes_no_jogador_contados_pela_captura` | `7` | `7` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.inimigo.forca` | `60` | `60` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.inimigo.pos_fim[0]` | `99.944412` | `99.5168075561523` | -0.427604 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.inimigo.pos_fim[1]` | `84.454544` | `87.0761337280273` | +2.62159 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.inimigo.pos_ini[0]` | `216.316849` | `216.316848754883` | -2.45117e-7 | igual (arredondamento da 3.6, 6 casas) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.inimigo.pos_ini[1]` | `88.270584` | `88.2705841064453` | +1.06445e-7 | igual (arredondamento da 3.6, 6 casas) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.inimigo.raca` | `"Plymouth Rock"` | `"Plymouth Rock"` | - | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.inimigo.resistencia` | `10` | `10` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.jogador.pos_fim[0]` | `78.890907` | `78.7012023925781` | -0.189705 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.jogador.pos_fim[1]` | `92.904732` | `91.3044967651367` | -1.60024 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.limite_atingido` | `false` | `false` | - | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.pote_final` | `163.921318` | `171.710883841415` | +7.78957 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.pote_inicial` | `40` | `40` | 0 | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.resultado` | `"PERDEU"` | `"PERDEU"` | - | igual |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.segundos` | `25.483333` | `24.15` | -1.33333 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.tempo_label_restante` | `35` | `36` | +1 | difere (registrado) |
| `medidas.a_duracao_luta.roteiros.sem_entrada.medido.terminou` | `true` | `true` | - | igual |
| `medidas.a_duracao_luta.seed_reaplicada_antes_de_cada_luta` | `633` | `633` | 0 | igual |
| `medidas.a_duracao_luta.unidade` | `"frames de fisica; fps = 60"` | `"frames de fisica; fps = 60"` | - | igual |
| `medidas.b_empurrao.casos[0].atacante` | `"jogador"` | `"jogador"` | - | igual |
| `medidas.b_empurrao.casos[0].forca_atacante` | `90` | `90` | 0 | igual |
| `medidas.b_empurrao.casos[0].formula_forca_menos_resistencia` | `80` | `80` | 0 | igual |
| `medidas.b_empurrao.casos[0].galo_alvo` | `"Plymouth Rock"` | `"Plymouth Rock"` | - | igual |
| `medidas.b_empurrao.casos[0].galo_atacante` | `"Rhode Island Red"` | `"Rhode Island Red"` | - | igual |
| `medidas.b_empurrao.casos[0].resistencia_alvo` | `10` | `10` | 0 | igual |
| `medidas.b_empurrao.casos[0].resistencia_forcada_em_memoria` | `false` | `false` | - | igual |
| `medidas.b_empurrao.casos[0].vetor_velocidade[0]` | `79.999763` | `79.9997634887695` | +4.8877e-7 | igual (arredondamento da 3.6, 6 casas) |
| `medidas.b_empurrao.casos[0].vetor_velocidade[1]` | `0.192729` | `0.192728564143181` | -4.35857e-7 | igual (arredondamento da 3.6, 6 casas) |
| `medidas.b_empurrao.casos[1].atacante` | `"inimigo"` | `"inimigo"` | - | igual |
| `medidas.b_empurrao.casos[1].forca_atacante` | `60` | `60` | 0 | igual |
| `medidas.b_empurrao.casos[1].formula_forca_menos_resistencia` | `40` | `40` | 0 | igual |
| `medidas.b_empurrao.casos[1].galo_alvo` | `"Rhode Island Red"` | `"Rhode Island Red"` | - | igual |
| `medidas.b_empurrao.casos[1].galo_atacante` | `"Plymouth Rock"` | `"Plymouth Rock"` | - | igual |
| `medidas.b_empurrao.casos[1].resistencia_alvo` | `20` | `20` | 0 | igual |
| `medidas.b_empurrao.casos[1].resistencia_forcada_em_memoria` | `false` | `false` | - | igual |
| `medidas.b_empurrao.casos[1].vetor_velocidade[0]` | `-39.999882` | `-39.9998817443848` | +2.55615e-7 | igual (arredondamento da 3.6, 6 casas) |
| `medidas.b_empurrao.casos[1].vetor_velocidade[1]` | `-0.096364` | `-0.0963642820715904` | -2.82072e-7 | igual (arredondamento da 3.6, 6 casas) |
| `medidas.b_empurrao.casos[2].atacante` | `"jogador"` | `"jogador"` | - | igual |
| `medidas.b_empurrao.casos[2].forca_atacante` | `90` | `90` | 0 | igual |
| `medidas.b_empurrao.casos[2].formula_forca_menos_resistencia` | `-10` | `-10` | 0 | igual |
| `medidas.b_empurrao.casos[2].galo_alvo` | `"Plymouth Rock"` | `"Plymouth Rock"` | - | igual |
| `medidas.b_empurrao.casos[2].galo_atacante` | `"Rhode Island Red"` | `"Rhode Island Red"` | - | igual |
| `medidas.b_empurrao.casos[2].resistencia_alvo` | `100` | `100` | 0 | igual |
| `medidas.b_empurrao.casos[2].resistencia_forcada_em_memoria` | `true` | `true` | - | igual |
| `medidas.b_empurrao.casos[2].vetor_velocidade[0]` | `-9.99997` | `-9.99997043609619` | -4.36096e-7 | igual (arredondamento da 3.6, 6 casas) |
| `medidas.b_empurrao.casos[2].vetor_velocidade[1]` | `-0.024091` | `-0.0240910705178976` | -7.05179e-8 | igual (arredondamento da 3.6, 6 casas) |
| `medidas.b_empurrao.casos[3].atacante` | `"inimigo"` | `"inimigo"` | - | igual |
| `medidas.b_empurrao.casos[3].forca_atacante` | `60` | `60` | 0 | igual |
| `medidas.b_empurrao.casos[3].formula_forca_menos_resistencia` | `-10` | `-10` | 0 | igual |
| `medidas.b_empurrao.casos[3].galo_alvo` | `"Rhode Island Red"` | `"Rhode Island Red"` | - | igual |
| `medidas.b_empurrao.casos[3].galo_atacante` | `"Plymouth Rock"` | `"Plymouth Rock"` | - | igual |
| `medidas.b_empurrao.casos[3].resistencia_alvo` | `70` | `70` | 0 | igual |
| `medidas.b_empurrao.casos[3].resistencia_forcada_em_memoria` | `true` | `true` | - | igual |
| `medidas.b_empurrao.casos[3].vetor_velocidade[0]` | `9.99997` | `9.99997043609619` | +4.36096e-7 | igual (arredondamento da 3.6, 6 casas) |
| `medidas.b_empurrao.casos[3].vetor_velocidade[1]` | `0.024091` | `0.0240910705178976` | +7.05179e-8 | igual (arredondamento da 3.6, 6 casas) |
| `medidas.b_empurrao.formula` | `"velocidade = -direcao * (forca_atacante - resistencia_alvo); modul...` | `"velocidade = -direcao * (forca_atacante - resistencia_alvo); modul...` | - | igual |
| `medidas.c_pote.achado_sinais_nao_conectados.efeito` | `"ataques_recebidos_jogador/inimigo ficam sempre 0 (ver a_duracao_lu...` | `"ataques_recebidos_jogador/inimigo ficam sempre 0 (ver a_duracao_lu...` | - | igual |
| `medidas.c_pote.nota` | `"pote final depende do instante do fim da luta e da fila de rand do...` | `"pote final depende do instante do fim da luta e da fila de rand do...` | - | igual |
| `medidas.c_pote.pote_final_ataque_a_cada_30_frames` | `250.107728` | `245.064446017918` | -5.04328 | difere (registrado) |
| `medidas.c_pote.pote_final_sem_entrada` | `163.921318` | `171.710883841415` | +7.78957 | difere (registrado) |
| `medidas.c_pote.pote_inicial_esperado` | `40` | `40` | 0 | igual |
| `medidas.d_ganhos.casos.derrota.calculado_0` | `0` | `0` | 0 | igual |
| `medidas.d_ganhos.casos.derrota.pote_entrada` | `163.921318` | `171.710883841415` | +7.78957 | difere (registrado) |
| `medidas.d_ganhos.casos.derrota.resultado` | `"PERDEU"` | `"PERDEU"` | - | igual |
| `medidas.d_ganhos.casos.empate.calculado_10pct` | `16.392132` | `17.1710883841415` | +0.778956 | difere (registrado) |
| `medidas.d_ganhos.casos.empate.pote_entrada` | `163.921318` | `171.710883841415` | +7.78957 | difere (registrado) |
| `medidas.d_ganhos.casos.empate.resultado` | `"EMPATE"` | `"EMPATE"` | - | igual |
| `medidas.d_ganhos.casos.rei_derrota.esperado` | `"label de ganhos oculto, sem ganho"` | `"label de ganhos oculto, sem ganho"` | - | igual |
| `medidas.d_ganhos.casos.rei_derrota.pote_entrada` | `0` | `0` | 0 | igual |
| `medidas.d_ganhos.casos.rei_derrota.resultado` | `"PERDEU"` | `"PERDEU"` | - | igual |
| `medidas.d_ganhos.casos.rei_vencido.esperado` | `5000` | `5000` | 0 | igual |
| `medidas.d_ganhos.casos.rei_vencido.pote_entrada` | `0` | `0` | 0 | igual |
| `medidas.d_ganhos.casos.rei_vencido.resultado` | `"REI_DOS_GALOS"` | `"REI_DOS_GALOS"` | - | igual |
| `medidas.d_ganhos.casos.vitoria.calculado_25pct` | `40.980329` | `42.9277209603538` | +1.94739 | difere (registrado) |
| `medidas.d_ganhos.casos.vitoria.pote_entrada` | `163.921318` | `171.710883841415` | +7.78957 | difere (registrado) |
| `medidas.d_ganhos.casos.vitoria.resultado` | `"GANHOU"` | `"GANHOU"` | - | igual |
| `medidas.d_ganhos.pote_usado` | `163.921318` | `171.710883841415` | +7.78957 | difere (registrado) |
| `ringue_fim.frames_ate_fim` | `58` | `58` | 0 | igual |
| `ringue_meio.frames_ate_t30` | `1793` | `1794` | +1 | difere (registrado) |

## Categoria 3: difere por construcao (ignorado)

### 320x180

| Campo | 3.6 | 4.7.2 | Delta | Veredito |
| --- | --- | --- | --- | --- |
| `aviso_prints` | `"ringue_meio/ringue_fim e png_* sao da captura de prints (captura d...` | `"ringue_meio/ringue_fim e png_* sao da captura de prints (captura d...` | - | ignorado (difere por construcao) |
| `commit` | `"e15d113"` | `"b27705d"` | - | ignorado (difere por construcao) |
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
| `medidas.e_valores_iniciais.dinheiro_inicial.origem` | `"Dados.gd:3"` | `"Dados.gd:3"` | - | ignorado (difere por construcao) |
| `medidas.e_valores_iniciais.entrada.modo` | `"runtime (aperta _on_Batalhar_button_down com 160.00)"` | `"runtime (aperta _on_Batalhar_button_down com 160.00)"` | - | ignorado (difere por construcao) |
| `medidas.e_valores_iniciais.entrada.origem` | `"menus/SelecionarGalo.gd:20 (limite) e :30 (deducao)"` | `"menus/SelecionarGalo.gd:20 (limite) e :30 (deducao)"` | - | ignorado (difere por construcao) |
| `medidas.e_valores_iniciais.galo_inicial.modo` | `"runtime"` | `"runtime"` | - | ignorado (difere por construcao) |
| `medidas.e_valores_iniciais.galo_inicial.origem` | `"Dados.gd:8; forca em dados/GaloManager.tscn:25; velocidade e resis...` | `"Dados.gd:8; forca em dados/GaloManager.tscn:25; velocidade e resis...` | - | ignorado (difere por construcao) |
| `medidas.e_valores_iniciais.precos_loja.modo` | `"runtime (propriedades da cena Loja instanciada)"` | `"runtime (propriedades da cena Loja instanciada)"` | - | ignorado (difere por construcao) |
| `medidas.e_valores_iniciais.precos_loja.origem` | `"menus/Loja.gd:3-5 (exports; sem override no Loja.tscn)"` | `"menus/Loja.gd:3-5 (exports; sem override no Loja.tscn)"` | - | ignorado (difere por construcao) |
| `medidas.f_racao.modo` | `"runtime (duplicata do Rhode Island Red de GaloManager)"` | `"runtime (duplicata do Rhode Island Red de GaloManager)"` | - | ignorado (difere por construcao) |
| `medidas.f_racao.origem` | `"dados/Galo.gd:38-41"` | `"dados/Galo.gd:38-41"` | - | ignorado (difere por construcao) |
| `medidas.legenda` | `"origem = arquivo:linha no e15d113; modo = runtime (medido rodando ...` | `"origem = arquivo:linha no e15d113 (referencia 3.6); modo = runtime...` | - | ignorado (difere por construcao) |
| `versao_godot` | `"3.6.3"` | `"4.7.2"` | - | ignorado (difere por construcao) |

### 640x360

| Campo | 3.6 | 4.7.2 | Delta | Veredito |
| --- | --- | --- | --- | --- |
| `aviso_prints` | `"ringue_meio/ringue_fim e png_* sao da captura de prints (captura d...` | `"ringue_meio/ringue_fim e png_* sao da captura de prints (captura d...` | - | ignorado (difere por construcao) |
| `commit` | `"e15d113"` | `"b27705d"` | - | ignorado (difere por construcao) |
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
| `medidas.e_valores_iniciais.dinheiro_inicial.origem` | `"Dados.gd:3"` | `"Dados.gd:3"` | - | ignorado (difere por construcao) |
| `medidas.e_valores_iniciais.entrada.modo` | `"runtime (aperta _on_Batalhar_button_down com 160.00)"` | `"runtime (aperta _on_Batalhar_button_down com 160.00)"` | - | ignorado (difere por construcao) |
| `medidas.e_valores_iniciais.entrada.origem` | `"menus/SelecionarGalo.gd:20 (limite) e :30 (deducao)"` | `"menus/SelecionarGalo.gd:20 (limite) e :30 (deducao)"` | - | ignorado (difere por construcao) |
| `medidas.e_valores_iniciais.galo_inicial.modo` | `"runtime"` | `"runtime"` | - | ignorado (difere por construcao) |
| `medidas.e_valores_iniciais.galo_inicial.origem` | `"Dados.gd:8; forca em dados/GaloManager.tscn:25; velocidade e resis...` | `"Dados.gd:8; forca em dados/GaloManager.tscn:25; velocidade e resis...` | - | ignorado (difere por construcao) |
| `medidas.e_valores_iniciais.precos_loja.modo` | `"runtime (propriedades da cena Loja instanciada)"` | `"runtime (propriedades da cena Loja instanciada)"` | - | ignorado (difere por construcao) |
| `medidas.e_valores_iniciais.precos_loja.origem` | `"menus/Loja.gd:3-5 (exports; sem override no Loja.tscn)"` | `"menus/Loja.gd:3-5 (exports; sem override no Loja.tscn)"` | - | ignorado (difere por construcao) |
| `medidas.f_racao.modo` | `"runtime (duplicata do Rhode Island Red de GaloManager)"` | `"runtime (duplicata do Rhode Island Red de GaloManager)"` | - | ignorado (difere por construcao) |
| `medidas.f_racao.origem` | `"dados/Galo.gd:38-41"` | `"dados/Galo.gd:38-41"` | - | ignorado (difere por construcao) |
| `medidas.legenda` | `"origem = arquivo:linha no e15d113; modo = runtime (medido rodando ...` | `"origem = arquivo:linha no e15d113 (referencia 3.6); modo = runtime...` | - | ignorado (difere por construcao) |
| `versao_godot` | `"3.6.3"` | `"4.7.2"` | - | ignorado (difere por construcao) |

## Prints

Metrica: % de pixels com algum canal (RGBA) acima de 24/255; limiar 1% nas telas estaticas. `Ringue_*` so registra a metrica (julgamento por estrutura: HUD, ringue, sprites, fonte, contorno). Par = 3.6 | 4.7.2 lado a lado; diff = vermelho onde passa do limiar, cinza escuro no resto. Caminhos relativos ao `--out`.

### 320x180

| Imagem | Tipo | Pixels acima do limiar | Veredito | sha256 3.6 | sha256 4.7.2 | Par | Diff |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `MenuIniciar.png` | estatica | 10.2622% (5911 de 57600) | REPROVA (acima de 1%) | `f7c6e00dfba2ea36cb1f8f161d46616cb389bc46b91c474fb733c7397159052c` | `ee243ea1b5489f55c4e1c3aa4841ca66309b9558e846eadc4e739ec5203b5371` | `320x180/MenuIniciar_par.png` | `320x180/MenuIniciar_diff.png` |
| `MenuIniciar_sobre.png` | estatica | 23.4826% (13526 de 57600) | REPROVA (acima de 1%) | `0893c8243a3f22f0a75eda914952fdb9c3a36ee205b4f193e951d23e85bbacb3` | `d222e8462367e9a23bbaa7d11b65ddef3663f7dfd7890e5fd6b83408f9b4dd85` | `320x180/MenuIniciar_sobre_par.png` | `320x180/MenuIniciar_sobre_diff.png` |
| `SelecionarGalo.png` | estatica | 20.0677% (11559 de 57600) | REPROVA (acima de 1%) | `e13a989a580993b824005a92b69ac1456a7e48f5c24d71195cb70d386510293d` | `dfff9fad10f932319957b73b9ca02fc878d5a9d809090faa8b4596fae0841f95` | `320x180/SelecionarGalo_par.png` | `320x180/SelecionarGalo_diff.png` |
| `SelecionarGalo_rei.png` | estatica | 19.2708% (11100 de 57600) | REPROVA (acima de 1%) | `95ddbcc5e0e2599d926180926b075652c45f54a0eba8bf4d5f3b9571908581fd` | `fb97fdf68ea7497676737e6fe83c2b7451cc80ff79d64e66c92ab4a88869e167` | `320x180/SelecionarGalo_rei_par.png` | `320x180/SelecionarGalo_rei_diff.png` |
| `Ringue_inicio.png` | Ringue | 56.1094% (32319 de 57600) | registrada (julgamento por estrutura, na revisao visual) | `7e54453f19d48e7df41e430e325cbcd9e7dcc4e34bb8cec8196611fcc62fcb2a` | `dae14d7c1bffc418ea8c4e6f1fe54910aaae86e9c439b73d6ca2f5a2cfd2b1c2` | `320x180/Ringue_inicio_par.png` | `320x180/Ringue_inicio_diff.png` |
| `Ringue_meio.png` | Ringue | 56.6597% (32636 de 57600) | registrada (julgamento por estrutura, na revisao visual) | `34b632d20f8f9f93759c5fca9b64e64e99d7898bb104532a49ae6ed76bb9de3a` | `7ce00c56701634fc297dcac1f88da6c5047503bc4819b94a0063b1a5964cefc0` | `320x180/Ringue_meio_par.png` | `320x180/Ringue_meio_diff.png` |
| `Ringue_fim.png` | Ringue | 56.6632% (32638 de 57600) | registrada (julgamento por estrutura, na revisao visual) | `725d4cc0e32e58671e9a53418e6c0921a6003fb68055d06e6022565e567e4faa` | `a73c6c9a9de233623fc074cb866cfe69872989e037d19bffe82e2d639961d7f2` | `320x180/Ringue_fim_par.png` | `320x180/Ringue_fim_diff.png` |
| `LutaConcluida_vitoria.png` | estatica | 4.1233% (2375 de 57600) | REPROVA (acima de 1%) | `ee8ebc847963fade7d2cd8b4801af05bd798a5581fbe04eff678f3f4cbc3d346` | `267658affa2783dcde7eb0aa0a4b28f6e5da69f140f7741753a5e01886423956` | `320x180/LutaConcluida_vitoria_par.png` | `320x180/LutaConcluida_vitoria_diff.png` |
| `LutaConcluida_derrota.png` | estatica | 4.1997% (2419 de 57600) | REPROVA (acima de 1%) | `f748baf21577485c16f4e7b729a30eabb693306246568d08683fcbe37dddca4a` | `ee27361b9fa03507e8caf2b16f0385aac2a8e41a8931a88598264fbaa232bbe4` | `320x180/LutaConcluida_derrota_par.png` | `320x180/LutaConcluida_derrota_diff.png` |
| `LutaConcluida_empate.png` | estatica | 3.9878% (2297 de 57600) | REPROVA (acima de 1%) | `de6c643faaa7168a6509230e391a90bb184bcaf435d0d1bde78b4d721f1425c3` | `88ba5ce34bc8dabb07d9eee0a4d66af6522d12869121515e82e1b268347322d1` | `320x180/LutaConcluida_empate_par.png` | `320x180/LutaConcluida_empate_diff.png` |
| `LutaConcluida_rei_vencido.png` | estatica | 15.7431% (9068 de 57600) | REPROVA (acima de 1%) | `377cd8e61967fd452812a047bd36232912e6d3e9c5d8ae2e3a0a6727e3c7e8d5` | `404b914af983fb56f603eacaefdd9bea61fbcb0683b5d030071d18a300f233eb` | `320x180/LutaConcluida_rei_vencido_par.png` | `320x180/LutaConcluida_rei_vencido_diff.png` |
| `LutaConcluida_rei_derrota.png` | estatica | 11.3837% (6557 de 57600) | REPROVA (acima de 1%) | `1bb885eca04a4ee089078e4874b19d7788d9730c923b3c9aa087221140556712` | `a5c6caadc9a2ad70c72248ffc5f28e8b7b15f455477c28a03d2adfe52d8d4995` | `320x180/LutaConcluida_rei_derrota_par.png` | `320x180/LutaConcluida_rei_derrota_diff.png` |
| `Loja.png` | estatica | 16.2813% (9378 de 57600) | REPROVA (acima de 1%) | `8e24ee9938fe481a01c49ccd06febe28b2ccf688df8d6928bf9d19a8f8e9bf65` | `2b063efae521dbbadf4f16c1ffc3807cda8d7c1474ee23a1859549fbbb093592` | `320x180/Loja_par.png` | `320x180/Loja_diff.png` |
| `Aviario.png` | estatica | 19.9323% (11481 de 57600) | REPROVA (acima de 1%) | `1abc14216d0ac37fefc243a33b87930154363fa31ad70c45d63173992322b002` | `bae08dd20a4051ac71275dd4bf14aacb524c94ad9e4cdda5422c936945298d46` | `320x180/Aviario_par.png` | `320x180/Aviario_diff.png` |
| `ReiDosGalos.png` | estatica | 12.2865% (7077 de 57600) | REPROVA (acima de 1%) | `07f3d20b55f0b45945b47e249d1a6c158e30f0e2b1119b4b24afd5b32746b49e` | `4389c27829fe5d67eee54b16931d0d42da9f1e918e3f6ba86ace155ad99a00cf` | `320x180/ReiDosGalos_par.png` | `320x180/ReiDosGalos_diff.png` |

### 640x360

| Imagem | Tipo | Pixels acima do limiar | Veredito | sha256 3.6 | sha256 4.7.2 | Par | Diff |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `MenuIniciar.png` | estatica | 8.4023% (19359 de 230400) | REPROVA (acima de 1%) | `5a6eff673028f6fc19d02ccf639596a08bbed1961312ea1dc1cfe9333cd683ce` | `a749a8c2692d97552367f8018c012b8911e240f6360319cd22c5801eabe62530` | `640x360/MenuIniciar_par.png` | `640x360/MenuIniciar_diff.png` |
| `MenuIniciar_sobre.png` | estatica | 20.7005% (47694 de 230400) | REPROVA (acima de 1%) | `2ed1c949f63b9ca126b40c5ad8fc3b4816277a60acd6dce5d0e50c0badf763a7` | `ccdd89a6efdc7123e0fcce4bc3571cc18cc65d67a61dc428b0a1bf33b2a747d0` | `640x360/MenuIniciar_sobre_par.png` | `640x360/MenuIniciar_sobre_diff.png` |
| `SelecionarGalo.png` | estatica | 21.2656% (48996 de 230400) | REPROVA (acima de 1%) | `41d974a711639ce48bc427dd26b79f5490d08879d5fc7d4944c96c2c010cc743` | `fd941902d03ead681b06093e22d45d219e91e3172cb72ce7c66893041614797c` | `640x360/SelecionarGalo_par.png` | `640x360/SelecionarGalo_diff.png` |
| `SelecionarGalo_rei.png` | estatica | 20.5026% (47238 de 230400) | REPROVA (acima de 1%) | `29726315f1c0e61f5508c5cfc0b01d2cabadf392d9bfa6d9a86dad1a5de36ae9` | `bfb4f6e12d11fcba960dc8dc02a0c025a6ab11371326763fbe80786985a941ad` | `640x360/SelecionarGalo_rei_par.png` | `640x360/SelecionarGalo_rei_diff.png` |
| `Ringue_inicio.png` | Ringue | 56.0152% (129059 de 230400) | registrada (julgamento por estrutura, na revisao visual) | `6b1e59b2afdb1abd3a44b06bf4f225baf50845c0f7cb3ec55e7b69615d8f9f44` | `0c2f8cc724f8db4c06fbda886306fb62fd6f7702d6d27b79e48de793abf614e3` | `640x360/Ringue_inicio_par.png` | `640x360/Ringue_inicio_diff.png` |
| `Ringue_meio.png` | Ringue | 56.5161% (130213 de 230400) | registrada (julgamento por estrutura, na revisao visual) | `2d86573b146c1ad593b30bd8fdf95adf9f33325ce773763abcb6c3b9b8e29bef` | `0e177723accfcb35020a7f851204fc7558c3195fb73ae629a382b9b7f5155fe8` | `640x360/Ringue_meio_par.png` | `640x360/Ringue_meio_diff.png` |
| `Ringue_fim.png` | Ringue | 56.2739% (129655 de 230400) | registrada (julgamento por estrutura, na revisao visual) | `8e4de03375c4c823d17e4292e72c06e9b53e4511578371c93b0219b2d0056be8` | `6d198341eeb44808ef9505892aa0a16c178d3de0c909b8b4168fdeb8b3adf0be` | `640x360/Ringue_fim_par.png` | `640x360/Ringue_fim_diff.png` |
| `LutaConcluida_vitoria.png` | estatica | 3.5720% (8230 de 230400) | REPROVA (acima de 1%) | `edac89f62b8a950b78216287f18bc61f335afe43fa3f5c6467e695038ffe7171` | `3c4c018c4c98c31cb29dc9638695a309d9e39a3e81eaafa78ddb93e48b2cb742` | `640x360/LutaConcluida_vitoria_par.png` | `640x360/LutaConcluida_vitoria_diff.png` |
| `LutaConcluida_derrota.png` | estatica | 3.2604% (7512 de 230400) | REPROVA (acima de 1%) | `e07512825dd594fbccbe82d043b0b55b8619edb81a4167de3acb93ade1e935cf` | `fcbdb1ca4338d7816e108e859bd7ed53d5138877811396c406618049be408588` | `640x360/LutaConcluida_derrota_par.png` | `640x360/LutaConcluida_derrota_diff.png` |
| `LutaConcluida_empate.png` | estatica | 3.3186% (7646 de 230400) | REPROVA (acima de 1%) | `b2a749f57c85fc54f14a97bb9f1e9121964599fdb844f770d6436ba8d3df3974` | `1ff764f6d94ce7f3b76e3d00bb703ff52b66319038b8fe12cf977964629e8e0c` | `640x360/LutaConcluida_empate_par.png` | `640x360/LutaConcluida_empate_diff.png` |
| `LutaConcluida_rei_vencido.png` | estatica | 15.7739% (36343 de 230400) | REPROVA (acima de 1%) | `54d3fe8c94753f62ea3e62ba01a8b6ce28c678136600188f33401051c580abca` | `42a6cc81593f77beac7461c553fbeeae0ea49120407e09723f0e516918612ecb` | `640x360/LutaConcluida_rei_vencido_par.png` | `640x360/LutaConcluida_rei_vencido_diff.png` |
| `LutaConcluida_rei_derrota.png` | estatica | 7.6489% (17623 de 230400) | REPROVA (acima de 1%) | `1de7af750063d3a376497485b24b4248b11002d77217a57ec6230b275011c9e9` | `311066496e9137a6a0f39a270b15bddefcca403a8e2c9d7a757d70bdbd5daa59` | `640x360/LutaConcluida_rei_derrota_par.png` | `640x360/LutaConcluida_rei_derrota_diff.png` |
| `Loja.png` | estatica | 16.2843% (37519 de 230400) | REPROVA (acima de 1%) | `d636ae2783d457ea38dae247d2fc08b7c211f7c95e41fa1c4f47fef6700c449b` | `3f55da25d2b71d274afe3f2ae7752a943ffa61ab28e757098b62fd57c813bd74` | `640x360/Loja_par.png` | `640x360/Loja_diff.png` |
| `Aviario.png` | estatica | 21.1380% (48702 de 230400) | REPROVA (acima de 1%) | `2e60037019ad360a6957c20bcadedac465ed7edae9709898193ad3a8f547af2d` | `bdf2c0cc96564cab5ba246a55ec4d6fe20d170d000c89bba701a9ef324869307` | `640x360/Aviario_par.png` | `640x360/Aviario_diff.png` |
| `ReiDosGalos.png` | estatica | 12.3472% (28448 de 230400) | REPROVA (acima de 1%) | `a9f30d83ed9a59208b5fc88436233e86cbcf7eb6b5e582ffedac70d72c6b1a6b` | `9b3128b95974b0a39f9d8d818b656709de55fc8e74eae65229d74042aa2313bd` | `640x360/ReiDosGalos_par.png` | `640x360/ReiDosGalos_diff.png` |

## Como repetir

1. Capture o commit a medir nas duas resolucoes com `test/paridade/CapturaRef.gd.txt` (passos 1 a 5 de `test/paridade/LEIAME.md`).
2. Compare (Node 18+, sem dependencia; `--out` fora do repo, nunca PNG dentro dele):

   ```
   node test/paridade/comparar.mjs --ref=test/referencia-3.6 --novo=<saida da captura 4.7.2> --out=<pasta fora do repo> --relatorio=test/paridade/RELATORIO-<sha>.md
   ```

3. Exit 0 = categoria 1 igual e telas estaticas dentro do limiar; exit 1 = reprovado (lista na secao Falhas). As telas `Ringue_*` e a leitura dos glifos/contorno sao julgadas pelo par e pelo diff em `--out`.
4. A referencia nao muda: `git diff --stat -- test/referencia-3.6` tem de sair vazio.

