extends GutTest

# Cartao de corte do grito do Canto e da trena (so visual): cabe no quadro 480x270, fica no terco certo, some no fim do
# congelamento; o Ringue abre o cartao com o retrato de quem grita; o minuto final encolhe a arte e o limite pelo mesmo
# centro. O ajuste de debug (`TelaDebug.ajuste_luta`) e aplicado pelo Ringue no `_ready`.

const CENA_RINGUE: String = "res://Ringue.tscn"

var _fator_anterior: float = 1.0
var _galo_anterior: Galo = null


# A cena do Ringue le o galo do jogador do Global no `_ready` (Lutador.configurar): sem galo selecionado ela cai com
# SCRIPT ERROR. Monta um galo do catalogo no before_each e devolve o anterior no after_each.
func before_each() -> void:
	_fator_anterior = GeometriaRingue.fator_raio()
	_galo_anterior = Global.get_galo_selecionado()
	Global.set_galo_selecionado(GaloManager.catalogo[0])


func after_each() -> void:
	GeometriaRingue.definir_fator_raio(_fator_anterior)
	TelaDebug.consome_ajuste_luta()
	Global.set_galo_selecionado(_galo_anterior)


func _cartao() -> CartaoDeCena:
	return add_child_autofree(CartaoDeCena.new()) as CartaoDeCena


func _ringue() -> Ringue:
	var ringue: Ringue = (load(CENA_RINGUE) as PackedScene).instantiate() as Ringue
	add_child_autofree(ringue)
	ringue.jogador.set_physics_process(false)
	ringue.inimigo.set_physics_process(false)
	return ringue


func _todos_os_gritos() -> Array[String]:
	var textos: Array[String] = []
	for tabela: Dictionary in [Canto.GRITOS_DO_TIAO, Canto.GRITOS_DA_LENORA]:
		for lista: Array in tabela.values():
			for texto: String in lista:
				textos.append(texto)
	return textos


func test_cartao_cabe_inteiro_no_quadro_logico_para_quem_canta_e_quem_responde() -> void:
	assert_eq(Quadro.logico(), Vector2(480.0, 270.0), "o quadro logico do projeto e 480x270")
	var quadro: Rect2 = Rect2(Vector2.ZERO, Quadro.logico())
	var cartao: CartaoDeCena = _cartao()
	for jogador_canta: bool in [true, false]:
		cartao.mostrar(null, Canto.grito(Canto.RASANTE, 0, true), Canto.CONGELA, jogador_canta)
		for caixa: Rect2 in cartao.caixas():
			assert_true(quadro.encloses(caixa), "caixa %s dentro do quadro (quem canta: %s)" % [caixa, jogador_canta])


## Round 2: o rival tambem fica embaixo. No topo a faixa cobria a barra do HUD (ate y 38) e a cabeca dos galos.
func test_cartao_do_jogador_e_do_rival_ficam_no_terco_de_baixo() -> void:
	var cartao: CartaoDeCena = _cartao()
	var terco_de_cima: float = Quadro.logico().y / 3.0
	cartao.mostrar(null, "X", Canto.CONGELA, true)
	var faixa_do_jogador: Rect2 = cartao.caixas()[0]
	assert_true(faixa_do_jogador.position.y >= Quadro.logico().y - terco_de_cima - 0.5, "jogador: faixa no terco de baixo")
	cartao.mostrar(null, "X", Canto.CONGELA, false)
	var faixa_do_rival: Rect2 = cartao.caixas()[0]
	assert_true(faixa_do_rival.position.y >= Quadro.logico().y - terco_de_cima - 0.5, "rival: faixa no terco de baixo")
	assert_true(faixa_do_rival.position.y >= Quadro.logico().y / 2.0, "rival: faixa abaixo da linha do meio, longe do HUD")


func test_faixa_e_texto_nunca_cobrem_o_meio_onde_ficam_os_galos() -> void:
	var cartao: CartaoDeCena = _cartao()
	var meio: Rect2 = Rect2(0.0, Quadro.logico().y / 3.0, Quadro.logico().x, Quadro.logico().y / 3.0)
	for jogador_canta: bool in [true, false]:
		cartao.mostrar(null, "X", Canto.CONGELA, jogador_canta)
		var faixa: Rect2 = cartao.caixas()[0]
		assert_false(faixa.intersects(meio), "faixa fora do terco do meio (quem canta: %s)" % jogador_canta)


