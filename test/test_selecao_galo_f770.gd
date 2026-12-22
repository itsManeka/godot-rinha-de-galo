extends GutTest

# f770 T7: selecao_galo + painel_galo na composicao. Atributos lidos do Galo (C354), descricao longa rola dentro da placa
# (C355), lista de 5 galos rola e o 5o seleciona o galo certo (C356), Batalhar em `cta` e Voltar sem cobertura (C357).
# Save so em memoria (`Dados.galos` restaurado no after_each); nada grava em `user://`.

const CENA_SELECAO := "res://menus/SelecionarGalo.tscn"
const CENA_PAINEL := "res://menus/PainelGalo.tscn"
const PONTO_NO_ITEM: Vector2 = Vector2(20, 20)
# f853 T3: a selecao vive no quadro 480x270 inteiro, alvo fixo de 34 px (48 dp no pior caso; ver test_menus_alvo_minimo)
const AREA_X_MIN: float = 0.0
const AREA_X_MAX: float = 480.0
const AREA_Y_MAX: float = 270.0
const ALVO_QUADRO: float = 34.0
# Lista de galos da selecao (T1): item 56x58, 10 px entre itens, 3 galos visiveis sem rolar
const ITEM_ALTURA: float = 58.0
const ITEM_SEPARACAO: float = 10.0
const GALOS_VISIVEIS: int = 3

var _tipo_luta: Variant = null
var _galo_selecionado: Galo = null
var _dinheiro: float = 0.0
var _galos: Array[Galo] = []
var _caminho_save: String = ""
var _racao: int = 0


func before_each() -> void:
	_tipo_luta = Global.tipo_luta_iniciado
	_galo_selecionado = Global.galo_selecionado
	_dinheiro = Dados.dinheiro
	_caminho_save = Dados.caminho_save
	_racao = Dados.qtd_racao_especial
	_galos.clear()
	_galos.append_array(Dados.galos)
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)


func after_each() -> void:
	if FileAccess.file_exists(TelaDebug.CAMINHO_SAVE_TEMPORARIO):
		DirAccess.remove_absolute(TelaDebug.CAMINHO_SAVE_TEMPORARIO)
	Global.tipo_luta_iniciado = _tipo_luta
	Global.galo_selecionado = _galo_selecionado
	Dados.dinheiro = _dinheiro
	Dados.caminho_save = _caminho_save
	Dados.qtd_racao_especial = _racao
	Dados.galos.clear()
	Dados.galos.append_array(_galos)


func _galo(raca: String) -> Galo:
	return (GaloManager.get_galo_por_raca(raca) as Galo).duplicate() as Galo


func _semeia(galos: Array[Galo]) -> void:
	Dados.galos.clear()
	Dados.galos.append_array(galos)


func _selecao() -> Control:
	var selecao: Control = (load(CENA_SELECAO) as PackedScene).instantiate() as Control
	add_child_autofree(selecao)
	await wait_process_frames(3)
	return selecao


func _painel() -> Panel:
	var painel: Panel = (load(CENA_PAINEL) as PackedScene).instantiate() as Panel
	add_child_autofree(painel)
	await wait_process_frames(2)
	return painel


func _itens(grid: ScrollContainer) -> Array[Node]:
	return (grid.get_node("VBoxContainer") as Node).get_children()


func _botao(item: Control, apertado: bool, pos: Vector2) -> void:
	var ev: InputEventMouseButton = InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = apertado
	ev.position = pos
	item._gui_input(ev)


