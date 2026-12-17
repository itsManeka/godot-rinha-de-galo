extends GutTest

# f855 T4: `GeometriaRingue` e a fonte unica da geometria do ringue (centro, raios, entrada, limites da IA, anel de toque).
# Os testes trocam o centro do dado para (300, 200), distinto do centro do quadro (240, 133): literal de centro no consumidor reprova.

const CENTRO_TESTE: Vector2 = Vector2(300, 200)
const CENA_INIMIGO: String = "res://inimigo/Inimigo.tscn"

var _tipo_luta: Variant = null


func before_each() -> void:
	GeometriaRingue.restaurar_centro()
	_tipo_luta = Global.tipo_luta_iniciado
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)


func after_each() -> void:
	GeometriaRingue.restaurar_centro()
	Global.tipo_luta_iniciado = _tipo_luta
	randomize()


func test_C485_entrada_dos_galos_a_56_px_do_centro() -> void:
	assert_eq(GeometriaRingue.entrada_jogador(), Vector2(184, 133), "C485: quadro 480x270: Jogador em (184, 133)")
	assert_eq(GeometriaRingue.entrada_inimigo(), Vector2(296, 133), "C485: quadro 480x270: Inimigo em (296, 133)")
	GeometriaRingue.definir_centro(CENTRO_TESTE)
	assert_eq(GeometriaRingue.entrada_jogador(), CENTRO_TESTE - Vector2(56, 0), "C485: Jogador = centro - (56, 0)")
	assert_eq(GeometriaRingue.entrada_inimigo(), CENTRO_TESTE + Vector2(56, 0), "C485: Inimigo = centro + (56, 0)")


func test_C486_raios_de_colisao_e_limite_ia_relativos_ao_centro_nao_ao_quadro() -> void:
	assert_eq(GeometriaRingue.raio_colisao(), 80.0, "C486: raio de colisao 80")
	assert_eq(GeometriaRingue.raio_limite_ia(), 64.0, "C486: raio do LimiteIA 64")
	GeometriaRingue.definir_centro(CENTRO_TESTE)
	assert_eq(GeometriaRingue.raio_colisao(), 80.0, "C486: raio de colisao nao muda com o centro")
	assert_eq(GeometriaRingue.raio_limite_ia(), 64.0, "C486: raio do LimiteIA nao muda com o centro")
	# O anel de toque (borda do ringue) acompanha o centro: ponto a 79 px do centro de teste toca, o do centro legado nao.
	var perto_do_novo: Rect2 = Rect2(CENTRO_TESTE + Vector2(78, 0), Vector2(2, 2))
	assert_true(ControlesToqueConfig.intersecta_anel(perto_do_novo), "C486: o anel esta no centro do dado, nao em (160, 88)")
	assert_false(ControlesToqueConfig.intersecta_anel(Rect2(GeometriaRingue.CENTRO_LEGADO, Vector2(2, 2))), "C486: centro legado ficou fora do anel")


func test_C487_limites_de_perambulacao_sao_o_retangulo_legado_deslocado_pelo_centro() -> void:
	var retorno: Rect2 = GeometriaRingue.limites_retorno()
	assert_eq(retorno.position, Vector2(172, 95), "C487: quadro 480x270: canto min do retorno (92, 50) + (80, 45)")
	assert_eq(retorno.end, Vector2(305, 170), "C487: quadro 480x270: canto max do retorno (225, 125) + (80, 45)")
	GeometriaRingue.definir_centro(CENTRO_TESTE)
	var deslocamento: Vector2 = CENTRO_TESTE - GeometriaRingue.CENTRO_LEGADO
	retorno = GeometriaRingue.limites_retorno()
	assert_eq(retorno.position, Vector2(92, 50) + deslocamento, "C487: canto min deslocado pelo centro")
	assert_eq(retorno.end, Vector2(225, 125) + deslocamento, "C487: canto max deslocado pelo centro")
	var area: Rect2 = GeometriaRingue.limites_perambular()
	assert_eq(area.position, Vector2.ZERO + deslocamento, "C487: area de perambular deslocada pelo centro")
	assert_eq(area.size, Vector2(320, 180), "C487: tamanho da area de perambular intacto")


# C2232: o valor do HEAD (Rect2(92,50,133,75)) fixado como literal, nao recalculado da constante: mutar RETORNO_REL reprova.
func test_C2232_retorno_no_centro_legado_e_o_rect_exato_do_head() -> void:
	GeometriaRingue.definir_centro(GeometriaRingue.CENTRO_LEGADO)
	assert_eq(GeometriaRingue.limites_retorno(), Rect2(92, 50, 133, 75), "C2232: centro legado devolve Rect2(92,50,133,75) (valor do HEAD)")


# C2233: o retangulo com o centro de teste = (92,50) deslocado pela diferenca de centros, tamanho 133x75. Esperado montado com
# literais e a constante CENTRO_LEGADO (nao com RETORNO_REL): um literal absoluto em limites_retorno() reprova aqui.
func test_C2233_retorno_com_centro_de_teste_desloca_pela_diferenca_de_centros() -> void:
	GeometriaRingue.definir_centro(CENTRO_TESTE)
	var esperado: Rect2 = Rect2(Vector2(92, 50) + (CENTRO_TESTE - GeometriaRingue.CENTRO_LEGADO), Vector2(133, 75))
	assert_eq(GeometriaRingue.limites_retorno(), esperado, "C2233: retorno = (92,50) + (centro de teste - centro legado), tamanho 133x75")


func test_C488_fonte_unica_anel_ringue_e_limites_do_inimigo_seguem_o_mesmo_centro() -> void:
	GeometriaRingue.definir_centro(CENTRO_TESTE)
	assert_eq(ControlesToqueConfig.anel_centro(), CENTRO_TESTE, "C488: anel_centro() = centro do dado")
	assert_eq(ControlesToqueConfig.anel_raio(), GeometriaRingue.raio_colisao(), "C488: anel_raio() = raio de colisao")
	var inimigo: Inimigo = add_child_autofree((load(CENA_INIMIGO) as PackedScene).instantiate()) as Inimigo
	inimigo.timer_perambular.stop()
	inimigo.dentro_da_area = false
	var retorno: Rect2 = GeometriaRingue.limites_retorno()
	var area: Rect2 = GeometriaRingue.limites_perambular()
	seed(5)
	for i: int in range(30):
		inimigo.dentro_da_area = false
		inimigo.atualiza_perambular()
		assert_true(retorno.has_point(inimigo.destino_perambular), "C488: destino de retorno %s dentro do retangulo do centro de teste" % inimigo.destino_perambular)
		inimigo.dentro_da_area = true
		inimigo.atualiza_perambular()
		assert_true(area.has_point(inimigo.destino_perambular), "C488: destino de perambular %s dentro da area do centro de teste" % inimigo.destino_perambular)
	inimigo.timer_perambular.stop()
	var regex: RegEx = RegEx.create_from_string("\\b(320|180)\\b")
	for caminho: String in ["res://inimigo/Inimigo.gd", "res://toque/ControlesToqueConfig.gd", "res://GeometriaRingue.gd"]:
		for linha: String in FileAccess.get_file_as_string(caminho).split("\n"):
			assert_null(regex.search(linha), "C488: literal de quadro 320/180 em %s: %s" % [caminho, linha.strip_edges()])
