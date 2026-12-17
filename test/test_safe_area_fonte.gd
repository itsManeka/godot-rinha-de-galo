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


const QUADRO: Vector2 = Vector2(480, 270)


func test_C510_insets_com_janela_fracionaria_usam_o_fator_fracionario_e_nao_o_floor() -> void:
	# 3202x1442: fator 5,3407 (floor 5). Quadro 2563,6 x 1442, origem x 319,2: seguro esq 400 px = 15,1 logicos -> 16;
	# com o floor (quadro 2400, origem 401) o mesmo seguro daria 0.
	var larga: Vector2 = Vector2(3202, 1442)
	var seguro_larga: Rect2 = Rect2(400, 30, 3202 - 800, 1442 - 30 - 20)
	var r: Dictionary = SafeAreaFonte.insets_para(MundoSubViewport.Variante.A, larga, seguro_larga, QUADRO)
	assert_eq(r["esq"], 16, "C510: 3202x1442 esq = (400-319,2)/5,3407 = 15,1 -> 16 (floor daria 0)")
	assert_eq(r["dir"], 16, "C510: 3202x1442 dir simetrico")
	assert_eq(r["topo"], 6, "C510: 3202x1442 topo = 30/5,3407 = 5,6 -> 6 (floor daria 0)")
	assert_eq(r["base"], 4, "C510: 3202x1442 base = 20/5,3407 = 3,7 -> 4 (floor daria 0)")
	# 1601x721: fator 2,6704 (floor 2). Origem x 159,6; seguro esq 200 px = 15,1 logicos -> 16 (floor: quadro 960, origem 320 -> 0)
	var media: Vector2 = Vector2(1601, 721)
	var r2: Dictionary = SafeAreaFonte.insets_para(
		MundoSubViewport.Variante.A, media, Rect2(200, 0, 1601 - 400, 721), QUADRO
	)
	assert_eq(r2["esq"], 16, "C510: 1601x721 esq = (200-159,6)/2,6704 = 15,1 -> 16 (floor daria 0)")
	assert_eq(r2["dir"], 16, "C510: 1601x721 dir simetrico")
	assert_eq(r2["topo"], 0, "C510: 1601x721 sem inset vertical")


func test_C511_sob_b_e_off_o_fator_inteiro_vale_como_antes() -> void:
	var larga: Vector2 = Vector2(3202, 1442)
	var seguro: Rect2 = Rect2(400, 30, 3202 - 800, 1442 - 30 - 20)
	var como_antes: Dictionary = SafeArea.insets_logicos(larga, seguro, QUADRO, SafeAreaFonte.fator_escala(larga, QUADRO))
	for variante: MundoSubViewport.Variante in [MundoSubViewport.Variante.B, MundoSubViewport.Variante.OFF]:
		var rotulo: String = MundoSubViewport.nome_de(variante)
		assert_eq(SafeAreaFonte.fator_efetivo(variante, larga, QUADRO), 5.0, "C511: %s fator inteiro 5" % rotulo)
		assert_eq(SafeAreaFonte.insets_para(variante, larga, seguro, QUADRO), como_antes, "C511: %s = insets pelo floor" % rotulo)
	assert_eq(como_antes["esq"], 0, "C511: pelo floor o seguro esq 400 fica dentro da barra (origem 401)")
	# janela de fator exato: A e B coincidem
	var exata: Vector2 = Vector2(960, 540)
	var seguro_exato: Rect2 = Rect2(48, 0, 960 - 96, 540)
	assert_eq(
		SafeAreaFonte.insets_para(MundoSubViewport.Variante.A, exata, seguro_exato, QUADRO),
		SafeAreaFonte.insets_para(MundoSubViewport.Variante.B, exata, seguro_exato, QUADRO),
		"C511: janela de fator inteiro: A e B iguais"
	)


const SOB_B_E_OFF: Array[MundoSubViewport.Variante] = [MundoSubViewport.Variante.B, MundoSubViewport.Variante.OFF]


func test_C2241_fator_sob_b_e_off_com_janela_menor_que_o_quadro_e_a_razao_e_fator_escala_segue_1() -> void:
	var janela: Vector2 = Vector2(400, 225)
	for variante: MundoSubViewport.Variante in SOB_B_E_OFF:
		var rotulo: String = MundoSubViewport.nome_de(variante)
		assert_almost_eq(MundoSubViewport.fator(variante, janela, QUADRO), 0.8333, 0.0001, "C2241: %s 400x225 fator = 0,8333 (nao o piso 1)" % rotulo)
		assert_almost_eq(SafeAreaFonte.fator_efetivo(variante, janela, QUADRO), 0.8333, 0.0001, "C2241: %s fator_efetivo = 0,8333" % rotulo)
	assert_eq(SafeAreaFonte.fator_escala(janela, QUADRO), 1.0, "C2241: fator_escala inteiro segue 1 (tela.escala inalterada)")