func test_C354_painel_mostra_tamanho_forca_velocidade_resistencia_do_galo() -> void:
	var painel: Panel = await _painel()
	var galo: Galo = _galo("Shamo")
	galo.tamanho = 0.8
	galo.forca = 90
	galo.velocidade_maxima = 80
	galo.resistencia = 20
	painel.preenche(galo)
	assert_eq((painel.get_node("Raca") as Label).text, "Shamo", "C354: nome da raca")
	assert_eq((painel.get_node("TamanhoTexto") as Label).text, "Tamanho:", "C354: rotulo Tamanho")
	assert_eq((painel.get_node("ForcaTexto") as Label).text, "Força:", "C354: rotulo Forca")
	assert_eq((painel.get_node("VelocidadeTexto") as Label).text, "Velocidade:", "C354: rotulo Velocidade")
	assert_eq((painel.get_node("ResistenciaTexto") as Label).text, "Resistência:", "C354: rotulo Resistencia")
	assert_eq((painel.get_node("Tamanho") as Label).text, "0,8", "C354: Tamanho vem de galo.tamanho")
	assert_eq((painel.get_node("Forca") as Label).text, "90", "C354: Forca vem de galo.forca")
	assert_eq((painel.get_node("Velocidade") as Label).text, "80", "C354: Velocidade vem de galo.velocidade_maxima")
	assert_eq((painel.get_node("Resistencia") as Label).text, "20", "C354: Resistencia vem de galo.resistencia")
	assert_not_null((painel.get_node("Retrato") as TextureRect).texture, "C354: o retrato resolve (composicao ou sprite)")


func test_C355_descricao_longa_rola_dentro_da_placa_sem_vazar() -> void:
	var painel: Panel = await _painel()
	var galo: Galo = _galo("Shamo")
	galo.descricao = "Galo de briga muito antigo, criado para o combate corpo a corpo. ".repeat(6)
	assert_gt(galo.descricao.length(), 300, "C355: o texto da fixture passa de 300 caracteres")
	painel.preenche(galo)
	await wait_process_frames(3)
	var rolagem: ScrollContainer = painel.get_node("Rolagem") as ScrollContainer
	var texto: RichTextLabel = painel.get_node("Rolagem/Descricao") as RichTextLabel
	assert_gt(texto.size.y, rolagem.size.y, "C355: o conteudo e mais alto que a janela de rolagem")
	assert_gt(
		(rolagem.get_v_scroll_bar() as ScrollBar).max_value, rolagem.size.y, "C355: a rolagem tem o que rolar"
	)
	assert_true(
		painel.get_global_rect().encloses(rolagem.get_global_rect()),
		"C355: a janela visivel da descricao %s fica dentro da placa %s" % [rolagem.get_global_rect(), painel.get_global_rect()]
	)
	rolagem.scroll_vertical = 100000
	assert_gt(rolagem.scroll_vertical, 0, "C355: rolar leva ao fim do texto")
	painel.preenche(_galo("Brahma"))
	assert_eq(rolagem.scroll_vertical, 0, "C355: outro galo volta ao topo da descricao")


func _destino_ignorado(_cena: String) -> void:
	pass


func test_C356_cinco_galos_rolam_e_o_quinto_seleciona_o_galo_certo() -> void:
	# 5 galos semeados pelo gancho de debug da T2 (save temporario, nunca o real)
	TelaDebug.aplicar(TelaDebug.decide("selecao_5", true), _destino_ignorado)
	assert_eq(Dados.caminho_save, TelaDebug.CAMINHO_SAVE_TEMPORARIO, "C356: o save semeado e o temporario")
	var galos: Array[Galo] = []
	galos.append_array(Dados.galos)
	assert_eq(galos.size(), 5, "C356: o debug semeou 5 galos")
	var selecao: Control = await _selecao()
	var grid: ScrollContainer = selecao.get_node("GridGalos") as ScrollContainer
	var itens: Array[Node] = _itens(grid)
	assert_eq(itens.size(), 5, "C356: um item por galo semeado")
	assert_gt(
		(grid.get_v_scroll_bar() as ScrollBar).max_value, grid.size.y, "C356: 5 itens passam da janela, entao a lista rola"
	)
	var quinto: Control = itens[4] as Control
	grid.scroll_vertical = 100000
	await wait_process_frames(2)
	assert_true(
		grid.get_global_rect().encloses(quinto.get_global_rect()),
		"C356: rolando ao fim o 5o item fica inteiro na janela da lista"
	)
	_botao(quinto, true, PONTO_NO_ITEM)
	_botao(quinto, false, PONTO_NO_ITEM)
	var escolhido: Galo = selecao.get("galo_selecionado") as Galo
	assert_same(escolhido, galos[4], "C356: tocar no 5o seleciona o 5o galo (a mesma instancia)")
	assert_eq((selecao.get_node("PainelGalo/Raca") as Label).text, galos[4].get_raca(), "C356: o painel mostra o 5o galo")
	var marcados: int = 0
	for item: Node in itens:
		if (item.get_node("Seleciona") as Control).visible:
			marcados += 1
	assert_eq(marcados, 1, "C356: so um item fica marcado")
	assert_true((quinto.get_node("Seleciona") as Control).visible, "C356: o marcado e o 5o")


