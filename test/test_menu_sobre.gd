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


func test_C309_fechar_esconde_o_painel() -> void:
	var menu: Control = await _menu()
	var infos: Control = menu.get_node("Infos") as Control
	(infos.get_node("Fechar") as Button).button_down.emit()
	assert_false(infos.visible, "C309: Fechar esconde o Sobre")
