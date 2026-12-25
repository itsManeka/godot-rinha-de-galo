extends GutTest

# f851 T3: cenas legadas (desenhadas em 320x180) jogaveis e centralizadas no quadro maior. O quadro vem de
# `ProjectSettings` (fonte unica, lida por `SafeAreaFonte.tamanho_logico`); o teste o troca e restaura no `after_each`.
# O deslocamento esperado e calculado aqui, de `(quadro - (320, 180)) / 2`, nunca da funcao sob teste.

const QUADRO_BASE: Vector2i = Vector2i(320, 180)
const QUADRO_NOVO: Vector2i = Vector2i(480, 270)
const CHAVE_LARGURA: String = "display/window/size/viewport_width"
const CHAVE_ALTURA: String = "display/window/size/viewport_height"

const CENA_MENU := "res://menus/MenuIniciar.tscn"
const CENA_AVIARIO := "res://menus/Aviario.tscn"
const CENA_LOJA := "res://menus/Loja.tscn"
const CENA_RESULTADO := "res://menus/LutaConcluida.tscn"
const CENA_REI := "res://menus/ReiDosGalos.tscn"
const CENA_SELECAO := "res://menus/SelecionarGalo.tscn"
const CENA_OPCOES := "res://menus/Opcoes.tscn"
const CENA_RINGUE := "res://Ringue.tscn"

var _largura: Variant = null
var _altura: Variant = null
var _tipo_luta: Variant = null
var _campeao: int = -1
var _galo_selecionado: Galo = null
var _galo_inimigo: Galo = null
var _dinheiro: float = 0.0
var _insets_anteriores: Dictionary = {}


func before_each() -> void:
	_largura = ProjectSettings.get_setting(CHAVE_LARGURA)
	_altura = ProjectSettings.get_setting(CHAVE_ALTURA)
	_tipo_luta = Global.tipo_luta_iniciado
	_campeao = Global.campeao
	_galo_selecionado = Global.galo_selecionado
	_galo_inimigo = Global.galo_inimigo
	_dinheiro = Dados.dinheiro
	_insets_anteriores = GameState.safe_insets
	GameState.safe_insets = SafeArea.zerados()
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)
	Global.reseta_campeao()
	ControlesToque.esquecer_toque_real()


func after_each() -> void:
	ProjectSettings.set_setting(CHAVE_LARGURA, _largura)
	ProjectSettings.set_setting(CHAVE_ALTURA, _altura)
	Global.tipo_luta_iniciado = _tipo_luta
	Global.campeao = _campeao
	Global.galo_selecionado = _galo_selecionado
	Global.galo_inimigo = _galo_inimigo
	Dados.dinheiro = _dinheiro
	GameState.safe_insets = _insets_anteriores
	ControlesToque.esquecer_toque_real()
	randomize()


func _quadro(quadro: Vector2i) -> void:
	ProjectSettings.set_setting(CHAVE_LARGURA, quadro.x)
	ProjectSettings.set_setting(CHAVE_ALTURA, quadro.y)


# Deslocamento esperado: (quadro - (320, 180)) / 2
func _esperado(quadro: Vector2i) -> Vector2:
	return Vector2(float(quadro.x - 320) / 2.0, float(quadro.y - 180) / 2.0)


func _menu(caminho: String) -> Control:
	var no: Control = (load(caminho) as PackedScene).instantiate() as Control
	add_child_autofree(no)
	# Espera a entrada (tween de 140 ms do MovimentoUI na raiz) terminar antes de medir
	await wait_seconds(0.4)
	return no


func _confere_fundo_do_menu(caminho: String, quadro: Vector2i, rotulo: String) -> void:
	_quadro(quadro)
	var cena: Control = await _menu(caminho)
	var fundo: Control = cena.get_node("Fundo") as Control
	assert_eq(cena.position, _esperado(quadro), "%s: raiz em (quadro - 320x180) / 2" % rotulo)
	assert_eq(
		fundo.get_global_rect(), Rect2(Vector2.ZERO, Vector2(quadro)), "%s: Fundo cobre Rect2(0,0,quadro) %s" % [rotulo, quadro]
	)


func _ringue() -> Ringue:
	Global.set_galo_selecionado(GaloManager.catalogo[0])
	Global.set_galo_inimigo(GaloManager.catalogo[1])
	var ringue: Ringue = (load(CENA_RINGUE) as PackedScene).instantiate() as Ringue
	add_child_autofree(ringue)
	return ringue


