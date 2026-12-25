extends GutTest

# Regras puras da campanha (`Campanha`) e integridade dos dados (`dados/campanha/`).

var campanha: CampanhaDef


func before_each() -> void:
	campanha = CampanhaDef.padrao()


func _ids(bairro: BairroDef) -> PackedStringArray:
	var ids: PackedStringArray = []
	for luta: LutaDef in bairro.lutas:
		ids.append(luta.id)
	return ids


func test_dados_da_campanha_sao_validos() -> void:
	assert_gt(campanha.bairros.size(), 0, "ha pelo menos um bairro")
	assert_gt(campanha.prologo.size(), 0, "ha prologo")
	var vistos: PackedStringArray = []
	for bairro: BairroDef in campanha.bairros:
		assert_ne(bairro.nome, "", "bairro tem nome")
		assert_gt(bairro.lutas.size(), 0, "bairro %s tem lutas" % bairro.nome)
		for i: int in bairro.lutas.size():
			var luta: LutaDef = bairro.lutas[i]
			assert_false(vistos.has(luta.id), "id unico: %s" % luta.id)
			vistos.append(luta.id)
			assert_not_null(GaloManager.get_galo_por_raca(luta.raca), "raca do catalogo: %s" % luta.raca)
			assert_between(luta.nivel_ia, NivelIA.MINIMO, NivelIA.MAXIMO, "nivel da IA valido: %s" % luta.id)
			assert_gt(luta.cache, 0.0, "luta paga cache: %s" % luta.id)
			assert_ne(luta.adversario, "", "luta tem adversario: %s" % luta.id)
			# A fase de luta unica (beco, o tutorial) nao tem chefe; nas demais a ultima luta e o chefe.
			# No Centrao a luta extra com o Ruan vem depois do chefe.
			var posicao_do_chefe: int = bairro.lutas.size() - (2 if bairro.id == "centrao" else 1)
			var chefe_esperado: bool = bairro.lutas.size() > 1 and i == posicao_do_chefe
			assert_eq(luta.chefe, chefe_esperado, "chefe na ultima luta (no Centrao, a penultima): %s" % luta.id)
			if luta.premio_raca != "":
				assert_not_null(GaloManager.get_galo_por_raca(luta.premio_raca), "premio do catalogo: %s" % luta.id)


func test_falas_cabem_na_caixa() -> void:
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
	for bruta: String in todas:
		var partes: Dictionary = Campanha.fala(bruta)
		var texto: String = partes["texto"]
		assert_lte(texto.length(), 80, "fala com ate 80 caracteres: %s" % bruta)


func test_proxima_luta_segue_a_ordem() -> void:
	var ordem: PackedStringArray = []
	for bairro: BairroDef in campanha.bairros:
		ordem.append_array(_ids(bairro))
	var vencidas: PackedStringArray = []
	for i: int in ordem.size():
		assert_eq(Campanha.proxima_luta(campanha, vencidas).id, ordem[i], "luta %d da ordem e a proxima" % i)
		vencidas.append(ordem[i])
	assert_null(Campanha.proxima_luta(campanha, vencidas), "depois da ultima nao ha proxima")


func test_campanha_concluida_nao_tem_proxima() -> void:
	var todas: PackedStringArray = []
	for bairro: BairroDef in campanha.bairros:
		todas.append_array(_ids(bairro))
	assert_null(Campanha.proxima_luta(campanha, todas))
	assert_true(Campanha.concluida(campanha, todas))
	assert_false(Campanha.concluida(campanha, PackedStringArray()))


func test_progresso_do_bairro() -> void:
	var bairro: BairroDef = campanha.bairros[0]
	assert_eq(Campanha.progresso_do_bairro(bairro, PackedStringArray()), Vector2i(0, bairro.lutas.size()))
	var vencidas: PackedStringArray = [bairro.lutas[0].id, "de_outro_bairro"]
	assert_eq(Campanha.progresso_do_bairro(bairro, vencidas), Vector2i(1, bairro.lutas.size()))


func test_bairro_da_luta_e_luta_por_id() -> void:
	var bairro: BairroDef = campanha.bairros[1]
	var luta: LutaDef = bairro.lutas[1]
	assert_eq(Campanha.bairro_da_luta(campanha, luta), bairro)
	assert_null(Campanha.bairro_da_luta(campanha, null))
	assert_eq(Campanha.luta_por_id(campanha, luta.id), luta)
	assert_null(Campanha.luta_por_id(campanha, "nao_existe"))


func test_primeiro_bairro_esta_sempre_aberto() -> void:
	assert_true(Campanha.bairro_aberto(campanha, campanha.bairros[0], PackedStringArray()))


func test_bairro_seguinte_abre_so_com_o_anterior_vencido() -> void:
	var a: BairroDef = BairroDef.new()
	a.id = "a"
	var luta_a: LutaDef = LutaDef.new()
	luta_a.id = "a1"
	a.lutas = [luta_a]
	var b: BairroDef = BairroDef.new()
	b.id = "b"
	var luta_b: LutaDef = LutaDef.new()
	luta_b.id = "b1"
	b.lutas = [luta_b]
	var duas: CampanhaDef = CampanhaDef.new()
	duas.bairros = [a, b]
	assert_false(Campanha.bairro_aberto(duas, b, PackedStringArray()))
	assert_true(Campanha.bairro_aberto(duas, b, PackedStringArray(["a1"])))
	assert_eq(Campanha.proxima_luta(duas, PackedStringArray(["a1"])), luta_b)


func test_fala_com_nome_e_narracao() -> void:
	assert_eq(Campanha.fala("DONA NEIDE: Bom dia."), {"quem": "DONA NEIDE", "texto": "Bom dia."})
	assert_eq(Campanha.fala("O galo cantou."), {"quem": "", "texto": "O galo cantou."})
	assert_eq(
		Campanha.fala("Ele disse: vai chover."), {"quem": "", "texto": "Ele disse: vai chover."},
		"dois pontos no meio de narracao nao vira nome"
	)


func test_progresso_do_save_valida_campos() -> void:
	var id_bom: String = campanha.bairros[0].lutas[0].id
	var lido: Dictionary = Campanha.progresso_de_dicionario(
		{"vencidas": [id_bom, id_bom, "fantasma", 7], "fama": -3.0, "prologo_visto": true}, campanha
	)
	assert_eq(lido["vencidas"], PackedStringArray([id_bom]), "descarta desconhecido, repetido e nao texto")
	assert_eq(lido["fama"], 0, "fama negativa vira 0")
	assert_true(lido["prologo_visto"])


func test_progresso_do_save_ausente_ou_invalido_e_zerado() -> void:
	for bruto: Variant in [null, "x", 3, [], {"vencidas": "x", "fama": "y", "prologo_visto": 1}]:
		var lido: Dictionary = Campanha.progresso_de_dicionario(bruto, campanha)
		assert_eq(lido["vencidas"], PackedStringArray())
		assert_eq(lido["fama"], 0)
		assert_false(lido["prologo_visto"])


func test_progresso_ida_e_volta() -> void:
	var id_bom: String = campanha.bairros[0].lutas[0].id
	var d: Dictionary = Campanha.progresso_para_dicionario(PackedStringArray([id_bom]), 9, true)
	var texto: String = JSON.stringify(d)
	var lido: Dictionary = Campanha.progresso_de_dicionario(JSON.parse_string(texto), campanha)
	assert_eq(lido["vencidas"], PackedStringArray([id_bom]))
	assert_eq(lido["fama"], 9)
	assert_true(lido["prologo_visto"])
