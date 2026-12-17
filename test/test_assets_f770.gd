extends GutTest
# f770 T4: assets da f760 importados para assets/composicao/ (mesmo subcaminho de export/).
# Lista hardcoded: as YAMLs de telas ficam fora do repo do jogo. Engrenagem (ui/icone-opcoes.png) NAO entra aqui (T5).

const RAIZ := "res://assets/composicao/"

const PNGS: Array[String] = [
	"balcao/balcao.png",
	"icones/brahma_icone_galo.png",
	"icones/rhode_island_red_icone_galo.png",
	"icones/shamo_icone_galo.png",
	"ilustracoes/logo_compacto.png",
	"ilustracoes/logo_empilhado.png",
	"ilustracoes/modo_aviario.png",
	"ilustracoes/modo_loja.png",
	"ilustracoes/modo_rei.png",
	"ilustracoes/modo_rinha.png",
	"laerte_retrato/laerte_retrato.png",
	"maneka_retrato/maneka_retrato.png",
	"racao_especial/racao_especial.png",
	"retratos/hell_galo_retrato_galo.png",
	"retratos/rhode_island_red_retrato_galo.png",
	"vendedor_retrato/vendedor_retrato.png",
	"viniboy_retrato/viniboy_retrato.png",
	"wendel_retrato/wendel_retrato.png",
	"wilk_retrato/wilk_retrato.png",
]

const JSONS: Array[String] = [
	"balcao/balcao.json",
	"icones/brahma_icone_galo.json",
	"icones/rhode_island_red_icone_galo.json",
	"icones/shamo_icone_galo.json",
	"laerte_retrato/laerte_retrato.json",
	"maneka_retrato/maneka_retrato.json",
	"racao_especial/racao_especial.json",
	"retratos/hell_galo_retrato_galo.json",
	"retratos/rhode_island_red_retrato_galo.json",
	"vendedor_retrato/vendedor_retrato.json",
	"viniboy_retrato/viniboy_retrato.json",
	"wendel_retrato/wendel_retrato.json",
	"wilk_retrato/wilk_retrato.json",
]


func _listar_recursivo(dir_path: String) -> Array[String]:
	var achados: Array[String] = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return achados
	dir.list_dir_begin()
	var nome := dir.get_next()
	while nome != "":
		if nome != "." and nome != "..":
			var caminho := dir_path.path_join(nome)
			if dir.current_is_dir():
				achados.append_array(_listar_recursivo(caminho))
			else:
				achados.append(caminho)
		nome = dir.get_next()
	dir.list_dir_end()
	return achados


func test_c345_caminhos_das_yamls_carregam_como_texture2d() -> void:
	for relativo in PNGS:
		var caminho := RAIZ + relativo
		assert_true(ResourceLoader.exists(caminho), "arquivo ausente em assets/composicao: %s" % caminho)
		if not ResourceLoader.exists(caminho):
			continue
		var recurso := load(caminho)
		assert_true(recurso is Texture2D, "nao carrega como Texture2D nao nula: %s" % caminho)


func test_c346_composicao_tem_so_os_arquivos_da_lista() -> void:
	var dados: Array[String] = []
	for caminho in _listar_recursivo(RAIZ):
		if caminho.ends_with(".import") or caminho.ends_with(".uid"):
			continue
		dados.append(caminho.trim_prefix(RAIZ))
	var esperados: Array[String] = []
	esperados.append_array(PNGS)
	esperados.append_array(JSONS)
	assert_eq(dados.size(), esperados.size(), "contagem de arquivos de dado em assets/composicao (esperado %d)" % esperados.size())
	for achado in dados:
		assert_true(esperados.has(achado), "arquivo fora da lista em assets/composicao: %s" % achado)
	for esperado in esperados:
		assert_true(dados.has(esperado), "arquivo da lista ausente em assets/composicao: %s" % esperado)


# Mede o quadro do PNG (264x100), nao a tinta: a tinta tem 220 px (46% de 480), aprovada pelo dono no portao da f859.
func test_c519_logo_empilhado_cabe_na_medida_do_criterio() -> void:
	var imagem := load(RAIZ + "ilustracoes/logo_empilhado.png") as Texture2D
	var tamanho := imagem.get_size() if imagem != null else Vector2.ZERO
	assert_between(tamanho.x, 240.0, 288.0, "largura do logo_empilhado fora de 240..288 px: %s" % str(tamanho))
	assert_true(tamanho.y <= 100.0, "altura do logo_empilhado acima de 100 px: %s" % str(tamanho))


func test_c521_menu_iniciar_segue_com_logo_compacto() -> void:
	var cena := load("res://menus/MenuIniciar.tscn")
	assert_not_null(cena, "MenuIniciar.tscn nao carrega")
	var fonte := FileAccess.get_file_as_string("res://menus/MenuIniciar.tscn")
	assert_true(fonte.find("assets/composicao/ilustracoes/logo_compacto.png") >= 0, "MenuIniciar.tscn deixou de apontar para logo_compacto.png (troca e da f852)")
	assert_true(load(RAIZ + "ilustracoes/logo_compacto.png") is Texture2D, "logo_compacto.png nao carrega como Texture2D")
