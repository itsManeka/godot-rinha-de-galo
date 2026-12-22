extends GutTest

# Aparencia dos controles de toque (f681 T4, ADR 0008): formas planas geradas em runtime, translucidas por `modulate`
# (nunca pela textura); opacidade 0 deixa invisivel e o toque segue funcionando; os retangulos da T1 nao mudam.

const CENA: PackedScene = preload("res://toque/ControlesToque.tscn")
const Peca = ControlesToqueAparencia.Peca
const QUADROS: int = 3
const PUXAO: float = 8.0
const ACOES_JOGO: Array[String] = ["ui_left", "ui_right", "ui_up", "ui_down", "ataque", "esquiva"]
const PRIVADAS: Array[String] = [
	"toque_esquerda", "toque_direita", "toque_cima", "toque_baixo", "toque_ataque", "toque_esquiva"
]

var _cena: ControlesToque = null
var _sub: SubViewport = null


func before_each() -> void:
	ControlesToque.esquecer_toque_real()
	_cena = CENA.instantiate() as ControlesToque
	_cena.fonte_flag_debug = func() -> bool: return true
	_cena.fonte_dispositivo_toque = func() -> bool: return false
	add_child_autofree(_cena)


func after_each() -> void:
	ControlesToque.esquecer_toque_real()
	for acao: String in ACOES_JOGO:
		Input.action_release(acao)
	for acao: String in PRIVADAS:
		Input.action_release(acao)


func _monta_no_viewport() -> void:
	_cena.queue_free()
	await get_tree().process_frame
	_sub = SubViewport.new()
	_sub.size = Vector2i(320, 180)
	add_child_autofree(_sub)
	_cena = CENA.instantiate() as ControlesToque
	_cena.fonte_flag_debug = func() -> bool: return true
	_cena.fonte_dispositivo_toque = func() -> bool: return false
	_cena.opacidade = 0.0
	_sub.add_child(_cena)


func _toque(indice: int, pos: Vector2, apertado: bool) -> void:
	var ev: InputEventScreenTouch = InputEventScreenTouch.new()
	ev.index = indice
	ev.position = pos
	ev.pressed = apertado
	_sub.push_input(ev, true)


func _arrasto(indice: int, pos: Vector2, rel: Vector2) -> void:
	var ev: InputEventScreenDrag = InputEventScreenDrag.new()
	ev.index = indice
	ev.position = pos
	ev.relative = rel
	_sub.push_input(ev, true)


func _textura_do_tema(estilo: String) -> Texture2D:
	var caixa: StyleBoxTexture = _cena.stick.get_theme_stylebox(estilo) as StyleBoxTexture
	assert_not_null(caixa, "%s do stick e um StyleBoxTexture (forma gerada em runtime)" % estilo)
	return caixa.texture


func _textura_do_painel(painel: Panel) -> Texture2D:
	var caixa: StyleBoxTexture = painel.get_theme_stylebox("panel") as StyleBoxTexture
	assert_not_null(caixa, "%s usa StyleBoxTexture" % painel.name)
	return caixa.texture


func _confere_textura(textura: Texture2D, estado: String) -> void:
	assert_not_null(textura, "%s tem textura" % estado)
	assert_gt(textura.get_width(), 0, "%s: largura > 0" % estado)
	assert_gt(textura.get_height(), 0, "%s: altura > 0" % estado)
	var imagem: Image = textura.get_image()
	assert_not_null(imagem, "%s: a textura entrega a imagem" % estado)
	assert_false(imagem.is_invisible(), "%s: nao e uniformemente transparente" % estado)


func test_C246_cada_estado_do_no_tem_textura_nao_vazia() -> void:
	_confere_textura(_textura_do_tema("normal_joystick"), "base do stick normal")
	_confere_textura(_textura_do_tema("pressed_joystick"), "base do stick pressed")
	_confere_textura(_textura_do_tema("normal_tip"), "ponta do stick normal")
	_confere_textura(_textura_do_tema("pressed_tip"), "ponta do stick pressed")
	_confere_textura(_textura_do_painel(_cena.fundo_ataque), "ataque normal")
	_cena.botao_ataque.pressed.emit()
	_confere_textura(_textura_do_painel(_cena.fundo_ataque), "ataque pressed")
	_cena.botao_ataque.released.emit()
	_confere_textura(_textura_do_painel(_cena.fundo_esquiva), "esquiva normal")
	_cena.botao_esquiva.pressed.emit()
	assert_eq(
		_textura_do_painel(_cena.fundo_esquiva), ControlesToqueAparencia.textura(Peca.ESQUIVA_PRESSIONADA), "apertada: textura pressed"
	)
	_cena.botao_esquiva.released.emit()
	assert_eq(
		_textura_do_painel(_cena.fundo_esquiva), ControlesToqueAparencia.textura(Peca.ESQUIVA_NORMAL), "solta: textura normal"
	)