func test_C2242_inset_fisica_de_50px_sob_b_e_off_escala_pelo_fator_fracionario() -> void:
	var janela: Vector2 = Vector2(400, 225)
	var seguro: Rect2 = Rect2(0, 50, 400, 150)
	for variante: MundoSubViewport.Variante in SOB_B_E_OFF:
		var rotulo: String = MundoSubViewport.nome_de(variante)
		var r: Dictionary = SafeAreaFonte.insets_para(variante, janela, seguro, QUADRO)
		assert_eq(r["topo"], 60, "C2242: %s topo = 50/0,8333 = 60 (sem escala seria 50)" % rotulo)
		assert_eq(r["base"], 30, "C2242: %s base = 25/0,8333 = 30 (sem escala seria 25)" % rotulo)
		assert_eq(r["esq"], 0, "C2242: %s esq 0" % rotulo)
		assert_eq(r["dir"], 0, "C2242: %s dir 0" % rotulo)
		var hud: Dictionary = SafeAreaFonte.insets_hud_para(variante, janela, seguro, QUADRO)
		assert_eq(hud["topo"], 60, "C2242: %s HUD topo = 60" % rotulo)
		assert_eq(hud["base"], 30, "C2242: %s HUD base = 30" % rotulo)


func test_C2257_borda_da_razao_um_eixo_abaixo_do_quadro_e_fracionario_e_480x270_e_1() -> void:
	var casos: Array = [
		[Vector2(480, 270), 1.0],
		[Vector2(479, 270), 479.0 / 480.0],
		[Vector2(300, 400), 0.625],
		[Vector2(1000, 200), 200.0 / 270.0],
	]
	for caso: Array in casos:
		var janela: Vector2 = caso[0]
		for variante: MundoSubViewport.Variante in SOB_B_E_OFF:
			var rotulo: String = "%s %s" % [str(janela), MundoSubViewport.nome_de(variante)]
			assert_almost_eq(MundoSubViewport.fator(variante, janela, QUADRO), float(caso[1]), 0.0001, "C2257: fator em %s" % rotulo)
	assert_almost_eq(MundoSubViewport.fator(MundoSubViewport.Variante.B, Vector2(479, 270), QUADRO), 0.9979, 0.0001, "C2257: 479x270 = 0,9979 (fracionario, nao 1)")
	assert_lt(MundoSubViewport.fator(MundoSubViewport.Variante.OFF, Vector2(479, 270), QUADRO), 1.0, "C2257: 479x270 fica abaixo de 1")


func test_C2258_razao_a_partir_de_1_e_a_variante_a_ficam_como_antes_e_o_container_nao_escala_de_novo() -> void:
	for variante: MundoSubViewport.Variante in SOB_B_E_OFF:
		var rotulo: String = MundoSubViewport.nome_de(variante)
		assert_eq(MundoSubViewport.fator(variante, Vector2(3202, 1442), QUADRO), 5.0, "C2258: %s 3202x1442 = 5 (inteiro)" % rotulo)
		assert_eq(MundoSubViewport.fator(variante, Vector2(960, 540), QUADRO), 2.0, "C2258: %s 960x540 = 2 (inteiro)" % rotulo)
		assert_eq(MundoSubViewport.escala_no_raiz(variante, Vector2(400, 225), QUADRO), 1.0, "C2258: %s container na escala 1 (o raiz fracionario ja encolhe)" % rotulo)
		assert_eq(MundoSubViewport.escala_no_raiz(variante, Vector2(3202, 1442), QUADRO), 1.0, "C2258: %s razao >= 1 container na escala 1" % rotulo)
	assert_almost_eq(MundoSubViewport.fator(MundoSubViewport.Variante.A, Vector2(400, 225), QUADRO), 0.8333, 0.0001, "C2258: A 400x225 = 0,8333")
	assert_almost_eq(MundoSubViewport.fator(MundoSubViewport.Variante.A, Vector2(3202, 1442), QUADRO), 5.3407, 0.0001, "C2258: A 3202x1442 = 5,3407")
	assert_eq(MundoSubViewport.escala_no_raiz(MundoSubViewport.Variante.A, Vector2(400, 225), QUADRO), 1.0, "C2258: A container na escala 1")


func test_C513_inset_zero_ou_safe_ausente_da_margem_zero_em_qualquer_fator() -> void:
	var janelas: Array[Vector2] = [Vector2(3202, 1442), Vector2(1601, 721), Vector2(1440, 1080), Vector2(960, 540)]
	for janela: Vector2 in janelas:
		for variante: MundoSubViewport.Variante in [
			MundoSubViewport.Variante.A, MundoSubViewport.Variante.B, MundoSubViewport.Variante.OFF
		]:
			var rotulo: String = "%s %s" % [str(janela), MundoSubViewport.nome_de(variante)]
			assert_eq(
				SafeAreaFonte.insets_para(variante, janela, Rect2(Vector2.ZERO, janela), QUADRO),
				SafeArea.zerados(),
				"C513: seguro = janela inteira (%s)" % rotulo
			)
			assert_eq(
				SafeAreaFonte.insets_para(variante, janela, Rect2(), QUADRO), SafeArea.zerados(), "C513: safe ausente (%s)" % rotulo
			)
	var retrato: Vector2 = Vector2(360, 640)
	assert_eq(
		SafeAreaFonte.insets_para(MundoSubViewport.Variante.A, retrato, Rect2(Vector2.ZERO, retrato), QUADRO),
		SafeArea.zerados(),
		"C513: retrato sob A (fator 0,75, quadro cabe na janela) com seguro inteiro"
	)
	assert_eq(
		SafeAreaFonte.insets_para(MundoSubViewport.Variante.A, Vector2(1601, 721), Rect2(10, 10, 100, 100), Vector2.ZERO),
		SafeArea.zerados(),
		"C513: quadro logico vazio (fator 1, sem divisao por zero)"
	)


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
