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
# f853 T3: Selecao e Aviario estao no quadro 480x270 inteiro (sem a area segura legada de y 168).
const QUADRO_Y_MAX: float = 270.0
# f854 T5: a Loja tambem (Voltar e cheats ate y 258 no quadro de 270)
const CENAS_QUADRO_NOVO: Array[String] = ["res://menus/SelecionarGalo.tscn", "res://menus/Aviario.tscn", "res://menus/Loja.tscn", "res://menus/ReiDosGalos.tscn"]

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


func _cena(caminho: String, parametro_cheats: Variant = null) -> Control:
	var cena: PackedScene = load(caminho) as PackedScene
	assert_not_null(cena, "%s carrega" % caminho)
	var no: Control = cena.instantiate() as Control
	if parametro_cheats != null:
		no.set("parametro_cheats", parametro_cheats)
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
	var y_max: float = QUADRO_Y_MAX if CENAS_QUADRO_NOVO.has(caminho) else AREA_Y_MAX
	assert_lte(voltar.position.y + voltar.size.y, y_max, "%s: Voltar termina em y <= %s" % [caminho, y_max])
	assert_lt(centro.x, ControlesToqueConfig.logico().x / 2.0, "%s: centro do Voltar na metade esquerda" % caminho)
	assert_gt(centro.y, ControlesToqueConfig.logico().y / 2.0, "%s: centro do Voltar na metade inferior" % caminho)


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
	assert_eq((concluida.get_node("VoltarMenu") as Button).text, "Continuar", "C301: o botao de saida e Continuar")


func test_C302_teclado_inalterado_no_menu_iniciar() -> void:
	var menu: Control = await _cena(CENA_MENU)
	var botoes: Array[BaseButton] = []
	for nome_botao: String in ["Aviario", "Comprar", "Rinha", "Mestre"]:
		botoes.append(menu.get_node("GridContainer/%s" % nome_botao) as BaseButton)
	botoes.append(menu.get_node("Opcoes") as BaseButton)
	for botao: BaseButton in botoes:
		assert_ne(botao.focus_mode, Control.FOCUS_NONE, "C302: %s continua recebendo foco do teclado" % botao.name)
	var opcoes: Button = menu.get_node("Opcoes") as Button
	opcoes.grab_focus()
	assert_true(opcoes.has_focus(), "C302: Opcoes aceita foco")


func test_C302_botoes_de_modo_do_menu_tem_icone_e_foco_e_pressionado_desenhados() -> void:
	var menu: Control = await _cena(CENA_MENU)
	for botao: Button in menu.call("botoes_modo"):
		assert_not_null(botao.icon, "%s: icone" % botao.name)
		var normal: StyleBox = botao.get_theme_stylebox("normal")
		assert_ne(botao.get_theme_stylebox("focus"), normal, "%s: foco desenhado (D6)" % botao.name)
		assert_ne(botao.get_theme_stylebox("pressed"), normal, "%s: pressionado desenhado (D6)" % botao.name)


func test_C303_cheats_da_loja_tem_alvo_minimo() -> void:
	var loja: Control = await _cena(CENA_LOJA, "1")
	for nome_no: String in ["CheatCodes", "Cheat"]:
		var no: Control = loja.get_node_or_null(nome_no) as Control
		assert_not_null(no, "C303: %s existe em build debug" % nome_no)
		if no == null:
			continue
		assert_gte(no.size.x, ControlesToqueConfig.ALVO, "C303: %s largura >= ALVO" % nome_no)
		assert_gte(no.size.y, ControlesToqueConfig.ALVO, "C303: %s altura >= ALVO" % nome_no)
		assert_gte(no.position.x, AREA_X_MIN, "C303: %s dentro da area segura (x)" % nome_no)
		assert_lte(no.position.x + no.size.x, ControlesToqueConfig.logico().x - AREA_X_MIN, "C303: %s dentro da area segura (x max)" % nome_no)
		assert_lte(no.position.y + no.size.y, QUADRO_Y_MAX, "C303: %s dentro do quadro (y)" % nome_no)


# --- f770 T13: cadeia de foco por teclado (cima/baixo/esquerda/direita) ---


func _focaveis(raiz: Node) -> Array[Control]:
	var achados: Array[Control] = []
	var pilha: Array[Node] = [raiz]
	while not pilha.is_empty():
		var atual: Node = pilha.pop_back()
		if atual != raiz and (atual is BaseButton or atual is LineEdit):
			var controle: Control = atual as Control
			var desligado: bool = atual is BaseButton and (atual as BaseButton).disabled
			if controle.focus_mode == Control.FOCUS_ALL and controle.is_visible_in_tree() and not desligado:
				achados.append(controle)
		for filho: Node in atual.get_children():
			pilha.append(filho)
	return achados


