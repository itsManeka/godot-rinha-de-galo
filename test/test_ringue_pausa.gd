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


# f856 T5: metricas {dpr, fator} escolhidas para o teto exato, calculado a mao (ceil(48 * dpr / fator), sep = ceil(8 * dpr / fator)):
# altura CSS 360 = dpr 3 / fator 4 -> alvo 36, sep 6; altura CSS 430 = dpr 1 / fator 430/270 -> alvo 31 (30,14), sep 6 (5,02);
# altura CSS 270 = dpr 1 / fator 1 -> alvo 48, sep 8; dpr 1,5 / fator 1 -> alvo 72, sep 12.
func _ringue_metrica(metrica: Dictionary, insets: Dictionary = {}) -> Ringue:
	GameState.safe_insets = insets if not insets.is_empty() else _insets(0, 0, 0, 0)
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)
	Global.set_galo_inimigo(GaloManager.catalogo[0])
	var ringue: Ringue = (load(CENA_RINGUE) as PackedScene).instantiate() as Ringue
	ringue.trocar_cena = func(destino: String) -> void: _cenas_pedidas.append(destino)
	ringue.fonte_metrica = func() -> Dictionary: return metrica
	add_child_autofree(ringue)
	return ringue


func _casos_alvo() -> Array[Dictionary]:
	return [
		{"metrica": {"dpr": 3.0, "fator": 4.0}, "alvo": 36.0, "sep": 6.0, "rotulo": "CSS 360"},
		{"metrica": {"dpr": 1.0, "fator": 430.0 / 270.0}, "alvo": 31.0, "sep": 6.0, "rotulo": "CSS 430"},
	]


func test_C2331_retomar_e_inicio_tem_o_alvo_em_dp_e_o_vao_e_a_separacao_em_dp() -> void:
	for caso: Dictionary in _casos_alvo():
		var ringue: Ringue = _ringue_metrica(caso["metrica"])
		var rotulo: String = caso["rotulo"]
		var retomar: Rect2 = Rect2(ringue.botao_retomar.position, ringue.botao_retomar.size)
		var inicio: Rect2 = Rect2(ringue.botao_inicio.position, ringue.botao_inicio.size)
		assert_eq(retomar.size.y, caso["alvo"], "C2331 %s: altura do Retomar = alvo 48 dp convertido" % rotulo)
		assert_eq(inicio.size.y, caso["alvo"], "C2331 %s: altura do Inicio = alvo 48 dp convertido" % rotulo)
		assert_eq(inicio.position.y - retomar.end.y, caso["sep"], "C2331 %s: vao entre Retomar e Inicio = separacao 8 dp convertido" % rotulo)
		var aviso: Rect2 = Rect2(ringue.aviso_entrada.position, ringue.aviso_entrada.size)
		assert_eq(retomar.position.y - aviso.end.y, caso["sep"], "C2331 %s: vao acima do Retomar = separacao 8 dp convertido" % rotulo)


func test_C2331_retomar_e_inicio_seguem_a_metrica_depois_de_uma_mudanca_crescendo_e_voltando() -> void:
	var metricas: Array[Dictionary] = _casos_alvo()
	var ringue: Ringue = _ringue_metrica(metricas[0]["metrica"])
	assert_eq(ringue.botao_retomar.size.y, 36.0, "C2331 abre com a metrica injetada (alvo 36)")
	var grande: Dictionary = {"dpr": 1.5, "fator": 1.0}
	ringue.fonte_metrica = func() -> Dictionary: return grande
	GameState.safe_area_mudou.emit(_insets(0, 0, 0, 0))
	assert_eq(ringue.botao_retomar.size.y, 72.0, "C2331 metrica maior: Retomar cresce para 72")
	assert_eq(ringue.botao_inicio.size.y, 72.0, "C2331 metrica maior: Inicio cresce para 72")
	assert_eq(ringue.botao_inicio.position.y - ringue.botao_retomar.get_rect().end.y, 12.0, "C2331 metrica maior: vao 12")
	var volta: Dictionary = metricas[1]["metrica"]
	ringue.fonte_metrica = func() -> Dictionary: return volta
	GameState.safe_area_mudou.emit(_insets(0, 0, 0, 0))
	assert_eq(ringue.botao_retomar.size.y, 31.0, "C2331 voltando: Retomar encolhe para 31")
	assert_eq(ringue.botao_inicio.size.y, 31.0, "C2331 voltando: Inicio encolhe para 31")
	assert_eq(ringue.botao_inicio.position.y - ringue.botao_retomar.get_rect().end.y, 6.0, "C2331 voltando: vao 6")


