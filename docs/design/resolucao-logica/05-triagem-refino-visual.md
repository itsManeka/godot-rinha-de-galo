# Triagem do refino visual geral

Registro da lista herdada de itens de refino visual, com uma decisao por item. Cada item termina em uma de tres
situacoes: **feito aqui** (com o commit que o entregou, o teste que o prova e o print antes/depois), **sem trabalho**
(ja resolvido ou nao ocorre, com a evidencia) ou **slug dono** (fica para outra feature, com o slug citado).

Commits da rodada: onda 1 = `7cfb0cb`; onda 2 = `7a763ac` (inclui o ADR 0012 e as mudancas de toque); `1aaee3b` so
atualiza o LEIAME do smoke; `b177d37` corrige a deteccao de toque na web; "correcoes" = commit de correcoes pos-revisao que segue `b177d37`. A coluna "Print" diz "PASSO 6" quando o antes/depois (960x540 e 696x278 css) e capturado
pelo teste de jogo.

## Decisoes do dono (2026-12-20)

- **K.O!:** subir o texto para fora da faixa dos galos (opcao A). Mostrar o K.O! com os galos parados muda o
  comportamento da luta e fica com o slug de mecanica.
- **Controles de toque e pausa:** visiveis desde a abertura da luta em dispositivo de toque, superando a regra do
  ADR 0007 (controles so apos o primeiro toque). Registrado no ADR 0012. Teclado ou controle fisico sem tela de toque
  continuam sem controles.
- **Tamanho do Dinheiro (R$):** o valor sobe para fonte 15 (1,5x dos rotulos vizinhos de 10), na mesma linha de base do rotulo; o degrau nitido seguinte (20) ficou grande demais.
- **Racao da Loja:** a altura ja era igual; o destaque de foco passa a ser desenhado dentro da caixa do item.
- **Glifo da pausa:** o dono pediu o triangulo de play quando pausado (asset novo, slug da linha 21).
- **X do Sobre:** inteiro dentro do papel, com 4 px de folga a esquerda e embaixo, no lugar comum do Voltar.
- **Rei dos Galos:** placa com a margem superior antiga e Voltar/Lutar 6 px abaixo dela (so nesta tela).
- **Menu com inset inferior:** placa de descricao e grade dos modos sobem junto com o saldo.
- **Magenta do `galo_3d`:** proposital, nao e defeito. Nenhuma troca de arte nesta rodada.
- **Permissao de metarepo para a arte:** concedida; a arte saiu da rodada, entao nao tem efeito.

## Decisoes de planejamento

- **Rotulo da pausa:** rotulo proprio no overlay de pausa; a confirmacao antes de sair fica com o slug de mecanica.
- **Glifo da pausa:** escurecido por codigo (`modulate`) quando pausado, ate o triangulo novo chegar.
- **Rei dos Galos sem Tempo e Apostas:** igual a referencia; nao e defeito. Incluir os dois campos e mecanica.
- **Arte de pessoas, torcedor novo e ladrilho novo:** ficam em slugs de arte; aqui so reuso de arte existente.

## Triagem

