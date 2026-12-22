extends GutTest

# Montador e publicador do estado (ponte `window.__GAME_STATE__`). Logica pura: sem arvore de cena.


# Caminhos com ponto de todas as folhas do estado (chaves de topo e de dicionarios aninhados)
func _chaves_planas(estado: Dictionary, prefixo: String = "") -> Array[String]:
	var saida: Array[String] = []
	for chave: String in estado.keys():
		var caminho: String = prefixo + chave
		var valor: Variant = estado[chave]
		if valor is Dictionary:
			saida.append_array(_chaves_planas(valor as Dictionary, caminho + "."))
		else:
			saida.append(caminho)
	return saida


func _completo() -> Dictionary:
	return PonteEstado.build("luta", 160.0, 0, "Wendel", "Rhode Island Red", 10.6, 10.4, 2, 20.5, 30.4, "ganhou", "rei")


func _com_tela(fase: String, largura: int, altura: int, escala: int) -> Dictionary:
	return PonteEstado.build(
		fase, 0.0, -1, "", "", 0.0, 0.0, 0, 0.0, 0.0, "", "", largura, altura, 480, 270, escala, 24, 6, 12, 3
	)


func test_C200_build_publica_tela_e_safe_com_os_valores_recebidos() -> void:
	var estado: Dictionary = _com_tela("luta", 640, 360, 2)
	var tela: Dictionary = estado["tela"] as Dictionary
	var safe: Dictionary = estado["safe"] as Dictionary
	assert_eq(tela["largura"], 640, "C200: tela.largura")
	assert_eq(tela["altura"], 360, "C200: tela.altura")
	assert_eq(tela["logica_largura"], 480, "C200: tela.logica_largura")
	assert_eq(tela["logica_altura"], 270, "C200: tela.logica_altura")
	assert_eq(tela["escala"], 2, "C200: tela.escala")
	assert_eq(safe["esq"], 24, "C200: safe.esq")
	assert_eq(safe["topo"], 6, "C200: safe.topo")
	assert_eq(safe["dir"], 12, "C200: safe.dir")
	assert_eq(safe["base"], 3, "C200: safe.base")


func test_C201_chaves_publicadas_tem_as_novas_e_build_publica_o_mesmo_conjunto() -> void:
	assert_eq(PonteEstado.CHAVES_PUBLICADAS.size(), 26, "C201: 12 chaves antigas + 9 de tela/safe + 2 de fps + tela.dpr + tela.fator + menu.sub")
	var publicadas: Array[String] = _chaves_planas(_com_tela("luta", 640, 360, 2))
	var esperadas: Array[String] = PonteEstado.CHAVES_PUBLICADAS.duplicate()
	publicadas.sort()
	esperadas.sort()
	assert_eq(publicadas.size(), esperadas.size(), "C201: mesmo numero de chaves")
	assert_eq(str(publicadas), str(esperadas), "C201: mesmo conjunto de chaves")


func test_C202_chave_publicada_aceita_cada_chave_nova_e_recusa_parecida() -> void:
	for chave: String in [
		"tela.largura",
		"tela.altura",
		"tela.logica_largura",
		"tela.logica_altura",
		"tela.escala",
		"safe.esq",
		"safe.topo",
		"safe.dir",
		"safe.base"
	]:
		assert_true(PonteEstado.chave_publicada(chave), "C202: aceita %s" % chave)
	assert_false(PonteEstado.chave_publicada("tela.escalas"), "C202: recusa tela.escalas")
	assert_false(PonteEstado.chave_publicada("safe.esquerda"), "C202: recusa safe.esquerda")
	assert_false(PonteEstado.chave_publicada("tela"), "C202: recusa o grupo sem folha")


