extends GutTest

# M1 (roteiro novo): regras puras de `Campanha` sobre o dado real (`CampanhaDef.padrao()`). Sem cena, sem save.

var campanha: CampanhaDef


func before_each() -> void:
	campanha = CampanhaDef.padrao()


func _bairro(id_bairro: String) -> BairroDef:
	var bairro: BairroDef = Campanha.bairro_por_id(campanha, id_bairro)
	assert_not_null(bairro, "fase %s existe" % id_bairro)
	return bairro


func _luta(id_luta: String) -> LutaDef:
	var luta: LutaDef = Campanha.luta_por_id(campanha, id_luta)
	assert_not_null(luta, "luta %s existe" % id_luta)
	return luta


func _ids_de(id_bairro: String) -> PackedStringArray:
	var ids: PackedStringArray = []
	for luta: LutaDef in _bairro(id_bairro).lutas:
		ids.append(luta.id)
	return ids


func test_feitas_junta_vencidas_e_passadas_sem_repetir() -> void:
	var feitas: PackedStringArray = Campanha.feitas(PackedStringArray(["a", "b"]), PackedStringArray(["b", "c"]))
	assert_eq(feitas, PackedStringArray(["a", "b", "c"]), "vencidas primeiro, passadas sem repetir")
	assert_eq(Campanha.feitas(PackedStringArray(), PackedStringArray()), PackedStringArray(), "vazio: vazio")
	assert_eq(Campanha.feitas(PackedStringArray(["a"]), PackedStringArray()), PackedStringArray(["a"]), "so vencida")


func test_bairro_concluido_conta_vencida_e_passada() -> void:
	var beco: BairroDef = _bairro("beco")
	assert_false(Campanha.bairro_concluido(beco, PackedStringArray()), "sem luta feita: nao concluido")
	assert_true(Campanha.bairro_concluido(beco, PackedStringArray(["beco_tiao"])), "vencida conta")
	var sarjeta: BairroDef = _bairro("sarjeta")
	var ids: PackedStringArray = _ids_de("sarjeta")
	assert_false(Campanha.bairro_concluido(sarjeta, ids.slice(0, 5)), "falta a ultima (o chefe)")
	assert_true(Campanha.bairro_concluido(sarjeta, Campanha.feitas(PackedStringArray(), ids)), "todas passadas: concluido")


func test_desbloqueado_granja_so_com_a_fase_da_lenora_concluida() -> void:
	var quase: PackedStringArray = PackedStringArray()
	for id_luta: String in _ids_de("granja_lenora"):
		if id_luta != "granja_lenora":
			quase.append(id_luta)
	assert_false(Campanha.desbloqueado(campanha, quase, Campanha.ABRE_GRANJA), "sem a fase: sem granja")
	assert_false(Campanha.desbloqueado(campanha, quase, Campanha.ABRE_MAPA), "sem a fase: sem mapa")
	var todas: PackedStringArray = quase.duplicate()
	todas.append("granja_lenora")
	assert_true(Campanha.desbloqueado(campanha, todas, Campanha.ABRE_GRANJA), "fase concluida abre a granja")
	assert_true(Campanha.desbloqueado(campanha, todas, Campanha.ABRE_MAPA), "fase concluida abre o mapa")
	assert_true(Campanha.desbloqueado(campanha, todas, Campanha.ABRE_CHOCADEIRA), "fase concluida abre a chocadeira")
	assert_false(Campanha.desbloqueado(campanha, todas, "inexistente"), "o_que desconhecido: nada abre")


func test_pendente_do_bairro_e_a_primeira_nao_vencida() -> void:
	var sarjeta: BairroDef = _bairro("sarjeta")
	assert_eq(Campanha.pendente_do_bairro(sarjeta, PackedStringArray()).id, "sarjeta_latinha", "nada vencido: a primeira")
	assert_eq(
		Campanha.pendente_do_bairro(sarjeta, PackedStringArray(["sarjeta_latinha"])).id,
		"sarjeta_jornal",
		"pula a vencida"
	)
	assert_null(Campanha.pendente_do_bairro(sarjeta, _ids_de("sarjeta")), "todas vencidas: nenhuma pendente")