func test_C2335_retomar_e_inicio_ficam_no_retangulo_seguro_com_insets_assimetricos() -> void:
	var casos: Array[Dictionary] = _casos_alvo()
	casos.append({"metrica": {"dpr": 1.0, "fator": 1.0}, "rotulo": "alvo 48 (regiao cresce)"})
	casos.append({"metrica": {"dpr": 1.5, "fator": 1.0}, "rotulo": "alvo 72 (regiao cresce)"})
	for caso: Dictionary in casos:
		var ringue: Ringue = _ringue_metrica(caso["metrica"], _insets(30, 6, 10, 12))
		var seguro: Rect2 = Quadro.retangulo_seguro()
		var origem: Vector2 = Quadro.area_visivel().position
		var seguro_no_overlay: Rect2 = Rect2(seguro.position - origem, seguro.size)
		for botao: Button in [ringue.botao_retomar, ringue.botao_inicio]:
			assert_true(seguro_no_overlay.encloses(Rect2(botao.position, botao.size)), "C2335 %s: %s dentro do retangulo seguro" % [caso["rotulo"], botao.text])


func test_C2335_pausa_nao_espelha_no_canhoto_com_a_regiao_crescida() -> void:
	var ringue: Ringue = _ringue_metrica({"dpr": 1.5, "fator": 1.0}, _insets(24, 0, 24, 12))
	var destra: Rect2 = ringue.regiao_pausa()
	assert_eq(destra.size, Vector2(72, 72), "C2335 fixture: regiao crescida 72x72")
	ringue.controles.aplicar_opcoes(ControlesToqueConfig.MODO_PADRAO, true)
	assert_eq(ringue.regiao_pausa(), destra, "C2335 canhoto nao move a regiao da pausa")
	assert_eq(Rect2(ringue.botao_pausa.position, ringue.botao_pausa.size), destra, "C2335 o botao ocupa a regiao")


## A1 (08-ux-review): na janela do S23 (696x278 css, dpr 2; 1392x556 fisicos = fator 556/270) o Control do Retomar e do Inicio
## tem que medir >= 48 dp em css (`logico * fator / dpr`), mesmo que a pastilha desenhada saia menor (margem transparente do PNG).
func test_C2341_retomar_e_inicio_no_s23_medem_48_dp_em_css_no_controle() -> void:
	var metrica: Dictionary = {"dpr": 2.0, "fator": 556.0 / 270.0}
	var ringue: Ringue = _ringue_metrica(metrica)
	var alvo: float = ControlesToqueConfig.alvo_px(metrica)
	assert_eq(alvo, 47.0, "C2341 fixture: alvo do S23 = ceil(48 * 2 / (556/270)) = 47 px logicos")
	for botao: Button in [ringue.botao_retomar, ringue.botao_inicio]:
		assert_eq(botao.size.y, alvo, "C2341 %s: altura do Control = alvo do S23" % botao.text)
		var css: float = botao.size.y * float(metrica["fator"]) / float(metrica["dpr"])
		assert_gte(css, 48.0, "C2341 %s: altura do Control >= 48 dp em css" % botao.text)


func test_C2332_glifo_da_pausa_fica_centrado_na_regiao_crescida() -> void:
	var ringue: Ringue = _ringue_metrica({"dpr": 1.5, "fator": 1.0})
	var glifo: TextureRect = ringue.botao_pausa.get_child(0) as TextureRect
	assert_eq(ringue.botao_pausa.get_child_count(), 1, "C2332 o glifo e um unico TextureRect")
	assert_eq(glifo.size, glifo.texture.get_size(), "C2332 o glifo fica no tamanho nativo do PNG")
	var meio: Vector2 = glifo.position + glifo.size / 2.0
	assert_lte((meio - ringue.botao_pausa.size / 2.0).abs().x, 0.5, "C2332 o glifo fica centrado em x na regiao de 72x72")
	assert_lte((meio - ringue.botao_pausa.size / 2.0).abs().y, 0.5, "C2332 o glifo fica centrado em y na regiao de 72x72")
	assert_eq(glifo.position, glifo.position.floor(), "C2332 o glifo cai em px inteiro")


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


