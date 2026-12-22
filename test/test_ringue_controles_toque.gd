extends GutTest

# Controles de toque instanciados no Ringue (f681 T5): posicao pelos insets da safe area, sem tocar anel, Apostas,
# Tempo nem a regiao da pausa; escondidos sem toque e sem flag (luta normal e Rei dos Galos).

const CENA_RINGUE := "res://Ringue.tscn"

var _galo_anterior: Galo = null
var _insets_anteriores: Dictionary = {}
var _tipo_luta: Variant = null
var _galo_inimigo_anterior: Galo = null


func before_each() -> void:
	_galo_anterior = Global.get_galo_selecionado()
	_insets_anteriores = GameState.safe_insets
	_tipo_luta = Global.tipo_luta_iniciado
	_galo_inimigo_anterior = Global.galo_inimigo
	Global.set_galo_selecionado(GaloManager.catalogo[0])
	ControlesToque.esquecer_toque_real()
	SaveUsuario.grava_opcoes(Dados.caminho_save, ControlesToqueConfig.MODO_PADRAO, ControlesToqueConfig.CANHOTO_PADRAO)


func after_each() -> void:
	Global.set_galo_selecionado(_galo_anterior)
	GameState.safe_insets = _insets_anteriores
	Global.tipo_luta_iniciado = _tipo_luta
	Global.galo_inimigo = _galo_inimigo_anterior
	ControlesToque.esquecer_toque_real()
	SaveUsuario.grava_opcoes(Dados.caminho_save, ControlesToqueConfig.MODO_PADRAO, ControlesToqueConfig.CANHOTO_PADRAO)
	randomize()


func _insets(esq: int, topo: int, dir: int, base: int) -> Dictionary:
	return {"esq": esq, "topo": topo, "dir": dir, "base": base}


## Ringue com a metrica `{dpr, fator}` vinda de `fonte` (vazia = a de referencia, deterministica: o ambiente do GUT nao decide).
func _ringue(insets: Dictionary, tipo: Variant = null, fonte: Callable = Callable()) -> Ringue:
	GameState.safe_insets = insets
	if tipo != null:
		Global.set_tipo_luta_iniciado(tipo)
		Global.set_galo_inimigo(GaloManager.catalogo[0])
	var ringue: Ringue = (load(CENA_RINGUE) as PackedScene).instantiate() as Ringue
	if fonte.is_valid():
		ringue.fonte_metrica = fonte
	else:
		ringue.fonte_metrica = func() -> Dictionary: return ControlesToqueConfig.METRICA_REFERENCIA
	add_child_autofree(ringue)
	return ringue


## Fonte de metrica com contador: `estado["metrica"]` e o que vale agora, `estado["leituras"]` conta as leituras do ambiente.
func _fonte_contada(estado: Dictionary) -> Callable:
	return func() -> Dictionary:
		estado["leituras"] = int(estado["leituras"]) + 1
		return estado["metrica"]


func _layout_esperado(ringue: Ringue, insets: Dictionary, metrica: Dictionary) -> Dictionary:
	return ControlesToqueConfig.layout_dp(Ringue.insets_do_hud(insets), ringue.controles.canhoto, metrica)


func _rects_do_ringue(ringue: Ringue) -> Array[Rect2]:
	var pecas: Dictionary = ringue.controles.rects()
	var rects: Array[Rect2] = []
	for chave: String in ["stick", "ataque", "slot"]:
		rects.append(pecas[chave])
	return rects