func test_bairro_seguinte_segue_a_ordem_e_termina_na_ultima() -> void:
	assert_eq(Campanha.bairro_seguinte(campanha, _bairro("beco")).id, "sarjeta", "beco -> sarjeta")
	assert_eq(Campanha.bairro_seguinte(campanha, _bairro("granja_lenora")).id, "vila_pintinho", "granja -> vila")
	assert_eq(Campanha.bairro_seguinte(campanha, _bairro("vila_pintinho")).id, "centrao", "vila -> centrao")
	assert_eq(Campanha.bairro_seguinte(campanha, _bairro("centrao")).id, "estrada_velha", "centrao -> estrada")
	assert_eq(Campanha.bairro_seguinte(campanha, _bairro("estrada_velha")).id, "baixada_metal", "estrada -> baixada")
	assert_eq(Campanha.bairro_seguinte(campanha, _bairro("baixada_metal")).id, "arena_alpha_zero", "baixada -> arena")
	assert_null(Campanha.bairro_seguinte(campanha, _bairro("arena_alpha_zero")), "ultima fase: sem seguinte")


func test_introducao_pendente_exige_texto_e_nao_vista() -> void:
	assert_true(Campanha.introducao_pendente(_bairro("sarjeta"), PackedStringArray()), "tem texto e nao foi vista")
	assert_false(Campanha.introducao_pendente(_bairro("sarjeta"), PackedStringArray(["sarjeta"])), "ja vista")
	assert_false(Campanha.introducao_pendente(_bairro("beco"), PackedStringArray()), "beco nao tem introducao")
	assert_false(Campanha.introducao_pendente(null, PackedStringArray()), "fase nula")


func test_roteiro_vitoria_simples_traz_so_as_falas_da_luta() -> void:
	var luta: LutaDef = _luta("beco_tiao")
	var roteiro: Dictionary = Campanha.roteiro_apos_luta(
		campanha, luta, true, false, PackedStringArray(["beco_tiao"]), PackedStringArray(), false
	)
	assert_eq(roteiro["falas"], luta.falas_depois, "falas da luta, nada mais")
	assert_eq(roteiro["intro"], "", "sem introducao")


func test_roteiro_derrota_na_luta_que_segue_anda_a_historia() -> void:
	var lenora: LutaDef = _luta("granja_lenora")
	assert_true(lenora.segue_na_derrota, "premissa: a luta segue na derrota")
	var bairro: BairroDef = _bairro("granja_lenora")
	var vila: BairroDef = _bairro("vila_pintinho")
	var roteiro: Dictionary = Campanha.roteiro_apos_luta(
		campanha, lenora, false, true, _ids_de("granja_lenora"), PackedStringArray(), false
	)
	var falas: PackedStringArray = roteiro["falas"]
	var intro_vila: PackedStringArray = Campanha.falas_da_introducao(vila)
	assert_eq(falas[0], bairro.encerramento_derrota[0], "comeca pelo encerramento de DERROTA da fase")
	assert_eq(roteiro["intro"], "vila_pintinho", "emenda a introducao da Vila")
	assert_eq(
		falas.size(),
		bairro.encerramento_derrota.size() + intro_vila.size(),
		"encerramento de derrota + introducao da Vila, sem falas do adversario"
	)


func test_roteiro_derrota_comum_nao_traz_falas() -> void:
	var roteiro: Dictionary = Campanha.roteiro_apos_luta(
		campanha, _luta("sarjeta_latinha"), false, false, PackedStringArray(), PackedStringArray(), false
	)
	assert_eq((roteiro["falas"] as PackedStringArray).size(), 0, "derrota comum: nenhuma fala")
	assert_eq(roteiro["intro"], "", "derrota comum: nenhuma introducao")
	var chefe: Dictionary = Campanha.roteiro_apos_luta(
		campanha, _luta("sarjeta_rei"), false, false, PackedStringArray(), PackedStringArray(), false
	)
	assert_eq((chefe["falas"] as PackedStringArray).size(), 0, "chefe que nao segue na derrota: nenhuma fala")


func test_roteiro_fase_que_fecha_agora_emenda_a_introducao_da_seguinte() -> void:
	var luta: LutaDef = _luta("beco_tiao")
	var beco: BairroDef = _bairro("beco")
	var sarjeta: BairroDef = _bairro("sarjeta")
	var roteiro: Dictionary = Campanha.roteiro_apos_luta(
		campanha, luta, true, true, PackedStringArray(["beco_tiao"]), PackedStringArray(), false
	)
	var falas: PackedStringArray = roteiro["falas"]
	var intro: PackedStringArray = Campanha.falas_da_introducao(sarjeta)
	assert_eq(roteiro["intro"], "sarjeta", "a introducao da Sarjeta entra nas falas")
	assert_eq(
		falas.size(),
		luta.falas_depois.size() + beco.encerramento_vitoria.size() + intro.size(),
		"falas da luta, encerramento da fase e introducao da seguinte, nesta ordem"
	)
	assert_eq(falas[luta.falas_depois.size()], "@fundo:abertura_titulo", "encerramento comeca depois das falas da luta")
	assert_eq(falas[falas.size() - intro.size()], "@fundo:beco", "a introducao comeca no fundo da fase seguinte")