| # | Item | Decisao | Prova ou destino | Print |
|---|---|---|---|---|
| 1 | K.O! encosta nos galos terminados no centro | Feito aqui: K.O! subido para fora da faixa dos galos | Onda 1 (`7cfb0cb`): `test_C509_ko_centralizado_em_x_no_ringue_e_acima_dos_galos_nao_no_centro_do_quadro`, `test_C2366_ko_fora_do_retangulo_dos_galos_terminados` (`test_hud_f770.gd`) | PASSO 6 |
| 2 | Trajes repetidos na plateia | Feito aqui: celulas de traje reescolhidas entre os atlas existentes. Torcedor novo: slug `rinha-e8-arte-torcedor-novo-e-ladrilho-do-chao` | Onda 1 (`7cfb0cb`): `test_C2367_plateia_sem_celula_repetida_e_dentro_da_textura` (`test_hud_f770.gd`) | PASSO 6 |
| 3 | Torcedor cortado ou fantasma na plateia | Feito aqui: celula dentro da textura (onda 1) e faixa extra da plateia recortada ao quadro 480x270, que em janela mais larga que 16:9 mostrava torcedores esmaecidos nas laterais (correcoes) | Onda 1 (`7cfb0cb`): `test_C2367_...`; correcoes: `test_f857_faixa_extra_so_desenha_dentro_do_quadro_em_janela_mais_larga` (`test_hud_f770.gd`) | PASSO 6 |
| 4 | Chao repete grade de 96 px | Feito aqui: ladrilhos com flip alternado, sem asset novo. Ladrilho novo: mesmo slug da linha 2 | Onda 1 (`7cfb0cb`): `test_C2368_ladrilhos_vizinhos_do_chao_tem_flips_diferentes` (`test_hud_f770.gd`) | PASSO 6 |
| 5 | Magenta no `galo_3d` | Sem trabalho: magenta proposital. A spec `galo_3d.yaml` pede um trecho xadrez magenta/preto (`must_keep`) e a ficha de racas "Galo 3D" trata o galo como textura de erro | Spec `esteira-sprites/jogos/rinha-de-galo/specs/characters/galo_3d/galo_3d.yaml` e ficha `RACAS.md` | — |
| 6 | Faixa de 3 px da luta na versao web | Sem trabalho: ja resolvido. A cor do fundo web (`FundoWeb.COR_LUTA` = `#6e6038`) e a mesma do `Fundo` do `Ringue.tscn`, que e o pixel dominante do chao | Teste C2364 da rodada anterior (nao reaberto aqui); confirmacao no print web 696x278 | PASSO 6 (confirmacao) |
| 7 | HUD fora do recorte real do S23 | Slug dono: `f858-qa-final-resolucao-logica` (medida no aparelho) | — | — |
| 8 | Menu inicial: saldo nao consome a area segura inferior | Feito aqui: saldo sobe acima do inset inferior e a placa de descricao e a grade sobem junto (sem sobreposicao ate inset de 15 px logicos); com insets zero fica onde estava. Inset maior que 15 (grade encosta no logo): slug `f858-qa-final-resolucao-logica` | Onda 1 (`7cfb0cb`): `test_C2375_saldo_sobe_acima_do_inset_inferior_e_com_insets_zero_fica_onde_estava`; correcoes: `test_C2375_bloco_de_baixo_*` (`test_menu_inicial_f770.gd`) | PASSO 6 |
| 9 | Tamanho do Dinheiro (R$) | Feito aqui: valor em fonte 15 (1,5x dos rotulos vizinhos), na linha de base do rotulo. Antes ja era igual aos vizinhos (onda 1 nao mudou nada na tela) | Correcoes: `test_C2377_dinheiro_sobe_a_fonte_15_um_degrau_acima_dos_rotulos_e_cabe_na_caixa` (`test_menu_inicial_f770.gd`) e `test_C2221_corr3_...` (`test_sobre_f770.gd`) | PASSO 6 |
| 10 | Voltar da Loja, Voltar de Opcoes e X do Sobre com tamanhos diferentes | Feito aqui: mesmo retangulo, alvo minimo e mesmo desenho (64x32 visiveis) nas tres telas; X do Sobre inteiro dentro do papel com 4 px de folga | Onda 2 (`7a763ac`) e correcoes: `test_C2378_...` (compara tambem o desenho) e `test_f857_c2_folga_esquerda_e_inferior_do_x_do_sobre_sao_iguais_e_ao_menos_4` (`test_menus_alvo_minimo.gd`) | PASSO 6 |
| 11 | `PonteEstado.build` com 17 parametros | Sem trabalho: a condicao (chave nova publicada) nao ocorre nesta rodada | Nenhuma chave nova em `CHAVES_PUBLICADAS` | — |
| 12 | Siglas do Sobre (1J, JT, LJ, iM) sem legenda | Sem trabalho: a legenda ja existe | `Legenda1` e `Legenda2` em `menus/MenuIniciar.tscn` | PASSO 6 (conferencia no print do Sobre) |
| 13 | Barra de rolagem da descricao do galo fina demais | Feito aqui: indicio de rolagem quando a descricao excede a area; galo de descricao curta fica sem indicio | Onda 1 (`7cfb0cb`): `test_c2380_descricao_longa_mostra_indicio_de_rolagem_e_curta_nao` (`test_painel_altura_rolagem_f853.gd`) | PASSO 6 |
| 14 | Foco amarelo do Voltar igual a borda do galo selecionado | Feito aqui: contorno do Voltar com cor ou forma distintas do galo selecionado; mesmo foco das telas irmas | Onda 2 (`7a763ac`): `test_C2381_voltar_focado_com_galo_selecionado_tem_contorno_distinto` e `test_C2381_foco_do_voltar_do_aviario_segue_o_das_telas_irmas` (`test_menus_foco_voltar.gd`) | PASSO 6 |
| 15 | Rei dos Galos: campeao pequeno, 5a linha rente, Raca e Retrato em conflito | Feito aqui: retrato do campeao sobe 12 px e deixa de sobrepor o nome (a fonte do nome nao mudou), folga na 5a linha, Raca x Retrato com 1 px a menos de conflito; placa com a margem superior antiga e Voltar/Lutar 6 px abaixo dela | Onda 2 (`7a763ac`): `test_C2382` a `test_C2386`; correcoes: `test_f857_t8_c1_*` e `test_f857_t8_c2_*` (`test_rei_painel_f853.gd`) | PASSO 6 |
| 16 | Rei dos Galos: contraste dos numeros | Feito aqui: razao de contraste dos numeros na placa com ao menos 4,5:1 | Onda 2 (`7a763ac`): `test_C2387_contraste_dos_numeros_do_rei_na_placa_e_ao_menos_4_5` (`test_rei_painel_f853.gd`). Glifo em px fisicos: slug `f858-qa-final-resolucao-logica` | PASSO 6 |
| 17 | Viniboy mais gordinho (arte de pessoa) | Slug dono: `rinha-e8-arte-pessoas-viniboy-e-maneka` | — | — |
| 18 | Maneka com aparencia de velho calvo (arte de pessoa) | Slug dono: `rinha-e8-arte-pessoas-viniboy-e-maneka` | — | — |
| 19 | Controles de toque e pausa so apos o primeiro toque | Feito aqui: visiveis desde a abertura da luta em dispositivo de toque; teclado sem toque segue sem controles | Onda 2 (`7a763ac`): ADR 0012 (`docs/adr/`) e `test_C2373_dispositivo_de_toque_e_flag_mostram_os_controles_antes_do_primeiro_toque_e_desktop_segue_sem` (`test_controles_toque.gd`); deteccao na web pelo tipo do retorno (`b177d37`): `test_decide_toque_web_*` (`test_controles_toque.gd`) | PASSO 6 |
| 20 | Inicio da pausa com o mesmo rotulo do fim da luta | Feito aqui: rotulo proprio no overlay. Confirmacao antes de sair: slug `rinha-e3-combate-e-ia` | Onda 1 (`7cfb0cb`): `test_C2370_rotulo_de_sair_da_pausa_difere_do_inicio_da_luta_concluida` (`test_ringue_pausa.gd`) | PASSO 6 |
| 21 | Glifo da pausa segue o `||` mesmo pausado | Feito aqui: glifo escurecido por `modulate` quando pausado. Triangulo novo (pedido pelo dono): slug `rinha-e8-arte-glifo-pausa` | Onda 1 (`7cfb0cb`): `test_C2371_glifo_da_pausa_pausado_tem_modulate_diferente_do_ativo` (`test_ringue_pausa.gd`) | PASSO 6 |
| 22 | Retomar sem o estilo CTA da tela irma | Feito aqui: cor e estilo do CTA da tela irma | Onda 1 (`7cfb0cb`): `test_C2372_retomar_usa_a_cor_e_o_estilo_do_cta_da_tela_irma` (`test_ringue_pausa.gd`) | PASSO 6 |
| 23 | Texto do HUD sobre o piso | Feito aqui: texto de apostas acima do piso de glifo de 10 px e dentro da placa | Onda 1 (`7cfb0cb`): `test_f856e_texto_das_apostas_acima_do_piso_de_glifo_de_10_px_e_cabe_na_placa` (`test_hud_f770.gd`) | PASSO 6 |
| 24 | Digitos do Tempo altos demais na placa | Feito aqui: digitos do Tempo com folga de 2 px dentro da placa | Onda 1 (`7cfb0cb`): `test_C2369_digitos_do_tempo_cabem_na_placa_com_folga_de_2_px` (`test_hud_f770.gd`) | PASSO 6 |
| 25 | Rei dos Galos sem Tempo e Apostas | Sem trabalho: igual a referencia da revisao de jogo da rodada anterior. Incluir os campos e mecanica: slug `rinha-e3-combate-e-ia` | Revisao de jogo da rodada anterior | — |
| 26 | Filtro de textura dos controles de toque com zoom | Feito aqui: filtro escolhido pelo teste C2374 na comparacao a 60 px | Onda 2 (`7a763ac`): `test_C2374_filtro_dos_controles_e_o_escolhido_na_comparacao_a_60_px` (`test_controles_toque_aparencia.gd`). Justificativa com os dois prints | PASSO 6 |
| 27 | Racao da Loja, altura igual a dos irmaos | Feito aqui: a altura do botao ja era igual; o destaque de foco desenhava 2 px a mais de cada lado e agora fica dentro da caixa | Correcoes: `test_C2379_racao_tem_a_mesma_altura_dos_irmaos_da_loja` (`test_loja_f770.gd`, compara a altura opaca desenhada) | PASSO 6 |

A linha 6 e a linha 7 vem do mesmo item da lista de origem (faixa de 3 px e recorte do HUD): cada parte tem a sua
decisao, o que fecha 27 decisoes para 27 linhas.

## Slugs donos citados

- `rinha-e8-arte-torcedor-novo-e-ladrilho-do-chao` (linhas 2 e 4)
- `rinha-e8-arte-pessoas-viniboy-e-maneka` (linhas 17 e 18)
- `rinha-e8-arte-glifo-pausa` (linha 21)
- `rinha-e3-combate-e-ia` (linhas 20, 25 e a mecanica do K.O! da linha 1)
- `f858-qa-final-resolucao-logica` (linhas 7, parte da 8 e parte da 16)
