extends GutTest

# Sobre do MenuIniciar (f684 T3, D4=A): 4 botoes de link em fileira, Fechar com alvo minimo e nenhum link inline.

const CENA_MENU := "res://menus/MenuIniciar.tscn"
const LINKS: Array[String] = ["Link1J", "LinkJT", "LinkLJ", "LinkiM"]

var _urls: Array[String] = []


func before_each() -> void:
	_urls.clear()


func _menu() -> Control:
	var cena: PackedScene = load(CENA_MENU) as PackedScene
	var menu: Control = cena.instantiate() as Control
	menu.set("abrir_url", func(url: String) -> void: _urls.append(url))
	add_child_autofree(menu)
	(menu.get_node("Sobre") as Button).button_down.emit()
	await get_tree().process_frame
	return menu


func test_C309_sobre_tem_4_botoes_de_link_e_fechar_com_alvo_minimo() -> void:
	var menu: Control = await _menu()
	var infos: Control = menu.get_node("Infos") as Control
	assert_true(infos.visible, "C309: Sobre abre o painel")
	var fechar: Button = infos.get_node("Fechar") as Button
	assert_gte(fechar.size.x, ControlesToqueConfig.ALVO, "C309: Fechar largura >= ALVO")
	assert_gte(fechar.size.y, ControlesToqueConfig.ALVO, "C309: Fechar altura >= ALVO")
	var links: Array[BaseButton] = []
	for filho: Node in infos.get_children():
		if filho is BaseButton and filho != fechar:
			links.append(filho as BaseButton)
	assert_eq(links.size(), 4, "C309: 4 botoes de link alem do Fechar")
	for botao: BaseButton in links:
		assert_gte(botao.size.x, ControlesToqueConfig.ALVO, "C309: %s largura >= ALVO" % botao.name)
		assert_gte(botao.size.y, ControlesToqueConfig.ALVO, "C309: %s altura >= ALVO" % botao.name)
		assert_eq(botao.position.y, links[0].position.y, "C309: %s na mesma fileira" % botao.name)


func test_C309_sem_richtextlabel_nem_meta_clicked() -> void:
	var menu: Control = await _menu()
	var rotulos: Array[Node] = menu.find_children("*", "RichTextLabel", true, false)
	assert_eq(rotulos.size(), 0, "C309: nenhum RichTextLabel no menu (sem link inline)")
	for rotulo: Node in rotulos:
		assert_eq(rotulo.get_signal_connection_list("meta_clicked").size(), 0, "C309: sem meta_clicked em %s" % rotulo.name)


func test_C309_botao_de_link_abre_so_a_url_fixa_dele() -> void:
	var menu: Control = await _menu()
	var infos: Control = menu.get_node("Infos") as Control
	for nome_link: String in LINKS:
		(infos.get_node(nome_link) as Button).pressed.emit()
	assert_eq(_urls.size(), 4, "C309: cada botao abre uma URL")
	for url: String in _urls:
		assert_true(url.begins_with("https://"), "C309: URL https fixa: %s" % url)


# Toque e clique reais (Input.parse_input_event numa CanvasLayer acima da GUI do GUT), um unico gesto por acao.
func _menu_na_camada() -> Control:
	var camada: CanvasLayer = CanvasLayer.new()
	camada.layer = 128
	add_child_autofree(camada)
	var menu: Control = (load(CENA_MENU) as PackedScene).instantiate() as Control
	camada.add_child(menu)
	await wait_seconds(0.6)
	return menu


func _na_janela(centro_logico: Vector2) -> Vector2:
	return get_viewport().get_final_transform() * centro_logico


func _toque(centro_logico: Vector2, apertado: bool) -> void:
	var ev: InputEventScreenTouch = InputEventScreenTouch.new()
	ev.index = 0
	ev.position = _na_janela(centro_logico)
	ev.pressed = apertado
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
	await get_tree().process_frame


func _clique(centro_logico: Vector2, apertado: bool) -> void:
	var ev: InputEventMouseButton = InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.position = _na_janela(centro_logico)
	ev.global_position = ev.position
	ev.pressed = apertado
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT if apertado else 0
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
	await get_tree().process_frame


func _gesto_toque(centro_logico: Vector2) -> void:
	await _toque(centro_logico, true)
	await _toque(centro_logico, false)
	await get_tree().process_frame
	await get_tree().process_frame


func _gesto_clique(centro_logico: Vector2) -> void:
	await _clique(centro_logico, true)
	await _clique(centro_logico, false)
	await get_tree().process_frame
	await get_tree().process_frame


func test_sobre_abre_e_fecha_no_primeiro_toque() -> void:
	var menu: Control = await _menu_na_camada()
	var infos: Control = menu.get_node("Infos") as Control
	var sobre: Button = menu.get_node("Sobre") as Button
	var fechar: Button = infos.get_node("Fechar") as Button
	await _gesto_toque(sobre.get_global_rect().get_center())
	assert_true(infos.visible, "toque unico no Sobre abre o painel")
	await _gesto_toque(fechar.get_global_rect().get_center())
	assert_false(infos.visible, "toque unico no Fechar fecha o painel")


func test_sobre_abre_e_fecha_no_primeiro_clique() -> void:
	var menu: Control = await _menu_na_camada()
	var infos: Control = menu.get_node("Infos") as Control
	var sobre: Button = menu.get_node("Sobre") as Button
	var fechar: Button = infos.get_node("Fechar") as Button
	await _gesto_clique(sobre.get_global_rect().get_center())
	assert_true(infos.visible, "clique unico no Sobre abre o painel")
	await _gesto_clique(fechar.get_global_rect().get_center())
	assert_false(infos.visible, "clique unico no Fechar fecha o painel")


func test_fechar_nao_fica_sobre_o_sobre() -> void:
	var menu: Control = await _menu_na_camada()
	var infos: Control = menu.get_node("Infos") as Control
	(menu.get_node("Sobre") as Button).button_down.emit()
	await get_tree().process_frame
	var sobre: Control = menu.get_node("Sobre") as Control
	var fechar: Rect2 = (infos.get_node("Fechar") as Control).get_global_rect()
	assert_false(
		sobre.visible and fechar.intersects(sobre.get_global_rect()),
		"o Fechar %s (sobre a YAML) nao fica sobre um Sobre visivel" % str(fechar)
	)


func test_C309_fechar_esconde_o_painel() -> void:
	var menu: Control = await _menu()
	var infos: Control = menu.get_node("Infos") as Control
	(infos.get_node("Fechar") as Button).button_down.emit()
	assert_false(infos.visible, "C309: Fechar esconde o Sobre")
