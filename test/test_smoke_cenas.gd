extends GutTest

# Smoke de cena (MenuIniciar), Galo (Resource) e catalogo de racas carregado no boot (GaloManager, autoload sem cena).
# O catalogo completo (tabela de atributos, sorteio) e coberto em test_galo_catalogo.gd.

const CENA_MENU := "res://menus/MenuIniciar.tscn"
const RACAS_NO_CATALOGO := 40


func test_C68_galo_new_e_resource_sem_arvore_com_defaults() -> void:
	var galo: Galo = Galo.new()
	var objeto: Object = galo
	assert_true(objeto is Resource, "Galo e Resource")
	assert_false(objeto is Node, "Galo nao e Node")
	assert_eq(galo.get_tamanho(), 1.0, "tamanho padrao")
	assert_eq(galo.get_velocidade_maxima(), 80, "velocidade padrao")
	assert_eq(galo.get_forca(), 100, "forca padrao")
	assert_eq(galo.get_resistencia(), 20, "resistencia padrao")
	galo.raca = "Teste"
	assert_eq(galo.get_raca(), "Teste", "get_raca devolve a raca")


func test_C68_galo_duplicate_e_independente_do_original() -> void:
	var original: Galo = Galo.new()
	original.raca = "Original"
	var copia: Galo = original.duplicate() as Galo
	assert_ne(copia, original, "copia e outra instancia")
	copia.raca = "Copia"
	copia.forca = 999
	assert_eq(original.get_raca(), "Original", "mudar a copia nao muda a raca do original")
	assert_eq(original.get_forca(), 100, "mudar a copia nao muda a forca do original")


func test_C69_catalogo_ja_tem_as_racas_e_dados_acha_o_galo_no_catalogo() -> void:
	assert_eq(GaloManager.catalogo.size(), RACAS_NO_CATALOGO, "catalogo do autoload tem %d racas" % RACAS_NO_CATALOGO)
	var galos: Array[Galo] = Dados.get_galos()
	assert_gt(galos.size(), 0, "Dados tem galo inicial")
	# Sem depender da raca exata (o save de outros testes pode trocar o galo inicial): o galo de Dados existe no catalogo
	assert_not_null(GaloManager.get_galo_por_raca(galos[0].get_raca()), "Dados._ready achou a raca no catalogo ja carregado")


func test_get_galo_por_raca_resolve_cada_raca_do_catalogo() -> void:
	for modelo: Galo in GaloManager.catalogo:
		var nome_raca: String = modelo.get_raca()
		var resolvido: Galo = GaloManager.get_galo_por_raca(nome_raca)
		assert_not_null(resolvido, "get_galo_por_raca resolve a raca '%s'" % nome_raca)
		if resolvido != null:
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
	assert_eq(dinheiro.text, Formato.dinheiro(Dados.get_dinheiro()), "_ready preencheu o dinheiro")