func test_C356_degenerado_sem_galos_nao_quebra() -> void:
	_semeia([])
	var selecao: Control = await _selecao()
	var grid: ScrollContainer = selecao.get_node("GridGalos") as ScrollContainer
	assert_eq(_itens(grid).size(), 0, "C356: lista vazia sem itens")
	assert_null(selecao.get("galo_selecionado"), "C356: sem galo nao ha selecionado")
	assert_null(selecao.call("prepara_batalha"), "C356: Batalhar sem galo nao troca de cena")


func test_c2268_janela_da_lista_comporta_3_galos_sem_rolar() -> void:
	_semeia([_galo("Shamo"), _galo("Brahma"), _galo("Rhode Island Red")])
	var selecao: Control = await _selecao()
	var grid: ScrollContainer = selecao.get_node("GridGalos") as ScrollContainer
	var itens: Array[Node] = _itens(grid)
	assert_eq(itens.size(), GALOS_VISIVEIS, "C2268: a fixture tem os 3 galos visiveis")
	var separacao: float = float((grid.get_node("VBoxContainer") as VBoxContainer).get_theme_constant("separation"))
	assert_eq(separacao, ITEM_SEPARACAO, "C2268: 10 px entre itens da lista")
	var altura_lista: float = GALOS_VISIVEIS * ITEM_ALTURA + (GALOS_VISIVEIS - 1) * separacao
	assert_gte(grid.size.y, altura_lista, "C2268: a janela da lista (%s) comporta 3 itens + 2 separacoes (%s)" % [grid.size.y, altura_lista])
	for item: Node in itens:
		assert_gte((item as Control).size.y, ITEM_ALTURA, "C2268: item com a altura do T1")
	assert_lte(
		(grid.get_v_scroll_bar() as ScrollBar).max_value,
		grid.size.y + 0.001,
		"C2268: 3 galos nao passam da janela: a lista nao rola"
	)
	for item: Node in itens:
		assert_true(grid.get_global_rect().encloses((item as Control).get_global_rect()), "C2268: o item cabe inteiro na janela")


func test_c2269_nos_sinais_e_foco_da_selecao_intactos() -> void:
	Dados.dinheiro = 100.0
	var selecao: Control = await _selecao()
	for nome_no: String in ["GridGalos", "PainelGalo", "Voltar", "Batalhar", "Dinheiro", "DinheiroLabel"]:
		assert_not_null(selecao.get_node_or_null(nome_no), "C2269: no %s preservado" % nome_no)
	var grid: Node = selecao.get_node("GridGalos")
	var ligado: bool = false
	for conexao: Dictionary in grid.get_signal_connection_list("selecionou"):
		if (conexao["callable"] as Callable).get_method() == &"_on_GridGalos_selecionou":
			ligado = true
	assert_true(ligado, "C2269: sinal selecionou do grid ligado ao handler")
	var batalhar: Button = selecao.get_node("Batalhar") as Button
	var voltar: Button = selecao.get_node("Voltar") as Button
	assert_eq(voltar.find_valid_focus_neighbor(SIDE_RIGHT), batalhar, "C2269: cadeia de foco Voltar -> Batalhar")
	assert_eq(batalhar.find_valid_focus_neighbor(SIDE_LEFT), voltar, "C2269: cadeia de foco Batalhar -> Voltar")


