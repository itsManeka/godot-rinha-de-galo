extends GutTest

# M5: a fase 7 (Arena Alpha Zero) ligada depois da Baixada: lutas, falas, oferta, fim provisorio, mapa e Orpington.

const TELA: GDScript = preload("res://campanha/CampanhaTela.gd")
const CONCLUIDA: GDScript = preload("res://menus/LutaConcluida.gd")


func _campanha() -> CampanhaDef:
	return CampanhaDef.padrao()


func _arena() -> BairroDef:
	return Campanha.bairro_por_id(_campanha(), "arena_alpha_zero")


func _feitas_ate(ate: String) -> PackedStringArray:
	var feitas: PackedStringArray = []
	for bairro: BairroDef in _campanha().bairros:
		for luta: LutaDef in bairro.lutas:
			feitas.append(luta.id)
		if bairro.id == ate:
			break
	return feitas


func test_a_arena_vem_depois_da_baixada_e_e_um_torneio() -> void:
	assert_eq(Campanha.bairro_seguinte(_campanha(), Campanha.bairro_por_id(_campanha(), "baixada_metal")).id, "arena_alpha_zero")
	assert_eq(int(Campanha.NUMERO_DA_FASE["arena_alpha_zero"]), 7)
	assert_eq(_arena().regra_ringue, RegraRingue.TORNEIO)
	assert_false(ArteRingue.e_padrao(_arena().ringue))
	for fundo: String in ["arena", "camarote"]:
		assert_true(ResourceLoader.exists(Campanha.caminho_do_fundo(fundo)), fundo)
	assert_eq(GranjaRegras.teto_da_fase(7), 5, "o torneio leva o teto das estruturas a 5")


func test_cinco_lutas_e_o_laerte() -> void:
	var lutas: Array[LutaDef] = _arena().lutas
	assert_eq(lutas.size(), 6)
	var adversarios: PackedStringArray = []
	var truques: PackedStringArray = []
	for luta: LutaDef in lutas:
		adversarios.append(luta.adversario)
		truques.append(luta.truque)
		assert_not_null(GaloManager.get_galo_por_raca(luta.raca), luta.id)
	assert_eq(adversarios, PackedStringArray(["Tião Marmita", "Rei dos Mendigos", "Dona Neide", "Mascarado Prateado", "Ruan Bicudo", "Laerte"]))
	assert_eq(truques, PackedStringArray(["manjado", "fantasia", "", "mascarado", "turbo", "quina"]))
	var laerte: LutaDef = lutas[5]
	assert_true(laerte.chefe)
	assert_eq(laerte.raca, "Galo 3D")
	assert_eq(laerte.premio_ovo, "chefe:Galo 3D")
	assert_true(Ovos.valido(laerte.premio_ovo))
	assert_eq(laerte.falas_antes[0], "@fundo:camarote")


func test_o_encerramento_passa_pela_oferta_e_so_depois_vem_o_fim() -> void:
	var feitas: PackedStringArray = _feitas_ate("arena_alpha_zero")
	var laerte: LutaDef = _arena().lutas[5]
	var roteiro: Dictionary = Campanha.roteiro_apos_luta(_campanha(), laerte, true, true, feitas, PackedStringArray(), true)
	var antes: PackedStringArray = roteiro["falas"]
	assert_true("\n".join(antes).contains("ALPHA ZERO!"))
	assert_false("\n".join(antes).contains("Torre da Fortuna chega"), "o fim provisorio fica para depois da oferta")
	assert_eq(_arena().oferta_tigrinho.size(), 2)
	var depois: PackedStringArray = CONCLUIDA.falas_depois_da_oferta(_campanha(), _arena(), feitas)
	assert_eq(depois[0], "TIGRINHO: RECUSA REGISTRADA. QUE PENA.")
	assert_true(depois.has("Ficha 22."))
	assert_eq(depois[depois.size() - 1], _campanha().fim_por_enquanto[_campanha().fim_por_enquanto.size() - 1])


func test_o_mapa_marca_o_campeao_so_depois_do_laerte() -> void:
	var campanha: CampanhaDef = _campanha()
	var arena: int = campanha.mapa_ids.find(Campanha.PONTO_DA_ARENA)
	assert_false(TELA.campeao_no_ponto(campanha, arena, _feitas_ate("baixada_metal")))
	assert_true(TELA.campeao_no_ponto(campanha, arena, _feitas_ate("arena_alpha_zero")))
	assert_true(TELA.texto_do_bairro(campanha, arena, _feitas_ate("arena_alpha_zero")).contains("cinturão"))
	var tudo: PackedStringArray = _feitas_ate("arena_alpha_zero")
	assert_eq(Classe.do_progresso(campanha, tudo, tudo, PackedStringArray()), Classe.ALPHA)


func test_a_orpington_tem_dom_e_entra_na_banca_na_fase_7() -> void:
	var galo: Galo = GaloManager.get_galo_por_raca("Orpington")
	assert_not_null(galo)
	assert_eq(galo.tamanho, 1.15)
	assert_eq(Dom.nome("Orpington"), "Galo de feira")
	assert_true(ResourceLoader.exists(galo.modelo))
	assert_true(BancaRegras.racas_da_historia(7, PackedStringArray()).has("Orpington"))
	assert_false(BancaRegras.racas_da_historia(6, PackedStringArray()).has("Orpington"))


func test_a_tontura_da_orpington_sobe_devagar_so_no_comeco() -> void:
	var visual_antes: bool = Lutador.sem_visual
	Lutador.sem_visual = true
	var galo: Lutador = autofree(Lutador.new())
	galo.configurar(GaloManager.get_galo_por_raca("Orpington"), Controlador.new(), Balanceamento.padrao())
	galo.aplicar_conexao(Conexao.NIVEL_GARRA, true, false)
	assert_eq(galo.valor_do_dom(Dom.TONTURA_NO_COMECO), 0.75)
	Lutador.sem_visual = visual_antes
