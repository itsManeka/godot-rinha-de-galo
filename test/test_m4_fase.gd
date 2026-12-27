extends GutTest

# M4: a fase 3 (Vila Pintinho) pelo roteiro (cinco lutas e o chefe, falas, cache Delta), a ficha do Sindicato, a
# migracao de quem ja tinha passado da Vila e a Classe derivada do progresso.

const IDS: Array[String] = ["vila_seu_ze", "vila_tonhao", "vila_zuleide", "vila_juninho", "vila_kelly", "vila_wendel"]


func _vila() -> BairroDef:
	return Campanha.bairro_por_id(CampanhaDef.padrao(), "vila_pintinho")


func test_fase_3_tem_os_cinco_adversarios_na_ordem_do_roteiro_e_o_wendel_no_fim() -> void:
	var lutas: Array = _vila().lutas
	assert_eq(lutas.size(), 6)
	var adversarios: Array[String] = [
		"Seu Zé do Boteco", "Tonhão do Gás", "Vó Zuleide do Crochê", "Juninho do Lava-Rápido", "Kelly da Feira", "Wendel",
	]
	var racas: Array[String] = ["Plymouth Rock", "Brahma", "Silkie", "Frizzle", "American Game", "Galo 16 Bits"]
	var nivel_antes: int = 0
	for i: int in 6:
		var luta: LutaDef = lutas[i]
		assert_eq(luta.id, IDS[i])
		assert_eq(luta.adversario, adversarios[i])
		assert_eq(luta.raca, racas[i])
		assert_between(luta.cache, 30.0, 50.0, "%s: cache Delta" % luta.id)
		assert_eq(luta.chefe, i == 5)
		assert_false(luta.dica.is_empty(), "%s: o que a luta ensina" % luta.id)
		if i < 5:
			assert_gte(luta.nivel_ia, nivel_antes, "dificuldade nao cai ate a Kelly")
			nivel_antes = luta.nivel_ia


func test_falas_de_antes_e_depois_sao_as_do_roteiro() -> void:
	var lutas: Array = _vila().lutas
	assert_eq(Array((lutas[2] as LutaDef).falas_antes), ["VÓ ZULEIDE: Fiz um casaquinho para ele. Luta melhor agasalhado."])
	assert_eq(Array((lutas[2] as LutaDef).falas_depois), ["VÓ ZULEIDE: Vou fazer um para o seu. Qual é o número da canela?"])
	assert_eq(Array((lutas[3] as LutaDef).falas_antes), ["JUNINHO: Meu Galo sai daqui brilhando. O seu sai voando."])
	assert_eq(Array((lutas[3] as LutaDef).falas_depois), ["JUNINHO: Deu perda total. O seguro não cobre Galo."])
	var wendel: LutaDef = lutas[5]
	assert_eq(wendel.truque, TruqueChefe.CONTINUE)
	assert_eq(wendel.premio_ovo, "chefe:Galo 16 Bits")
	assert_true(wendel.falas_antes.has("WENDEL: Regra da casa: eu tenho um continue. Você não. A vida é assim."))
	for luta: LutaDef in lutas:
		var falas: Array = Array(luta.falas_antes) + Array(luta.falas_depois)
		for fala: String in falas:
			assert_false(fala.begins_with("NARRADOR"), "%s: sem fala fora do roteiro" % luta.id)


func test_introducao_e_encerramento_do_roteiro_com_a_ficha_depois_do_fiscal() -> void:
	var vila: BairroDef = _vila()
	var intro: Array = Array(vila.introducao)
	assert_eq(intro[0], "DONA NEIDE: Então você é o do beco. Aqui a fofoca chega antes da pessoa.")
	var ficha: int = intro.find("@ficha:delta")
	assert_gt(ficha, 0)
	assert_string_contains(str(intro[ficha - 1]), "Classe Delta. Número 13.")
	assert_eq(intro[intro.size() - 1], "RUAN BICUDO: Não, eu não luto com você. Lutar com Zero dá azar.")
	assert_string_contains(str(vila.encerramento_vitoria[0]), "Classe Gama")
	assert_string_contains(str(vila.oferta_tigrinho[0]), "DOBRAR ESSE PRÊMIO")


func test_dialogo_separa_a_ficha_como_cartao_e_nao_como_fala() -> void:
	var partes: Array = (load("res://campanha/Dialogo.gd") as GDScript).call(
		"separar_falas", PackedStringArray(["@ficha:delta", "GALO: ..."]), "boteco"
	)
	assert_eq(partes.size(), 2)
	assert_eq(partes[0]["ficha"], "delta")
	assert_eq(partes[0]["texto"], "")
	assert_eq(partes[1]["ficha"], "")


func test_save_de_quem_ja_tinha_passado_da_vila_nao_volta_para_as_lutas_novas() -> void:
	var campanha: CampanhaDef = CampanhaDef.padrao()
	var antigo: Dictionary = {"versao": 2, "vencidas": ["vila_seu_ze", "vila_tonhao", "vila_kelly"], "prologo_visto": true}
	var lido: Dictionary = Campanha.progresso_de_dicionario(antigo, campanha)
	assert_true((lido["passadas"] as PackedStringArray).has("vila_zuleide"))
	assert_true((lido["passadas"] as PackedStringArray).has("vila_juninho"))
	var de_novo: Dictionary = Campanha.progresso_de_dicionario(
		Campanha.progresso_para_dicionario(lido["vencidas"], 0, true, "m", lido["passadas"]), campanha
	)
	assert_eq(de_novo["passadas"], lido["passadas"], "idempotente")
	# Quem parou antes da Kelly joga as duas novas na ordem
	var parado: Dictionary = Campanha.progresso_de_dicionario(
		{"versao": 2, "vencidas": ["vila_seu_ze", "vila_tonhao"]}, campanha
	)
	assert_eq((parado["passadas"] as PackedStringArray).size(), 0)


func test_classe_vem_do_progresso_zero_delta_gama() -> void:
	var campanha: CampanhaDef = CampanhaDef.padrao()
	var nada: PackedStringArray = []
	assert_eq(Classe.do_progresso(campanha, nada, nada, nada), Classe.ZERO)
	assert_eq(Classe.do_progresso(campanha, nada, nada, PackedStringArray(["vila_pintinho"])), Classe.DELTA, "registrou")
	var com_luta: PackedStringArray = ["vila_seu_ze"]
	assert_eq(Classe.do_progresso(campanha, com_luta, com_luta, nada), Classe.DELTA)
	var wendel: PackedStringArray = ["vila_wendel"]
	assert_eq(Classe.do_progresso(campanha, wendel, wendel, nada), Classe.GAMA)
	assert_eq(Classe.cracha(Classe.DELTA), "Δ Delta · Nº 13")
