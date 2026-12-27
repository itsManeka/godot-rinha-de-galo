extends GutTest

# Textos do MenuIniciar (f640 T3): descricao do Aviario com a grafia correta.
# f684 T3: descricao da selecao padrao visivel ao abrir e toque nos 4 modos entra na mesma cena de antes.

const CENA_MENU := "res://menus/MenuIniciar.tscn"
const DESTINO_AVIARIO := "res://menus/Aviario.tscn"
const DESTINO_LOJA := "res://menus/Loja.tscn"
const DESTINO_SELECAO := "res://menus/SelecionarGalo.tscn"

var _destinos: Array[String] = []
var _tipo_luta: Variant = null
var _campeao: int = -1


func before_each() -> void:
	_destinos.clear()
	_tipo_luta = Global.tipo_luta_iniciado
	_campeao = Global.campeao


func after_each() -> void:
	Global.tipo_luta_iniciado = _tipo_luta
	Global.campeao = _campeao


func _menu_com_captura() -> Control:
	var cena: PackedScene = load(CENA_MENU) as PackedScene
	var menu: Control = cena.instantiate() as Control
	menu.set("trocar_cena", func(destino: String) -> void: _destinos.append(destino))
	add_child_autofree(menu)
	return menu


func _toca(menu: Control, nome_botao: String) -> void:
	var botao: Button = menu.get_node("GridContainer/%s" % nome_botao) as Button
	botao.button_down.emit()


func test_C106_aviario_descricao_usa_gerencie_sem_circunflexo() -> void:
	var cena: PackedScene = load(CENA_MENU) as PackedScene
	var menu: Control = cena.instantiate() as Control
	add_child_autofree(menu)
	menu.call("selecionar", "Aviario")
	var descricao: Label = menu.get_node("RolagemDescricao/Descricao") as Label
	assert_true(descricao.text.contains("gerencie seus galos"), "C106: descricao tem 'gerencie seus galos'")
	assert_false(descricao.text.contains("gerêncie"), "C106: descricao nao tem 'gerêncie'")


func test_C307_descricao_da_selecao_padrao_visivel_ao_abrir() -> void:
	var menu: Control = _menu_com_captura()
	var descricao: Label = menu.get_node("RolagemDescricao/Descricao") as Label
	assert_ne(descricao.text, "", "C307: descricao da selecao padrao nao e vazia")
	assert_true(descricao.is_visible_in_tree(), "C307: descricao visivel ao abrir")
	assert_eq(descricao.text, "Um Galo, três moedas e uma cidade inteira para reconquistar.", "C307: selecao padrao e a campanha")


func test_C307_foco_em_outro_modo_troca_a_descricao() -> void:
	var menu: Control = _menu_com_captura()
	(menu.get_node("GridContainer/Comprar") as Button).grab_focus()
	var descricao: Label = menu.get_node("RolagemDescricao/Descricao") as Label
	assert_true(descricao.text.begins_with("Compre galos novos"), "C307: foco no Comprar mostra a descricao da Loja")


func test_C308_tocar_aviario_entra_no_aviario() -> void:
	var menu: Control = _menu_com_captura()
	_toca(menu, "Aviario")
	assert_eq(_destinos.pop_front(), DESTINO_AVIARIO,"C308: tocar Aviario troca para a cena do Aviario")


func test_C331_tocar_comprar_entra_na_loja() -> void:
	var menu: Control = _menu_com_captura()
	_toca(menu, "Comprar")
	assert_eq(_destinos.pop_front(), DESTINO_LOJA,"C331: tocar Comprar troca para a Loja")


func test_C332_tocar_rinha_entra_na_selecao_como_rinha() -> void:
	var menu: Control = _menu_com_captura()
	_toca(menu, "Rinha")
	assert_eq(_destinos.pop_front(), DESTINO_SELECAO, "C332: tocar Rinha troca para a selecao")
	assert_eq(Global.tipo_luta_iniciado, Global.tipo_luta.RINHA, "C332: tipo de luta RINHA")


func test_C333_tocar_mestre_entra_na_selecao_como_rei_com_campeao_zerado() -> void:
	Global.campeao = 3
	var menu: Control = _menu_com_captura()
	_toca(menu, "Mestre")
	assert_eq(_destinos.pop_front(), DESTINO_SELECAO, "C333: tocar Mestre troca para a selecao")
	assert_eq(Global.tipo_luta_iniciado, Global.tipo_luta.REI_DOS_GALOS, "C333: tipo de luta REI_DOS_GALOS")
	assert_eq(Global.campeao, -1, "C333: campeao zerado ao entrar no Rei")