func test_C458_build_publica_tela_dpr_inteiro_em_milesimos() -> void:
	var estado: Dictionary = PonteEstado.build(
		"luta", 0.0, -1, "", "", 0.0, 0.0, 0, 0.0, 0.0, "", "", 640, 360, 480, 270, 2, 0, 0, 0, 0, 0, 0, 2.625
	)
	var tela: Dictionary = estado["tela"] as Dictionary
	assert_eq(tela["dpr"], 2625, "C458: tela.dpr = dpr 2,625 em milesimos")
	assert_eq(typeof(tela["dpr"]), TYPE_INT, "C458: tela.dpr e int")
	assert_eq(PonteEstado.build("menu")["tela"]["dpr"], 1000, "C458: dpr padrao 1,0 = 1000")


func test_C459_chave_tela_dpr_e_publicada_e_listada() -> void:
	assert_true(PonteEstado.chave_publicada("tela.dpr"), "C459: aceita tela.dpr")
	assert_true(PonteEstado.CHAVES_PUBLICADAS.has("tela.dpr"), "C459: CHAVES_PUBLICADAS contem tela.dpr")
	assert_false(PonteEstado.chave_publicada("tela.dprs"), "C459: recusa tela.dprs")


func test_C512_escala_segue_int_e_fator_e_float_nas_chaves_e_no_leiame() -> void:
	var estado: Dictionary = PonteEstado.build(
		"luta", 0.0, -1, "", "", 0.0, 0.0, 0, 0.0, 0.0, "", "", 1601, 721, 480, 270, 2, 0, 0, 0, 0, 0, 0, 1.0, 2.67037
	)
	var tela: Dictionary = estado["tela"] as Dictionary
	assert_eq(typeof(tela["escala"]), TYPE_INT, "C512: tela.escala segue int")
	assert_eq(tela["escala"], 2, "C512: tela.escala = floor")
	assert_eq(typeof(tela["fator"]), TYPE_FLOAT, "C512: tela.fator e float")
	assert_almost_eq(float(tela["fator"]), 2.67037, 0.00001, "C512: tela.fator = fator efetivo fracionario")
	assert_eq(typeof(PonteEstado.build("menu")["tela"]["fator"]), TYPE_FLOAT, "C512: fator padrao tambem float")
	assert_true(PonteEstado.CHAVES_PUBLICADAS.has("tela.fator"), "C512: CHAVES_PUBLICADAS tem tela.fator")
	assert_true(PonteEstado.CHAVES_PUBLICADAS.has("tela.escala"), "C512: CHAVES_PUBLICADAS segue com tela.escala")
	for hostil: String in ["tela.fator ", "tela.fatores", "tela.fator'); alert(1);//", "Tela.fator", "tela.fator\n", "tela.", "fator"]:
		assert_false(PonteEstado.chave_publicada(hostil), "C512: ponte recusa a chave hostil '%s'" % hostil.c_escape())
	var leiame: String = FileAccess.get_file_as_string("res://test/smoke/LEIAME.md")
	assert_true(leiame.contains("`tela.fator`"), "C512: LEIAME de smoke documenta tela.fator")
	assert_true(leiame.contains("`tela.escala`"), "C512: LEIAME de smoke segue documentando tela.escala")


func test_C203_menu_e_luta_carregam_as_mesmas_chaves_de_tela_e_safe() -> void:
	var menu: Dictionary = _com_tela("menu", 640, 360, 2)
	var luta: Dictionary = _com_tela("luta", 640, 360, 2)
	assert_eq(str(menu["tela"]), str(luta["tela"]), "C203: tela igual no menu e na luta")
	assert_eq(str(menu["safe"]), str(luta["safe"]), "C203: safe igual no menu e na luta")
	assert_eq(menu["tela"]["largura"], 640, "C203: menu publica tela.largura")
	assert_eq(luta["safe"]["esq"], 24, "C203: luta publica safe.esq")
	assert_eq(luta["safe"]["base"], 3, "C203: luta publica safe.base")
	assert_eq(menu["safe"]["base"], 3, "C203: menu publica safe.base")
	assert_eq(menu["tela"]["escala"], 2, "C203: menu publica tela.escala")