func test_retomar_e_inicio_desenham_a_pastilha_no_tamanho_do_alvo_sem_vazar_para_o_tema() -> void:
	var ringue: Ringue = _ringue(_insets(0, 0, 0, 0))
	var tema_ref: Button = Button.new()
	add_child_autofree(tema_ref)
	# normal e pressed sao textura no tema; os outros estados so contam quando o tema tambem os desenha com textura
	var estados: Array[String] = ["normal", "pressed"]
	for extra: String in ["hover", "disabled", "focus"]:
		if tema_ref.get_theme_stylebox(extra, "Button") is StyleBoxTexture:
			estados.append(extra)
	for botao: Button in [ringue.botao_retomar, ringue.botao_inicio]:
		for estado: String in estados:
			var estilo: StyleBoxTexture = botao.get_theme_stylebox(estado, "Button") as StyleBoxTexture
			assert_not_null(estilo, "%s %s: stylebox de textura" % [botao.text, estado])
			assert_eq(estilo.expand_margin_left, 3.0, "%s %s: expand esquerdo 3" % [botao.text, estado])
			assert_eq(estilo.expand_margin_top, 3.0, "%s %s: expand topo 3" % [botao.text, estado])
			assert_eq(estilo.expand_margin_right, 3.0, "%s %s: expand direito 3" % [botao.text, estado])
			assert_eq(estilo.expand_margin_bottom, 3.0, "%s %s: expand base 3" % [botao.text, estado])
	var outro: Button = Button.new()
	add_child_autofree(outro)
	for estado: String in ["normal", "pressed"]:
		var global: StyleBoxTexture = outro.get_theme_stylebox(estado, "Button") as StyleBoxTexture
		assert_not_null(global, "tema global %s: stylebox de textura" % estado)
		assert_eq(global.expand_margin_left, 0.0, "tema global %s: expand 0 (nao vazou)" % estado)
		assert_eq(global.expand_margin_bottom, 0.0, "tema global %s: expand base 0 (nao vazou)" % estado)


func test_aviso_de_entrada_aparece_na_pausa_da_rinha() -> void:
	var rinha: Ringue = _ringue(_insets(0, 0, 0, 0))
	_tocar_pausa(rinha)
	assert_true(rinha.overlay_pausa.visible, "rinha: a pausa abriu")
	assert_true(rinha.aviso_entrada.is_visible_in_tree(), "rinha: o aviso aparece na pausa aberta")
	rinha.retomar()


func test_aviso_de_entrada_nao_aparece_na_pausa_do_rei_dos_galos() -> void:
	GameState.safe_insets = _insets(0, 0, 0, 0)
	Global.set_tipo_luta_iniciado(Global.tipo_luta.REI_DOS_GALOS)
	Global.set_galo_inimigo(GaloManager.catalogo[0])
	var rei: Ringue = (load(CENA_RINGUE) as PackedScene).instantiate() as Ringue
	rei.trocar_cena = func(destino: String) -> void: _cenas_pedidas.append(destino)
	add_child_autofree(rei)
	assert_true(rei.is_rei_dos_galos, "fixture: a cena abriu como Rei dos Galos")
	rei.pausar()
	assert_true(rei.overlay_pausa.visible, "rei: a pausa abriu")
	assert_false(rei.aviso_entrada.is_visible_in_tree(), "rei: o aviso nao aparece (so a rinha cobra entrada)")
	rei.retomar()


func test_botao_de_pausa_acompanha_a_visibilidade_dos_controles() -> void:
	var ringue: Ringue = _ringue(_insets(0, 0, 0, 0))
	assert_false(ringue.controles.visible, "fixture: sem toque e sem flag os controles estao escondidos")
	assert_false(ringue.botao_pausa.visible, "sem controles, sem botao de pausa")
	ringue.controles.visible = true
	assert_true(ringue.botao_pausa.visible, "com os controles, o botao de pausa aparece")


# f856 T6: o toque entra pela viewport (a camada do botao sobe acima da GUI do GUT, que come o evento), em coordenadas da
# janela (transformacao final do viewport inclui o stretch).
const PNG_NORMAL := "res://assets/ui/botao_hud-normal.png"
const PNG_APERTADO := "res://assets/ui/botao_hud-apertado.png"
const PNG_GLIFO := "res://assets/ui/icone-pausa.png"


func _ringue_com_toque(metrica: Dictionary = {"dpr": 1.0, "fator": 1.0}) -> Ringue:
	var ringue: Ringue = _ringue_metrica(metrica)
	ringue.camada_pausa.layer = 128
	ringue.controles.visible = true
	return ringue


func _dedo(ringue: Ringue, ponto: Vector2, apertado: bool, cancelado: bool = false) -> void:
	var ev: InputEventScreenTouch = InputEventScreenTouch.new()
	ev.index = 0
	ev.position = ringue.get_viewport().get_final_transform() * ponto
	ev.pressed = apertado
	ev.canceled = cancelado
	Input.parse_input_event(ev)
	Input.flush_buffered_events()