func test_todo_grito_cabe_na_largura_do_texto_na_fonte_do_cartao() -> void:
	var fonte: Font = load(CartaoDeCena.FONTE_TEXTO) as Font
	assert_not_null(fonte, "fonte do cartao carregada")
	var largura: float = ApresentacaoCanto.largura_do_texto(Quadro.logico())
	for texto: String in _todos_os_gritos():
		var tamanho: int = ApresentacaoCanto.tamanho_do_texto(fonte, texto, largura)
		var medida: float = fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x
		assert_true(medida + ApresentacaoCanto.CONTORNO_TEXTO * 2.0 <= largura, "'%s' cabe em %d px" % [texto, tamanho])


func test_texto_grande_encolhe_a_fonte_ate_caber_e_nunca_passa_do_minimo() -> void:
	var fonte: Font = load(CartaoDeCena.FONTE_TEXTO) as Font
	var largura: float = ApresentacaoCanto.largura_do_texto(Quadro.logico())
	assert_eq(ApresentacaoCanto.tamanho_do_texto(fonte, "", largura), ApresentacaoCanto.TAMANHO_TEXTO_MAXIMO, "vazio: tamanho maximo")
	var longo: String = "A" + "W".repeat(200)
	assert_eq(ApresentacaoCanto.tamanho_do_texto(fonte, longo, largura), ApresentacaoCanto.TAMANHO_TEXTO_MINIMO, "longo demais: minimo")


func test_cartao_some_no_fim_do_congelamento_do_grito() -> void:
	var cartao: CartaoDeCena = _cartao()
	cartao.mostrar(null, "RAIO DO CALDO DE CANA!", Canto.CONGELA, true)
	assert_true(cartao.visible and cartao.ativo, "aparece ao mostrar")
	cartao.avancar(Canto.CONGELA * 0.5)
	assert_true(cartao.visible, "ainda na metade do congelamento")
	cartao.avancar(Canto.CONGELA * 0.5 + 0.01)
	assert_false(cartao.visible, "some ao fim do congelamento")
	assert_false(cartao.ativo, "inativo depois do fim")


func test_cartao_com_duracao_zero_nao_aparece() -> void:
	var cartao: CartaoDeCena = _cartao()
	cartao.mostrar(null, "X", 0.0, true)
	assert_false(cartao.visible, "duracao zero: nada aparece")


func test_entrada_do_cartao_parte_de_fora_e_assenta_no_lugar() -> void:
	assert_almost_eq(ApresentacaoCanto.deslocamento_da_faixa(0.0, 480.0), -480.0, 0.001, "faixa comeca fora da tela")
	assert_almost_eq(ApresentacaoCanto.deslocamento_da_faixa(ApresentacaoCanto.CARTAO_ENTRADA, 480.0), 0.0, 0.001, "faixa assenta")
	var recuo: float = ApresentacaoCanto.RETRATO_LADO + ApresentacaoCanto.FAIXA_MARGEM
	assert_almost_eq(ApresentacaoCanto.deslocamento_do_retrato(0.0, true), -recuo, 0.001, "retrato entra pela esquerda")
	assert_almost_eq(ApresentacaoCanto.deslocamento_do_retrato(0.0, false), recuo, 0.001, "retrato entra pela direita")
	assert_almost_eq(ApresentacaoCanto.deslocamento_do_retrato(1.0, true), 0.0, 0.001, "retrato assentado depois da entrada")


func test_grito_do_jogador_abre_o_cartao_com_o_tiao_falando() -> void:
	var ringue: Ringue = _ringue()
	ringue._ao_cantar(Canto.RASANTE, ringue.jogador)
	assert_true(ringue.cartao.visible, "o cartao aparece no grito")
	assert_true(Canto.GRITOS_DO_TIAO[Canto.RASANTE].has(ringue.cartao.texto()), "o texto e o grito do Canto")
	var retrato: Texture2D = ringue.cartao.retrato()
	assert_not_null(retrato, "o retrato de quem grita existe")
	assert_eq((retrato as AtlasTexture).region.position.x, float(ApresentacaoCanto.RETRATO_LADO), "e o quadro 1 (falando)")


