extends GutTest
# f770 T4: assets da f760 importados para assets/composicao/ (mesmo subcaminho de export/).
# Lista hardcoded: as YAMLs de telas ficam fora do repo do jogo. Engrenagem (ui/icone-opcoes.png) NAO entra aqui (T5).

const RAIZ := "res://assets/composicao/"

## f-esteira revisao Rinha: 12 racas em icones/ (48x48) e retratos/ (96x96), png + json cada.
const PNGS: Array[String] = [
	"balcao/balcao.png",
	"icones/american_game_icone_galo.png",
	"icones/asil_icone_galo.png",
	"icones/brahma_icone_galo.png",
	"icones/e-galo_icone_galo.png",
	"icones/galo-sem-cabeça_icone_galo.png",
	"icones/galo_16_bits_icone_galo.png",
	"icones/galo_3d_icone_galo.png",
	"icones/hell_galo_icone_galo.png",
	"icones/plymouth_rock_icone_galo.png",
	"icones/rhode_island_red_icone_galo.png",
	"icones/shamo_icone_galo.png",
	"icones/índio_gigante_icone_galo.png",
	"icones/canela-preta_icone_galo.png",
	"icones/fantasma_prateado_icone_galo.png",
	"icones/galo_esquisito_icone_galo.png",
	"icones/gambá_icone_galo.png",
	"icones/leghorn_icone_galo.png",
	"icones/polonesa_icone_galo.png",
	"icones/silkie_icone_galo.png",
	"icones/frizzle_icone_galo.png",
	"icones/peloco_icone_galo.png",
	"icones/modern_game_icone_galo.png",
	"icones/serama_icone_galo.png",
	"icones/cochin_icone_galo.png",
	"icones/sultan_icone_galo.png",
	"icones/sussex_icone_galo.png",
	"icones/old_english_game_icone_galo.png",
	"icones/gigante_negro_icone_galo.png",
	"icones/barbuda_icone_galo.png",
	"icones/sumatra_icone_galo.png",
	"icones/onagadori_icone_galo.png",
	"icones/ayam_cemani_icone_galo.png",
	"icones/sweater_icone_galo.png", "icones/hatch_icone_galo.png", "icones/kelso_icone_galo.png",
	"icones/albany_icone_galo.png", "icones/roundhead_icone_galo.png", "icones/malaio_icone_galo.png",
	"icones/orpington_icone_galo.png", "icones/orpington_icone_galo_emissive.png",
	"icones/orpington_icone_galo_normal.png",
	"icones/new_hampshire_icone_galo.png", "icones/new_hampshire_icone_galo_emissive.png",
	"icones/new_hampshire_icone_galo_normal.png",
	"icones/australorp_icone_galo.png", "icones/australorp_icone_galo_emissive.png",
	"icones/australorp_icone_galo_normal.png",
	"icones/wyandotte_icone_galo.png", "icones/wyandotte_icone_galo_emissive.png",
	"icones/wyandotte_icone_galo_normal.png",
	"icones/marans_icone_galo.png", "icones/marans_icone_galo_emissive.png",
	"icones/marans_icone_galo_normal.png",
	"icones/caneludo_catole_icone_galo.png", "icones/caneludo_catole_icone_galo_emissive.png",
	"icones/caneludo_catole_icone_galo_normal.png",
	"icones/cornish_icone_galo.png", "icones/cornish_icone_galo_emissive.png", "icones/cornish_icone_galo_normal.png",
	"icones/bankiva_icone_galo.png", "icones/bankiva_icone_galo_emissive.png", "icones/bankiva_icone_galo_normal.png",
	"icones/phoenix_icone_galo.png", "icones/phoenix_icone_galo_emissive.png", "icones/phoenix_icone_galo_normal.png",
	"icones/sebright_icone_galo.png", "icones/sebright_icone_galo_emissive.png", "icones/sebright_icone_galo_normal.png",
	"icones/araucana_icone_galo.png", "icones/araucana_icone_galo_emissive.png", "icones/araucana_icone_galo_normal.png",
	"icones/ameraucana_icone_galo.png", "icones/ameraucana_icone_galo_emissive.png",
	"icones/ameraucana_icone_galo_normal.png",
	"icones/ganso_icone_galo.png", "icones/ganso_icone_galo_emissive.png", "icones/ganso_icone_galo_normal.png",
	"icones/gato_da_sorte_icone_galo.png", "icones/gato_da_sorte_icone_galo_emissive.png",
	"icones/gato_da_sorte_icone_galo_normal.png",
	"icones/raposa_icone_galo.png",
	"icones/índio_combatente_icone_galo.png",
	"ilustracoes/logo_empilhado.png",
	"ilustracoes/modo_aviario.png",
	"ilustracoes/modo_loja.png",
	"ilustracoes/modo_rei.png",
	"ilustracoes/modo_rinha.png",
	"laerte_retrato/laerte_retrato.png",
	"maneka_retrato/maneka_retrato.png",
	"racao_especial/racao_especial.png",
	"retratos/american_game_retrato_galo.png",
	"retratos/asil_retrato_galo.png",
	"retratos/brahma_retrato_galo.png",
	"retratos/e-galo_retrato_galo.png",
	"retratos/galo-sem-cabeça_retrato_galo.png",
	"retratos/galo_16_bits_retrato_galo.png",
	"retratos/galo_3d_retrato_galo.png",
	"retratos/hell_galo_retrato_galo.png",
	"retratos/plymouth_rock_retrato_galo.png",
	"retratos/rhode_island_red_retrato_galo.png",
	"retratos/shamo_retrato_galo.png",
	"retratos/índio_gigante_retrato_galo.png",
	"retratos/canela-preta_retrato_galo.png",
	"retratos/fantasma_prateado_retrato_galo.png",
	"retratos/galo_esquisito_retrato_galo.png",
	"retratos/gambá_retrato_galo.png",
	"retratos/leghorn_retrato_galo.png",
	"retratos/polonesa_retrato_galo.png",
	"retratos/silkie_retrato_galo.png",
	"retratos/frizzle_retrato_galo.png",
	"retratos/peloco_retrato_galo.png",
	"retratos/modern_game_retrato_galo.png",
	"retratos/serama_retrato_galo.png",
	"retratos/cochin_retrato_galo.png",
	"retratos/sultan_retrato_galo.png",
	"retratos/sussex_retrato_galo.png",
	"retratos/old_english_game_retrato_galo.png",
	"retratos/gigante_negro_retrato_galo.png",
	"retratos/barbuda_retrato_galo.png",
	"retratos/sumatra_retrato_galo.png",
	"retratos/onagadori_retrato_galo.png",
	"retratos/ayam_cemani_retrato_galo.png",
	"retratos/sweater_retrato_galo.png", "retratos/hatch_retrato_galo.png", "retratos/kelso_retrato_galo.png",
	"retratos/albany_retrato_galo.png", "retratos/roundhead_retrato_galo.png", "retratos/malaio_retrato_galo.png",
	"retratos/orpington_retrato_galo.png", "retratos/orpington_retrato_galo_emissive.png",
	"retratos/orpington_retrato_galo_normal.png",
	"retratos/new_hampshire_retrato_galo.png", "retratos/new_hampshire_retrato_galo_emissive.png",
	"retratos/new_hampshire_retrato_galo_normal.png",
	"retratos/australorp_retrato_galo.png", "retratos/australorp_retrato_galo_emissive.png",
	"retratos/australorp_retrato_galo_normal.png",
	"retratos/wyandotte_retrato_galo.png", "retratos/wyandotte_retrato_galo_emissive.png",
	"retratos/wyandotte_retrato_galo_normal.png",
	"retratos/marans_retrato_galo.png", "retratos/marans_retrato_galo_emissive.png",
	"retratos/marans_retrato_galo_normal.png",
	"retratos/caneludo_catole_retrato_galo.png", "retratos/caneludo_catole_retrato_galo_emissive.png",
	"retratos/caneludo_catole_retrato_galo_normal.png",
	"retratos/cornish_retrato_galo.png", "retratos/cornish_retrato_galo_emissive.png",
	"retratos/cornish_retrato_galo_normal.png",
	"retratos/bankiva_retrato_galo.png", "retratos/bankiva_retrato_galo_emissive.png",
	"retratos/bankiva_retrato_galo_normal.png",
	"retratos/phoenix_retrato_galo.png", "retratos/phoenix_retrato_galo_emissive.png",
	"retratos/phoenix_retrato_galo_normal.png",
	"retratos/sebright_retrato_galo.png", "retratos/sebright_retrato_galo_emissive.png",
	"retratos/sebright_retrato_galo_normal.png",
	"retratos/araucana_retrato_galo.png", "retratos/araucana_retrato_galo_emissive.png",
	"retratos/araucana_retrato_galo_normal.png",
	"retratos/ganso_retrato_galo.png", "retratos/ganso_retrato_galo_emissive.png",
	"retratos/ganso_retrato_galo_normal.png",
	"retratos/ameraucana_retrato_galo.png", "retratos/ameraucana_retrato_galo_emissive.png",
	"retratos/ameraucana_retrato_galo_normal.png",
	"retratos/gato_da_sorte_retrato_galo.png", "retratos/gato_da_sorte_retrato_galo_emissive.png",
	"retratos/gato_da_sorte_retrato_galo_normal.png",
	"retratos/raposa_retrato_galo.png",
	"retratos/índio_combatente_retrato_galo.png",
	"vendedor_retrato/vendedor_retrato.png",
	"viniboy_retrato/viniboy_retrato.png",
	"wendel_retrato/wendel_retrato.png",
	"wilk_retrato/wilk_retrato.png",
]