func _png_do_botao(ringue: Ringue) -> String:
	var caixa: StyleBoxTexture = ringue.botao_pausa.get_theme_stylebox("panel") as StyleBoxTexture
	return caixa.texture.resource_path


func test_C2337_toque_nos_4_cantos_da_regiao_aciona_a_pausa_e_o_no_e_a_regiao_seguem() -> void:
	var ringue: Ringue = _ringue_com_toque()
	var regiao: Rect2 = ringue.regiao_pausa()
	assert_eq(String(ringue.botao_pausa.name), "BotaoPausa", "C2337 o no segue chamado BotaoPausa")
	assert_eq(Rect2(ringue.botao_pausa.position, ringue.botao_pausa.size), regiao, "C2337 o no ocupa a regiao de toque da T5")
	var cantos: Array[Vector2] = [
		regiao.position + Vector2(1, 1),
		Vector2(regiao.end.x - 1, regiao.position.y + 1),
		Vector2(regiao.position.x + 1, regiao.end.y - 1),
		regiao.end - Vector2(1, 1),
	]
	for canto: Vector2 in cantos:
		_dedo(ringue, canto, true)
		assert_true(get_tree().paused, "C2337 toque em %s pausa" % canto)
		_dedo(ringue, canto, false)
		ringue.retomar()
		assert_false(get_tree().paused, "C2337 fixture: retomado")


func test_C2338_botao_pausa_usa_a_pastilha_do_kit_e_o_glifo_e_nao_tem_mais_barras() -> void:
	var ringue: Ringue = _ringue_com_toque()
	var caixa: StyleBoxTexture = ringue.botao_pausa.get_theme_stylebox("panel") as StyleBoxTexture
	assert_not_null(caixa, "C2338 o painel usa StyleBoxTexture")
	assert_eq(caixa.texture.resource_path, PNG_NORMAL, "C2338 pastilha normal do kit")
	assert_eq(
		[caixa.texture_margin_left, caixa.texture_margin_top, caixa.texture_margin_right, caixa.texture_margin_bottom],
		[17.0, 17.0, 17.0, 19.0],
		"C2338 margens do kit 17/17/17/19"
	)
	assert_eq(
		[caixa.expand_margin_left, caixa.expand_margin_top, caixa.expand_margin_right, caixa.expand_margin_bottom],
		[3.0, 3.0, 3.0, 3.0],
		"C2338 expand 3 como o Tempo"
	)
	assert_eq(ringue.botao_pausa.get_child_count(), 1, "C2338 as 2 ColorRect sumiram: so o glifo")
	var glifo: TextureRect = ringue.botao_pausa.get_child(0) as TextureRect
	assert_not_null(glifo, "C2338 o filho e um TextureRect")
	assert_eq(glifo.texture.resource_path, PNG_GLIFO, "C2338 glifo = icone-pausa.png")
	assert_eq(glifo.mouse_filter, Control.MOUSE_FILTER_IGNORE, "C2338 o glifo nao come toque")


func test_C2338_dedo_no_botao_troca_a_textura_e_soltar_volta_mesmo_pausado() -> void:
	var ringue: Ringue = _ringue_com_toque()
	var centro: Vector2 = ringue.regiao_pausa().get_center()
	_dedo(ringue, centro, true)
	assert_true(get_tree().paused, "C2338 fixture: o toque pausou")
	assert_true(ringue.overlay_pausa.visible, "C2338 fixture: overlay aberto")
	assert_eq(_png_do_botao(ringue), PNG_APERTADO, "C2338 com o dedo no botao a textura e a apertada")
	_dedo(ringue, centro, false)
	assert_eq(_png_do_botao(ringue), PNG_NORMAL, "C2338 soltar (arvore pausada) volta a textura normal")


func test_C2338_toque_cancelado_volta_a_textura_normal() -> void:
	var ringue: Ringue = _ringue_com_toque()
	var centro: Vector2 = ringue.regiao_pausa().get_center()
	_dedo(ringue, centro, true)
	assert_eq(_png_do_botao(ringue), PNG_APERTADO, "C2338 fixture: apertado")
	_dedo(ringue, centro, false, true)
	assert_eq(_png_do_botao(ringue), PNG_NORMAL, "C2338 toque cancelado volta a textura normal")