func test_deslocamento_e_zero_na_base_e_80_45_no_quadro_novo() -> void:
	_quadro(QUADRO_BASE)
	assert_eq(LayoutLegado.deslocamento(), Vector2(0, 0), "320x180: sem deslocamento")
	_quadro(QUADRO_NOVO)
	assert_eq(LayoutLegado.deslocamento(), Vector2(80, 45), "480x270: deslocamento (80,45)")
	assert_eq(LayoutLegado.BASE, QUADRO_BASE, "a base legada e 320x180")


# f852 T7 (C2226): o MenuIniciar saiu dos legados deslocados (opcao `quadro_novo` da T5a ligada na cena): a raiz fica na
# origem do retangulo seguro, sem o (quadro - 320x180) / 2, e o `Fundo` cobre a area visivel e o retangulo seguro.
func _confere_fundo_do_menu_novo(quadro: Vector2i, rotulo: String) -> void:
	_quadro(quadro)
	var cena: Control = await _menu(CENA_MENU)
	var fundo: Control = cena.get_node("Fundo") as Control
	assert_eq(cena.position, Quadro.retangulo_seguro().position, "%s: raiz na origem do retangulo seguro (sem deslocamento legado)" % rotulo)
	assert_eq(fundo.get_global_rect(), Quadro.area_visivel(), "%s: Fundo cobre a area visivel inteira" % rotulo)
	assert_true(fundo.get_global_rect().encloses(Quadro.retangulo_seguro()), "%s: Fundo cobre o retangulo seguro" % rotulo)
	if quadro != QUADRO_BASE:
		assert_ne(cena.position, _esperado(quadro), "C2226 %s: nao e mais legado deslocado (80,45)" % rotulo)


func test_C438_menu_iniciar_fundo_cobre_o_quadro_com_a_raiz_deslocada() -> void:
	await _confere_fundo_do_menu_novo(QUADRO_NOVO, "C438 MenuIniciar 480x270")
	await _confere_fundo_do_menu_novo(QUADRO_BASE, "C438 MenuIniciar 320x180")


# f853 T3 (C2266): Selecao e Aviario saem dos legados deslocados (par do C438 do MenuIniciar): a raiz fica na origem do
# retangulo seguro, sem o (80,45), e o `Fundo` cobre a area visivel inteira.
func _confere_fundo_do_menu_f853(caminho: String, quadro: Vector2i, rotulo: String) -> void:
	_quadro(quadro)
	var cena: Control = await _menu(caminho)
	var fundo: Control = cena.get_node("Fundo") as Control
	assert_true((fundo as FundoLegado).quadro_novo, "%s: FundoLegado.quadro_novo ligado" % rotulo)
	assert_eq(cena.position, Quadro.retangulo_seguro().position, "%s: raiz na origem do retangulo seguro (sem deslocamento legado)" % rotulo)
	assert_eq(fundo.get_global_rect(), Quadro.area_visivel(), "%s: Fundo cobre a area visivel inteira" % rotulo)
	assert_true(fundo.get_global_rect().encloses(Quadro.retangulo_seguro()), "%s: Fundo cobre o retangulo seguro" % rotulo)
	if quadro != QUADRO_BASE:
		assert_ne(cena.position, _esperado(quadro), "%s: nao e mais legado deslocado (80,45)" % rotulo)


# Titulos C439/C442 mantidos (citados no relatorio da f851 T3): o contrato "Fundo cobre o quadro" segue, agora com a raiz
# na origem do quadro novo (f853 T3) em vez do deslocamento legado.
func test_C439_aviario_fundo_cobre_o_quadro_com_a_raiz_deslocada() -> void:
	await _confere_fundo_do_menu_f853(CENA_AVIARIO, QUADRO_NOVO, "C439 Aviario 480x270")
	await _confere_fundo_do_menu_f853(CENA_AVIARIO, QUADRO_BASE, "C439 Aviario 320x180")


func test_C442_selecao_fundo_cobre_o_quadro_com_a_raiz_deslocada() -> void:
	await _confere_fundo_do_menu_f853(CENA_SELECAO, QUADRO_NOVO, "C442 Selecao 480x270")
	await _confere_fundo_do_menu_f853(CENA_SELECAO, QUADRO_BASE, "C442 Selecao 320x180")


