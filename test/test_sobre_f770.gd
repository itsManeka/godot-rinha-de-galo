extends GutTest

# f770 T6: Sobre na composicao da f760 (sobre.yaml). Toque real (InputEventScreenTouch por Input.parse_input_event numa
# CanvasLayer acima da GUI do GUT), um unico gesto por acao. Posicoes e URLs sao literais da YAML e do jogo.

const CENA_MENU := "res://menus/MenuIniciar.tscn"
const DESTINO_OPCOES := "res://menus/Opcoes.tscn"
## A YAML esta em 320x180; no quadro 480x270 a cena legada fica centralizada e as posicoes GLOBAIS somam (80, 45) (f851).
const DESLOC: Vector2 = Vector2(80, 45)
const CENTRO_FECHAR: Vector2 = Vector2(277, 27) + DESLOC
const URLS: Dictionary = {
	"Link1J": "https://itch.io/jam/1jam-secreto",
	"LinkJT": "https://twitter.com/jamtasticgd",
	"LinkLJ": "https://etrealjunior.itch.io/",
	"LinkiM": "https://campsite.bio/emanuel.ozorio",
}

var _destinos: Array[String] = []
var _urls: Array[String] = []
var _tipo_luta: Variant = null


func before_each() -> void:
	_destinos.clear()
	_urls.clear()
	_tipo_luta = Global.tipo_luta_iniciado


func after_each() -> void:
	Global.tipo_luta_iniciado = _tipo_luta


func _menu_na_camada() -> Control:
	var camada: CanvasLayer = CanvasLayer.new()
	camada.layer = 128
	add_child_autofree(camada)
	var menu: Control = (load(CENA_MENU) as PackedScene).instantiate() as Control
	menu.set("trocar_cena", func(destino: String) -> void: _destinos.append(destino))
	menu.set("abrir_url", func(url: String) -> void: _urls.append(url))
	camada.add_child(menu)
	await wait_seconds(0.6)
	return menu


func _toque(centro_logico: Vector2, apertado: bool) -> void:
	var ev: InputEventScreenTouch = InputEventScreenTouch.new()
	ev.index = 0
	ev.position = get_viewport().get_final_transform() * centro_logico
	ev.pressed = apertado
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
	await get_tree().process_frame


func _gesto(centro_logico: Vector2) -> void:
	await _toque(centro_logico, true)
	await _toque(centro_logico, false)
	await get_tree().process_frame
	await get_tree().process_frame


func test_C351_toque_real_no_sobre_abre_o_painel_e_toque_no_fechar_fecha() -> void:
	var menu: Control = await _menu_na_camada()
	var infos: Control = menu.get_node("Infos") as Control
	var sobre: Button = menu.get_node("Sobre") as Button
	var fechar: Button = infos.get_node("Fechar") as Button
	assert_false(infos.visible, "C351: o painel nasce fechado")
	await _gesto(sobre.get_global_rect().get_center())
	assert_true(infos.visible, "C351: um toque no Sobre abre o painel Infos")
	assert_eq(fechar.get_global_rect().get_center(), CENTRO_FECHAR, "C351: Fechar no canto da YAML (262,12,30x30)")
	await _gesto(fechar.get_global_rect().get_center())
	assert_false(infos.visible, "C351: um toque no Fechar fecha o painel e o Sobre nao o reabre")
	assert_true(sobre.visible, "C351: o Sobre volta a aparecer depois de fechar")