func test_C204_build_antigo_publica_padroes_de_tela_e_safe() -> void:
	var estado: Dictionary = PonteEstado.build("menu")
	var tela: Dictionary = estado["tela"] as Dictionary
	assert_eq(tela["largura"], 480, "C204: tela.largura padrao")
	assert_eq(tela["altura"], 270, "C204: tela.altura padrao")
	assert_eq(tela["logica_largura"], 480, "C204: tela.logica_largura padrao")
	assert_eq(tela["logica_altura"], 270, "C204: tela.logica_altura padrao")
	assert_eq(tela["escala"], 1, "C204: tela.escala padrao")
	for lado: String in ["esq", "topo", "dir", "base"]:
		assert_eq((estado["safe"] as Dictionary)[lado], 0, "C204: safe.%s padrao 0" % lado)


func test_C205_escala_vem_do_parametro_2_em_paisagem_e_1_em_pe() -> void:
	assert_eq(_com_tela("luta", 640, 360, 2)["tela"]["escala"], 2, "C205: 640x360 escala 2")
	assert_eq(_com_tela("luta", 360, 640, 1)["tela"]["escala"], 1, "C205: 360x640 escala 1")
	assert_eq(_com_tela("luta", 360, 640, 1)["tela"]["altura"], 640, "C205: altura em pe")


func test_C207_valores_novos_sao_so_inteiros() -> void:
	var estado: Dictionary = _com_tela("luta", 640, 360, 2)
	for grupo: String in ["tela", "safe"]:
		for chave: String in (estado[grupo] as Dictionary).keys():
			var tipo: int = TYPE_FLOAT if grupo == "tela" and chave == "fator" else TYPE_INT
			assert_eq(typeof((estado[grupo] as Dictionary)[chave]), tipo, "C207: %s.%s tem o tipo esperado" % [grupo, chave])


func test_C1_build_publica_cada_chave_de_chaves_publicadas_e_nenhuma_orfa() -> void:
	var publicadas: Array[String] = _chaves_planas(_completo())
	var esperadas: Array[String] = PonteEstado.CHAVES_PUBLICADAS.duplicate()
	publicadas.sort()
	esperadas.sort()
	assert_eq(publicadas.size(), esperadas.size(), "C1: build e CHAVES_PUBLICADAS tem o mesmo numero de chaves")
	assert_eq(str(publicadas), str(esperadas), "C1: build.keys() igual a CHAVES_PUBLICADAS (sem orfa nem faltante)")
	# o estado minimo (so a fase) publica o mesmo conjunto
	var minimo: Array[String] = _chaves_planas(PonteEstado.build("menu"))
	minimo.sort()
	assert_eq(str(minimo), str(esperadas), "C1: build so com a fase publica o mesmo conjunto de chaves")


func test_C2_deve_publicar_true_so_em_web_debug() -> void:
	assert_true(PonteEstado.deve_publicar(true, true), "C2: web + debug publica")


func test_C35_deve_publicar_web_release_e_false() -> void:
	assert_false(PonteEstado.deve_publicar(true, false), "C35: web release nao publica")


func test_C36_deve_publicar_nativo_debug_e_false() -> void:
	assert_false(PonteEstado.deve_publicar(false, true), "C36: nativo debug nao publica")


func test_C37_deve_publicar_nativo_release_e_false() -> void:
	assert_false(PonteEstado.deve_publicar(false, false), "C37: nativo release nao publica")