func test_c2266_selecao_e_aviario_com_a_raiz_na_origem_do_quadro_sem_deslocamento_legado() -> void:
	await _confere_fundo_do_menu_f853(CENA_AVIARIO, QUADRO_NOVO, "C2266 Aviario 480x270")
	await _confere_fundo_do_menu_f853(CENA_AVIARIO, QUADRO_BASE, "C2266 Aviario 320x180")
	await _confere_fundo_do_menu_f853(CENA_SELECAO, QUADRO_NOVO, "C2266 Selecao 480x270")
	await _confere_fundo_do_menu_f853(CENA_SELECAO, QUADRO_BASE, "C2266 Selecao 320x180")


func test_C440_loja_fundo_cobre_o_quadro_com_a_raiz_deslocada() -> void:
	# f854 T5: a Loja saiu dos legados deslocados (quadro_novo ligado): o contrato "Fundo cobre o quadro" segue, com a raiz na origem
	await _confere_fundo_do_menu_f853(CENA_LOJA, QUADRO_NOVO, "C440 Loja 480x270")
	await _confere_fundo_do_menu_f853(CENA_LOJA, QUADRO_BASE, "C440 Loja 320x180")


func test_C441_luta_concluida_fundo_cobre_o_quadro_com_a_raiz_deslocada() -> void:
	Global.set_dados_luta(Global.resultado.GANHOU, 0.0)
	# f854 T6: a LutaConcluida saiu dos legados deslocados (quadro_novo ligado): o contrato "Fundo cobre o quadro" segue, com a raiz na origem
	await _confere_fundo_do_menu_f853(CENA_RESULTADO, QUADRO_NOVO, "C441 LutaConcluida 480x270")
	await _confere_fundo_do_menu_f853(CENA_RESULTADO, QUADRO_BASE, "C441 LutaConcluida 320x180")


func _quadro_novo_ligado_na_cena(caminho: String) -> Variant:
	var estado: SceneState = (load(caminho) as PackedScene).get_state()
	for i: int in estado.get_node_count():
		if str(estado.get_node_path(i)) != "./Fundo":
			continue
		for p: int in estado.get_node_property_count(i):
			if estado.get_node_property_name(i, p) == &"quadro_novo":
				return estado.get_node_property_value(i, p)
	return null


# C2292 (f854 T9): Loja, Rei e LutaConcluida nao sao legado: a cena liga `quadro_novo` no Fundo (le o .tscn, sem instanciar).
func test_C2292_loja_rei_e_luta_concluida_nao_sao_legado_deslocado() -> void:
	for caminho: String in [CENA_LOJA, CENA_REI, CENA_RESULTADO]:
		assert_eq(_quadro_novo_ligado_na_cena(caminho), true, "C2292: %s liga FundoLegado.quadro_novo (sem deslocamento 80,45)" % caminho)


func test_C441_rei_dos_galos_fundo_cobre_o_quadro_com_a_raiz_deslocada() -> void:
	Global.set_tipo_luta_iniciado(Global.tipo_luta.REI_DOS_GALOS)
	Global.proximo_campeao()
	# f854 T7: o ReiDosGalos saiu dos legados deslocados (quadro_novo ligado): o contrato "Fundo cobre o quadro" segue, com a raiz na origem
	await _confere_fundo_do_menu_f853(CENA_REI, QUADRO_NOVO, "C441 ReiDosGalos 480x270")
	await _confere_fundo_do_menu_f853(CENA_REI, QUADRO_BASE, "C441 ReiDosGalos 320x180")


func test_opcoes_fundo_cobre_o_quadro_com_a_raiz_na_origem_do_quadro_novo() -> void:
	for quadro: Vector2i in [QUADRO_NOVO, QUADRO_BASE]:
		_quadro(quadro)
		var cena: Control = await _menu(CENA_OPCOES)
		var fundo: Control = cena.get_node("Fundo") as Control
		var rotulo: String = "Opcoes %s" % quadro
		assert_eq(cena.position, Quadro.retangulo_seguro().position, "%s: raiz na origem do retangulo seguro" % rotulo)
		assert_eq(fundo.get_global_rect(), Quadro.area_visivel(), "%s: Fundo cobre a area visivel inteira" % rotulo)


