extends GutTest

# HUD da luta na composicao da f760 (f770 T12): pausa desacoplada do Tempo, flag de FPS, "K.O!" so no fim por K.O.,
# placas de Apostas e Tempo nas posicoes de telas/hud.yaml. Valores literais vindos da YAML.

const CENA_RINGUE := "res://Ringue.tscn"

var _galo_anterior: Galo = null
var _inimigo_anterior: Galo = null
var _tipo_anterior: Variant = null
var _insets_anteriores: Dictionary = {}


func before_each() -> void:
	_galo_anterior = Global.get_galo_selecionado()
	_inimigo_anterior = Global.galo_inimigo
	_tipo_anterior = Global.get_tipo_luta_iniciado()
	_insets_anteriores = GameState.safe_insets
	Global.set_galo_selecionado(GaloManager.catalogo[0])
	Global.set_galo_inimigo(GaloManager.catalogo[1])
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)
	GameState.safe_insets = SafeArea.zerados()
	ControlesToque.esquecer_toque_real()


func after_each() -> void:
	Global.set_galo_selecionado(_galo_anterior)
	Global.set_galo_inimigo(_inimigo_anterior)
	Global.set_tipo_luta_iniciado(_tipo_anterior)
	GameState.safe_insets = _insets_anteriores
	ControlesToque.esquecer_toque_real()
	randomize()


func _ringue() -> Ringue:
	var ringue: Ringue = (load(CENA_RINGUE) as PackedScene).instantiate() as Ringue
	add_child_autofree(ringue)
	return ringue


func test_C375_regiao_da_pausa_nao_depende_da_posicao_do_tempo() -> void:
	var ringue: Ringue = _ringue()
	var esperada: Rect2 = Rect2(412, 0, 24, 24)
	assert_eq(ringue.regiao_pausa(), esperada, "C375 regiao da pausa na base fixa (x 412, 68 da borda direita) com o Tempo em x 196")
	ringue.label_tempo.position.x = 280.0
	assert_eq(ringue.regiao_pausa(), esperada, "C375 mover o Tempo para x 280 nao move a regiao da pausa")
	ringue.label_tempo.position.x = 196.0
	assert_eq(ringue.regiao_pausa(), esperada, "C375 o Tempo em x 196 nao move a regiao da pausa")
	ringue.aplicar_safe_area({"esq": 0, "topo": 6, "dir": 10, "base": 0})
	assert_eq(ringue.regiao_pausa(), Rect2(402, 6, 24, 24), "C375 so os insets (dir -10, topo +6) deslocam a regiao")
	var botao: Panel = ringue.botao_pausa
	assert_eq(Rect2(botao.position, botao.size), ringue.regiao_pausa(), "C375 o botao ocupa a regiao")
	assert_almost_eq(botao.modulate.a, 0.45, 0.001, "C375 opacidade da pausa segue 0,45 (ADR 0010)")
	assert_true(botao.get_theme_stylebox("panel") is StyleBoxFlat, "C375 forma plana da pausa (ADR 0010), sem arte do kit")


func test_C376_flag_fps_so_em_debug_e_gamestate_fps_zero_sem_ela() -> void:
	assert_false(FpsOverlay.ligado_por_flag(true, null), "C376 debug sem a flag: sem overlay")
	assert_true(FpsOverlay.ligado_por_flag(true, ""), "C376 debug com --fps (valor vazio): overlay")
	assert_true(FpsOverlay.ligado_por_flag(true, "1"), "C376 debug com --fps=1: overlay")
	assert_false(FpsOverlay.ligado_por_flag(false, ""), "C376 release ignora a flag")
	var args: PackedStringArray = PackedStringArray(["--fps"])
	assert_true(FpsOverlay.ligado_por_flag(true, DebugArgs.param_de(false, true, args, null, "fps")), "C376 DebugArgs.param le --fps no debug")
	assert_false(FpsOverlay.ligado_por_flag(true, DebugArgs.param_de(false, true, PackedStringArray(), null, "fps")), "C376 sem --fps nos args")
	assert_false(FpsOverlay.ligado_por_flag(false, DebugArgs.param_de(false, false, args, null, "fps")), "C376 release com --fps nos args")
	var ringue: Ringue = _ringue()
	var overlays: int = 0
	for filho: Node in ringue.get_children():
		if filho is FpsOverlay:
			overlays += 1
	assert_eq(overlays, 0, "C376 luta sem a flag nao monta o FpsOverlay")
	assert_false(GameState.is_processing(), "C376 sem a flag a medicao de FPS fica desligada")
	var fps: Dictionary = GameState.montar()["fps"] as Dictionary
	assert_eq(fps["atual"], 0, "C376 GameState publica fps 0 sem a flag")
	assert_eq(fps["minimo"], 0, "C376 GameState publica fps minimo 0 sem a flag")