func test_C3_build_arredonda_posicoes_para_int_e_devolve_zero_fora_da_luta() -> void:
	# (a) default: fora da luta, 0 inteiro
	var menu: Dictionary = PonteEstado.build("menu")
	assert_eq((menu["jogador"] as Dictionary)["x"], 0, "C3: jogador.x 0 fora da luta")
	assert_eq((menu["jogador"] as Dictionary)["y"], 0, "C3: jogador.y 0 fora da luta")
	assert_eq((menu["inimigo"] as Dictionary)["x"], 0, "C3: inimigo.x 0 fora da luta")
	assert_eq((menu["inimigo"] as Dictionary)["y"], 0, "C3: inimigo.y 0 fora da luta")
	# (b) comum: .6 sobe, .4 desce
	var luta: Dictionary = PonteEstado.build("luta", 0.0, -1, "", "", 10.6, 10.4, 0, 20.4, 30.6)
	var jogador: Dictionary = luta["jogador"] as Dictionary
	var inimigo: Dictionary = luta["inimigo"] as Dictionary
	assert_eq(jogador["x"], 11, "C3: jogador.x 10.6 -> 11")
	assert_eq(jogador["y"], 10, "C3: jogador.y 10.4 -> 10")
	assert_eq(inimigo["x"], 20, "C3: inimigo.x 20.4 -> 20")
	assert_eq(inimigo["y"], 31, "C3: inimigo.y 30.6 -> 31")
	assert_eq(typeof(jogador["x"]), TYPE_INT, "C3: jogador.x e int")
	assert_eq(typeof(inimigo["y"]), TYPE_INT, "C3: inimigo.y e int")
	# (c) degenerado: negativo arredonda para o mais proximo
	var neg: Dictionary = PonteEstado.build("luta", 0.0, -1, "", "", -12.6, -12.4)
	assert_eq((neg["jogador"] as Dictionary)["x"], -13, "C3: -12.6 -> -13")
	assert_eq((neg["jogador"] as Dictionary)["y"], -12, "C3: -12.4 -> -12")


func test_C4_chave_publicada_aceita_as_publicadas_e_recusa_invalida() -> void:
	for chave: String in PonteEstado.CHAVES_PUBLICADAS:
		assert_true(PonteEstado.chave_publicada(chave), "C4: aceita a chave %s" % chave)
	assert_false(PonteEstado.chave_publicada("fase_x"), "C4: recusa chave invalida")
	assert_false(PonteEstado.chave_publicada(""), "C4: recusa chave vazia")


func test_C5_publish_no_headless_e_no_op() -> void:
	# O ambiente do GUT (headless) nao e web: a trava barra, e publish nao chama JavaScriptBridge nem lanca
	assert_false(PonteEstado.deve_publicar(OS.has_feature("web"), OS.is_debug_build()), "C5: headless nao publica")
	var estado: Dictionary = _completo()
	var copia: Dictionary = estado.duplicate(true)
	var antes: int = PonteEstado.avaliacoes_js
	PonteEstado.publish(estado)
	assert_eq(PonteEstado.avaliacoes_js, antes, "C5: publish em headless nao chama JavaScriptBridge")
	assert_eq(str(estado), str(copia), "C5: publish nao altera o estado e nao lanca erro")


func test_C6_defaults_sem_campeao_galo_resultado_e_tipo_luta() -> void:
	var estado: Dictionary = PonteEstado.build("menu")
	assert_eq(estado["campeao"], -1, "C6: campeao -1 sem campeao")
	assert_eq(typeof(estado["campeao"]), TYPE_INT, "C6: campeao e int")
	assert_eq(estado["campeao_nome"], "", "C6: campeao_nome vazio")
	assert_eq(estado["galo"], "", "C6: galo vazio")
	assert_eq(estado["resultado"], "", "C6: resultado vazio fora de resultado")
	assert_eq(estado["tipo_luta"], "", "C6: tipo_luta vazio")
	assert_eq(estado["dinheiro"], 0.0, "C6: dinheiro 0.0 por padrao")


