extends GutTest

const ESPERADO: Dictionary = {"esq": 24, "topo": 0, "dir": 24, "base": 12}
var SEM_ARGS: PackedStringArray = PackedStringArray()


func _estado_novo() -> Node:
	var estado: Node = load("res://GameState.gd").new()
	add_child_autofree(estado)
	return estado


func test_release_ignora_override_valido() -> void:
	var nativo: Variant = SafeAreaFonte.decide_override(false, false, PackedStringArray(["--safe=24,0,24,12"]), null)
	var web: Variant = SafeAreaFonte.decide_override(true, false, SEM_ARGS, "24,0,24,12")
	assert_null(nativo, "release nativo deve ignorar --safe")
	assert_null(web, "release web deve ignorar ?safe")


func test_debug_nativo_le_argumento_safe() -> void:
	var r: Variant = SafeAreaFonte.decide_override(false, true, PackedStringArray(["--safe=24,0,24,12"]), null)
	assert_eq(r, ESPERADO, "debug nativo: --safe=24,0,24,12 vira insets logicos")


func test_debug_web_le_query_safe() -> void:
	var r: Variant = SafeAreaFonte.decide_override(true, true, SEM_ARGS, "24,0,24,12")
	assert_eq(r, ESPERADO, "debug web: ?safe=24,0,24,12 vira insets logicos")


func test_C463_dpr_nativo_e_1_e_web_le_o_dpr_do_js() -> void:
	var leitor_web: Callable = func() -> Variant: return 2.625
	var leitor_proibido: Callable = func() -> Variant: return 9.0
	assert_eq(SafeAreaFonte.dpr_de(false, leitor_proibido), 1.0, "C463: nativo/desktop = 1,0 sem ler o JS")
	assert_eq(SafeAreaFonte.dpr_de(true, leitor_web), 2.625, "C463: web devolve o dpr lido pelo JS")
	assert_eq(SafeAreaFonte.dpr_de(true, func() -> Variant: return null), 1.0, "C463: leitura nula = 1,0")
	assert_eq(SafeAreaFonte.dpr_de(true, func() -> Variant: return 0.0), 1.0, "C463: dpr 0 = 1,0")
	assert_eq(SafeAreaFonte.dpr_atual(), 1.0, "C463: headless/desktop real = 1,0")


func test_dpr_so_e_lido_quando_a_ponte_publica() -> void:
	var chamadas: Array[int] = [0]
	var leitor: Callable = func() -> float:
		chamadas[0] += 1
		return 2.625
	assert_eq(SafeAreaFonte.dpr_se_publica(false, leitor), 1.0, "sem publicar o dpr fica no padrao 1,0")
	assert_eq(chamadas[0], 0, "sem publicar o leitor de dpr nao e chamado")
	assert_eq(SafeAreaFonte.dpr_se_publica(true, leitor), 2.625, "publicando devolve o dpr lido")
	assert_eq(chamadas[0], 1, "publicando o leitor de dpr e chamado 1x")


func test_dpr_para_ponte_so_le_o_leitor_em_web_debug() -> void:
	var chamadas: Array[int] = [0]
	var leitor: Callable = func() -> float:
		chamadas[0] += 1
		return 2.625
	var casos: Array = [[false, false, 1.0, 0], [false, true, 1.0, 0], [true, false, 1.0, 0], [true, true, 2.625, 1]]
	for caso: Array in casos:
		chamadas[0] = 0
		var dpr: float = SafeAreaFonte.dpr_para_ponte(caso[0], caso[1], leitor)
		var rotulo: String = "web=%s debug=%s" % [caso[0], caso[1]]
		assert_eq(dpr, caso[2], "dpr da ponte (%s)" % rotulo)
		assert_eq(chamadas[0], caso[3], "chamadas do leitor de dpr (%s)" % rotulo)


func test_debug_args_param_rejeita_nome_adversarial() -> void:
	var nomes: Array[String] = ["a'); alert(1);//", "a-b", "", "1x"]
	var args: PackedStringArray = PackedStringArray(["--a'); alert(1);//=1", "--a-b=1", "--=1", "--1x=1"])
	for nome: String in nomes:
		assert_null(DebugArgs.param(nome), "param(%s) devolve null" % nome)
		assert_null(DebugArgs.param_de(false, true, args, null, nome), "param_de(%s) devolve null" % nome)
		assert_null(DebugArgs.param_de(true, true, SEM_ARGS, "x", nome), "param_de web(%s) devolve null" % nome)


func test_valor_com_tres_campos_e_ignorado() -> void:
	var r: Variant = SafeAreaFonte.decide_override(true, true, SEM_ARGS, "24,0,24")
	assert_null(r, "3 campos = sem override")
	var cinco: Variant = SafeAreaFonte.decide_override(true, true, SEM_ARGS, "24,0,24,12,5")
	assert_null(cinco, "5 campos = sem override")