func test_C2338_botao_escondido_com_o_dedo_em_cima_volta_a_textura_normal() -> void:
	var ringue: Ringue = _ringue_com_toque()
	_dedo(ringue, ringue.regiao_pausa().get_center(), true)
	assert_eq(_png_do_botao(ringue), PNG_APERTADO, "C2338 fixture: apertado")
	ringue.controles.visible = false
	assert_false(ringue.botao_pausa.visible, "C2338 fixture: botao escondido")
	assert_eq(_png_do_botao(ringue), PNG_NORMAL, "C2338 escondido com o dedo em cima, volta a textura normal")
	_dedo(ringue, ringue.regiao_pausa().get_center(), false)


func test_C2339_pausa_so_aparece_com_os_controles_e_e_opaca() -> void:
	var ringue: Ringue = _ringue_metrica({"dpr": 1.0, "fator": 1.0})
	assert_false(ringue.botao_pausa.visible, "C2339 sem controles, sem botao")
	ringue.controles.visible = true
	assert_true(ringue.botao_pausa.visible, "C2339 com os controles o botao aparece")
	assert_almost_eq(ringue.botao_pausa.modulate.a, 1.0, 0.001, "C2339 a pausa e opaca")
	ringue.controles.visible = false
	assert_false(ringue.botao_pausa.visible, "C2339 controles escondidos escondem o botao")


func test_C2370_rotulo_de_sair_da_pausa_difere_do_inicio_da_luta_concluida() -> void:
	var concluida: Node = (load("res://menus/LutaConcluida.tscn") as PackedScene).instantiate()
	var rotulo_irma: String = (concluida.get_node("VoltarMenu") as Button).text
	concluida.free()
	var ringue: Ringue = _ringue(_insets(0, 0, 0, 0))
	assert_ne(ringue.botao_inicio.text, rotulo_irma, "C2370 o rotulo da saida da pausa difere do da LutaConcluida")
	assert_eq(ringue.botao_inicio.text, "Sair", "C2370 o rotulo novo da saida da pausa e Sair")


func test_C2371_glifo_da_pausa_pausado_tem_modulate_diferente_do_ativo() -> void:
	var ringue: Ringue = _ringue(_insets(0, 0, 0, 0))
	var ativo: Color = ringue.glifo_pausa.modulate
	_tocar_pausa(ringue)
	assert_true(get_tree().paused, "C2371 fixture: pausado")
	assert_ne(ringue.glifo_pausa.modulate, ativo, "C2371 pausado, o glifo tem modulate distinto do ativo")
	assert_lt(ringue.glifo_pausa.modulate.v, ativo.v, "C2371 pausado, o glifo e mais escuro que o ativo")
	ringue.retomar()
	assert_eq(ringue.glifo_pausa.modulate, ativo, "C2371 retomado, o glifo volta ao modulate ativo")


func test_C2372_retomar_usa_a_cor_e_o_estilo_do_cta_da_tela_irma() -> void:
	var concluida: Node = (load("res://menus/LutaConcluida.tscn") as PackedScene).instantiate()
	var variacao_irma: StringName = (concluida.get_node("VoltarMenu") as Button).theme_type_variation
	concluida.free()
	var irma: Button = Button.new()
	irma.theme_type_variation = variacao_irma
	add_child_autofree(irma)
	var ringue: Ringue = _ringue(_insets(0, 0, 0, 0))
	assert_eq(ringue.botao_retomar.theme_type_variation, variacao_irma, "C2372 Retomar usa a variacao de tema do CTA da irma")
	var estilo_irma: StyleBoxTexture = irma.get_theme_stylebox("normal") as StyleBoxTexture
	var estilo: StyleBoxTexture = ringue.botao_retomar.get_theme_stylebox("normal") as StyleBoxTexture
	assert_not_null(estilo_irma, "C2372 fixture: o CTA da irma e de textura")
	assert_eq(estilo.texture, estilo_irma.texture, "C2372 Retomar usa a textura do CTA da irma")
	for cor: String in ["font_color", "font_pressed_color", "font_hover_color"]:
		assert_eq(
			ringue.botao_retomar.get_theme_color(cor), irma.get_theme_color(cor), "C2372 Retomar usa a cor %s do CTA da irma" % cor
		)
	assert_ne(ringue.botao_inicio.theme_type_variation, variacao_irma, "C2372 a saida nao e CTA")


func test_ringue_liberado_pausado_nao_deixa_a_arvore_pausada() -> void:
	var ringue: Ringue = _ringue(_insets(0, 0, 0, 0))
	_tocar_pausa(ringue)
	assert_true(get_tree().paused, "fixture: pausado")
	remove_child(ringue)
	assert_false(get_tree().paused, "sair da arvore pausado devolve a arvore despausada")