func test_roteiro_com_base_deixa_a_introducao_para_quando_for_ate_a_fase() -> void:
	var luta: LutaDef = _luta("beco_tiao")
	var beco: BairroDef = _bairro("beco")
	var roteiro: Dictionary = Campanha.roteiro_apos_luta(
		campanha, luta, true, true, PackedStringArray(["beco_tiao"]), PackedStringArray(), true
	)
	assert_eq(roteiro["intro"], "", "com granja: sem introducao agora")
	assert_eq(
		(roteiro["falas"] as PackedStringArray).size(),
		luta.falas_depois.size() + beco.encerramento_vitoria.size(),
		"com granja: so luta e encerramento"
	)
	var vista: Dictionary = Campanha.roteiro_apos_luta(
		campanha, luta, true, true, PackedStringArray(["beco_tiao"]), PackedStringArray(["sarjeta"]), false
	)
	assert_eq(vista["intro"], "", "introducao da seguinte ja vista: nao repete")


func test_roteiro_so_fecha_fase_quando_fechou_agora() -> void:
	var vila_wendel: LutaDef = _luta("vila_wendel")
	var todas: PackedStringArray = PackedStringArray()
	for bairro: BairroDef in campanha.bairros:
		todas.append_array(_ids_de(bairro.id))
	var sem_fechar: Dictionary = Campanha.roteiro_apos_luta(
		campanha, vila_wendel, true, false, todas, PackedStringArray(), false
	)
	assert_eq(sem_fechar["falas"], vila_wendel.falas_depois, "fase ja fechada antes: so as falas da luta")


func test_roteiro_fim_de_conteudo_entra_quando_a_ultima_fase_fecha() -> void:
	# Derrota nao existe na final: a ultima fase so fecha na vitoria, com o fim depois da oferta
	var ultima: LutaDef = _luta("arena_laerte")
	var arena: BairroDef = _bairro("arena_alpha_zero")
	var todas: PackedStringArray = PackedStringArray()
	for bairro: BairroDef in campanha.bairros:
		todas.append_array(_ids_de(bairro.id))
	var roteiro: Dictionary = Campanha.roteiro_apos_luta(campanha, ultima, true, true, todas, PackedStringArray(), false)
	var falas: PackedStringArray = roteiro["falas"]
	assert_eq(
		falas.size(),
		# +1: a diretiva do fundo do encerramento (arena)
		ultima.falas_depois.size() + 1 + arena.encerramento_vitoria.size(),
		"falas da ultima luta e encerramento da Arena; o fim por enquanto vem depois da oferta"
	)
	assert_false(falas.has(campanha.fim_por_enquanto[0]), "fim por enquanto fora do roteiro")
	assert_eq(roteiro["intro"], "", "nao ha fase seguinte: sem introducao")


func test_nivel_com_ajuda_baixa_a_partir_da_terceira_derrota_com_piso() -> void:
	assert_eq(Campanha.nivel_com_ajuda(3, 0), 3, "sem derrota: nivel cheio")
	assert_eq(Campanha.nivel_com_ajuda(3, 2), 3, "duas derrotas: ainda cheio")
	assert_eq(Campanha.nivel_com_ajuda(3, 3), 2, "terceira derrota: um nivel a menos")
	assert_eq(Campanha.nivel_com_ajuda(3, 5), 2, "derrotas seguidas nao descem mais que um")
	assert_eq(Campanha.nivel_com_ajuda(1, 3), 1, "piso: nivel 1 nao desce")
	assert_eq(Campanha.nivel_com_ajuda(2, 3), 1, "nivel 2 desce ate 1")