func test_C377_ko_visivel_so_apos_luta_terminada_por_ko() -> void:
	var durante: Ringue = _ringue()
	assert_false(durante.label_fim.visible, "C377 durante a luta o K.O! esta invisivel")
	durante._on_timeout()
	assert_false(durante.label_fim.visible, "C377 tick de tempo com a luta em curso nao mostra K.O!")

	var empate: Ringue = _ringue()
	empate.tempo = 1
	empate._on_timeout()
	assert_true(empate.terminou, "C377 fixture: o tempo esgotou")
	assert_eq(empate.resultado_luta, Global.resultado.EMPATE, "C377 fixture: fim por tempo e empate")
	assert_false(empate.label_fim.visible, "C377 empate por tempo nao mostra K.O!")
	empate.timer_terminou.stop()

	var derrota: Ringue = _ringue()
	derrota._on_saiu_do_ringue(derrota.jogador.area_colisao)
	assert_eq(derrota.resultado_luta, Global.resultado.PERDEU, "C377 fixture: jogador fora do ringue perde")
	assert_true(derrota.label_fim.visible, "C377 derrota por K.O. mostra K.O!")
	derrota.timer_terminou.stop()

	var vitoria: Ringue = _ringue()
	vitoria._on_saiu_do_ringue(vitoria.inimigo.get_node("AreaColisao") as Area2D)
	assert_eq(vitoria.resultado_luta, Global.resultado.GANHOU, "C377 fixture: inimigo fora do ringue perde")
	assert_true(vitoria.label_fim.visible, "C377 vitoria por K.O. mostra K.O!")
	vitoria.timer_terminou.stop()


func test_ko_esconde_placa_de_apostas_e_tempo_so_no_fim_por_ko() -> void:
	var durante: Ringue = _ringue()
	assert_true(durante.aposta.visible, "A6 durante a luta a placa de Apostas aparece")
	assert_true(durante.label_tempo.visible, "A6 durante a luta o Tempo aparece")

	var empate: Ringue = _ringue()
	empate.tempo = 1
	empate._on_timeout()
	assert_eq(empate.resultado_luta, Global.resultado.EMPATE, "A6 fixture: fim por tempo e empate")
	assert_true(empate.aposta.visible, "A6 empate por tempo mantem a placa de Apostas")
	assert_true(empate.label_tempo.visible, "A6 empate por tempo mantem o Tempo")
	empate.timer_terminou.stop()

	var derrota: Ringue = _ringue()
	derrota._on_saiu_do_ringue(derrota.jogador.area_colisao)
	assert_true(derrota.label_fim.visible, "A6 fixture: derrota por K.O. mostra K.O!")
	assert_false(derrota.aposta.visible, "A6 derrota por K.O. esconde a placa de Apostas")
	assert_false(derrota.label_tempo.visible, "A6 derrota por K.O. esconde o Tempo")
	derrota.timer_terminou.stop()

	var vitoria: Ringue = _ringue()
	vitoria._on_saiu_do_ringue(vitoria.inimigo.get_node("AreaColisao") as Area2D)
	assert_false(vitoria.aposta.visible, "A6 vitoria por K.O. esconde a placa de Apostas")
	assert_false(vitoria.label_tempo.visible, "A6 vitoria por K.O. esconde o Tempo")
	vitoria.timer_terminou.stop()


