extends GutTest

# f684 T4 (D8=A): a lista de galos rola por arraste e seleciona por toque; o nome so aparece no PainelGalo.
# Os eventos vao direto ao item (`_gui_input`): o toque chega como mouse emulado e a GUI do GUT come evento de Control.

const CENA_SELECAO := "res://menus/SelecionarGalo.tscn"
const CENA_GRID := "res://menus/grids/GridVerticalGalos.tscn"
const CAMINHO_RACA := "PainelGalo/Raca"
const PONTO_NO_ITEM: Vector2 = Vector2(20, 20)

var _tipo_luta: Variant = null
var _galo_selecionado: Galo = null
var _dinheiro: float = 0.0


func before_each() -> void:
	_tipo_luta = Global.tipo_luta_iniciado
	_galo_selecionado = Global.galo_selecionado
	_dinheiro = Dados.dinheiro
	Global.set_tipo_luta_iniciado(Global.tipo_luta.RINHA)


func after_each() -> void:
	Global.tipo_luta_iniciado = _tipo_luta
	Global.galo_selecionado = _galo_selecionado
	Dados.dinheiro = _dinheiro


func _todas_as_racas() -> Array[Galo]:
	var galos: Array[Galo] = []
	for modelo: Galo in GaloManager.catalogo:
		galos.append(GaloManager.get_galo_por_raca(modelo.get_raca()))
	return galos


func _grid_com_12_racas() -> ScrollContainer:
	var grid: ScrollContainer = (load(CENA_GRID) as PackedScene).instantiate() as ScrollContainer
	add_child_autofree(grid)
	grid.size = Vector2(68, 104)
	grid.call("preenche", _todas_as_racas())
	await wait_process_frames(2)
	return grid


func _selecao() -> Control:
	var selecao: Control = (load(CENA_SELECAO) as PackedScene).instantiate() as Control
	add_child_autofree(selecao)
	await wait_process_frames(2)
	return selecao


func _itens(grid: ScrollContainer) -> Array[Node]:
	return (grid.get_node("VBoxContainer") as Node).get_children()


func _botao(item: Control, apertado: bool, pos: Vector2) -> void:
	var ev: InputEventMouseButton = InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = apertado
	ev.position = pos
	item._gui_input(ev)


func _move(item: Control, pos: Vector2, relativo: Vector2) -> void:
	var ev: InputEventMouseMotion = InputEventMouseMotion.new()
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT
	ev.position = pos
	ev.relative = relativo
	item._gui_input(ev)


func test_C310_arraste_rola_a_lista_e_nao_emite_pressed_do_item() -> void:
	var grid: ScrollContainer = await _grid_com_12_racas()
	assert_gt((grid.get_v_scroll_bar() as ScrollBar).max_value, grid.size.y, "C310: a lista e maior que a area visivel")
	var item: Control = _itens(grid)[3] as Control
	watch_signals(item)
	watch_signals(grid)
	var antes: int = grid.scroll_vertical
	_botao(item, true, PONTO_NO_ITEM)
	_move(item, PONTO_NO_ITEM + Vector2(0, -15), Vector2(0, -15))
	_move(item, PONTO_NO_ITEM + Vector2(0, -30), Vector2(0, -15))
	_botao(item, false, PONTO_NO_ITEM + Vector2(0, -30))
	assert_gt(grid.scroll_vertical, antes, "C310: arrastar para cima rola a lista para baixo")
	assert_eq(grid.scroll_vertical - antes, 30, "C310: a lista andou o que o dedo andou")
	assert_signal_not_emitted(item, "pressed", "C310: soltar depois de arrastar nao e toque no item")
	assert_signal_not_emitted(grid, "selecionou", "C310: arraste nao seleciona galo")
	assert_false((item.get_node("Seleciona") as Control).visible, "C310: item arrastado nao ficou selecionado")


