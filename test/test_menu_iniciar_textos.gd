extends GutTest

# Textos do MenuIniciar (f640 T3): descricao do Aviario com a grafia correta.

const CENA_MENU := "res://menus/MenuIniciar.tscn"


func test_C106_aviario_descricao_usa_gerencie_e_nao_gerencie_com_acento() -> void:
	var cena: PackedScene = load(CENA_MENU) as PackedScene
	var menu: Control = cena.instantiate() as Control
	add_child_autofree(menu)
	menu.call("_on_Aviario_mouse_entered")
	var descricao: Label = menu.get_node("Descricao") as Label
	assert_true(descricao.text.contains("gerencie seus galos"), "C106: descricao tem 'gerencie seus galos'")
	assert_false(descricao.text.contains("gerêncie"), "C106: descricao nao tem 'gerêncie'")