func test_valor_nao_numerico_e_ignorado() -> void:
	var r: Variant = SafeAreaFonte.decide_override(true, true, SEM_ARGS, "a,b,c,d")
	assert_null(r, "nao numerico = sem override")


func test_valor_negativo_e_ignorado() -> void:
	var r: Variant = SafeAreaFonte.decide_override(true, true, SEM_ARGS, "-1,0,0,0")
	assert_null(r, "negativo = sem override")


func test_valor_vazio_e_ignorado() -> void:
	var web: Variant = SafeAreaFonte.decide_override(true, true, SEM_ARGS, "")
	var nativo: Variant = SafeAreaFonte.decide_override(false, true, PackedStringArray(["--safe"]), null)
	assert_null(web, "vazio web = sem override")
	assert_null(nativo, "--safe sem valor = sem override")


func test_ausente_e_nao_string_sem_override() -> void:
	assert_null(SafeAreaFonte.decide_override(true, true, SEM_ARGS, null), "ausente = sem override")
	assert_null(SafeAreaFonte.decide_override(false, true, SEM_ARGS, null), "sem argumento = sem override")


func test_parse_css_converte_px_e_dpr() -> void:
	var r: Variant = SafeAreaFonte.parse_css("10px,20px,30.5px,0px,2")
	assert_eq(
		r, {"insets": {"esq": 10.0, "topo": 20.0, "dir": 30.5, "base": 0.0}, "dpr": 2.0}, "css parseado"
	)
	assert_null(SafeAreaFonte.parse_css("1px,2px"), "campos faltando = null")
	assert_null(SafeAreaFonte.parse_css("1px,2px,3px,4px,0"), "dpr 0 = null")


func test_parse_css_inset_negativo_e_rejeitado() -> void:
	assert_null(SafeAreaFonte.parse_css("-1px,0px,0px,0px,2"), "inset negativo = null")


func test_override_com_mais_de_tres_digitos_e_ignorado() -> void:
	assert_null(SafeAreaFonte.parse_override("1000,0,0,0"), "1000 (4 digitos) = sem override")
	assert_eq(
		SafeAreaFonte.parse_override("999,0,0,0"), {"esq": 999, "topo": 0, "dir": 0, "base": 0}, "999 aceito"
	)


func test_query_safe_le_uma_vez_e_guarda() -> void:
	SafeAreaFonte.reset_query_safe()
	var chamadas: Array[int] = [0]
	var leitor: Callable = func() -> Variant:
		chamadas[0] += 1
		return "1,2,3,4"
	assert_eq(SafeAreaFonte.query_safe(leitor), "1,2,3,4", "1a leitura devolve o valor")
	assert_eq(SafeAreaFonte.query_safe(leitor), "1,2,3,4", "2a leitura devolve o valor guardado")
	assert_eq(chamadas[0], 1, "leitor chamado 1x so")
	SafeAreaFonte.reset_query_safe()


func test_query_safe_guarda_tambem_ausente() -> void:
	SafeAreaFonte.reset_query_safe()
	var chamadas: Array[int] = [0]
	var leitor: Callable = func() -> Variant:
		chamadas[0] += 1
		return null
	assert_null(SafeAreaFonte.query_safe(leitor), "ausente = null")
	assert_null(SafeAreaFonte.query_safe(leitor), "ausente guardado")
	assert_eq(chamadas[0], 1, "ausente tambem lido 1x so")
	SafeAreaFonte.reset_query_safe()


func test_fator_escala_inteiro_minimo_um() -> void:
	assert_eq(SafeAreaFonte.fator_escala(Vector2(640, 360), Vector2(320, 180)), 2.0, "640x360 -> 2")
	assert_eq(SafeAreaFonte.fator_escala(Vector2(1000, 360), Vector2(320, 180)), 2.0, "limitado pela altura")
	assert_eq(SafeAreaFonte.fator_escala(Vector2(100, 100), Vector2(320, 180)), 1.0, "janela menor = 1")


func test_desktop_headless_sem_override_insets_zero() -> void:
	var estado: Node = _estado_novo()
	assert_eq(estado.safe_insets, SafeArea.zerados(), "sem override: insets 0 sem erro")


func test_size_changed_recalcula_e_emite_valor_novo() -> void:
	var estado: Node = _estado_novo()
	estado.fonte_safe_insets = func() -> Dictionary: return ESPERADO.duplicate()
	watch_signals(estado)
	get_tree().root.size_changed.emit()
	assert_signal_emitted(estado, "safe_area_mudou", "size_changed deve avisar os consumidores")
	assert_eq(get_signal_parameters(estado, "safe_area_mudou", 0), [ESPERADO], "sinal leva o valor novo")
	assert_eq(estado.safe_insets, ESPERADO, "estado guarda o valor novo")