func test_C310_arraste_para_baixo_volta_a_lista() -> void:
	var grid: ScrollContainer = await _grid_com_12_racas()
	grid.scroll_vertical = 100
	var item: Control = _itens(grid)[1] as Control
	_botao(item, true, PONTO_NO_ITEM)
	_move(item, PONTO_NO_ITEM + Vector2(0, 20), Vector2(0, 20))
	_botao(item, false, PONTO_NO_ITEM + Vector2(0, 20))
	assert_eq(grid.scroll_vertical, 80, "C310: arrastar para baixo rola a lista para cima")


func test_degenerado_movimento_sem_apertar_nao_rola_nem_seleciona() -> void:
	var grid: ScrollContainer = await _grid_com_12_racas()
	var item: Control = _itens(grid)[2] as Control
	watch_signals(item)
	var antes: int = grid.scroll_vertical
	_move(item, PONTO_NO_ITEM + Vector2(0, -40), Vector2(0, -40))
	_botao(item, false, PONTO_NO_ITEM)
	assert_eq(grid.scroll_vertical, antes, "movimento sem o dedo apertado nao rola")
	assert_signal_not_emitted(item, "pressed", "soltar sem ter apertado nao e toque")


func test_C311_toque_simples_seleciona_e_atualiza_o_painel_sem_nome_na_lista() -> void:
	var selecao: Control = await _selecao()
	var grid: ScrollContainer = selecao.get_node("GridGalos") as ScrollContainer
	grid.call("preenche", [GaloManager.get_galo_por_raca("Shamo"), GaloManager.get_galo_por_raca("Brahma")])
	await wait_process_frames(2)
	var item: Control = _itens(grid)[1] as Control
	assert_eq(item.get("galo").get_raca(), "Shamo", "C311: o item tocado e o do Shamo")
	# tremida do dedo abaixo do limiar ainda e toque
	_botao(item, true, PONTO_NO_ITEM)
	_move(item, PONTO_NO_ITEM + Vector2(2, 1), Vector2(2, 1))
	_botao(item, false, PONTO_NO_ITEM + Vector2(2, 1))
	assert_eq((selecao.get_node(CAMINHO_RACA) as Label).text, "Shamo", "C311: PainelGalo mostra o nome do galo tocado")
	assert_eq((selecao.get("galo_selecionado") as Galo).get_raca(), "Shamo", "C311: o galo tocado e o selecionado")
	assert_true((item.get_node("Seleciona") as Control).visible, "C311: o item tocado fica marcado")
	assert_false((_itens(grid)[0].get_node("Seleciona") as Control).visible, "C311: o item anterior desmarca")
	for outro: Node in _itens(grid):
		assert_eq(outro.find_children("*", "Label", true, false).size(), 0, "C311: a lista nao mostra nome (D8=A)")


func test_C312_itens_tem_alvo_minimo_e_as_12_racas_resolvem_retrato() -> void:
	var selecao: Control = await _selecao()
	var grid: ScrollContainer = selecao.get_node("GridGalos") as ScrollContainer
	grid.call("preenche", _todas_as_racas())
	await wait_process_frames(2)
	var itens: Array[Node] = _itens(grid)
	assert_gte(itens.size(), 12, "C312: um item por raca")
	for item: Node in itens:
		var painel: Control = item as Control
		assert_gte(painel.size.x, ControlesToqueConfig.ALVO, "C312: item largura >= ALVO")
		assert_gte(painel.size.y, ControlesToqueConfig.ALVO, "C312: item altura >= ALVO")
		assert_not_null((painel.get_node("Sprite2D") as Sprite2D).texture, "C312: item com retrato")
	assert_eq(GaloManager.catalogo.size(), 54, "C312: o catalogo tem as 54 racas (12 antigas, 8 do M1, 14 do M4, 12 do M5, 8 do M6)")
	# Retrato vem da composicao (`RecorteFolha.retrato_composicao`); racas do M1 nao tem sprite 2D legado
	for modelo: Galo in GaloManager.catalogo:
		assert_not_null(RecorteFolha.retrato_composicao(modelo.get_raca()), "C312: %s resolve retrato" % modelo.get_raca())
