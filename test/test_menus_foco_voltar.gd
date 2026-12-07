extends GutTest

# f684 T2: Voltar no canto inferior esquerdo da area segura (D5/D7), Voltar do Rei dos Galos (D1), alvo dos cheats da
# Loja (D2) e foco/teclado inalterados (D6). Le `position`/`size` dos nos, nao de captura.

const CENA_MENU := "res://menus/MenuIniciar.tscn"
const CENA_SELECAO := "res://menus/SelecionarGalo.tscn"
const CENA_AVIARIO := "res://menus/Aviario.tscn"
const CENA_LOJA := "res://menus/Loja.tscn"
const CENA_REI := "res://menus/ReiDosGalos.tscn"
const CENA_RESULTADO := "res://menus/LutaConcluida.tscn"

const AREA_X_MIN: float = 24.0
const AREA_Y_MAX: float = 168.0

var _tipo_luta: Variant = null
var _campeao: int = -1
var _galo_inimigo: Galo = null
var _galo_selecionado: Galo = null
var _dinheiro: float = 0.0


func before_each() -> void:
	_tipo_luta = Global.tipo_luta_iniciado
	_campeao = Global.campeao
	_galo_inimigo = Global.galo_inimigo
	_galo_selecionado = Global.galo_selecionado
	_dinheiro = Dados.dinheiro
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)
	Global.reseta_campeao()


func after_each() -> void:
	var tecla: InputEventKey = InputEventKey.new()
	tecla.keycode = KEY_ENTER
	tecla.physical_keycode = KEY_ENTER
	tecla.pressed = false
	Input.parse_input_event(tecla)
	Input.flush_buffered_events()
	Global.tipo_luta_iniciado = _tipo_luta
	Global.campeao = _campeao
	Global.galo_inimigo = _galo_inimigo
	Global.galo_selecionado = _galo_selecionado
	Dados.dinheiro = _dinheiro


func _cena(caminho: String) -> Control:
	var cena: PackedScene = load(caminho) as PackedScene
	assert_not_null(cena, "%s carrega" % caminho)
	var no: Control = cena.instantiate() as Control
	add_child_autofree(no)
	await get_tree().process_frame
	return no


func _confere_voltar_inferior_esquerdo(caminho: String) -> void:
	var cena: Control = await _cena(caminho)
	var voltar: Control = cena.get_node_or_null("Voltar") as Control
	assert_not_null(voltar, "%s tem Voltar" % caminho)
	if voltar == null:
		return
	var centro: Vector2 = voltar.position + voltar.size / 2.0
	assert_gte(voltar.position.x, AREA_X_MIN, "%s: Voltar.position.x >= 24 (area segura)" % caminho)
	assert_lte(voltar.position.y + voltar.size.y, AREA_Y_MAX, "%s: Voltar termina em y <= 168" % caminho)
	assert_lt(centro.x, ControlesToqueConfig.LOGICO.x / 2.0, "%s: centro do Voltar na metade esquerda" % caminho)
	assert_gt(centro.y, ControlesToqueConfig.LOGICO.y / 2.0, "%s: centro do Voltar na metade inferior" % caminho)


func test_C300_voltar_fica_no_canto_inferior_esquerdo_nas_cenas_com_voltar() -> void:
	await _confere_voltar_inferior_esquerdo(CENA_SELECAO)
	await _confere_voltar_inferior_esquerdo(CENA_AVIARIO)
	await _confere_voltar_inferior_esquerdo(CENA_LOJA)
	Global.set_tipo_luta_iniciado(Global.tipo_luta.REI_DOS_GALOS)
	Global.proximo_campeao()
	await _confere_voltar_inferior_esquerdo(CENA_REI)


func test_C300_acao_primaria_fica_a_direita_do_voltar() -> void:
	var selecao: Control = await _cena(CENA_SELECAO)
	assert_gt(
		(selecao.get_node("Batalhar") as Control).position.x,
		(selecao.get_node("Voltar") as Control).position.x,
		"Batalhar (primaria) a direita do Voltar"
	)
	Global.set_tipo_luta_iniciado(Global.tipo_luta.REI_DOS_GALOS)
	Global.proximo_campeao()
	var rei: Control = await _cena(CENA_REI)
	assert_gt(
		(rei.get_node("Lutar") as Control).position.x,
		(rei.get_node("Voltar") as Control).position.x,
		"Lutar (primaria) a direita do Voltar"
	)


func test_C301_rei_dos_galos_ganha_voltar_que_leva_ao_menu() -> void:
	Global.set_tipo_luta_iniciado(Global.tipo_luta.REI_DOS_GALOS)
	Global.proximo_campeao()
	var rei: Control = await _cena(CENA_REI)
	var voltar: Button = rei.get_node_or_null("Voltar") as Button
	assert_not_null(voltar, "C301: ReiDosGalos tem Voltar")
	assert_eq(rei.call("destino_voltar"), CENA_MENU, "C301: o destino do Voltar e MenuIniciar")
	var ligado: bool = false
	for conexao: Dictionary in voltar.button_down.get_connections():
		if (conexao["callable"] as Callable).get_object() == rei and (conexao["callable"] as Callable).get_method() == &"_on_Voltar_button_down":
			ligado = true
	assert_true(ligado, "C301: button_down do Voltar ligado ao handler que troca para o destino")