func test_ready_dos_controles_gera_todas_as_pecas_antes_do_primeiro_aperto() -> void:
	ControlesToqueAparencia.esquecer_cache()
	for peca: int in Peca.values():
		assert_false(ControlesToqueAparencia.pronta(peca), "cache vazio: %s ainda nao gerada" % Peca.keys()[peca])
	var nova: ControlesToque = CENA.instantiate() as ControlesToque
	nova.fonte_flag_debug = func() -> bool: return true
	nova.fonte_dispositivo_toque = func() -> bool: return false
	add_child_autofree(nova)
	for peca: int in Peca.values():
		assert_true(ControlesToqueAparencia.pronta(peca), "_ready gerou %s sem nenhum aperto" % Peca.keys()[peca])
	ControlesToqueAparencia.pre_aquecer()
	assert_true(ControlesToqueAparencia.pronta(Peca.ATAQUE_PRESSIONADO), "pre_aquecer e idempotente")
	ControlesToqueAparencia.esquecer_cache()


func test_ataque_apertado_troca_a_textura_e_soltar_volta_a_normal() -> void:
	var normal: Texture2D = _textura_do_painel(_cena.fundo_ataque)
	assert_eq(normal, ControlesToqueAparencia.textura(Peca.ATAQUE_NORMAL), "em repouso: textura normal")
	_cena.botao_ataque.pressed.emit()
	assert_eq(_textura_do_painel(_cena.fundo_ataque), ControlesToqueAparencia.textura(Peca.ATAQUE_PRESSIONADO), "apertado: textura pressed")
	_cena.soltar_tudo()
	assert_eq(_textura_do_painel(_cena.fundo_ataque), ControlesToqueAparencia.textura(Peca.ATAQUE_NORMAL), "soltar_tudo volta a normal")


func test_pressed_difere_do_normal_nos_tres_pares_e_a_textura_e_guardada() -> void:
	var pares: Array = [
		[Peca.BASE_NORMAL, Peca.BASE_PRESSIONADA, "base"],
		[Peca.PONTA_NORMAL, Peca.PONTA_PRESSIONADA, "ponta"],
		[Peca.ATAQUE_NORMAL, Peca.ATAQUE_PRESSIONADO, "ataque"],
		[Peca.ESQUIVA_NORMAL, Peca.ESQUIVA_PRESSIONADA, "esquiva"],
	]
	for par: Array in pares:
		var normal: Texture2D = ControlesToqueAparencia.textura(par[0])
		var apertada: Texture2D = ControlesToqueAparencia.textura(par[1])
		assert_ne(normal.get_image().get_data(), apertada.get_image().get_data(), "pixels de %s mudam no pressed" % par[2])
	assert_same(
		ControlesToqueAparencia.textura(Peca.ESQUIVA_NORMAL), ControlesToqueAparencia.textura(Peca.ESQUIVA_NORMAL), "gerada uma vez"
	)


func test_a_textura_e_opaca_o_que_deixa_translucido_e_o_modulate() -> void:
	var imagem: Image = ControlesToqueAparencia.textura(Peca.PONTA_PRESSIONADA).get_image()
	assert_eq(imagem.get_pixel(imagem.get_width() / 2, imagem.get_height() / 2).a, 1.0, "centro da ponta pressed: alfa total na textura")
	assert_gt(ControlesToqueAparencia.OPACIDADE_PADRAO, 0.0, "opacidade padrao acima de 0")
	assert_lt(ControlesToqueAparencia.OPACIDADE_PADRAO, 1.0, "opacidade padrao abaixo de 1")
	assert_eq(_cena.opacidade, ControlesToqueAparencia.OPACIDADE_PADRAO, "a cena nasce com a opacidade padrao")
	assert_almost_eq(_cena.stick.modulate.a, ControlesToqueAparencia.OPACIDADE_PADRAO, 0.0001, "stick: modulate.a = opacidade")
	for no: CanvasItem in [_cena.botao_ataque, _cena.fundo_ataque, _cena.botao_esquiva, _cena.fundo_esquiva]:
		assert_almost_eq(no.modulate.a, ControlesToqueAparencia.ALFA_BOTOES_PADRAO, 0.0001, "%s: botao quase opaco" % no.name)
	_cena.opacidade = 0.8
	assert_almost_eq(_cena.stick.modulate.a, 0.8, 0.0001, "mudar a opacidade em uso reaplica o modulate")
	_cena.opacidade = 3.0
	assert_eq(_cena.opacidade, 1.0, "opacidade acima de 1 satura")
	_cena.opacidade = -1.0
	assert_eq(_cena.opacidade, 0.0, "opacidade abaixo de 0 satura em 0")


