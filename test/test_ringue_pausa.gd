extends GutTest

# Pausa por toque na luta (f684 T8): botao plano na regiao_pausa(), pausa/retoma a arvore, overlay Retomar/Inicio.

const CENA_RINGUE := "res://Ringue.tscn"
const TEMPO_REAL := 0.4

var _galo_anterior: Galo = null
var _insets_anteriores: Dictionary = {}
var _tipo_luta: Variant = null
var _galo_inimigo_anterior: Galo = null
var _dinheiro: float = 0.0
var _cenas_pedidas: Array[String] = []


func before_each() -> void:
	_galo_anterior = Global.get_galo_selecionado()
	_insets_anteriores = GameState.safe_insets
	_tipo_luta = Global.tipo_luta_iniciado
	_galo_inimigo_anterior = Global.galo_inimigo
	_dinheiro = Dados.dinheiro
	_cenas_pedidas.clear()
	Global.set_galo_selecionado(GaloManager.catalogo[0])
	ControlesToque.esquecer_toque_real()
	SaveUsuario.grava_opcoes(Dados.caminho_save, ControlesToqueConfig.MODO_PADRAO, ControlesToqueConfig.CANHOTO_PADRAO)


func after_each() -> void:
	get_tree().paused = false
	for acao: String in ControlesToque.ACOES_JOGO + ControlesToque.ACOES_PRIVADAS:
		Input.action_release(acao)
	Global.set_galo_selecionado(_galo_anterior)
	GameState.safe_insets = _insets_anteriores
	Global.tipo_luta_iniciado = _tipo_luta
	Global.galo_inimigo = _galo_inimigo_anterior
	Dados.dinheiro = _dinheiro
	ControlesToque.esquecer_toque_real()
	SaveUsuario.grava_opcoes(Dados.caminho_save, ControlesToqueConfig.MODO_PADRAO, ControlesToqueConfig.CANHOTO_PADRAO)
	randomize()


func _insets(esq: int, topo: int, dir: int, base: int) -> Dictionary:
	return {"esq": esq, "topo": topo, "dir": dir, "base": base}


func _ringue(insets: Dictionary) -> Ringue:
	GameState.safe_insets = insets
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)
	Global.set_galo_inimigo(GaloManager.catalogo[0])
	var ringue: Ringue = (load(CENA_RINGUE) as PackedScene).instantiate() as Ringue
	ringue.trocar_cena = func(destino: String) -> void: _cenas_pedidas.append(destino)
	add_child_autofree(ringue)
	return ringue


## Toque no centro da regiao de pausa, entregue pelo sinal do botao (a mesma ligacao que o motor usa).
func _tocar_pausa(ringue: Ringue) -> void:
	var ev: InputEventScreenTouch = InputEventScreenTouch.new()
	ev.index = 0
	ev.position = ringue.regiao_pausa().get_center()
	ev.pressed = true
	ringue.botao_pausa.gui_input.emit(ev)


func _espera_real(segundos: float) -> void:
	await get_tree().create_timer(segundos, true).timeout


func test_C323_toque_na_regiao_de_pausa_pausa_e_novo_toque_retoma_sem_avancar_o_combate() -> void:
	var ringue: Ringue = _ringue(_insets(0, 0, 0, 0))
	var botao: Rect2 = Rect2(ringue.botao_pausa.position, ringue.botao_pausa.size)
	assert_true(botao.has_point(ringue.regiao_pausa().get_center()), "C323 o botao cobre a regiao de pausa")
	ringue.timer_empate.wait_time = 0.05
	ringue.timer_empate.start()
	var tempo_antes: int = ringue.tempo
	assert_false(get_tree().paused, "C323 a luta comeca despausada")
	_tocar_pausa(ringue)
	assert_true(get_tree().paused, "C323 o toque na regiao de pausa pausa a arvore")
	assert_true(ringue.overlay_pausa.visible, "C323 pausado mostra Retomar e Inicio")
	assert_false(ringue.jogador.can_process(), "C323 pausado, o jogador nao processa (nenhum golpe conta)")
	assert_false(ringue.inimigo.can_process(), "C323 pausado, o inimigo nao processa (nenhum golpe conta)")
	await _espera_real(TEMPO_REAL)
	assert_eq(ringue.tempo, tempo_antes, "C323 pausado, o tempo de combate nao avanca")
	_tocar_pausa(ringue)
	assert_false(get_tree().paused, "C323 novo toque retoma a arvore")
	assert_false(ringue.overlay_pausa.visible, "C323 retomado, o overlay some")
	await _espera_real(TEMPO_REAL)
	assert_lt(ringue.tempo, tempo_antes, "C323 retomado, o tempo de combate volta a correr")


func test_C323_toque_solto_ou_luta_terminada_nao_pausa() -> void:
	var ringue: Ringue = _ringue(_insets(0, 0, 0, 0))
	var solto: InputEventScreenTouch = InputEventScreenTouch.new()
	solto.pressed = false
	ringue.botao_pausa.gui_input.emit(solto)
	assert_false(get_tree().paused, "C323 soltar o dedo nao pausa")
	ringue.terminou = true
	_tocar_pausa(ringue)
	assert_false(get_tree().paused, "C323 com a luta terminada o toque nao pausa")