func _vizinhos(no: Control, conjunto: Array[Control]) -> Array[Control]:
	var lados: Array[Side] = [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]
	var achados: Array[Control] = []
	for lado: Side in lados:
		var vizinho: Control = no.find_valid_focus_neighbor(lado)
		if vizinho != null and vizinho != no and conjunto.has(vizinho) and not achados.has(vizinho):
			achados.append(vizinho)
	return achados


func _alcancaveis(origem: Control, conjunto: Array[Control]) -> Array[Control]:
	var vistos: Array[Control] = [origem]
	var fila: Array[Control] = [origem]
	while not fila.is_empty():
		var atual: Control = fila.pop_front()
		for vizinho: Control in _vizinhos(atual, conjunto):
			if not vistos.has(vizinho):
				vistos.append(vizinho)
				fila.append(vizinho)
	return vistos


# Todo controle focavel alcanca todos os outros por setas (nenhum no preso, nenhum foco sem retorno)
func _confere_cadeia(raiz: Control, rotulo: String, esperados: Array[String]) -> Array[Control]:
	var conjunto: Array[Control] = _focaveis(raiz)
	assert_gt(conjunto.size(), 0, "%s: ha controle focavel" % rotulo)
	for nome_no: String in esperados:
		var no: Control = raiz.get_node_or_null(nome_no) as Control
		assert_not_null(no, "%s: %s existe" % [rotulo, nome_no])
		assert_true(conjunto.has(no), "%s: %s e focavel" % [rotulo, nome_no])
	for no: Control in conjunto:
		var alcance: Array[Control] = _alcancaveis(no, conjunto)
		var faltam: Array[String] = []
		for outro: Control in conjunto:
			if not alcance.has(outro):
				faltam.append(str(raiz.get_path_to(outro)))
		assert_eq(faltam.size(), 0, "%s: de %s as setas nao chegam a %s" % [rotulo, raiz.get_path_to(no), str(faltam)])
	return conjunto


func _confere_foco_inicial_e_voltar(caminho: String, voltar: String) -> void:
	var cena: Control = await _cena(caminho)
	var dono: Control = get_viewport().gui_get_focus_owner()
	assert_not_null(dono, "%s: tem foco inicial" % caminho)
	if dono != null:
		assert_true(cena.is_ancestor_of(dono), "%s: o foco inicial esta na cena" % caminho)
	var conjunto: Array[Control] = _confere_cadeia(cena, caminho.get_file(), [voltar])
	var no_voltar: Control = cena.get_node_or_null(voltar) as Control
	if dono != null and no_voltar != null and conjunto.has(dono):
		assert_true(_alcancaveis(dono, conjunto).has(no_voltar), "%s: %s alcancavel a partir do foco inicial" % [caminho, voltar])


# C380 (f770 T13): MenuIniciar = 4 modos + engrenagem (Opcoes) + o botao principal; a Granja so depois de aberta
func test_C380_cadeia_de_foco_do_menu_iniciar_cobre_modos_e_engrenagem() -> void:
	var vencidas: PackedStringArray = Dados.lutas_vencidas
	Dados.lutas_vencidas = PackedStringArray()
	var menu: Control = await _cena(CENA_MENU)
	# M1: a fileira de modos e a engrenagem Opcoes ficam escondidas; so "Novo jogo"/"Continuar" e "Configuracoes" focam
	var conjunto: Array[Control] = _confere_cadeia(menu, "MenuIniciar", ["Campanha", "Configuracoes"])
	assert_eq(conjunto.size(), 2, "C380: so Campanha e Configuracoes sao focaveis no menu (modos e engrenagem escondidos)")
	for escondido: String in ["GridContainer/Aviario", "GridContainer/Comprar", "GridContainer/Rinha", "GridContainer/Mestre", "Opcoes"]:
		var no: Control = menu.get_node_or_null(escondido) as Control
		assert_true(no == null or not no.is_visible_in_tree(), "C380: %s escondido no menu novo" % escondido)
	Dados.lutas_vencidas = vencidas


func test_C381_cadeia_de_foco_do_selecionar_galo_tem_foco_inicial_e_voltar() -> void:
	await _confere_foco_inicial_e_voltar(CENA_SELECAO, "Voltar")