func test_C2228_opcoes_e_quadro_novo_sem_deslocamento_nem_placa_legada_e_caminhos_preservados() -> void:
	_quadro(QUADRO_NOVO)
	var cena: Control = await _menu(CENA_OPCOES)
	assert_true((cena.get_node("Fundo") as FundoLegado).quadro_novo, "C2228: opcao quadro_novo ligada na cena")
	assert_ne(cena.position, Vector2(80, 45), "C2228: sem o deslocamento legado 80,45")
	for caminho: String in ["Placa", "Titulo", "Modo", "Canhoto", "Voltar"]:
		assert_not_null(cena.get_node_or_null(caminho), "C2228: no %s preservado" % caminho)
	assert_ne((cena.get_node("Placa") as Control).position, Vector2(24, 8), "C2228: Placa nao esta mais em 24,8")
	assert_eq((cena.get_node("Placa") as Control).position, Vector2(48, 52), "C2228: Placa na posicao da tela refeita (48,52)")
	assert_eq((cena.get_node("Titulo") as Label).text, "Opções", "C2228: literal do titulo")
	# O rotulo "Stick" e um Label proprio (RotuloModo); o Modo so mostra o valor (Fixo/Flutuante).
	assert_eq((cena.get_node("RotuloModo") as Label).text, "Stick", "C2228: rotulo Stick separado do valor")
	assert_true((cena.get_node("Modo") as Button).text in ["Fixo", "Flutuante"], "C2228: o Modo mostra so o valor do stick")


func test_C443_ringue_fundo_cobre_o_quadro_na_tela() -> void:
	for quadro: Vector2i in [QUADRO_NOVO, QUADRO_BASE]:
		_quadro(quadro)
		var ringue: Ringue = _ringue()
		await wait_process_frames(2)
		var fundo: ColorRect = ringue.get_node("Fundo") as ColorRect
		assert_eq(fundo.size, Vector2(quadro), "C443 Fundo do Ringue com o tamanho do quadro %s (SafeAreaFonte)" % quadro)
		var na_tela: Rect2 = fundo.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, fundo.size)
		assert_eq(na_tela, Rect2(Vector2.ZERO, Vector2(quadro)), "C443 Fundo do Ringue cobre Rect2(0,0,quadro) na tela %s" % quadro)
		ringue.timer_terminou.stop()
		ringue.queue_free()
		await get_tree().process_frame


func test_C444_filho_mantem_a_posicao_local_e_acompanha_o_deslocamento() -> void:
	# cena, caminho do filho, posicao local de antes (320x180)
	var casos: Array = [
		# f852 T7 (C2226): o MenuIniciar saiu desta lista (recomposto no quadro 480x270; ver C438 e C2215)
		# f853 T3: Aviario e Selecao saíram desta lista (quadro novo; ver test_c2266)
		# f854 T5: a Loja saiu desta lista (quadro novo; ver C440 e C2283)
		# f854 T6: a LutaConcluida saiu desta lista (quadro novo; ver C441 e test_luta_concluida_f770)
		# f854 T7: o ReiDosGalos saiu do deslocamento legado (quadro novo, raiz na origem do retangulo seguro): o Voltar fica na
		# caixa da yaml aprovada (24,220; f857 T8 corr. 2: desceu 6 px so no Rei, respiro da placa) e o global e o local + a
		# origem do retangulo seguro, nunca mais + (80,45)
		[CENA_REI, "Voltar", Vector2(24, 220)],
		# f852 T6 (C2228): Opcoes saiu desta lista (quadro novo; ver test_C2228)
	]
	Global.set_dados_luta(Global.resultado.GANHOU, 0.0)
	Global.set_tipo_luta_iniciado(Global.tipo_luta.REI_DOS_GALOS)
	Global.proximo_campeao()
	for quadro: Vector2i in [QUADRO_NOVO, QUADRO_BASE]:
		_quadro(quadro)
		for caso: Array in casos:
			var cena: Control = await _menu(caso[0] as String)
			var filho: Control = cena.get_node(caso[1] as String) as Control
			var rotulo: String = "C444 %s/%s %s" % [caso[0], caso[1], quadro]
			assert_eq(filho.position, caso[2] as Vector2, "%s: posicao local intacta" % rotulo)
			assert_eq(filho.get_global_rect().position, (caso[2] as Vector2) + Quadro.retangulo_seguro().position, "%s: global = local + origem do retangulo seguro (sem o deslocamento legado)" % rotulo)
			if quadro != QUADRO_BASE:
				assert_ne(filho.get_global_rect().position, (caso[2] as Vector2) + _esperado(quadro), "%s: nao e mais o deslocamento legado (80,45)" % rotulo)
			cena.queue_free()
			await get_tree().process_frame


