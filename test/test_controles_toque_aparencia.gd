extends GutTest

# Aparencia 3D dos controles de toque (f681 T4, ADR 0008): cada estado do no tem textura renderizada do modelo, e o
# tamanho da textura nao mexe nos retangulos/hitboxes da T1 (alvo de 24 px logicos).

const CENA: PackedScene = preload("res://toque/ControlesToque.tscn")

var _cena: ControlesToque = null


func before_each() -> void:
	ControlesToque.esquecer_toque_real()
	_cena = CENA.instantiate() as ControlesToque
	_cena.fonte_flag_debug = func() -> bool: return true
	_cena.fonte_dispositivo_toque = func() -> bool: return false
	add_child_autofree(_cena)


func after_each() -> void:
	ControlesToque.esquecer_toque_real()


func _textura_do_tema(estilo: String) -> Texture2D:
	var caixa: StyleBoxTexture = _cena.stick.get_theme_stylebox(estilo) as StyleBoxTexture
	assert_not_null(caixa, "%s do stick e um StyleBoxTexture (arte renderizada do modelo)" % estilo)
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
	_confere_textura(_textura_do_painel(_cena.slot_e3), "slot do E3")


func test_ataque_apertado_troca_a_textura_e_soltar_volta_a_normal() -> void:
	var normal: Texture2D = _textura_do_painel(_cena.fundo_ataque)
	assert_eq(normal, ControlesToqueAparencia.ATAQUE_NORMAL, "em repouso: textura normal")
	_cena.botao_ataque.pressed.emit()
	assert_eq(_textura_do_painel(_cena.fundo_ataque), ControlesToqueAparencia.ATAQUE_PRESSIONADO, "apertado: textura pressed")
	_cena.soltar_tudo()
	assert_eq(_textura_do_painel(_cena.fundo_ataque), ControlesToqueAparencia.ATAQUE_NORMAL, "soltar_tudo volta a normal")


func test_pressed_difere_do_normal_nos_quatro_pares() -> void:
	assert_ne(ControlesToqueAparencia.BASE_NORMAL, ControlesToqueAparencia.BASE_PRESSIONADA, "base")
	assert_ne(ControlesToqueAparencia.PONTA_NORMAL, ControlesToqueAparencia.PONTA_PRESSIONADA, "ponta")
	assert_ne(ControlesToqueAparencia.ATAQUE_NORMAL, ControlesToqueAparencia.ATAQUE_PRESSIONADO, "ataque")
	assert_ne(ControlesToqueAparencia.BASE_NORMAL.get_image().get_data(), ControlesToqueAparencia.BASE_PRESSIONADA.get_image().get_data(), "pixels da base mudam")


func test_tamanho_da_textura_nao_altera_os_retangulos_da_t1() -> void:
	var esperado: Dictionary = ControlesToqueConfig.layout(SafeArea.zerados())
	assert_eq(_cena.rects(), esperado, "rects = layout da config, qualquer que seja o tamanho do PNG")
	var ataque: Rect2 = esperado["ataque"]
	assert_eq(ataque.size, Vector2(ControlesToqueConfig.ALVO, ControlesToqueConfig.ALVO), "ataque 24x24 logicos")
	var forma: RectangleShape2D = _cena.botao_ataque.shape as RectangleShape2D
	assert_eq(forma.size, Vector2(ControlesToqueConfig.ALVO, ControlesToqueConfig.ALVO), "forma tocavel do ataque continua 24x24")
	assert_eq(_cena.botao_ataque.scale, Vector2.ONE, "o botao nao e escalado para casar com a textura")
	assert_eq(_cena.botao_ataque.texture_normal, null, "a textura vive no Panel, nao no TouchScreenButton")
	var caixa: StyleBoxTexture = _cena.stick.get_theme_stylebox("normal_joystick") as StyleBoxTexture
	assert_eq(caixa.texture_margin_left, 0.0, "sem margens de 9-patch: a imagem estica ao retangulo do no")
	assert_eq(_cena.stick.texture_filter, CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS, "UI com filtro linear e mipmaps (sem pixel art)")