func test_C381_cadeia_de_foco_do_aviario_tem_foco_inicial_e_voltar() -> void:
	# Com racao o `Melhorar` (Usar racao) fica ligado e entra na cadeia; restaura o estado no fim
	var racao: int = Dados.qtd_racao_especial
	Dados.qtd_racao_especial = 5
	await _confere_foco_inicial_e_voltar(CENA_AVIARIO, "Voltar")
	Dados.qtd_racao_especial = racao


func test_C381_cadeia_de_foco_da_loja_tem_foco_inicial_e_voltar() -> void:
	Dados.dinheiro = 1000.0
	await _confere_foco_inicial_e_voltar(CENA_LOJA, "Voltar")


func test_C381_cadeia_de_foco_do_rei_dos_galos_tem_foco_inicial_e_voltar() -> void:
	Global.set_tipo_luta_iniciado(Global.tipo_luta.REI_DOS_GALOS)
	Global.proximo_campeao()
	await _confere_foco_inicial_e_voltar(CENA_REI, "Voltar")


func test_C381_cadeia_de_foco_da_luta_concluida_tem_foco_inicial_e_saida() -> void:
	Global.set_dados_luta(Global.resultado.GANHOU, 100.0)
	await _confere_foco_inicial_e_voltar(CENA_RESULTADO, "VoltarMenu")


# f857 T7 / f853b: o contorno do galo selecionado (GaloPanel/Seleciona) e o foco do Voltar sao contornos distintos.
# Assinatura = tipo do StyleBox + textura (ou cor/largura da borda), lida do no real, nao do .tscn.
func _assinatura_contorno(sb: StyleBox) -> String:
	if sb is StyleBoxFlat:
		var flat: StyleBoxFlat = sb as StyleBoxFlat
		return "flat:%s:%d" % [flat.border_color, flat.border_width_left]
	if sb is StyleBoxTexture:
		var tex: StyleBoxTexture = sb as StyleBoxTexture
		return "tex:%s" % (tex.texture.resource_path if tex.texture != null else "")
	return "outro:%s" % sb.get_class()


func _acha_galo_panel(raiz: Node) -> Node:
	for filho: Node in raiz.get_children():
		if filho.has_method("set_selecionado"):
			return filho
		var achado: Node = _acha_galo_panel(filho)
		if achado != null:
			return achado
	return null


func _acha_seleciona(raiz: Node) -> Panel:
	for filho: Node in raiz.get_children():
		if filho.name == "Seleciona" and filho is Panel:
			return filho as Panel
		var achado: Panel = _acha_seleciona(filho)
		if achado != null:
			return achado
	return null


func test_C2381_voltar_focado_com_galo_selecionado_tem_contorno_distinto() -> void:
	var aviario: Control = await _cena(CENA_AVIARIO)
	var panel: Node = _acha_galo_panel(aviario)
	assert_not_null(panel, "C2381: a grade do Aviario tem um GaloPanel")
	if panel == null:
		return
	panel.call("set_selecionado", true)
	var seleciona: Panel = _acha_seleciona(panel)
	assert_not_null(seleciona, "C2381: GaloPanel tem o contorno Seleciona")
	if seleciona == null:
		return
	assert_true(seleciona.visible, "C2381: galo selecionado mostra o contorno")
	var voltar: Button = aviario.get_node("Voltar") as Button
	voltar.grab_focus()
	await get_tree().process_frame
	assert_true(voltar.has_focus(), "C2381: o Voltar recebe o foco")
	var contorno_selecao: String = _assinatura_contorno(seleciona.get_theme_stylebox("panel"))
	var contorno_foco: String = _assinatura_contorno(voltar.get_theme_stylebox("focus"))
	assert_ne(contorno_selecao, contorno_foco, "C2381: contorno da selecao e do foco do Voltar sao distintos (%s x %s)" % [contorno_selecao, contorno_foco])


func test_C2381_foco_do_voltar_do_aviario_segue_o_das_telas_irmas() -> void:
	var aviario: Control = await _cena(CENA_AVIARIO)
	var loja: Control = await _cena(CENA_LOJA)
	var foco_aviario: String = _assinatura_contorno((aviario.get_node("Voltar") as Button).get_theme_stylebox("focus"))
	var foco_loja: String = _assinatura_contorno((loja.get_node("Voltar") as Button).get_theme_stylebox("focus"))
	assert_eq(foco_aviario, foco_loja, "C2381: foco do Voltar do Aviario igual ao da Loja")
