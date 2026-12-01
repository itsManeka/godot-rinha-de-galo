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
