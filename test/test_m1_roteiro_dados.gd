extends GutTest

# M1 (roteiro novo): integridade dos dados do roteiro (`dados/campanha/`): falas (tamanho e formato), fundos, retratos,
# racas, premios de ovo, truques, ringues e regras, e ids unicos. Le so o dado, nao muda estado.

var campanha: CampanhaDef


func before_each() -> void:
	campanha = CampanhaDef.padrao()


func _todas_as_falas() -> PackedStringArray:
	var todas: PackedStringArray = []
	todas.append_array(campanha.prologo)
	todas.append_array(campanha.fim_por_enquanto)
	for bairro: BairroDef in campanha.bairros:
		todas.append_array(bairro.introducao)
		todas.append_array(bairro.encerramento_vitoria)
		todas.append_array(bairro.encerramento_derrota)
		todas.append_array(bairro.oferta_tigrinho)
		for luta: LutaDef in bairro.lutas:
			todas.append_array(luta.falas_antes)
			todas.append_array(luta.falas_depois)
	return todas


func _todas_as_lutas() -> Array[LutaDef]:
	var lutas: Array[LutaDef] = []
	for bairro: BairroDef in campanha.bairros:
		lutas.append_array(bairro.lutas)
	return lutas


func test_toda_fala_tem_nome_curto_texto_curto_e_formato_certo() -> void:
	for bruta: String in _todas_as_falas():
		var partes: Dictionary = Campanha.fala(bruta)
		if partes.has("fundo"):
			continue
		var quem: String = partes["quem"]
		var texto: String = partes["texto"]
		assert_lte(quem.length(), 24, "nome com ate 24 caracteres: %s" % bruta)
		assert_lte(texto.length(), 80, "texto com ate 80 caracteres: %s" % bruta)
		if quem != "":
			assert_true(bruta.begins_with(quem + ": "), "formato QUEM: texto: %s" % bruta)


func test_todo_fundo_de_fala_e_de_fase_existe_como_arte() -> void:
	for bruta: String in _todas_as_falas():
		var partes: Dictionary = Campanha.fala(bruta)
		if partes.has("fundo"):
			var id_fundo: String = partes["fundo"]
			assert_true(ResourceLoader.exists(Campanha.caminho_do_fundo(id_fundo)), "fundo da diretiva existe: %s" % bruta)
	for bairro: BairroDef in campanha.bairros:
		if bairro.fundo != "":
			assert_true(ResourceLoader.exists(Campanha.caminho_do_fundo(bairro.fundo)), "fundo da fase existe: %s" % bairro.id)
		if bairro.fundo_encerramento != "":
			assert_true(
				ResourceLoader.exists(Campanha.caminho_do_fundo(bairro.fundo_encerramento)),
				"fundo do encerramento existe: %s" % bairro.id
			)
	assert_true(ResourceLoader.exists(Campanha.caminho_do_fundo(campanha.fundo_prologo)), "fundo do prologo existe")
	assert_true(ResourceLoader.exists(Campanha.caminho_do_fundo(campanha.fundo_granja)), "fundo da granja existe")


func test_todo_nome_de_retrato_tem_o_png() -> void:
	for nome: String in Retratos.POR_NOME:
		assert_true(ResourceLoader.exists(Retratos.PASTA + Retratos.arquivo(nome, "") + ".png"), "retrato de %s" % nome)
	assert_true(ResourceLoader.exists(Retratos.PASTA + Retratos.arquivo(Retratos.QUEM_JOGADOR, "f") + ".png"), "retrato da protagonista")
	for bruta: String in _todas_as_falas():
		var quem: String = Campanha.fala(bruta)["quem"]
		if Retratos.POR_NOME.has(quem):
			assert_true(
				ResourceLoader.exists(Retratos.PASTA + Retratos.arquivo(quem, "") + ".png"),
				"quem fala tem retrato: %s" % quem
			)


func test_toda_raca_de_luta_existe_no_catalogo() -> void:
	for luta: LutaDef in _todas_as_lutas():
		assert_not_null(GaloManager.get_galo_por_raca(luta.raca), "raca da luta %s no catalogo: %s" % [luta.id, luta.raca])
		if luta.premio_raca != "":
			assert_not_null(GaloManager.get_galo_por_raca(luta.premio_raca), "premio da luta %s no catalogo" % luta.id)
		if luta.galo_obrigatorio != "":
			assert_not_null(GaloManager.get_galo_por_raca(luta.galo_obrigatorio), "galo obrigatorio da luta %s no catalogo" % luta.id)


func test_todo_premio_de_ovo_passa_na_validacao() -> void:
	for luta: LutaDef in _todas_as_lutas():
		if luta.premio_ovo != "":
			assert_true(Ovos.valido(luta.premio_ovo), "premio_ovo valido na luta %s: %s" % [luta.id, luta.premio_ovo])


func test_ids_de_luta_e_de_fase_sao_unicos() -> void:
	var ids_luta: Dictionary = {}
	for luta: LutaDef in _todas_as_lutas():
		assert_false(ids_luta.has(luta.id), "id de luta unico: %s" % luta.id)
		ids_luta[luta.id] = true
	var ids_fase: Dictionary = {}
	for bairro: BairroDef in campanha.bairros:
		assert_false(ids_fase.has(bairro.id), "id de fase unico: %s" % bairro.id)
		ids_fase[bairro.id] = true
	var ids_mapa: Dictionary = {}
	for id_mapa: String in campanha.mapa_ids:
		assert_false(ids_mapa.has(id_mapa), "id do mapa unico: %s" % id_mapa)
		ids_mapa[id_mapa] = true
	assert_eq(campanha.mapa_nomes.size(), campanha.mapa_pontos.size(), "um nome por ponto do mapa")
	assert_eq(campanha.mapa_nomes.size(), campanha.mapa_ids.size(), "um id por ponto do mapa")


func test_truque_de_cada_luta_e_conhecido_pelo_criar() -> void:
	for luta: LutaDef in _todas_as_lutas():
		if luta.truque != "":
			assert_not_null(TruqueChefe.criar(luta.truque), "truque da luta %s conhecido: %s" % [luta.id, luta.truque])


func test_ringue_e_regra_de_cada_fase_sao_conhecidos() -> void:
	for bairro: BairroDef in campanha.bairros:
		if bairro.ringue != "":
			assert_false(ArteRingue.e_padrao(bairro.ringue), "ringue da fase %s conhecido: %s" % [bairro.id, bairro.ringue])
		if bairro.regra_ringue != "":
			assert_true(
				[
					RegraRingue.MATO, RegraRingue.TORCIDA, RegraRingue.ESCURO, RegraRingue.AMPLIFICADORES,
					RegraRingue.TORNEIO, RegraRingue.TORRE,
				].has(bairro.regra_ringue),
				"regra do ringue da fase %s conhecida" % bairro.id
			)
		for o_que: String in bairro.abre:
			assert_true(
				[Campanha.ABRE_GRANJA, Campanha.ABRE_MAPA, Campanha.ABRE_CHOCADEIRA].has(o_que),
				"o que a fase %s abre e conhecido: %s" % [bairro.id, o_que]
			)