func test_C248_insets_laterais_mantem_os_controles_na_area_segura_e_longe_do_hud() -> void:
	var ringue: Ringue = _ringue(_insets(24, 0, 24, 12))
	var seguro: Rect2 = ControlesToqueConfig.area_segura(_insets(24, 0, 24, 12))
	var regiao: Rect2 = ringue.regiao_pausa()
	var rects: Array[Rect2] = _rects_do_ringue(ringue)
	assert_eq(rects.size(), 3, "C248 stick, ataque e slot")
	for r: Rect2 in rects:
		assert_true(seguro.encloses(r), "C248 %s dentro da area segura %s" % [r, seguro])
		assert_false(ControlesToqueConfig.intersecta_anel(r), "C248 %s nao toca o anel" % r)
		assert_false(r.intersects(ringue.hud_luta.placa_jogador.get_rect()), "C248 %s nao toca a placa do jogador" % r)
		assert_false(r.intersects(ringue.hud_luta.placa_rival.get_rect()), "C248 %s nao toca a placa do rival" % r)
		assert_false(r.intersects(ringue.label_tempo.get_rect()), "C248 %s nao toca o Tempo" % r)
		assert_false(r.intersects(regiao), "C248 %s nao toca a regiao da pausa" % r)


func test_C249_insets_recalculados_sobre_a_base_sem_acumular() -> void:
	var ringue: Ringue = _ringue(_insets(0, 0, 0, 0))
	ringue.aplicar_safe_area(_insets(24, 0, 24, 12))
	var primeira: Array[Rect2] = _rects_do_ringue(ringue)
	ringue.aplicar_safe_area(_insets(24, 0, 24, 12))
	var segunda: Array[Rect2] = _rects_do_ringue(ringue)
	for i in primeira.size():
		assert_eq(segunda[i], primeira[i], "C249 aplicar 24,0,24,12 duas vezes mantem o rect %d" % i)
	GameState.safe_area_mudou.emit(_insets(24, 0, 24, 12))
	assert_eq(_rects_do_ringue(ringue)[0], primeira[0], "C249 o sinal da safe area com o mesmo inset nao acumula")
	ringue.aplicar_safe_area(_insets(0, 0, 0, 0))
	assert_eq(
		_rects_do_ringue(ringue)[0],
		ControlesToqueConfig.layout_dp(_insets(0, 0, 0, 0))["stick"],
		"C249 voltar a 0 devolve o stick a base"
	)


func test_C250_sem_toque_e_sem_flag_os_controles_ficam_escondidos_nos_dois_tipos_de_luta() -> void:
	var normal: Ringue = _ringue(_insets(0, 0, 0, 0), Global.tipo_luta.RINHA)
	assert_false(normal.controles.visible, "C250 luta normal sem toque e sem flag: controles escondidos")
	var rei: Ringue = _ringue(_insets(0, 0, 0, 0), Global.tipo_luta.REI_DOS_GALOS)
	assert_true(rei.is_rei_dos_galos, "C250 a cena abriu como Rei dos Galos")
	assert_false(rei.controles.visible, "C250 Rei dos Galos sem toque e sem flag: controles escondidos")


func test_C322_ringue_aplica_o_modo_e_o_canhoto_salvos_aos_controles() -> void:
	var padrao: Ringue = _ringue(_insets(0, 0, 0, 0))
	var rect_padrao: Rect2 = padrao.controles.rects()["stick"]
	var modo_padrao: VirtualJoystick.JoystickMode = padrao.controles.stick.joystick_mode
	var valores: Array = ControlesToqueConfig.ModoStick.values()
	var outro: ControlesToqueConfig.ModoStick = valores[(valores.find(ControlesToqueConfig.MODO_PADRAO) + 1) % valores.size()]
	assert_eq(SaveUsuario.grava_opcoes(Dados.caminho_save, outro, not ControlesToqueConfig.CANHOTO_PADRAO), OK, "C322 opcoes salvas")
	var salvo: Ringue = _ringue(_insets(0, 0, 0, 0))
	assert_eq(salvo.controles.modo, outro, "C322 o modo salvo chega ao ControlesToque")
	assert_ne(salvo.controles.stick.joystick_mode, modo_padrao, "C322 modo salvo diferente do padrao muda o modo do stick")
	assert_eq(salvo.controles.canhoto, not ControlesToqueConfig.CANHOTO_PADRAO, "C322 o canhoto salvo chega ao ControlesToque")
	var rect_salvo: Rect2 = salvo.controles.rects()["stick"]
	assert_ne(rect_salvo, rect_padrao, "C322 canhoto salvo muda a regiao do stick")
	assert_eq(
		rect_salvo,
		ControlesToqueConfig.layout_dp(_insets(0, 0, 0, 0), not ControlesToqueConfig.CANHOTO_PADRAO)["stick"],
		"C322 a regiao do stick e a do layout canhoto"
	)
	SaveUsuario.grava_opcoes(Dados.caminho_save, ControlesToqueConfig.MODO_PADRAO, ControlesToqueConfig.CANHOTO_PADRAO)