func test_fundo_da_luta_terra_8a6a48_e_ladrilhos_no_passo_da_arena() -> void:
	var ringue: Ringue = _ringue()
	var fundo: ColorRect = ringue.get_node("Fundo") as ColorRect
	var chao: Node2D = ringue.get_node("Chao") as Node2D
	assert_eq(fundo.color, Color("#8a6a48"), "A1 fundo na cor da terra da arena (#8a6a48)")
	var quadro: Vector2i = SafeAreaFonte.tamanho_logico()
	# f855 T5: a cena e desenhada no quadro 480x270 e a camera nao tem desvio: o fundo cobre o quadro a partir de (0,0)
	assert_eq(fundo.get_rect(), Rect2(Vector2.ZERO, Vector2(quadro)), "A1 o fundo cobre o quadro logico inteiro (480x270 sem desvio de camera)")
	assert_lt(fundo.z_index, chao.z_index, "A1 o fundo fica abaixo do Chao")
	var centros: Array[Vector2] = []
	for y: int in [-13, 60, 133, 206, 279]:
		for x: int in [48, 144, 240, 336, 432]:
			centros.append(Vector2(x, y))
	var obtidos: Array[Vector2] = []
	for filho: Node in chao.get_children():
		var ladrilho: Sprite2D = filho as Sprite2D
		assert_false(ladrilho.region_enabled, "A1 ladrilho usa a imagem inteira (112x112, passo 96 x 73)")
		assert_eq(ladrilho.texture.get_size(), Vector2(112, 112), "A1 ladrilho de 112 px")
		assert_true(ladrilho.centered, "A1 ladrilho centrado no ponto da arena")
		obtidos.append(ladrilho.position)
	assert_eq(obtidos, centros, "A1 centros dos ladrilhos = lista da arena (passo 96 x 73)")


func test_C378_placas_de_apostas_e_tempo_nas_posicoes_da_yaml() -> void:
	var ringue: Ringue = _ringue()
	# f855 T5: mesmo lugar da tela de antes (a camera deslocava (80,45)); agora e a posicao da cena
	assert_eq(ringue.aposta.get_rect(), Rect2(104, 49, 92, 46), "C378 placa de Apostas em 104,49 92x46")
	assert_eq(ringue.label_tempo.get_rect(), Rect2(276, 49, 44, 40), "C378 placa do Tempo em 276,49 44x40")
	assert_eq(ringue.get_node("Fim").get_rect(), Rect2(206, 118, 72, 30), "C378 K.O! em 206,118 72x30")
	var seu_galo: Label = ringue.aposta.get_node("Panel/SeuGalo") as Label
	var galo_adv: Label = ringue.aposta.get_node("Panel/GaloAdv") as Label
	assert_true(seu_galo.text.begins_with("Seu galo"), "C378 rotulo Seu galo")
	assert_true(galo_adv.text.begins_with("Galo adv"), "C378 rotulo Galo adv")
	ringue.aposta.aposta_galo = 12.5
	ringue.aposta.aposta_adv = 7.0
	ringue.aposta.atualiza_texto_aposta()
	assert_eq(ringue.aposta.label_aposta_galo.text, "12,50", "C378 aposta do galo com virgula")
	assert_eq(ringue.aposta.label_aposta_adv.text, "7,00", "C378 aposta do adversario com virgula")
	assert_eq(ringue.label_tempo.text, "%02d" % ringue.tempo, "C378 o Tempo mostra o tempo da luta com 2 digitos")
	assert_false(ringue.controles.visible, "C378 sem toque os controles de toque estao escondidos (Q2)")
	assert_false(ringue.botao_pausa.visible, "C378 sem toque o botao de pausa esta escondido (Q2)")
	var toque: InputEventScreenTouch = InputEventScreenTouch.new()
	toque.pressed = true
	ringue.controles._input(toque)
	assert_true(ringue.controles.visible, "C378 o 1o toque revela os controles de toque")
	assert_true(ringue.botao_pausa.visible, "C378 o 1o toque revela o botao de pausa")