func test_C479_ringue_centralizado_pela_camera_sem_mover_a_raiz_nem_os_galos() -> void:
	for quadro: Vector2i in [QUADRO_NOVO, QUADRO_BASE]:
		_quadro(quadro)
		var ringue: Ringue = _ringue()
		# Posicoes iniciais: lidas antes de qualquer quadro (a IA do Inimigo anda a partir do 1o tick de fisica)
		assert_eq(ringue.position, Vector2.ZERO, "C479 a raiz do Ringue fica em (0,0) %s" % quadro)
		# f855 T5: a luta e desenhada no quadro 480x270 (a cena nao se recentraliza): Jogador/Inimigo = legado + (80, 45)
		assert_eq(ringue.jogador.global_position, Vector2(184, 133), "C479 Jogador na posicao da cena nova %s" % quadro)
		assert_eq(ringue.inimigo.global_position, Vector2(296, 133), "C479 Inimigo na posicao da cena nova %s" % quadro)
		await wait_process_frames(2)
		assert_eq(ringue.get_canvas_transform() * Vector2.ZERO, Vector2.ZERO, "C479 a camera nao desloca o mundo da luta (sem desvio) %s" % quadro)
		ringue.timer_terminou.stop()
		ringue.queue_free()
		await get_tree().process_frame


func test_C480_controles_de_toque_ficam_na_camada_fora_da_camera_do_ringue() -> void:
	_quadro(QUADRO_NOVO)
	var ringue: Ringue = _ringue()
	await wait_process_frames(2)
	var camada: CanvasLayer = ringue.controles.get_parent() as CanvasLayer
	assert_not_null(camada, "C480 ControlesToque fica sob uma CanvasLayer")
	assert_lt(camada.layer, Ringue.PAUSA_CAMADA, "C480 a camada de toque fica abaixo da camada da pausa")
	var stick: Control = ringue.controles.stick
	assert_eq(stick.get_global_transform_with_canvas().origin, stick.position, "C480 a camera nao desloca o Stick")
	assert_eq(
		ringue.hud_luta.placa_jogador.get_global_transform_with_canvas().origin,
		ringue.hud_luta.placa_jogador.position,
		"C480 o HUD do mundo tambem nao e deslocado: a camera da luta nao tem desvio e a posicao da cena ja inclui (80,45)"
	)
	ringue.timer_terminou.stop()


# f852 T5a: `FundoLegado.quadro_novo` ligado = raiz na origem do retangulo seguro e `Fundo` cobrindo a area visivel;
# desligado (padrao) = deslocamento legado (80,45) no quadro 480x270.
func _menu_com_opcao(caminho: String, ligada: bool) -> Control:
	var no: Control = (load(caminho) as PackedScene).instantiate() as Control
	var fundo: FundoLegado = no.get_node("Fundo") as FundoLegado
	fundo.quadro_novo = ligada
	add_child_autofree(no)
	await wait_seconds(0.4)
	return no


func test_C2215_opcao_ligada_raiz_sem_deslocamento_e_fundo_cobre_area_visivel() -> void:
	_quadro(QUADRO_NOVO)
	var cena: Control = await _menu_com_opcao(CENA_MENU, true)
	var fundo: FundoLegado = cena.get_node("Fundo") as FundoLegado
	assert_eq(
		cena.position,
		Quadro.retangulo_seguro().position,
		"C2215 opcao ligada: raiz em Quadro.retangulo_seguro().position (sem o deslocamento legado)"
	)
	assert_eq(
		fundo.get_global_rect(),
		Quadro.area_visivel(),
		"C2215 opcao ligada: Fundo cobre a area visivel inteira"
	)


func test_C2216_opcao_desligada_mantem_raiz_em_80_45_no_quadro_novo() -> void:
	_quadro(QUADRO_NOVO)
	# o padrao do script e desligado (as outras cenas legadas dependem dele); o MenuIniciar liga a opcao na cena, entao aqui
	# ela e desligada de volta para provar o caminho legado
	var padrao: FundoLegado = FundoLegado.new()
	autofree(padrao)
	assert_false(padrao.quadro_novo, "C2216 o padrao de quadro_novo no script e desligado")
	var cena: Control = await _menu_com_opcao(CENA_MENU, false)
	assert_eq(cena.position, Vector2(80, 45), "C2216 opcao desligada: raiz em (80,45) no quadro 480x270, como hoje")