func test_cadeia_de_foco_voltar_e_batalhar_sem_passar_pela_lista() -> void:
	Dados.dinheiro = 100.0
	var selecao: Control = await _selecao()
	var batalhar: Button = selecao.get_node("Batalhar") as Button
	var voltar: Button = selecao.get_node("Voltar") as Button
	assert_ne(voltar.focus_mode, Control.FOCUS_NONE, "Voltar recebe foco do teclado")
	assert_ne(batalhar.focus_mode, Control.FOCUS_NONE, "Batalhar recebe foco do teclado")
	voltar.grab_focus()
	assert_true(voltar.has_focus(), "Voltar aceita foco")
	assert_eq(voltar.find_next_valid_focus(), batalhar, "Tab/baixo do Voltar vai ao Batalhar")
	assert_eq(voltar.find_valid_focus_neighbor(SIDE_RIGHT), batalhar, "direita do Voltar e o Batalhar")
	assert_eq(batalhar.find_valid_focus_neighbor(SIDE_LEFT), voltar, "esquerda do Batalhar e o Voltar")
	var mais: Button = selecao.get_node("PainelGalo/Mais") as Button
	assert_eq(batalhar.find_next_valid_focus(), mais, "depois do Batalhar o foco vai ao 'mais' da ficha")
	assert_eq(mais.find_next_valid_focus(), voltar, "do 'mais' o foco fecha o ciclo no Voltar")


func test_C357_batalhar_em_cta_e_voltar_tocavel_sem_cobertura() -> void:
	Dados.dinheiro = 100.0
	var selecao: Control = await _selecao()
	var batalhar: Button = selecao.get_node("Batalhar") as Button
	var voltar: Button = selecao.get_node("Voltar") as Button
	assert_eq(batalhar.theme_type_variation, &"Cta", "C357: Batalhar e a acao principal (cta)")
	assert_ne(voltar.theme_type_variation, &"Cta", "C357: Voltar nao e cta")
	for botao: Button in [batalhar, voltar]:
		var r: Rect2 = botao.get_rect()
		assert_gte(r.size.x, ALVO_QUADRO, "C357: %s largura >= ALVO" % botao.name)
		assert_gte(r.size.y, ALVO_QUADRO, "C357: %s altura >= ALVO" % botao.name)
		assert_gte(r.position.x, AREA_X_MIN, "C357: %s dentro da area segura (x)" % botao.name)
		assert_lte(r.end.x, AREA_X_MAX, "C357: %s dentro da area segura (x fim)" % botao.name)
		assert_lte(r.end.y, AREA_Y_MAX, "C357: %s dentro da area segura (y fim)" % botao.name)
		assert_false(botao.disabled, "C357: %s tocavel com o dinheiro da fixture" % botao.name)
		assert_ne(botao.mouse_filter, Control.MOUSE_FILTER_IGNORE, "C357: %s recebe toque" % botao.name)
		# nenhum irmao que recebe toque e desenhado depois (por cima) cobre o botao
		var por_cima: bool = false
		for irmao: Node in selecao.get_children():
			if irmao == botao or irmao.get_index() < botao.get_index() or not (irmao is Control):
				continue
			var c: Control = irmao as Control
			if c.visible and c.mouse_filter != Control.MOUSE_FILTER_IGNORE and c.get_rect().intersects(r):
				por_cima = true
		assert_false(por_cima, "C357: nada que receba toque cobre %s" % botao.name)
	assert_false(batalhar.get_rect().intersects(voltar.get_rect()), "C357: Batalhar e Voltar nao se sobrepoem")
	for nome_no: String in ["GridGalos", "PainelGalo"]:
		var no_rect: Rect2 = (selecao.get_node(nome_no) as Control).get_rect()
		assert_false(batalhar.get_rect().intersects(no_rect), "C357: %s nao cobre Batalhar" % nome_no)
		assert_false(voltar.get_rect().intersects(no_rect), "C357: %s nao cobre Voltar" % nome_no)
	var ligado: bool = false
	for conexao: Dictionary in voltar.button_down.get_connections():
		if (conexao["callable"] as Callable).get_method() == &"_on_Voltar_button_down":
			ligado = true
	assert_true(ligado, "C357: button_down do Voltar ligado ao handler")