func test_C7_build_retorna_dictionary_tipado_e_script_compila() -> void:
	var script: GDScript = load("res://PonteEstado.gd") as GDScript
	assert_not_null(script, "C7: PonteEstado.gd carrega e compila")
	var estado: Variant = PonteEstado.build("menu")
	assert_eq(typeof(estado), TYPE_DICTIONARY, "C7: build devolve Dictionary")
	assert_eq(typeof((estado as Dictionary)["dinheiro"]), TYPE_FLOAT, "C7: dinheiro e float")
	assert_eq(typeof((estado as Dictionary)["jogador"]), TYPE_DICTIONARY, "C7: jogador e Dictionary")


# Nome adversarial em `campeao_nome` e em `galo`: o payload do `eval` mantem o valor e nao tem newline cru
func _verifica_nome_adversarial(nome: String, rotulo: String) -> void:
	var estado: Dictionary = PonteEstado.build("luta", 0.0, 0, nome, nome)
	var payload: String = PonteEstado.payload_js(estado)
	var prefixo: String = "window.__GAME_STATE__ = "
	assert_true(payload.begins_with(prefixo), "%s: payload comeca com a atribuicao" % rotulo)
	var lido: Variant = JSON.parse_string(payload.substr(prefixo.length()))
	assert_typeof(lido, TYPE_DICTIONARY, "%s: o resto do payload e JSON valido" % rotulo)
	if lido is Dictionary:
		assert_eq((lido as Dictionary)["campeao_nome"], nome, "%s: campeao_nome volta igual" % rotulo)
		assert_eq((lido as Dictionary)["galo"], nome, "%s: galo volta igual" % rotulo)
	assert_false(payload.contains("\n"), "%s: payload sem newline cru" % rotulo)
	# Serializacao do `JSON.stringify` (compacta, sem espaco depois de ":"), nao o `str()` do Dictionary (`"chave": v`)
	assert_false(payload.contains("\": "), "%s: payload serializado por JSON.stringify" % rotulo)


func test_nome_adversarial_aspas() -> void:
	_verifica_nome_adversarial("Wen\"del", "aspas")


func test_nome_adversarial_barra_invertida() -> void:
	_verifica_nome_adversarial("Wen\\del", "barra invertida")


func test_nome_adversarial_fecha_script() -> void:
	_verifica_nome_adversarial("</script><b>x", "fecha script")


func test_nome_adversarial_newline() -> void:
	_verifica_nome_adversarial("Wen\ndel", "newline")


func test_nome_adversarial_u2028() -> void:
	_verifica_nome_adversarial("Wen del", "U+2028")


func test_nome_adversarial_u2029() -> void:
	_verifica_nome_adversarial("Wen del", "U+2029")


func test_C134_fase_loja_e_valida_e_fase_parecida_continua_vazia() -> void:
	assert_eq(PonteEstado.FASE_LOJA, "loja", "C134: a constante da fase e loja")
	assert_eq(PonteEstado.build("loja")["fase"], "loja", "C134: fase loja publicada")
	assert_eq(PonteEstado.build("lojaa")["fase"], "", "C134: fase fora da lista continua virando vazio")
	assert_eq(PonteEstado.build("Loja")["fase"], "", "C134: caixa diferente tambem vira vazio")
	assert_eq(PonteEstado.build("")["fase"], "", "C134: fase vazia continua vazia")


func test_C294_fases_sao_as_7_do_jogo_sem_prova_e_chaves_inalteradas() -> void:
	assert_eq(PonteEstado.FASES.size(), 10, "C294: 10 fases do jogo (granja, campanha e dialogo entraram), sem prova")
	assert_eq(
		str(PonteEstado.FASES),
		str(["menu", "selecao", "luta", "resultado", "rei", "loja", "aviario", "granja", "campanha", "dialogo"]),
		"C294: FASES = as fases do jogo"
	)
	assert_eq(PonteEstado.build("prova")["fase"], "", "C294: prova nao e mais fase valida (vira vazio)")
	for fase_jogo: String in PonteEstado.FASES:
		assert_eq(PonteEstado.build(fase_jogo)["fase"], fase_jogo, "C294: fase %s publicada" % fase_jogo)
	assert_eq(PonteEstado.CHAVES_PUBLICADAS.size(), 26, "C294: CHAVES_PUBLICADAS = 23 antigas + tela.dpr + tela.fator + menu.sub")