func test_voltar_do_rei_no_button_down_troca_para_o_menu_iniciar() -> void:
	Global.set_tipo_luta_iniciado(Global.tipo_luta.REI_DOS_GALOS)
	Global.proximo_campeao()
	var rei: Control = await _cena(CENA_REI)
	var voltar: Button = rei.get_node("Voltar") as Button
	voltar.button_down.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	var atual: Node = get_tree().current_scene
	assert_not_null(atual, "Voltar do Rei: button_down trocou a cena")
	if atual != null:
		assert_eq(atual.scene_file_path, CENA_MENU, "Voltar do Rei: button_down leva a MenuIniciar")
		atual.queue_free()
		get_tree().current_scene = null


func test_C301_luta_concluida_so_tem_inicio_sem_voltar() -> void:
	Global.set_dados_luta(Global.resultado.GANHOU, 100.0)
	var concluida: Control = await _cena(CENA_RESULTADO)
	assert_null(concluida.get_node_or_null("Voltar"), "C301: LutaConcluida nao tem Voltar")
	assert_not_null(concluida.get_node_or_null("VoltarMenu") as Button, "C301: LutaConcluida tem o botao Inicio")
	assert_eq((concluida.get_node("VoltarMenu") as Button).text, "Início", "C301: o botao de saida e Inicio")


func test_C302_teclado_inalterado_no_menu_iniciar() -> void:
	var menu: Control = await _cena(CENA_MENU)
	var botoes: Array[BaseButton] = []
	for nome_botao: String in ["Aviario", "Comprar", "Rinha", "Mestre"]:
		botoes.append(menu.get_node("GridContainer/%s" % nome_botao) as BaseButton)
	botoes.append(menu.get_node("Sobre") as BaseButton)
	for botao: BaseButton in botoes:
		assert_ne(botao.focus_mode, Control.FOCUS_NONE, "C302: %s continua recebendo foco do teclado" % botao.name)
	var sobre: Button = menu.get_node("Sobre") as Button
	sobre.grab_focus()
	assert_true(sobre.has_focus(), "C302: Sobre aceita foco")
	assert_false((menu.get_node("Infos") as Control).visible, "C302: Infos fechado antes do ui_accept")
	var tecla: InputEventKey = InputEventKey.new()
	tecla.keycode = KEY_ENTER
	tecla.physical_keycode = KEY_ENTER
	tecla.pressed = true
	Input.parse_input_event(tecla)
	Input.flush_buffered_events()
	assert_true((menu.get_node("Infos") as Control).visible, "C302: ui_accept (Enter) aciona o botao com foco")


func test_C302_texture_buttons_do_menu_tem_foco_e_pressionado_desenhados() -> void:
	var menu: Control = await _cena(CENA_MENU)
	for botao: TextureButton in menu.call("botoes_modo"):
		assert_not_null(botao.texture_normal, "%s: normal" % botao.name)
		assert_not_null(botao.texture_focused, "%s: foco desenhado (D6)" % botao.name)
		assert_not_null(botao.texture_pressed, "%s: pressionado desenhado (D6)" % botao.name)
		botao.grab_focus()
		assert_ne(botao.self_modulate, Color.WHITE, "%s: foco muda o brilho" % botao.name)
		botao.release_focus()
		assert_eq(botao.self_modulate, Color.WHITE, "%s: sem foco volta ao normal" % botao.name)


func test_C303_cheats_da_loja_tem_alvo_minimo() -> void:
	var loja: Control = await _cena(CENA_LOJA)
	for nome_no: String in ["CheatCodes", "Cheat"]:
		var no: Control = loja.get_node_or_null(nome_no) as Control
		assert_not_null(no, "C303: %s existe em build debug" % nome_no)
		if no == null:
			continue
		assert_gte(no.size.x, ControlesToqueConfig.ALVO, "C303: %s largura >= ALVO" % nome_no)
		assert_gte(no.size.y, ControlesToqueConfig.ALVO, "C303: %s altura >= ALVO" % nome_no)
		assert_gte(no.position.x, AREA_X_MIN, "C303: %s dentro da area segura (x)" % nome_no)
		assert_lte(no.position.x + no.size.x, ControlesToqueConfig.LOGICO.x - AREA_X_MIN, "C303: %s dentro da area segura (x max)" % nome_no)
		assert_lte(no.position.y + no.size.y, AREA_Y_MAX, "C303: %s dentro da area segura (y)" % nome_no)