func test_grito_do_rival_sem_folha_usa_o_retrato_do_galo_e_nao_quebra() -> void:
	var ringue: Ringue = _ringue()
	ringue.nome_adversario = "Galo Sem Retrato"
	ringue._ao_cantar(Canto.ESPELHO, ringue.inimigo)
	assert_true(ringue.cartao.visible, "o cartao do rival aparece mesmo sem folha do adversario")
	assert_false(ringue.cartao.caixas().is_empty(), "com as caixas do cartao")


func test_congelamento_do_grito_dura_o_tempo_do_cartao() -> void:
	var ringue: Ringue = _ringue()
	ringue._ao_cantar(Canto.PISAO, ringue.jogador)
	assert_true(ringue.em_pausa_de_impacto(), "a luta congela no grito")
	assert_almost_eq(ringue._pausa_impacto, Canto.CONGELA, 0.0001, "pelo mesmo tempo do cartao")


func test_trena_mostra_o_fiscal_galdino_e_a_decisao_e_some_no_tempo_do_cartao() -> void:
	var ringue: Ringue = _ringue()
	ringue._mostrar_decisao_da_trena(1)
	assert_true(ringue.cartao.visible, "a decisao aparece")
	assert_eq(ringue.cartao.texto(), Ringue.TEXTO_FISCAL % "VOCÊ, MAIS PERTO DO CENTRO", "texto da decisao do jogador")
	assert_not_null(ringue.cartao.retrato(), "retrato do Fiscal Galdino")
	ringue._mostrar_decisao_da_trena(-1)
	assert_eq(ringue.cartao.texto(), Ringue.TEXTO_FISCAL % "RIVAL, MAIS PERTO DO CENTRO", "texto da decisao do rival")
	ringue.cartao.avancar(ApresentacaoCanto.DURACAO_CARTAO_TRENA + 0.01)
	assert_false(ringue.cartao.visible, "some antes do clipe de fim")


func test_ajuste_de_debug_poe_o_relogio_e_a_garra_no_comeco_da_luta() -> void:
	var ringue: Ringue = _ringue()
	ringue.jogador.aplicar_conexao(Conexao.NIVEL_GARRA + 1, true, true)
	ringue._aplicar_ajuste_debug({"decorrido": 40.0, "garra_cheia": true})
	assert_almost_eq(ringue.duracao_luta, 40.0, 0.0001, "o relogio da luta comeca em 40 s")
	assert_eq(ringue.tempo, ringue.balanceamento.tempo_rinha - 40, "o contador mostra o que sobra")
	assert_eq(ringue.label_tempo.text, "20", "o numero na tela acompanha")
	assert_almost_eq(ringue.jogador.garra, Canto.GARRA_MAXIMA, 0.0001, "Garra cheia no comeco")


func test_ajuste_vazio_nao_mexe_na_luta() -> void:
	var ringue: Ringue = _ringue()
	var tempo_antes: int = ringue.tempo
	ringue._aplicar_ajuste_debug({})
	assert_eq(ringue.tempo, tempo_antes, "sem ajuste, o relogio fica")
	assert_almost_eq(ringue.duracao_luta, 0.0, 0.0001, "e a duracao tambem")


func test_ajuste_sem_garra_liberada_nao_cria_garra() -> void:
	var ringue: Ringue = _ringue()
	ringue._aplicar_ajuste_debug({"garra_cheia": true})
	assert_false(ringue.jogador.garra_ativa, "Conexao 1: sem garra")
	assert_almost_eq(ringue.jogador.garra, 0.0, 0.0001, "a garra segue 0")


func test_minuto_final_encolhe_arte_e_limite_pelo_mesmo_centro() -> void:
	var ringue: Ringue = _ringue()
	var bal: Balanceamento = ringue.balanceamento
	var meio_do_minuto_final: float = float(bal.tempo_rinha) - bal.minuto_final_segundos + bal.minuto_final_duracao * 0.5
	ringue.duracao_luta = meio_do_minuto_final
	ringue._aplicar_minuto_final()
	var arena: Node2D = ringue.get_node("Ringue/AreaRingue") as Node2D
	var arte: Node2D = ringue.get_node("Ringue/RingueSprite") as Node2D
	var fator: float = GeometriaRingue.fator_raio()
	assert_true(fator < 1.0 and fator > 1.0 - bal.minuto_final_encolhe - 0.001, "o raio encolheu no meio do minuto final")
	assert_almost_eq(arena.scale.x, fator, 0.0001, "limite fisico no fator")
	assert_almost_eq(arte.scale.x, fator, 0.0001, "arte no mesmo fator")
	var centro_arte: Vector2 = arte.position
	var centro_limite: Vector2 = arena.position
	assert_true(centro_arte.distance_to(centro_limite) <= 1.0 * fator + 0.001, "arte centrada no limite (diferenca <= 1 px)")
	assert_eq(centro_limite, GeometriaRingue.centro().round(), "o limite segue no centro do ringue")


