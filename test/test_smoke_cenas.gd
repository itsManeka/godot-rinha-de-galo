extends GutTest

# Smoke de cena (MenuIniciar) e catalogo de racas (GaloManager, autoload). O numero de racas nunca e literal:
# vem dos nos filhos declarados em dados/GaloManager.tscn. Trava o estado atual (Node2D); f637 reescreve para Resource.

const CENA_CATALOGO := "res://dados/GaloManager.tscn"
const CENA_MENU := "res://menus/MenuIniciar.tscn"


# Conta os `[node ... parent="."]` do .tscn (filhos diretos do catalogo), lendo o texto da cena.
func _contar_racas_na_cena() -> int:
	var texto: String = FileAccess.get_file_as_string(CENA_CATALOGO)
	var total: int = 0
	for linha: String in texto.split("\n"):
		if linha.begins_with("[node ") and linha.contains(" parent="):
			total += 1
	return total


func _instanciar_catalogo() -> Node:
	var cena: PackedScene = load(CENA_CATALOGO) as PackedScene
	assert_not_null(cena, "cena do catalogo carrega")
	return autofree(cena.instantiate()) as Node


func test_catalogo_tem_as_racas_declaradas_na_cena() -> void:
	var esperado: int = _contar_racas_na_cena()
	assert_gt(esperado, 0, "a cena declara ao menos uma raca")
	assert_eq(GaloManager.get_child_count(), esperado, "racas do autoload = nos filhos de GaloManager.tscn")


func test_catalogo_remover_raca_da_copia_local_reprova_a_contagem() -> void:
	var copia: Node = _instanciar_catalogo()
	assert_eq(copia.get_child_count(), _contar_racas_na_cena(), "copia intacta bate com a cena")
	var removido: Node = copia.get_child(0)
	copia.remove_child(removido)
	removido.free()
	assert_ne(copia.get_child_count(), _contar_racas_na_cena(), "copia sem uma raca nao bate mais com a cena")


func test_get_galo_por_raca_resolve_cada_raca_da_cena() -> void:
	var copia: Node = _instanciar_catalogo()
	for filho: Node in copia.get_children():
		var modelo: Galo = filho as Galo
		assert_not_null(modelo, "no %s e um Galo" % filho.name)
		var nome_raca: String = modelo.get_raca()
		var resolvido: Galo = GaloManager.get_galo_por_raca(nome_raca)
		assert_not_null(resolvido, "get_galo_por_raca resolve a raca '%s'" % nome_raca)
		if resolvido != null:
			autofree(resolvido)
			assert_eq(resolvido.get_raca(), nome_raca, "raca resolvida e a pedida: '%s'" % nome_raca)


func test_get_galo_por_raca_nome_inexistente_devolve_null() -> void:
	var resolvido: Galo = GaloManager.get_galo_por_raca("Raca Que Nao Existe")
	assert_null(resolvido, "raca inexistente nao devolve galo algum")


func test_menu_iniciar_instancia_entra_na_arvore_e_roda_ready() -> void:
	var cena: PackedScene = load(CENA_MENU) as PackedScene
	assert_not_null(cena, "MenuIniciar.tscn carrega")
	var menu: Control = cena.instantiate() as Control
	assert_not_null(menu, "MenuIniciar instancia um Control")
	add_child_autofree(menu)
	assert_true(menu.is_inside_tree(), "MenuIniciar esta na arvore apos add_child")
	var dinheiro: Label = menu.get_node("Dinheiro") as Label
	assert_eq(dinheiro.text, "%.2f" % Dados.get_dinheiro(), "_ready preencheu o dinheiro")
	var infos: Panel = menu.get_node("Infos") as Panel
	assert_false(infos.visible, "painel de infos comeca fechado")