func test_progresso_de_save_antigo_de_veterano_ganha_as_fases_novas_como_feitas() -> void:
	var lido: Dictionary = Campanha.progresso_de_dicionario(
		{"vencidas": ["beco_tiao"], "prologo_visto": true}, campanha
	)
	assert_true(lido["migrado"], "veterano sem versao migra")
	assert_eq(lido["vencidas"], PackedStringArray(["beco_tiao"]), "a vencida continua vencida")
	var passadas: PackedStringArray = lido["passadas"]
	assert_true(passadas.has("sarjeta_rei"), "luta da Sarjeta vira passada")
	assert_true(passadas.has("granja_catinga"), "luta da granja vira passada")
	assert_false(passadas.has("beco_tiao"), "a vencida nao vira passada")
	var vistas: PackedStringArray = lido["vistas"]
	assert_true(vistas.has("beco") and vistas.has("sarjeta") and vistas.has("granja_lenora"), "fases novas vistas")
	assert_false(vistas.has("vila_pintinho"), "fase fora de fases_novas_v2 nao e marcada")
	assert_true(lido["prologo_visto"], "prologo visto preservado")


func test_progresso_de_save_novo_ou_vazio_nao_migra() -> void:
	var novo: Dictionary = Campanha.progresso_de_dicionario(
		{"versao": 2, "vencidas": [], "prologo_visto": false}, campanha
	)
	assert_false(novo["migrado"], "save novo sem progresso nao migra")
	assert_eq((novo["passadas"] as PackedStringArray).size(), 0, "nenhuma passada")
	assert_eq((novo["vistas"] as PackedStringArray).size(), 0, "nenhuma vista")
	var vazio: Dictionary = Campanha.progresso_de_dicionario({}, campanha)
	assert_false(vazio["migrado"], "dicionario vazio sem versao nao migra")
	var versao_2: Dictionary = Campanha.progresso_de_dicionario(
		{"versao": 2, "vencidas": ["beco_tiao"]}, campanha
	)
	assert_false(versao_2["migrado"], "com versao 2 nao migra, mesmo com luta vencida")


func test_progresso_ida_e_volta_pelo_json_preserva_todos_os_campos() -> void:
	var d: Dictionary = Campanha.progresso_para_dicionario(
		PackedStringArray(["beco_tiao"]),
		7,
		true,
		"f",
		PackedStringArray(["sarjeta_latinha"]),
		PackedStringArray(["beco"]),
		PackedStringArray(["misterioso"]),
		{"sarjeta_latinha": 2}
	)
	assert_eq(d["versao"], Campanha.VERSAO_PROGRESSO, "grava a versao atual")
	var lido: Dictionary = Campanha.progresso_de_dicionario(JSON.parse_string(JSON.stringify(d)), campanha)
	assert_eq(lido["vencidas"], PackedStringArray(["beco_tiao"]), "vencidas")
	assert_eq(lido["passadas"], PackedStringArray(["sarjeta_latinha"]), "passadas")
	assert_eq(lido["vistas"], PackedStringArray(["beco"]), "vistas")
	assert_eq(lido["ovos"], PackedStringArray(["misterioso"]), "ovos")
	assert_eq(lido["derrotas"], {"sarjeta_latinha": 2}, "derrotas: 2.0 do JSON volta como 2")
	assert_eq(lido["fama"], 7, "fama")
	assert_true(lido["prologo_visto"], "prologo visto")
	assert_eq(lido["protagonista"], "f", "protagonista")
	assert_false(lido["migrado"], "save com versao nao migra")


func test_progresso_descarta_ids_desconhecidos_e_valores_invalidos() -> void:
	var bruto: Dictionary = {
		"versao": 2,
		"vencidas": ["nao_existe", "beco_tiao"],
		"passadas": ["zzz"],
		"vistas": ["xx", "beco"],
		"ovos": ["misterioso", "lixo"],
		"derrotas": {"nao_existe": 3, "beco_tiao": 1},
		"protagonista": "x",
	}
	var lido: Dictionary = Campanha.progresso_de_dicionario(bruto, campanha)
	assert_eq(lido["vencidas"], PackedStringArray(["beco_tiao"]), "vencida desconhecida descartada")
	assert_eq((lido["passadas"] as PackedStringArray).size(), 0, "passada desconhecida descartada")
	assert_eq(lido["vistas"], PackedStringArray(["beco"]), "vista desconhecida descartada")
	assert_eq(lido["ovos"], PackedStringArray(["misterioso"]), "ovo invalido descartado")
	assert_eq(lido["derrotas"], {"beco_tiao": 1}, "derrota de luta desconhecida descartada")
	assert_eq(lido["protagonista"], "", "protagonista fora de m/f vira vazio")