func test_C352_com_o_painel_aberto_o_menu_por_baixo_nao_recebe_toque_nem_foco() -> void:
	var menu: Control = await _menu_na_camada()
	var infos: Control = menu.get_node("Infos") as Control
	(menu.get_node("Sobre") as Button).button_down.emit()
	await get_tree().process_frame
	assert_true(infos.visible, "C352: painel aberto")
	for nome_modo: String in ["Aviario", "Comprar", "Rinha", "Mestre"]:
		var modo: TextureButton = menu.get_node("GridContainer/%s" % nome_modo) as TextureButton
		await _gesto(modo.get_global_rect().get_center())
		assert_eq(_destinos.size(), 0, "C352: tocar o modo %s por baixo do painel nao troca de cena" % nome_modo)
		assert_eq(modo.focus_mode, Control.FOCUS_NONE, "C352: o modo %s nao recebe foco com o painel aberto" % nome_modo)
		assert_false(modo.has_focus(), "C352: o modo %s nao tem foco" % nome_modo)
	await _gesto(Vector2(278, 150) + DESLOC)
	assert_eq(_destinos.size(), 0, "C352: tocar onde fica a engrenagem nao abre Opcoes")
	assert_false((menu.get_node("Opcoes") as Control).visible, "C352: Opcoes some com o painel aberto")
	assert_true((infos.get_node("Link1J") as Button).has_focus(), "C352: o foco vai para o 1o link (1J)")
	assert_true(infos.visible, "C352: o painel segue aberto depois dos toques fora dos botoes")
	await _gesto(CENTRO_FECHAR)
	assert_false(infos.visible, "C352: o Fechar fecha")
	for nome_modo: String in ["Aviario", "Comprar", "Rinha", "Mestre"]:
		var modo: TextureButton = menu.get_node("GridContainer/%s" % nome_modo) as TextureButton
		assert_eq(modo.focus_mode, Control.FOCUS_ALL, "C352: o modo %s volta a receber foco" % nome_modo)
	assert_true((menu.get_node("Opcoes") as Control).visible, "C352: Opcoes volta depois de fechar")


func test_C352_com_o_painel_aberto_um_no_opaco_cobre_a_tela_logica_inteira() -> void:
	var menu: Control = await _menu_na_camada()
	var infos: Control = menu.get_node("Infos") as Control
	var tela: Rect2 = Rect2(DESLOC, Vector2(320, 180))
	(menu.get_node("Sobre") as Button).button_down.emit()
	await get_tree().process_frame
	var cobre: bool = false
	for no: Node in infos.find_children("*", "ColorRect", true, false):
		var fundo: ColorRect = no as ColorRect
		if fundo.is_visible_in_tree() and fundo.color.a >= 1.0 and fundo.get_global_rect().encloses(tela):
			cobre = true
	assert_true(cobre, "C352: com o Sobre aberto um ColorRect opaco cobre os 320x180 (o menu nao aparece nas bordas)")
	await _gesto(Vector2(4, 4) + DESLOC)
	assert_true(infos.visible, "C352: tocar na borda coberta nao fecha o painel nem aciona o menu")
	assert_eq(_destinos.size(), 0, "C352: tocar na borda coberta nao troca de cena")
	await _gesto(CENTRO_FECHAR)
	for no: Node in infos.find_children("*", "ColorRect", true, false):
		assert_false((no as ColorRect).is_visible_in_tree(), "C352: fechado, o fundo cheio do Sobre some")


func test_C352_ao_abrir_o_foco_vai_para_o_1o_link_e_ao_fechar_volta_ao_sobre() -> void:
	var menu: Control = await _menu_na_camada()
	var infos: Control = menu.get_node("Infos") as Control
	(menu.get_node("Sobre") as Button).button_down.emit()
	await get_tree().process_frame
	assert_true((infos.get_node("Link1J") as Button).has_focus(), "C352: ao abrir, o foco esta no 1o link 1J (como a YAML)")
	assert_false((infos.get_node("Fechar") as Button).has_focus(), "C352: o Fechar nao toma o foco inicial")
	await get_tree().process_frame
	await get_tree().process_frame
	await _gesto(CENTRO_FECHAR)
	assert_false(infos.visible, "C352: o Fechar ainda fecha")
	assert_true((menu.get_node("Sobre") as Button).has_focus(), "C352: ao fechar, o foco volta ao botao Sobre")


func test_C353_os_4_links_fixos_existem_e_nao_ha_link_inline() -> void:
	var menu: Control = await _menu_na_camada()
	var infos: Control = menu.get_node("Infos") as Control
	assert_eq(menu.find_children("*", "RichTextLabel", true, false).size(), 0, "C353: nenhum RichTextLabel (sem link inline)")
	for nome_link: String in URLS:
		var botao: Button = infos.get_node(nome_link) as Button
		assert_eq(botao.size, Vector2(30, 30), "C353: %s 30x30 da YAML" % nome_link)
		botao.pressed.emit()
	assert_eq(_urls.size(), 4, "C353: os 4 botoes abrem uma URL cada")
	for nome_link: String in URLS:
		assert_true(_urls.has(URLS[nome_link]), "C353: a URL fixa de %s foi aberta" % nome_link)