func _confere_layout(ringue: Ringue, esperado: Dictionary, rotulo: String) -> void:
	var pecas: Dictionary = ringue.controles.rects()
	for chave: String in ["stick", "ataque", "slot"]:
		assert_eq(pecas[chave], esperado[chave], "%s: rect de %s" % [rotulo, chave])
	var forma: RectangleShape2D = ringue.controles.botao_ataque.shape as RectangleShape2D
	assert_eq(forma.size, (esperado["ataque"] as Rect2).size, "%s: forma do ataque acompanha o rect" % rotulo)
	assert_eq(ringue.controles.stick.joystick_size, (esperado["stick"] as Rect2).size.x, "%s: joystick_size" % rotulo)


func test_C2325_size_changed_com_novo_fator_e_depois_novo_dpr_refaz_stick_ataque_e_slot() -> void:
	var estado: Dictionary = {"metrica": {"dpr": 2.0, "fator": 2.0}, "leituras": 0}
	var insets: Dictionary = _insets(24, 0, 24, 12)
	var ringue: Ringue = _ringue(insets, null, _fonte_contada(estado))
	_confere_layout(ringue, _layout_esperado(ringue, insets, estado["metrica"]), "metrica inicial")
	estado["metrica"] = {"dpr": 2.0, "fator": 1.5}
	GameState.safe_area_mudou.emit(insets)
	_confere_layout(ringue, _layout_esperado(ringue, insets, estado["metrica"]), "fator novo")
	estado["metrica"] = {"dpr": 3.75, "fator": 1.5}
	GameState.safe_area_mudou.emit(insets)
	_confere_layout(ringue, _layout_esperado(ringue, insets, estado["metrica"]), "dpr novo")


func test_C2326_o_dpr_e_lido_uma_vez_por_size_changed_em_qualquer_ordem_dos_dois_caminhos_e_nunca_por_frame() -> void:
	var estado: Dictionary = {"metrica": ControlesToqueConfig.METRICA_REFERENCIA, "leituras": 0}
	var ringue: Ringue = _ringue(_insets(24, 0, 24, 12), null, _fonte_contada(estado))
	estado["leituras"] = 0
	estado["metrica"] = {"dpr": 2.625, "fator": 1.5}
	get_tree().root.size_changed.emit()
	assert_eq(estado["leituras"], 1, "C2326: 1 leitura por size_changed (GameState e a janela do Ringue juntos)")
	await wait_process_frames(3)
	assert_eq(estado["leituras"], 1, "C2326: nenhuma leitura em _process")
	# Os dois caminhos em cada ordem de chegada: a metrica nova vale no fim, com 1 leitura cada
	for janela_primeiro: bool in [true, false]:
		ringue.aplicar_safe_area(_insets(24, 0, 24, 12))
		estado["leituras"] = 0
		estado["metrica"] = {"dpr": 3.0 if janela_primeiro else 3.75, "fator": 2.0}
		if janela_primeiro:
			ringue._ao_mudar_janela()
			GameState.recalcular_safe_area()
		else:
			GameState.recalcular_safe_area()
			ringue._ao_mudar_janela()
		var rotulo: String = "janela primeiro" if janela_primeiro else "safe area primeiro"
		assert_eq(estado["leituras"], 1, "C2326: %s: 1 leitura" % rotulo)
		_confere_layout(ringue, _layout_esperado(ringue, GameState.safe_insets, estado["metrica"]), rotulo)