func test_C8_resultado_e_fase_fora_das_constantes_nao_sao_emitidos() -> void:
	# (a) os 4 resultados validos passam
	for valido: String in ["ganhou", "perdeu", "empate", "rei"]:
		var estado: Dictionary = PonteEstado.build("resultado", 0.0, -1, "", "", 0.0, 0.0, 0, 0.0, 0.0, valido)
		assert_eq(estado["resultado"], valido, "C8: resultado %s publicado" % valido)
	# (b) as 5 fases validas passam
	for fase_valida: String in ["menu", "selecao", "luta", "resultado", "rei"]:
		assert_eq(PonteEstado.build(fase_valida)["fase"], fase_valida, "C8: fase %s publicada" % fase_valida)
	# (c) valor fora das constantes nao e emitido
	var ruim: Dictionary = PonteEstado.build("fase_x", 0.0, -1, "", "", 0.0, 0.0, 0, 0.0, 0.0, "venceu", "torneio")
	assert_eq(ruim["fase"], "", "C8: fase invalida nao e emitida")
	assert_eq(ruim["resultado"], "", "C8: resultado invalido nao e emitido")
	assert_eq(ruim["tipo_luta"], "", "C8: tipo_luta invalido nao e emitido")


# Instancia do autoload `GameState` (script novo na arvore: o autoload real nao e tocado), na fase `menu`
func _novo_game_state() -> Node:
	var estado_jogo: Node = (load("res://GameState.gd") as GDScript).new() as Node
	add_child_autofree(estado_jogo)
	estado_jogo.publicar(PonteEstado.FASE_MENU)
	return estado_jogo


func _quadros(estado_jogo: Node, quantidade: int) -> void:
	for i: int in quantidade:
		estado_jogo._process(1.0 / 60.0)


func _fps_publicado(estado_jogo: Node) -> Dictionary:
	return (estado_jogo.ultimo_estado as Dictionary)["fps"] as Dictionary


func test_C219_medicao_desligada_publica_fps_zero_e_nao_republica() -> void:
	var estado_jogo: Node = _novo_game_state()
	assert_eq(_fps_publicado(estado_jogo)["atual"], 0, "C219: fps.atual 0 com a medicao desligada")
	assert_eq(_fps_publicado(estado_jogo)["minimo"], 0, "C219: fps.minimo 0 com a medicao desligada")
	estado_jogo.ultimo_estado = {"marca": 1}
	_quadros(estado_jogo, 120)
	assert_true(estado_jogo.ultimo_estado.has("marca"), "C219: sem republish por tempo com a medicao desligada")


func test_C220_medicao_ligada_republica_1x_por_segundo_e_desligar_volta_a_zero() -> void:
	var estado_jogo: Node = _novo_game_state()
	estado_jogo.medir_fps(true)
	_quadros(estado_jogo, 59)
	assert_eq(_fps_publicado(estado_jogo)["atual"], 0, "C220: antes de 1 s nao republica")
	_quadros(estado_jogo, 1)
	assert_eq(_fps_publicado(estado_jogo)["atual"], 60, "C220: a janela de 1 s republica fps.atual 60")
	assert_eq(_fps_publicado(estado_jogo)["minimo"], 60, "C220: fps.minimo 60 na 1a janela")
	estado_jogo.medir_fps(false)
	assert_eq(_fps_publicado(estado_jogo)["atual"], 0, "C220: medir_fps(false) volta a fps.atual 0")
	assert_eq(_fps_publicado(estado_jogo)["minimo"], 0, "C220: medir_fps(false) volta a fps.minimo 0")