const JSONS: Array[String] = [
	"balcao/balcao.json",
	"icones/american_game_icone_galo.json",
	"icones/asil_icone_galo.json",
	"icones/brahma_icone_galo.json",
	"icones/e-galo_icone_galo.json",
	"icones/galo-sem-cabeça_icone_galo.json",
	"icones/galo_16_bits_icone_galo.json",
	"icones/galo_3d_icone_galo.json",
	"icones/hell_galo_icone_galo.json",
	"icones/plymouth_rock_icone_galo.json",
	"icones/rhode_island_red_icone_galo.json",
	"icones/shamo_icone_galo.json",
	"icones/índio_gigante_icone_galo.json",
	"icones/canela-preta_icone_galo.json",
	"icones/fantasma_prateado_icone_galo.json",
	"icones/galo_esquisito_icone_galo.json",
	"icones/gambá_icone_galo.json",
	"icones/leghorn_icone_galo.json",
	"icones/polonesa_icone_galo.json",
	"icones/silkie_icone_galo.json",
	"icones/frizzle_icone_galo.json",
	"icones/peloco_icone_galo.json",
	"icones/modern_game_icone_galo.json",
	"icones/serama_icone_galo.json",
	"icones/cochin_icone_galo.json",
	"icones/sultan_icone_galo.json",
	"icones/sussex_icone_galo.json",
	"icones/old_english_game_icone_galo.json",
	"icones/gigante_negro_icone_galo.json",
	"icones/barbuda_icone_galo.json",
	"icones/sumatra_icone_galo.json",
	"icones/onagadori_icone_galo.json",
	"icones/ayam_cemani_icone_galo.json",
	"icones/sweater_icone_galo.json", "icones/hatch_icone_galo.json", "icones/kelso_icone_galo.json",
	"icones/albany_icone_galo.json", "icones/roundhead_icone_galo.json", "icones/malaio_icone_galo.json", "icones/orpington_icone_galo.json",
	"icones/new_hampshire_icone_galo.json", "icones/australorp_icone_galo.json", "icones/wyandotte_icone_galo.json",
	"icones/marans_icone_galo.json", "icones/gato_da_sorte_icone_galo.json",
	"icones/caneludo_catole_icone_galo.json", "icones/cornish_icone_galo.json", "icones/bankiva_icone_galo.json",
	"icones/phoenix_icone_galo.json", "icones/sebright_icone_galo.json", "icones/araucana_icone_galo.json",
	"icones/ameraucana_icone_galo.json", "icones/ganso_icone_galo.json",
	"icones/raposa_icone_galo.json",
	"icones/índio_combatente_icone_galo.json",
	"laerte_retrato/laerte_retrato.json",
	"maneka_retrato/maneka_retrato.json",
	"racao_especial/racao_especial.json",
	"retratos/american_game_retrato_galo.json",
	"retratos/asil_retrato_galo.json",
	"retratos/brahma_retrato_galo.json",
	"retratos/e-galo_retrato_galo.json",
	"retratos/galo-sem-cabeça_retrato_galo.json",
	"retratos/galo_16_bits_retrato_galo.json",
	"retratos/galo_3d_retrato_galo.json",
	"retratos/hell_galo_retrato_galo.json",
	"retratos/plymouth_rock_retrato_galo.json",
	"retratos/rhode_island_red_retrato_galo.json",
	"retratos/shamo_retrato_galo.json",
	"retratos/índio_gigante_retrato_galo.json",
	"retratos/canela-preta_retrato_galo.json",
	"retratos/fantasma_prateado_retrato_galo.json",
	"retratos/galo_esquisito_retrato_galo.json",
	"retratos/gambá_retrato_galo.json",
	"retratos/leghorn_retrato_galo.json",
	"retratos/polonesa_retrato_galo.json",
	"retratos/silkie_retrato_galo.json",
	"retratos/frizzle_retrato_galo.json",
	"retratos/peloco_retrato_galo.json",
	"retratos/modern_game_retrato_galo.json",
	"retratos/serama_retrato_galo.json",
	"retratos/cochin_retrato_galo.json",
	"retratos/sultan_retrato_galo.json",
	"retratos/sussex_retrato_galo.json",
	"retratos/old_english_game_retrato_galo.json",
	"retratos/gigante_negro_retrato_galo.json",
	"retratos/barbuda_retrato_galo.json",
	"retratos/sumatra_retrato_galo.json",
	"retratos/onagadori_retrato_galo.json",
	"retratos/ayam_cemani_retrato_galo.json",
	"retratos/sweater_retrato_galo.json", "retratos/hatch_retrato_galo.json", "retratos/kelso_retrato_galo.json",
	"retratos/albany_retrato_galo.json", "retratos/roundhead_retrato_galo.json", "retratos/malaio_retrato_galo.json", "retratos/orpington_retrato_galo.json",
	"retratos/new_hampshire_retrato_galo.json", "retratos/australorp_retrato_galo.json",
	"retratos/wyandotte_retrato_galo.json", "retratos/marans_retrato_galo.json",
	"retratos/gato_da_sorte_retrato_galo.json",
	"retratos/caneludo_catole_retrato_galo.json", "retratos/cornish_retrato_galo.json",
	"retratos/bankiva_retrato_galo.json", "retratos/phoenix_retrato_galo.json",
	"retratos/sebright_retrato_galo.json", "retratos/araucana_retrato_galo.json",
	"retratos/ameraucana_retrato_galo.json", "retratos/ganso_retrato_galo.json",
	"retratos/raposa_retrato_galo.json",
	"retratos/índio_combatente_retrato_galo.json",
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


# D1 (f852): a largura do logo e medida pela TINTA (220 px = 45,8% de 480, aprovada pelo dono no portao da f859), nao pelo
# quadro do PNG (264x100): o quadro passaria com qualquer tinta ate 264.
const TINTA_LARGURA: float = 220.0
const TINTA_TOLERANCIA: float = 4.0
const LOGO_ALTURA_MAX: float = 100.0


func _tinta_do_png(imagem: Image) -> Rect2i:
	if imagem.is_compressed():
		imagem.decompress()
	return imagem.get_used_rect()


func _tinta_na_faixa(largura: float) -> bool:
	return absf(largura - TINTA_LARGURA) <= TINTA_TOLERANCIA


func test_c519_logo_empilhado_cabe_na_medida_do_criterio() -> void:
	var imagem := load(RAIZ + "ilustracoes/logo_empilhado.png") as Texture2D
	assert_not_null(imagem, "logo_empilhado.png nao carrega")
	var tinta := _tinta_do_png(imagem.get_image())
	assert_true(_tinta_na_faixa(float(tinta.size.x)), "C2223: tinta do logo_empilhado fora de 220 +-4 px (D1, 45,8%% de 480): %s" % str(tinta.size))
	assert_true(float(imagem.get_height()) <= LOGO_ALTURA_MAX, "altura do logo_empilhado acima de 100 px: %s" % str(imagem.get_size()))
	# Controle negativo: quadro 264x100 (o do logo) com a tinta fora da faixa (100 px) reprova; com 220 px passa.
	var fora := Image.create(264, 100, false, Image.FORMAT_RGBA8)
	fora.fill_rect(Rect2i(20, 0, 100, 100), Color(1, 1, 1, 1))
	var tinta_fora := _tinta_do_png(fora)
	assert_eq(tinta_fora.size.x, 100, "C2223: o controle mede a tinta (100), nao o quadro (264)")
	assert_false(_tinta_na_faixa(float(tinta_fora.size.x)), "C2223: quadro 264 com tinta de 100 px reprova")
	var dentro := Image.create(264, 100, false, Image.FORMAT_RGBA8)
	dentro.fill_rect(Rect2i(20, 0, 220, 100), Color(1, 1, 1, 1))
	assert_true(_tinta_na_faixa(float(_tinta_do_png(dentro).size.x)), "C2223: quadro 264 com tinta de 220 px passa")


func test_c521_menu_iniciar_aponta_logo_empilhado() -> void:
	var cena := load("res://menus/MenuIniciar.tscn")
	assert_not_null(cena, "MenuIniciar.tscn nao carrega")
	var fonte := FileAccess.get_file_as_string("res://menus/MenuIniciar.tscn")
	assert_true(fonte.find("assets/composicao/ilustracoes/logo_empilhado.png") >= 0, "C2225: MenuIniciar.tscn nao aponta para logo_empilhado.png")
	assert_eq(fonte.find("logo_compacto"), -1, "C2225: MenuIniciar.tscn voltou a citar logo_compacto (trocado na f852)")
	assert_true(load(RAIZ + "ilustracoes/logo_empilhado.png") is Texture2D, "logo_empilhado.png nao carrega como Texture2D")