func test_ordem_inversa_safe_area_chega_antes_da_janela_e_o_layout_final_usa_a_metrica_nova() -> void:
	var estado: Dictionary = {"metrica": {"dpr": 2.0, "fator": 2.0}, "leituras": 0}
	var insets: Dictionary = _insets(24, 0, 24, 12)
	var ringue: Ringue = _ringue(insets, null, _fonte_contada(estado))
	var antes: Dictionary = ringue.controles.rects()
	# A janela muda: a metrica do ambiente e outra; a safe area chega ANTES de `_ao_mudar_janela` (o caminho que reaplica a guardada)
	estado["metrica"] = {"dpr": 3.75, "fator": 1.5}
	estado["leituras"] = 0
	GameState.safe_area_mudou.emit(insets)
	ringue._ao_mudar_janela()
	assert_eq(estado["leituras"], 1, "ordem inversa: 1 leitura do ambiente (a janela nao relê)")
	var esperado: Dictionary = _layout_esperado(ringue, insets, estado["metrica"])
	assert_ne(esperado["stick"], antes["stick"], "ordem inversa: fixture, a metrica nova muda o stick")
	_confere_layout(ringue, esperado, "ordem inversa: safe area antes da janela")


func test_C2327_stick_ataque_e_slot_nao_se_sobrepoem_ao_anel_nem_ao_hud_destro_canhoto_e_insets_assimetricos() -> void:
	var estado: Dictionary = {"metrica": ControlesToqueConfig.METRICA_REFERENCIA, "leituras": 0}
	var ringue: Ringue = _ringue(_insets(0, 0, 0, 0), null, _fonte_contada(estado))
	# fator = altura css x dpr / 270 (ADR 0011): 340 css a dpr 2, 360 a dpr 3, 430 a dpr 2,625 e 340 a dpr 3,75 (limites medidos)
	var metricas: Array[Dictionary] = [
		{"dpr": 2.0, "fator": 2.5185}, {"dpr": 3.0, "fator": 4.0}, {"dpr": 2.625, "fator": 4.18}, {"dpr": 3.75, "fator": 4.7222}
	]
	var casos_insets: Array[Dictionary] = [_insets(0, 0, 0, 0), _insets(44, 0, 20, 0), _insets(20, 6, 44, 12)]
	for metrica: Dictionary in metricas:
		for insets: Dictionary in casos_insets:
			for canhoto: bool in [false, true]:
				var rotulo: String = "metrica %s insets %s canhoto %s" % [metrica, insets, canhoto]
				estado["metrica"] = metrica
				ringue.controles.canhoto = canhoto
				GameState.safe_area_mudou.emit(insets)
				var rects: Array[Rect2] = _rects_do_ringue(ringue)
				var regiao: Rect2 = ringue.regiao_pausa()
				for i: int in rects.size():
					var r: Rect2 = rects[i]
					assert_false(ControlesToqueConfig.intersecta_anel(r), "C2327 %s: %s toca o anel (%s)" % [i, r, rotulo])
					assert_false(r.intersects(ringue.hud_luta.placa_jogador.get_rect()), "C2327 %s: toca a placa do jogador (%s)" % [i, rotulo])
					assert_false(r.intersects(ringue.hud_luta.placa_rival.get_rect()), "C2327 %s: toca a placa do rival (%s)" % [i, rotulo])
					assert_false(r.intersects(ringue.label_tempo.get_rect()), "C2327 %s: toca o Tempo (%s)" % [i, rotulo])
					assert_false(r.intersects(regiao), "C2327 %s: toca a regiao da pausa (%s)" % [i, rotulo])
					for j: int in range(i + 1, rects.size()):
						assert_false(r.intersects(rects[j]), "C2327 %s x %s se sobrepoem (%s)" % [i, j, rotulo])