func test_C221_fps_na_ponte_chaves_paridade_e_build_antigo() -> void:
	assert_eq(PonteEstado.CHAVES_PUBLICADAS.size(), 26, "C221: 26 chaves publicadas (25 + menu.sub)")
	assert_true(PonteEstado.chave_publicada("fps.atual"), "C221: aceita fps.atual")
	assert_true(PonteEstado.chave_publicada("fps.minimo"), "C221: aceita fps.minimo")
	assert_false(PonteEstado.chave_publicada("fps"), "C221: recusa o grupo sem folha")
	var com_fps: Dictionary = PonteEstado.build(
		"menu", 0.0, -1, "", "", 0.0, 0.0, 0, 0.0, 0.0, "", "", 480, 270, 480, 270, 1, 0, 0, 0, 0, 58, 31
	)
	var publicadas: Array[String] = _chaves_planas(com_fps)
	var esperadas: Array[String] = PonteEstado.CHAVES_PUBLICADAS.duplicate()
	publicadas.sort()
	esperadas.sort()
	assert_eq(str(publicadas), str(esperadas), "C221: build publica exatamente CHAVES_PUBLICADAS")
	assert_eq((com_fps["fps"] as Dictionary)["atual"], 58, "C221: fps.atual recebido")
	assert_eq((com_fps["fps"] as Dictionary)["minimo"], 31, "C221: fps.minimo recebido")
	var antigo: Dictionary = PonteEstado.build("menu")
	assert_eq((antigo["fps"] as Dictionary)["atual"], 0, "C221: build sem os parametros novos publica fps.atual 0")
	assert_eq((antigo["fps"] as Dictionary)["minimo"], 0, "C221: build sem os parametros novos publica fps.minimo 0")


func _com_sub(fase: String, sub: Variant) -> Dictionary:
	return PonteEstado.build(fase, 0.0, -1, "", "", 0.0, 0.0, 0, 0.0, 0.0, "", "", 480, 270, 480, 270, 1, 0, 0, 0, 0, 0, 0, 1.0, 1.0, sub)


# C2234 [mutacao]: `menu.sub` so existe com fase menu; fora dele (luta, loja) e no menu sem subtela e ""
func test_C2234_menu_sub_publicado_e_vazio_fora_do_menu_e_no_menu_sem_subtela() -> void:
	assert_eq((_com_sub("menu", "opcoes")["menu"] as Dictionary)["sub"], "opcoes", "C2234: menu com a tela Opcoes aberta publica opcoes")
	assert_eq((_com_sub("menu", "opcoes")["menu"] as Dictionary)["sub"], "opcoes", "C2234: menu com Opcoes publica opcoes")
	assert_eq((_com_sub("menu", "")["menu"] as Dictionary)["sub"], "", "C2234: menu sem subtela publica vazio")
	assert_eq((PonteEstado.build("menu")["menu"] as Dictionary)["sub"], "", "C2234: build sem o parametro publica vazio")
	for fase_fora: String in ["luta", "loja", "selecao", "resultado", "rei", "aviario", ""]:
		assert_eq((_com_sub(fase_fora, "opcoes")["menu"] as Dictionary)["sub"], "", "C2234: fase %s nao publica menu.sub" % fase_fora)


# C2235 [mutacao]: valor fora da lista (ou de tipo errado) vira "", como a fase
func test_C2235_menu_sub_desconhecido_ou_de_tipo_errado_sai_vazio() -> void:
	# `sobre` saiu com o painel Sobre: o valor antigo nao publica mais subtela
	for valor: Variant in ["x", "Sobre", "sobre", "sobre ", "opcoes\n", 7, null, ["opcoes"], {"sub": "opcoes"}]:
		assert_eq((_com_sub("menu", valor)["menu"] as Dictionary)["sub"], "", "C2235: menu.sub %s vira vazio" % str(valor))
	assert_true(PonteEstado.chave_publicada("menu.sub"), "C2235: menu.sub e chave publicada")
	assert_false(PonteEstado.chave_publicada("menu.sub2"), "C2235: chave parecida segue recusada")