func test_C324_regiao_de_pausa_livre_do_tempo_do_stick_e_do_ataque_e_nao_espelha() -> void:
	for insets: Dictionary in [_insets(0, 0, 0, 0), _insets(24, 0, 24, 12)]:
		var ringue: Ringue = _ringue(insets)
		var destra: Rect2 = ringue.regiao_pausa()
		for canhoto: bool in [false, true]:
			ringue.controles.aplicar_opcoes(ControlesToqueConfig.MODO_PADRAO, canhoto)
			var regiao: Rect2 = ringue.regiao_pausa()
			assert_eq(regiao, destra, "C324 a regiao de pausa nao espelha com canhoto=%s" % canhoto)
			assert_eq(Rect2(ringue.botao_pausa.position, ringue.botao_pausa.size), regiao, "C324 o botao ocupa a regiao")
			assert_false(regiao.intersects(ringue.label_tempo.get_rect()), "C324 %s nao toca o Tempo" % regiao)
			var pecas: Dictionary = ringue.controles.rects()
			for chave: String in ["stick", "ataque"]:
				var r: Rect2 = pecas[chave]
				assert_false(regiao.intersects(r), "C324 %s nao toca %s (canhoto=%s)" % [regiao, chave, canhoto])


func test_C325_pausar_solta_as_acoes_de_toque_ativas() -> void:
	var ringue: Ringue = _ringue(_insets(0, 0, 0, 0))
	Input.action_press(ControlesToque.ACAO_DIREITA)
	ringue.controles._physics_process(0.016)
	assert_true(Input.is_action_pressed(ControlesToque.UI_DIREITA), "C325 fixture: stick preso a direita")
	_tocar_pausa(ringue)
	assert_true(get_tree().paused, "C325 pausou")
	assert_false(Input.is_action_pressed(ControlesToque.UI_DIREITA), "C325 pausar solta ui_right")
	assert_false(Input.is_action_pressed(ControlesToque.ACAO_DIREITA), "C325 pausar solta a acao privada do stick")


func test_C326_inicio_sai_para_o_menu_sem_pagar_nem_gravar() -> void:
	assert_true(ResourceLoader.exists(Ringue.CENA_INICIO), "C326 o destino existe")
	var ringue: Ringue = _ringue(_insets(0, 0, 0, 0))
	ringue.resultado_luta = Global.resultado.GANHOU
	Dados.dinheiro = 77.0
	var save_antes: String = FileAccess.get_file_as_string(Dados.caminho_save)
	_tocar_pausa(ringue)
	ringue.botao_inicio.pressed.emit()
	assert_eq(_cenas_pedidas, [Ringue.CENA_INICIO] as Array[String], "C326 Inicio pede o MenuIniciar")
	assert_false(get_tree().paused, "C326 a arvore sai despausada para a cena seguinte")
	assert_eq(Dados.dinheiro, 77.0, "C326 Inicio nao paga")
	assert_eq(FileAccess.get_file_as_string(Dados.caminho_save), save_antes, "C326 Inicio nao grava o save")


func test_retomar_pelo_botao_do_overlay_e_botoes_com_alvo_minimo() -> void:
	var ringue: Ringue = _ringue(_insets(0, 0, 0, 0))
	_tocar_pausa(ringue)
	for botao: Button in [ringue.botao_retomar, ringue.botao_inicio]:
		assert_gte(botao.size.x, ControlesToqueConfig.ALVO, "%s largura >= alvo" % botao.text)
		assert_gte(botao.size.y, ControlesToqueConfig.ALVO, "%s altura >= alvo" % botao.text)
		assert_false(Rect2(botao.position, botao.size).intersects(ringue.regiao_pausa()), "%s fora da regiao de pausa" % botao.text)
	assert_false(
		Rect2(ringue.botao_retomar.position, ringue.botao_retomar.size).intersects(
			Rect2(ringue.botao_inicio.position, ringue.botao_inicio.size)
		),
		"Retomar e Inicio nao se tocam"
	)
	ringue.botao_retomar.pressed.emit()
	assert_false(get_tree().paused, "Retomar despausa")
	assert_false(ringue.overlay_pausa.visible, "Retomar esconde o overlay")


func test_T8_corr1_pausado_o_overlay_avisa_que_sair_perde_a_entrada() -> void:
	var ringue: Ringue = _ringue(_insets(0, 0, 0, 0))
	var aviso: Label = ringue.aviso_entrada
	assert_not_null(aviso, "aviso da entrada existe no overlay")
	assert_eq(aviso.text, "Sair perde a entrada.", "texto exato do aviso")
	assert_false(aviso.is_visible_in_tree(), "despausado, o aviso nao aparece")
	_tocar_pausa(ringue)
	assert_true(aviso.is_visible_in_tree(), "pausado, o aviso esta visivel")
	var rect_aviso: Rect2 = aviso.get_global_rect()
	for botao: Button in [ringue.botao_retomar, ringue.botao_inicio]:
		assert_false(rect_aviso.intersects(botao.get_global_rect()), "o aviso nao cobre %s" % botao.text)
	assert_gte(rect_aviso.position.y, 0.0, "o aviso cabe na tela")
	assert_lte(rect_aviso.end.y, ControlesToqueConfig.logico().y, "o aviso cabe na tela (fundo)")
	ringue.botao_retomar.pressed.emit()
	assert_false(aviso.is_visible_in_tree(), "retomado, o aviso some")


func test_botao_de_pausa_acompanha_a_visibilidade_dos_controles() -> void:
	var ringue: Ringue = _ringue(_insets(0, 0, 0, 0))
	assert_false(ringue.controles.visible, "fixture: sem toque e sem flag os controles estao escondidos")
	assert_false(ringue.botao_pausa.visible, "sem controles, sem botao de pausa")
	ringue.controles.visible = true
	assert_true(ringue.botao_pausa.visible, "com os controles, o botao de pausa aparece")


func test_ringue_liberado_pausado_nao_deixa_a_arvore_pausada() -> void:
	var ringue: Ringue = _ringue(_insets(0, 0, 0, 0))
	_tocar_pausa(ringue)
	assert_true(get_tree().paused, "fixture: pausado")
	remove_child(ringue)
	assert_false(get_tree().paused, "sair da arvore pausado devolve a arvore despausada")
