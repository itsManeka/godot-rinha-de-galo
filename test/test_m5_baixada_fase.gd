extends GutTest

# M5: a fase 6 (Baixada do Metal) ligada depois da Estrada Velha: lutas, falas, fundos, fim provisorio e a Arena.

const TELA: GDScript = preload("res://campanha/CampanhaTela.gd")
const RACAS: PackedStringArray = ["Sweater", "Hatch", "Kelso", "Albany", "Roundhead"]


func _campanha() -> CampanhaDef:
	return CampanhaDef.padrao()


func _baixada() -> BairroDef:
	return Campanha.bairro_por_id(_campanha(), "baixada_metal")


func _feitas_ate(ate: String) -> PackedStringArray:
	var feitas: PackedStringArray = []
	for bairro: BairroDef in _campanha().bairros:
		for luta: LutaDef in bairro.lutas:
			feitas.append(luta.id)
		if bairro.id == ate:
			break
	return feitas


func test_a_baixada_vem_depois_da_estrada_e_e_a_fase_6() -> void:
	assert_eq(Campanha.bairro_seguinte(_campanha(), Campanha.bairro_por_id(_campanha(), "estrada_velha")).id, "baixada_metal")
	assert_eq(int(Campanha.NUMERO_DA_FASE["baixada_metal"]), 6)
	assert_eq(_baixada().regra_ringue, RegraRingue.AMPLIFICADORES)
	assert_false(ArteRingue.e_padrao(_baixada().ringue))
	assert_eq(_baixada().fundo_encerramento, "estudio")
	assert_eq(GranjaRegras.teto_da_fase(6), 4, "teto de estrutura 4 na fase 6")


func test_cinco_lutas_e_o_maneka() -> void:
	var lutas: Array[LutaDef] = _baixada().lutas
	assert_eq(lutas.size(), 6)
	for i: int in 5:
		assert_eq(lutas[i].raca, RACAS[i])
		assert_between(lutas[i].cache, 120.0, 200.0)
		assert_true(lutas[i].rival_com_canto and lutas[i].rival_com_dom, lutas[i].id)
	var maneka: LutaDef = lutas[5]
	assert_eq(maneka.id, Campanha.LUTA_DO_MANEKA)
	assert_true(maneka.chefe)
	assert_eq(maneka.raca, "HellGalo")
	assert_eq(maneka.truque, TruqueChefe.NOTAS)
	assert_eq(maneka.premio_ovo, "chefe:HellGalo")
	assert_true(Ovos.valido(maneka.premio_ovo))
	assert_eq(maneka.falas_antes[0], "@fundo:estudio")


func test_tigrinho_na_introducao_da_oferta_e_fim_provisorio() -> void:
	assert_eq(_baixada().oferta_tigrinho.size(), 2)
	assert_true(_campanha().fim_por_enquanto[0].contains("Alpha Zero"))


func test_a_arena_mostra_a_inscricao_so_depois_do_maneka() -> void:
	var campanha: CampanhaDef = _campanha()
	var arena: int = campanha.mapa_ids.find(Campanha.PONTO_DA_ARENA)
	assert_false(TELA.inscrito_no_ponto(campanha, arena, _feitas_ate("estrada_velha")))
	assert_true(TELA.inscrito_no_ponto(campanha, arena, _feitas_ate("baixada_metal")))
	assert_true(TELA.texto_do_bairro(campanha, arena, _feitas_ate("baixada_metal")).contains("inscrito"))


func test_as_racas_novas_tem_dom_familia_e_entram_na_banca() -> void:
	for raca: String in ["Sweater", "Hatch", "Kelso", "Albany", "Roundhead", "Malaio"]:
		var galo: Galo = GaloManager.get_galo_por_raca(raca)
		assert_not_null(galo, raca)
		assert_true(Dom.tem(raca), raca)
		assert_ne(galo.familia, "", raca)
		assert_true(ResourceLoader.exists(galo.modelo), raca)
	assert_true(BancaRegras.racas_da_historia(5, PackedStringArray()).has("Malaio"))
	assert_false(BancaRegras.racas_da_historia(5, PackedStringArray()).has("Sweater"))
	assert_true(BancaRegras.racas_da_historia(6, PackedStringArray()).has("Sweater"))