func test_fim_do_minuto_final_chega_ao_fator_de_80_por_cento() -> void:
	var ringue: Ringue = _ringue()
	var bal: Balanceamento = ringue.balanceamento
	ringue.duracao_luta = float(bal.tempo_rinha)
	ringue._aplicar_minuto_final()
	var arte: Node2D = ringue.get_node("Ringue/RingueSprite") as Node2D
	assert_almost_eq(arte.scale.x, 1.0 - bal.minuto_final_encolhe, 0.0001, "encolhe os 20% previstos")


func test_antes_do_minuto_final_a_arte_fica_como_authorada() -> void:
	var ringue: Ringue = _ringue()
	ringue.duracao_luta = 10.0
	ringue._aplicar_minuto_final()
	var arte: Node2D = ringue.get_node("Ringue/RingueSprite") as Node2D
	assert_eq(arte.position, Vector2(240.0, 134.0), "posicao authorada da arte")
	assert_almost_eq(arte.scale.x, 1.0, 0.0001, "escala 1")


func test_cartao_segurado_fica_na_posicao_final_depois_da_duracao() -> void:
	var cartao: CartaoDeCena = _cartao()
	cartao.mostrar(null, "SEGURADO", ApresentacaoCanto.DURACAO_CARTAO_GRITO, true)
	cartao.segurar()
	cartao.avancar(ApresentacaoCanto.DURACAO_CARTAO_GRITO + 5.0)
	assert_true(cartao.visible, "o cartao segurado nao some")
	assert_true(cartao.ativo, "continua ativo")


func test_cartao_sem_segurar_some_no_fim_da_duracao_do_grito() -> void:
	var cartao: CartaoDeCena = _cartao()
	cartao.mostrar(null, "PASSA", ApresentacaoCanto.DURACAO_CARTAO_GRITO, true)
	cartao.avancar(ApresentacaoCanto.DURACAO_CARTAO_GRITO + 0.01)
	assert_false(cartao.visible, "sem segurar, o grito some no tempo dele")


func test_grito_dura_a_constante_de_apresentacao_perto_de_um_segundo() -> void:
	assert_almost_eq(ApresentacaoCanto.DURACAO_CARTAO_GRITO, 1.0, 0.0001, "~1,0 s legivel")
	assert_gt(ApresentacaoCanto.DURACAO_CARTAO_GRITO, Canto.CONGELA, "maior que o congelamento da regra")


func test_ajuste_grito_do_jogador_abre_o_cartao_seguro_e_congela() -> void:
	var ringue: Ringue = _ringue()
	ringue._aplicar_visual_debug({"grito": "jogador", "canto_id": Canto.RASANTE, "congela": true})
	assert_true(ringue.cartao.visible, "o cartao do grito aparece")
	ringue.cartao.avancar(10.0)
	assert_true(ringue.cartao.visible, "segue na tela mesmo depois do tempo")
	assert_false(ringue.is_processing(), "a luta fica congelada no print")


func test_visual_do_galo_fica_no_pe_do_corpo_depois_de_segurar_canto() -> void:
	var ringue: Ringue = _ringue()
	ringue._aplicar_visual_debug({"segura_canto": true})
	ringue.jogador.sincronizar_visual()
	var visual: GaloVisual = ringue.jogador.visual
	var esperado: Vector2 = (GeometriaRingue.plano_para_tela(ringue.jogador.global_position) - visual.apoio()).round()
	assert_eq(visual.sprite.position, esperado, "o desenho do galo fica no pe do corpo depois de sincronizar no Canto congelado")


func test_ajuste_segura_canto_deixa_o_canto_em_execucao_no_meio() -> void:
	var ringue: Ringue = _ringue()
	var esperado: String = ringue.jogador.canto_do_temperamento()
	ringue._aplicar_visual_debug({"segura_canto": true})
	assert_true(ringue.jogador.canto_em_execucao(), "o Canto fica em execucao no meio")
	assert_eq(ringue.jogador.canto_id, esperado, "roda o Canto do temperamento do galo")