func test_opacidade_zero_deixa_invisivel_mas_o_toque_continua_funcionando() -> void:
	await _monta_no_viewport()
	assert_eq(_cena.stick.modulate.a, 0.0, "stick invisivel")
	assert_eq(_cena.fundo_ataque.modulate.a, 0.0, "ataque invisivel")
	assert_true(_cena.visible, "o no segue visible: invisibilidade e so o modulate")
	assert_not_null(_textura_do_painel(_cena.fundo_ataque), "a textura nao foi apagada")
	var pecas: Dictionary = _cena.rects()
	var r_stick: Rect2 = pecas["stick"]
	var r_ataque: Rect2 = pecas["ataque"]
	var cs: Vector2 = r_stick.get_center()
	_toque(0, cs, true)
	_arrasto(0, cs + Vector2(PUXAO, 0), Vector2(PUXAO, 0))
	_toque(1, r_ataque.get_center(), true)
	await wait_physics_frames(QUADROS)
	assert_true(Input.is_action_pressed("ui_right"), "opacidade 0: o stick ainda move")
	assert_true(Input.is_action_pressed("ataque"), "opacidade 0: o ataque ainda responde ao toque")
	_toque(0, cs + Vector2(PUXAO, 0), false)
	_toque(1, r_ataque.get_center(), false)
	await wait_physics_frames(QUADROS)


func test_tamanho_da_textura_nao_altera_os_retangulos_da_t1() -> void:
	var esperado: Dictionary = ControlesToqueConfig.layout_dp(SafeArea.zerados(), false, _cena._metrica)
	assert_eq(_cena.rects(), esperado, "rects = layout da config, qualquer que seja o tamanho da textura")
	var ataque: Rect2 = esperado["ataque"]
	var lado: float = ControlesToqueConfig.ataque_px(_cena._metrica)
	assert_eq(ataque.size, Vector2(lado, lado), "ataque no tamanho em dp (64 dp)")
	var forma: RectangleShape2D = _cena.botao_ataque.shape as RectangleShape2D
	assert_eq(forma.size, Vector2(lado, lado), "forma tocavel do ataque acompanha o rect do ataque")
	assert_eq(_cena.botao_ataque.scale, Vector2.ONE, "o botao nao e escalado para casar com a textura")
	assert_eq(_cena.botao_ataque.texture_normal, null, "a textura vive no Panel, nao no TouchScreenButton")
	var caixa: StyleBoxTexture = _cena.stick.get_theme_stylebox("normal_joystick") as StyleBoxTexture
	assert_eq(caixa.texture_margin_left, 0.0, "sem margens de 9-patch: a imagem estica ao retangulo do no")
	assert_eq(_cena.stick.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST, "controles com o filtro escolhido (NEAREST)")


func test_C2374_filtro_dos_controles_e_o_escolhido_na_comparacao_a_60_px() -> void:
	assert_eq(ControlesToqueAparencia.FILTRO, CanvasItem.TEXTURE_FILTER_NEAREST, "constante = NEAREST (arte pixel)")
	assert_eq(_cena.stick.texture_filter, ControlesToqueAparencia.FILTRO, "stick usa o filtro escolhido")
	assert_eq(_cena.fundo_ataque.texture_filter, ControlesToqueAparencia.FILTRO, "ataque usa o filtro escolhido")
	assert_eq(_cena.fundo_esquiva.texture_filter, ControlesToqueAparencia.FILTRO, "esquiva usa o filtro escolhido")