func test_C2328_retrato_nenhum_rect_de_tamanho_zero_ou_negativo() -> void:
	# Retrato 360x640 (override do smoke de safe area): so o tamanho; o encaixe nao se aplica (ADR 0006 d1)
	var retrato: Dictionary = _insets(0, 30, 0, 40)
	var janela_retrato: Dictionary = {"dpr": 3.0, "fator": 2.25, "janela": Vector2(1080, 1920)}
	for metrica: Dictionary in [janela_retrato, {"dpr": 3.0, "fator": 2.25}, {"dpr": 3.75, "fator": 3.0}]:
		var ringue: Ringue = _ringue(retrato, null, func() -> Dictionary: return metrica)
		for canhoto: bool in [false, true]:
			ringue.controles.canhoto = canhoto
			ringue.aplicar_safe_area(retrato)
			for r: Rect2 in _rects_do_ringue(ringue):
				assert_gt(r.size.x, 0.0, "C2328: largura positiva (%s canhoto %s)" % [metrica, canhoto])
				assert_gt(r.size.y, 0.0, "C2328: altura positiva (%s canhoto %s)" % [metrica, canhoto])


func test_C2350_inset_da_janela_sem_desconto_duplo_da_folga_destro_e_canhoto() -> void:
	# Janela 1601x721 sob A: area visivel 599x270, retangulo seguro 59..539 (folga 59 a esquerda, 60 a direita)
	var metrica: Dictionary = {"dpr": 1.0, "fator": 2.0, "janela": Vector2(1601, 721)}
	var quadro: Dictionary = _insets(10, 0, 10, 0)
	var com_hud: Dictionary = quadro.merged({"hud": _insets(90, 0, 100, 0)})
	var ringue: Ringue = _ringue(com_hud, null, func() -> Dictionary: return metrica)
	# Esperado a mao: esq (90 - 59) = 31 e dir (100 - 60) = 40 de inset a mais que a folga; margem lateral 24 (48 dp, fator 2)
	# destro: stick x = 59 + 31 + 24 = 114; ataque termina em 539 - 40 - 24 = 475 (lado 32, x = 443)
	ringue.controles.canhoto = false
	ringue.aplicar_safe_area(com_hud)
	var destro: Dictionary = ringue.controles.rects()
	assert_eq((destro["stick"] as Rect2).position.x, 114.0, "C2350: destro: stick = folga 59 + (90 - 59) + 24")
	assert_eq((destro["ataque"] as Rect2).end.x, 475.0, "C2350: destro: ataque termina em 539 - (100 - 60) - 24")
	# canhoto: ataque a esquerda (x = 114) e stick a direita (termina em 475, lado 40: x = 435)
	ringue.controles.canhoto = true
	ringue.aplicar_safe_area(com_hud)
	var canhoto: Dictionary = ringue.controles.rects()
	assert_eq((canhoto["ataque"] as Rect2).position.x, 114.0, "C2350: canhoto: ataque = 59 + 31 + 24")
	assert_eq((canhoto["stick"] as Rect2).end.x, 475.0, "C2350: canhoto: stick termina em 539 - 40 - 24")
	# Sem a chave hud (16:9, override de debug) o resultado vem dos proprios insets
	var sem_hud: Dictionary = _insets(90, 0, 100, 0)
	ringue.controles.canhoto = false
	ringue.aplicar_safe_area(sem_hud)
	assert_eq(ringue.controles.rects(), ControlesToqueConfig.layout_dp(sem_hud, false, metrica), "C2350: sem hud, valem os insets dados")


func test_fim_da_luta_avisa_os_controles() -> void:
	var ringue: Ringue = _ringue(_insets(0, 0, 0, 0))
	ringue.tempo = 1
	ringue._on_timeout()
	assert_true(ringue.terminou, "a luta terminou por tempo")
	assert_false(ringue.controles._ativo, "o fim da luta desativa a camada de toque")
